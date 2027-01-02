# Get the columns that can be used in an interval specification

Get the columns that can be used in an interval specification

## Usage

``` r
get.interval.cols()
```

## Value

A list with named elements for each parameter. Each list element
contains the parameter definition.

## See also

[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md)
and the vignette "Selection of Calculation Intervals"

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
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
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
get.interval.cols()
#> $start
#> $start$FUN
#> [1] NA
#> 
#> $start$FUN_sparse
#> [1] NA
#> 
#> $start$values
#> function (x, ...)  .Primitive("as.double")
#> 
#> $start$unit_type
#> [1] "time"
#> 
#> $start$pretty_name
#> [1] "Interval start"
#> 
#> $start$desc
#> [1] "Starting time of the interval"
#> 
#> $start$formalsmap
#> list()
#> 
#> $start$formalsmap_sparse
#> list()
#> 
#> $start$depends
#> NULL
#> 
#> $start$datatype
#> [1] "interval"
#> 
#> $start$pptestcd_cdisc
#> [1] "start"
#> 
#> $start$pptest_cdisc
#> [1] "Starting time of the interval"
#> 
#> $start$formula
#> NULL
#> 
#> $start$formula_note
#> NULL
#> 
#> $start$tier
#> [1] "uncommon"
#> 
#> $start$selection
#> list()
#> 
#> $start$by_route
#> list()
#> 
#> 
#> $end
#> $end$FUN
#> [1] NA
#> 
#> $end$FUN_sparse
#> [1] NA
#> 
#> $end$values
#> function (x, ...)  .Primitive("as.double")
#> 
#> $end$unit_type
#> [1] "time"
#> 
#> $end$pretty_name
#> [1] "Interval end"
#> 
#> $end$desc
#> [1] "End time of the interval (may be Inf)"
#> 
#> $end$formalsmap
#> list()
#> 
#> $end$formalsmap_sparse
#> list()
#> 
#> $end$depends
#> NULL
#> 
#> $end$datatype
#> [1] "interval"
#> 
#> $end$pptestcd_cdisc
#> [1] "end"
#> 
#> $end$pptest_cdisc
#> [1] "End time of the interval (may be Inf)"
#> 
#> $end$formula
#> NULL
#> 
#> $end$formula_note
#> NULL
#> 
#> $end$tier
#> [1] "uncommon"
#> 
#> $end$selection
#> list()
#> 
#> $end$by_route
#> list()
#> 
#> 
#> $auclast
#> $auclast$FUN
#> [1] "pk.calc.auc.last"
#> 
#> $auclast$FUN_sparse
#> [1] "pk.calc.auclast_sparse"
#> 
#> $auclast$values
#> [1] FALSE  TRUE
#> 
#> $auclast$unit_type
#> [1] "auc"
#> 
#> $auclast$pretty_name
#> [1] "AUClast"
#> 
#> $auclast$desc
#> [1] "AUC start to last conc above LOQ"
#> 
#> $auclast$formalsmap
#> list()
#> 
#> $auclast$formalsmap_sparse
#> list()
#> 
#> $auclast$depends
#> NULL
#> 
#> $auclast$datatype
#> [1] "interval"
#> 
#> $auclast$pptestcd_cdisc
#> [1] "AUCLST"
#> 
#> $auclast$pptest_cdisc
#> [1] "AUC to Last Nonzero Conc"
#> 
#> $auclast$formula
#> [1] "$AUC_{\\text{last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $auclast$formula_note
#> [1] "Trapezoidal rule (linear-up/log-down by default)"
#> 
#> $auclast$tier
#> [1] "common"
#> 
#> $auclast$selection
#> list()
#> 
#> $auclast$by_route
#> list()
#> 
#> 
#> $auclast_se
#> $auclast_se$FUN
#> [1] NA
#> 
#> $auclast_se$FUN_sparse
#> [1] NA
#> 
#> $auclast_se$values
#> [1] FALSE  TRUE
#> 
#> $auclast_se$unit_type
#> [1] "auc"
#> 
#> $auclast_se$pretty_name
#> [1] "AUClast standard error"
#> 
#> $auclast_se$desc
#> [1] "SE of AUClast (sparse PK only)"
#> 
#> $auclast_se$formalsmap
#> list()
#> 
#> $auclast_se$formalsmap_sparse
#> list()
#> 
#> $auclast_se$depends
#> [1] "auclast"
#> 
#> $auclast_se$datatype
#> [1] "interval"
#> 
#> $auclast_se$pptestcd_cdisc
#> [1] "SPARSEAS"
#> 
#> $auclast_se$pptest_cdisc
#> [1] "Sparse AUClast standard error"
#> 
#> $auclast_se$formula
#> [1] "$SE(AUC_{\\text{last}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$"
#> 
#> $auclast_se$formula_note
#> [1] "Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001)"
#> 
#> $auclast_se$tier
#> [1] "uncommon"
#> 
#> $auclast_se$selection
#> list()
#> 
#> $auclast_se$by_route
#> list()
#> 
#> 
#> $auclast_df
#> $auclast_df$FUN
#> [1] NA
#> 
#> $auclast_df$FUN_sparse
#> [1] NA
#> 
#> $auclast_df$values
#> [1] FALSE  TRUE
#> 
#> $auclast_df$unit_type
#> [1] "count"
#> 
#> $auclast_df$pretty_name
#> [1] "AUClast degrees of freedom"
#> 
#> $auclast_df$desc
#> [1] "DF for AUClast (sparse PK only)"
#> 
#> $auclast_df$formalsmap
#> list()
#> 
#> $auclast_df$formalsmap_sparse
#> list()
#> 
#> $auclast_df$depends
#> [1] "auclast"
#> 
#> $auclast_df$datatype
#> [1] "interval"
#> 
#> $auclast_df$pptestcd_cdisc
#> [1] "SPARSEAD"
#> 
#> $auclast_df$pptest_cdisc
#> [1] "Sparse AUClast degrees of freedom"
#> 
#> $auclast_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $auclast_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $auclast_df$tier
#> [1] "uncommon"
#> 
#> $auclast_df$selection
#> list()
#> 
#> $auclast_df$by_route
#> list()
#> 
#> 
#> $aucall
#> $aucall$FUN
#> [1] "pk.calc.auc.all"
#> 
#> $aucall$FUN_sparse
#> [1] "pk.calc.aucall_sparse"
#> 
#> $aucall$values
#> [1] FALSE  TRUE
#> 
#> $aucall$unit_type
#> [1] "auc"
#> 
#> $aucall$pretty_name
#> [1] "AUCall"
#> 
#> $aucall$desc
#> [1] "AUClast plus triangle, 0 at BLQ"
#> 
#> $aucall$formalsmap
#> list()
#> 
#> $aucall$formalsmap_sparse
#> list()
#> 
#> $aucall$depends
#> NULL
#> 
#> $aucall$datatype
#> [1] "interval"
#> 
#> $aucall$pptestcd_cdisc
#> [1] "AUCALL"
#> 
#> $aucall$pptest_cdisc
#> [1] "AUC All"
#> 
#> $aucall$formula
#> [1] "$AUC_{\\text{all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucall$formula_note
#> [1] "Trapezoidal rule (linear-up/log-down by default)"
#> 
#> $aucall$tier
#> [1] "uncommon"
#> 
#> $aucall$selection
#> list()
#> 
#> $aucall$by_route
#> list()
#> 
#> 
#> $aucall_se
#> $aucall_se$FUN
#> [1] NA
#> 
#> $aucall_se$FUN_sparse
#> [1] NA
#> 
#> $aucall_se$values
#> [1] FALSE  TRUE
#> 
#> $aucall_se$unit_type
#> [1] "auc"
#> 
#> $aucall_se$pretty_name
#> [1] "AUCall standard error"
#> 
#> $aucall_se$desc
#> [1] "SE of AUCall (sparse PK only)"
#> 
#> $aucall_se$formalsmap
#> list()
#> 
#> $aucall_se$formalsmap_sparse
#> list()
#> 
#> $aucall_se$depends
#> [1] "aucall"
#> 
#> $aucall_se$datatype
#> [1] "interval"
#> 
#> $aucall_se$pptestcd_cdisc
#> [1] "AUCALLSE"
#> 
#> $aucall_se$pptest_cdisc
#> [1] "Sparse AUCall standard error"
#> 
#> $aucall_se$formula
#> NULL
#> 
#> $aucall_se$formula_note
#> [1] "Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast"
#> 
#> $aucall_se$tier
#> [1] "uncommon"
#> 
#> $aucall_se$selection
#> list()
#> 
#> $aucall_se$by_route
#> list()
#> 
#> 
#> $aucall_df
#> $aucall_df$FUN
#> [1] NA
#> 
#> $aucall_df$FUN_sparse
#> [1] NA
#> 
#> $aucall_df$values
#> [1] FALSE  TRUE
#> 
#> $aucall_df$unit_type
#> [1] "count"
#> 
#> $aucall_df$pretty_name
#> [1] "AUCall degrees of freedom"
#> 
#> $aucall_df$desc
#> [1] "DF for AUCall (sparse PK only)"
#> 
#> $aucall_df$formalsmap
#> list()
#> 
#> $aucall_df$formalsmap_sparse
#> list()
#> 
#> $aucall_df$depends
#> [1] "aucall"
#> 
#> $aucall_df$datatype
#> [1] "interval"
#> 
#> $aucall_df$pptestcd_cdisc
#> [1] "AUCALLDF"
#> 
#> $aucall_df$pptest_cdisc
#> [1] "Sparse AUCall degrees of freedom"
#> 
#> $aucall_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aucall_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aucall_df$tier
#> [1] "uncommon"
#> 
#> $aucall_df$selection
#> list()
#> 
#> $aucall_df$by_route
#> list()
#> 
#> 
#> $aumclast
#> $aumclast$FUN
#> [1] "pk.calc.aumc.last"
#> 
#> $aumclast$FUN_sparse
#> [1] "pk.calc.aumclast_sparse"
#> 
#> $aumclast$values
#> [1] FALSE  TRUE
#> 
#> $aumclast$unit_type
#> [1] "aumc"
#> 
#> $aumclast$pretty_name
#> [1] "AUMClast"
#> 
#> $aumclast$desc
#> [1] "AUMC start to last conc above LOQ"
#> 
#> $aumclast$formalsmap
#> list()
#> 
#> $aumclast$formalsmap_sparse
#> list()
#> 
#> $aumclast$depends
#> NULL
#> 
#> $aumclast$datatype
#> [1] "interval"
#> 
#> $aumclast$pptestcd_cdisc
#> [1] "AUMCLST"
#> 
#> $aumclast$pptest_cdisc
#> $aumclast$pptest_cdisc$dense
#> [1] "AUMC to Last Nonzero Conc"
#> 
#> $aumclast$pptest_cdisc$sparse
#> [1] "Sparse AUMClast"
#> 
#> 
#> $aumclast$formula
#> [1] "$AUMC_{\\text{last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumclast$formula_note
#> [1] "Trapezoidal rule (linear-up/log-down by default)"
#> 
#> $aumclast$tier
#> [1] "uncommon"
#> 
#> $aumclast$selection
#> list()
#> 
#> $aumclast$by_route
#> list()
#> 
#> 
#> $aumclast_se
#> $aumclast_se$FUN
#> [1] NA
#> 
#> $aumclast_se$FUN_sparse
#> [1] NA
#> 
#> $aumclast_se$values
#> [1] FALSE  TRUE
#> 
#> $aumclast_se$unit_type
#> [1] "aumc"
#> 
#> $aumclast_se$pretty_name
#> [1] "AUMClast standard error"
#> 
#> $aumclast_se$desc
#> [1] "SE of AUMClast (sparse PK only)"
#> 
#> $aumclast_se$formalsmap
#> list()
#> 
#> $aumclast_se$formalsmap_sparse
#> list()
#> 
#> $aumclast_se$depends
#> [1] "aumclast"
#> 
#> $aumclast_se$datatype
#> [1] "interval"
#> 
#> $aumclast_se$pptestcd_cdisc
#> [1] "AUMCLSES"
#> 
#> $aumclast_se$pptest_cdisc
#> [1] "Sparse AUMClast standard error"
#> 
#> $aumclast_se$formula
#> [1] "$SE(AUMC_{\\text{last}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$"
#> 
#> $aumclast_se$formula_note
#> [1] "Variance from the weighted covariance of the moment curve across subjects"
#> 
#> $aumclast_se$tier
#> [1] "uncommon"
#> 
#> $aumclast_se$selection
#> list()
#> 
#> $aumclast_se$by_route
#> list()
#> 
#> 
#> $aumclast_df
#> $aumclast_df$FUN
#> [1] NA
#> 
#> $aumclast_df$FUN_sparse
#> [1] NA
#> 
#> $aumclast_df$values
#> [1] FALSE  TRUE
#> 
#> $aumclast_df$unit_type
#> [1] "count"
#> 
#> $aumclast_df$pretty_name
#> [1] "AUMClast degrees of freedom"
#> 
#> $aumclast_df$desc
#> [1] "DF for AUMClast (sparse PK only)"
#> 
#> $aumclast_df$formalsmap
#> list()
#> 
#> $aumclast_df$formalsmap_sparse
#> list()
#> 
#> $aumclast_df$depends
#> [1] "aumclast"
#> 
#> $aumclast_df$datatype
#> [1] "interval"
#> 
#> $aumclast_df$pptestcd_cdisc
#> [1] "AUMCLSED"
#> 
#> $aumclast_df$pptest_cdisc
#> [1] "Sparse AUMClast degrees of freedom"
#> 
#> $aumclast_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumclast_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumclast_df$tier
#> [1] "uncommon"
#> 
#> $aumclast_df$selection
#> list()
#> 
#> $aumclast_df$by_route
#> list()
#> 
#> 
#> $aumcall
#> $aumcall$FUN
#> [1] "pk.calc.aumc.all"
#> 
#> $aumcall$FUN_sparse
#> [1] "pk.calc.aumcall_sparse"
#> 
#> $aumcall$values
#> [1] FALSE  TRUE
#> 
#> $aumcall$unit_type
#> [1] "aumc"
#> 
#> $aumcall$pretty_name
#> [1] "AUMCall"
#> 
#> $aumcall$desc
#> [1] "AUMClast plus triangle moment, 0 at BLQ"
#> 
#> $aumcall$formalsmap
#> list()
#> 
#> $aumcall$formalsmap_sparse
#> list()
#> 
#> $aumcall$depends
#> NULL
#> 
#> $aumcall$datatype
#> [1] "interval"
#> 
#> $aumcall$pptestcd_cdisc
#> [1] "AUMCALL"
#> 
#> $aumcall$pptest_cdisc
#> [1] "AUMC All"
#> 
#> $aumcall$formula
#> [1] "$AUMC_{\\text{all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcall$formula_note
#> [1] "Trapezoidal rule (linear-up/log-down by default)"
#> 
#> $aumcall$tier
#> [1] "uncommon"
#> 
#> $aumcall$selection
#> list()
#> 
#> $aumcall$by_route
#> list()
#> 
#> 
#> $aumcall_se
#> $aumcall_se$FUN
#> [1] NA
#> 
#> $aumcall_se$FUN_sparse
#> [1] NA
#> 
#> $aumcall_se$values
#> [1] FALSE  TRUE
#> 
#> $aumcall_se$unit_type
#> [1] "aumc"
#> 
#> $aumcall_se$pretty_name
#> [1] "AUMCall standard error"
#> 
#> $aumcall_se$desc
#> [1] "SE of AUMCall (sparse PK only)"
#> 
#> $aumcall_se$formalsmap
#> list()
#> 
#> $aumcall_se$formalsmap_sparse
#> list()
#> 
#> $aumcall_se$depends
#> [1] "aumcall"
#> 
#> $aumcall_se$datatype
#> [1] "interval"
#> 
#> $aumcall_se$pptestcd_cdisc
#> [1] "AUMCALSE"
#> 
#> $aumcall_se$pptest_cdisc
#> [1] "Sparse AUMCall standard error"
#> 
#> $aumcall_se$formula
#> NULL
#> 
#> $aumcall_se$formula_note
#> [1] "Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast"
#> 
#> $aumcall_se$tier
#> [1] "uncommon"
#> 
#> $aumcall_se$selection
#> list()
#> 
#> $aumcall_se$by_route
#> list()
#> 
#> 
#> $aumcall_df
#> $aumcall_df$FUN
#> [1] NA
#> 
#> $aumcall_df$FUN_sparse
#> [1] NA
#> 
#> $aumcall_df$values
#> [1] FALSE  TRUE
#> 
#> $aumcall_df$unit_type
#> [1] "count"
#> 
#> $aumcall_df$pretty_name
#> [1] "AUMCall degrees of freedom"
#> 
#> $aumcall_df$desc
#> [1] "DF for AUMCall (sparse PK only)"
#> 
#> $aumcall_df$formalsmap
#> list()
#> 
#> $aumcall_df$formalsmap_sparse
#> list()
#> 
#> $aumcall_df$depends
#> [1] "aumcall"
#> 
#> $aumcall_df$datatype
#> [1] "interval"
#> 
#> $aumcall_df$pptestcd_cdisc
#> [1] "AUMCALDF"
#> 
#> $aumcall_df$pptest_cdisc
#> [1] "Sparse AUMCall degrees of freedom"
#> 
#> $aumcall_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumcall_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumcall_df$tier
#> [1] "uncommon"
#> 
#> $aumcall_df$selection
#> list()
#> 
#> $aumcall_df$by_route
#> list()
#> 
#> 
#> $aucint.last
#> $aucint.last$FUN
#> [1] "pk.calc.aucint.last"
#> 
#> $aucint.last$FUN_sparse
#> [1] NA
#> 
#> $aucint.last$values
#> [1] FALSE  TRUE
#> 
#> $aucint.last$unit_type
#> [1] "auc"
#> 
#> $aucint.last$pretty_name
#> [1] "AUCint (based on AUClast extrapolation)"
#> 
#> $aucint.last$desc
#> [1] "AUC from T1 to T2 (zero extrap)"
#> 
#> $aucint.last$formalsmap
#> $aucint.last$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.last$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.last$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.last$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.last$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.last$formalsmap_sparse
#> list()
#> 
#> $aucint.last$depends
#> NULL
#> 
#> $aucint.last$datatype
#> [1] "interval"
#> 
#> $aucint.last$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucint.last$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucint.last$formula
#> [1] "$AUC_{\\text{int,last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.last$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.last$tier
#> [1] "uncommon"
#> 
#> $aucint.last$selection
#> list()
#> 
#> $aucint.last$by_route
#> list()
#> 
#> $aucint.last$historical_names
#> [1] "aucint.last.dose"
#> 
#> 
#> $aucint.all
#> $aucint.all$FUN
#> [1] "pk.calc.aucint.all"
#> 
#> $aucint.all$FUN_sparse
#> [1] NA
#> 
#> $aucint.all$values
#> [1] FALSE  TRUE
#> 
#> $aucint.all$unit_type
#> [1] "auc"
#> 
#> $aucint.all$pretty_name
#> [1] "AUCint (based on AUCall extrapolation)"
#> 
#> $aucint.all$desc
#> [1] "AUC from T1 to T2 (AUCall extrap)"
#> 
#> $aucint.all$formalsmap
#> $aucint.all$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.all$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.all$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.all$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.all$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.all$formalsmap_sparse
#> list()
#> 
#> $aucint.all$depends
#> NULL
#> 
#> $aucint.all$datatype
#> [1] "interval"
#> 
#> $aucint.all$pptestcd_cdisc
#> [1] "AUCINTA"
#> 
#> $aucint.all$pptest_cdisc
#> [1] "AUCint (based on AUCall extrapolation)"
#> 
#> $aucint.all$formula
#> [1] "$AUC_{\\text{int,all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.all$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.all$tier
#> [1] "uncommon"
#> 
#> $aucint.all$selection
#> list()
#> 
#> $aucint.all$by_route
#> list()
#> 
#> $aucint.all$historical_names
#> [1] "aucint.all.dose"
#> 
#> 
#> $aumcint.last
#> $aumcint.last$FUN
#> [1] "pk.calc.aumcint.last"
#> 
#> $aumcint.last$FUN_sparse
#> [1] NA
#> 
#> $aumcint.last$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.last$unit_type
#> [1] "aumc"
#> 
#> $aumcint.last$pretty_name
#> [1] "AUMCint (based on AUMClast extrapolation)"
#> 
#> $aumcint.last$desc
#> [1] "AUMC from T1 to T2 (zero extrap)"
#> 
#> $aumcint.last$formalsmap
#> $aumcint.last$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.last$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.last$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.last$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.last$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.last$formalsmap_sparse
#> list()
#> 
#> $aumcint.last$depends
#> NULL
#> 
#> $aumcint.last$datatype
#> [1] "interval"
#> 
#> $aumcint.last$pptestcd_cdisc
#> [1] "AUMCINTL"
#> 
#> $aumcint.last$pptest_cdisc
#> [1] "AUMCint (AUMClast extrapolation)"
#> 
#> $aumcint.last$formula
#> [1] "$AUMC_{\\text{int,last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.last$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.last$tier
#> [1] "uncommon"
#> 
#> $aumcint.last$selection
#> list()
#> 
#> $aumcint.last$by_route
#> list()
#> 
#> $aumcint.last$historical_names
#> [1] "aumcint.last.dose"
#> 
#> 
#> $aumcint.all
#> $aumcint.all$FUN
#> [1] "pk.calc.aumcint.all"
#> 
#> $aumcint.all$FUN_sparse
#> [1] NA
#> 
#> $aumcint.all$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.all$unit_type
#> [1] "aumc"
#> 
#> $aumcint.all$pretty_name
#> [1] "AUMCint (based on AUMCall extrapolation)"
#> 
#> $aumcint.all$desc
#> [1] "AUMC from T1 to T2 (AUMCall extrap)"
#> 
#> $aumcint.all$formalsmap
#> $aumcint.all$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.all$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.all$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.all$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.all$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.all$formalsmap_sparse
#> list()
#> 
#> $aumcint.all$depends
#> NULL
#> 
#> $aumcint.all$datatype
#> [1] "interval"
#> 
#> $aumcint.all$pptestcd_cdisc
#> [1] "AUMCINTA"
#> 
#> $aumcint.all$pptest_cdisc
#> [1] "AUMCint (AUMCall extrapolation)"
#> 
#> $aumcint.all$formula
#> [1] "$AUMC_{\\text{int,all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.all$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.all$tier
#> [1] "uncommon"
#> 
#> $aumcint.all$selection
#> list()
#> 
#> $aumcint.all$by_route
#> list()
#> 
#> $aumcint.all$historical_names
#> [1] "aumcint.all.dose"
#> 
#> 
#> $aucivint.last
#> $aucivint.last$FUN
#> [1] "pk.calc.auciv.int"
#> 
#> $aucivint.last$FUN_sparse
#> [1] NA
#> 
#> $aucivint.last$values
#> [1] FALSE  TRUE
#> 
#> $aucivint.last$unit_type
#> [1] "auc"
#> 
#> $aucivint.last$pretty_name
#> [1] "AUCint,last (IV dosing)"
#> 
#> $aucivint.last$desc
#> [1] "AUCint,last, IV back-extrap C0"
#> 
#> $aucivint.last$formalsmap
#> $aucivint.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> $aucivint.last$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucivint.last$formalsmap$time
#> [1] "time.group"
#> 
#> $aucivint.last$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucivint.last$formalsmap$route
#> [1] "route.group"
#> 
#> $aucivint.last$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aucivint.last$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aucivint.last$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> 
#> $aucivint.last$formalsmap_sparse
#> list()
#> 
#> $aucivint.last$depends
#> [1] "aucint.last"
#> 
#> $aucivint.last$datatype
#> [1] "interval"
#> 
#> $aucivint.last$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucivint.last$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucivint.last$formula
#> [1] "$AUC_{\\text{iv,int,last}} = AUC_{\\text{int,last}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)$"
#> 
#> $aucivint.last$formula_note
#> NULL
#> 
#> $aucivint.last$tier
#> [1] "uncommon"
#> 
#> $aucivint.last$selection
#> $aucivint.last$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aucivint.last$by_route
#> list()
#> 
#> 
#> $aucivint.all
#> $aucivint.all$FUN
#> [1] "pk.calc.auciv.int"
#> 
#> $aucivint.all$FUN_sparse
#> [1] NA
#> 
#> $aucivint.all$values
#> [1] FALSE  TRUE
#> 
#> $aucivint.all$unit_type
#> [1] "auc"
#> 
#> $aucivint.all$pretty_name
#> [1] "AUCint,all (IV dosing)"
#> 
#> $aucivint.all$desc
#> [1] "AUCint,all, IV back-extrap C0"
#> 
#> $aucivint.all$formalsmap
#> $aucivint.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> $aucivint.all$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucivint.all$formalsmap$time
#> [1] "time.group"
#> 
#> $aucivint.all$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucivint.all$formalsmap$route
#> [1] "route.group"
#> 
#> $aucivint.all$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aucivint.all$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aucivint.all$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> 
#> $aucivint.all$formalsmap_sparse
#> list()
#> 
#> $aucivint.all$depends
#> [1] "aucint.all"
#> 
#> $aucivint.all$datatype
#> [1] "interval"
#> 
#> $aucivint.all$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucivint.all$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucivint.all$formula
#> [1] "$AUC_{\\text{iv,int,all}} = AUC_{\\text{int,all}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)$"
#> 
#> $aucivint.all$formula_note
#> NULL
#> 
#> $aucivint.all$tier
#> [1] "uncommon"
#> 
#> $aucivint.all$selection
#> $aucivint.all$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aucivint.all$by_route
#> list()
#> 
#> 
#> $aucivpbext.int.last
#> $aucivpbext.int.last$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.int.last$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.int.last$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.int.last$unit_type
#> [1] "%"
#> 
#> $aucivpbext.int.last$pretty_name
#> [1] "AUCbext (based on AUCint,last)"
#> 
#> $aucivpbext.int.last$desc
#> [1] "Back-extrap %, IV, AUCint,last"
#> 
#> $aucivpbext.int.last$formalsmap
#> $aucivpbext.int.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> $aucivpbext.int.last$formalsmap$auciv
#> [1] "aucivint.last"
#> 
#> 
#> $aucivpbext.int.last$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.int.last$depends
#> [1] "aucint.last"   "aucivint.last"
#> 
#> $aucivpbext.int.last$datatype
#> [1] "interval"
#> 
#> $aucivpbext.int.last$pptestcd_cdisc
#> [1] "AUCIVPIL"
#> 
#> $aucivpbext.int.last$pptest_cdisc
#> [1] "AUCbext (based on AUCint,last)"
#> 
#> $aucivpbext.int.last$formula
#> [1] "$\\%AUC_{\\text{bext,int,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,last}}}{AUC_{\\text{iv,int,last}}}\\right)$"
#> 
#> $aucivpbext.int.last$formula_note
#> NULL
#> 
#> $aucivpbext.int.last$tier
#> [1] "uncommon"
#> 
#> $aucivpbext.int.last$selection
#> list()
#> 
#> $aucivpbext.int.last$by_route
#> list()
#> 
#> $aucivpbext.int.last$historical_names
#> [1] "aucivpbextint.last"
#> 
#> 
#> $aucivpbext.int.all
#> $aucivpbext.int.all$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.int.all$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.int.all$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.int.all$unit_type
#> [1] "%"
#> 
#> $aucivpbext.int.all$pretty_name
#> [1] "AUCbext (based on AUCint,all)"
#> 
#> $aucivpbext.int.all$desc
#> [1] "Back-extrap %, IV, AUCint,all"
#> 
#> $aucivpbext.int.all$formalsmap
#> $aucivpbext.int.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> $aucivpbext.int.all$formalsmap$auciv
#> [1] "aucivint.all"
#> 
#> 
#> $aucivpbext.int.all$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.int.all$depends
#> [1] "aucint.all"   "aucivint.all"
#> 
#> $aucivpbext.int.all$datatype
#> [1] "interval"
#> 
#> $aucivpbext.int.all$pptestcd_cdisc
#> [1] "AUCIVPIA"
#> 
#> $aucivpbext.int.all$pptest_cdisc
#> [1] "AUCbext (based on AUCint,all)"
#> 
#> $aucivpbext.int.all$formula
#> [1] "$\\%AUC_{\\text{bext,int,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,all}}}{AUC_{\\text{iv,int,all}}}\\right)$"
#> 
#> $aucivpbext.int.all$formula_note
#> NULL
#> 
#> $aucivpbext.int.all$tier
#> [1] "uncommon"
#> 
#> $aucivpbext.int.all$selection
#> list()
#> 
#> $aucivpbext.int.all$by_route
#> list()
#> 
#> $aucivpbext.int.all$historical_names
#> [1] "aucivpbextint.all"
#> 
#> 
#> $aumcivint.last
#> $aumcivint.last$FUN
#> [1] "pk.calc.aumciv.int"
#> 
#> $aumcivint.last$FUN_sparse
#> [1] NA
#> 
#> $aumcivint.last$values
#> [1] FALSE  TRUE
#> 
#> $aumcivint.last$unit_type
#> [1] "aumc"
#> 
#> $aumcivint.last$pretty_name
#> [1] "AUMCint,last (IV dosing)"
#> 
#> $aumcivint.last$desc
#> [1] "AUMCint,last, IV back-extrap C0"
#> 
#> $aumcivint.last$formalsmap
#> $aumcivint.last$formalsmap$aumc
#> [1] "aumcint.last"
#> 
#> $aumcivint.last$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcivint.last$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcivint.last$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcivint.last$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcivint.last$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aumcivint.last$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aumcivint.last$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> 
#> $aumcivint.last$formalsmap_sparse
#> list()
#> 
#> $aumcivint.last$depends
#> [1] "aumcint.last"
#> 
#> $aumcivint.last$datatype
#> [1] "interval"
#> 
#> $aumcivint.last$pptestcd_cdisc
#> [1] "AUMCIVIL"
#> 
#> $aumcivint.last$pptest_cdisc
#> [1] "AUMCint,last (IV dosing)"
#> 
#> $aumcivint.last$formula
#> NULL
#> 
#> $aumcivint.last$formula_note
#> NULL
#> 
#> $aumcivint.last$tier
#> [1] "uncommon"
#> 
#> $aumcivint.last$selection
#> $aumcivint.last$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aumcivint.last$by_route
#> list()
#> 
#> 
#> $aumcivint.all
#> $aumcivint.all$FUN
#> [1] "pk.calc.aumciv.int"
#> 
#> $aumcivint.all$FUN_sparse
#> [1] NA
#> 
#> $aumcivint.all$values
#> [1] FALSE  TRUE
#> 
#> $aumcivint.all$unit_type
#> [1] "aumc"
#> 
#> $aumcivint.all$pretty_name
#> [1] "AUMCint,all (IV dosing)"
#> 
#> $aumcivint.all$desc
#> [1] "AUMCint,all, IV back-extrap C0"
#> 
#> $aumcivint.all$formalsmap
#> $aumcivint.all$formalsmap$aumc
#> [1] "aumcint.all"
#> 
#> $aumcivint.all$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcivint.all$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcivint.all$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcivint.all$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcivint.all$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aumcivint.all$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aumcivint.all$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> 
#> $aumcivint.all$formalsmap_sparse
#> list()
#> 
#> $aumcivint.all$depends
#> [1] "aumcint.all"
#> 
#> $aumcivint.all$datatype
#> [1] "interval"
#> 
#> $aumcivint.all$pptestcd_cdisc
#> [1] "AUMCIVIA"
#> 
#> $aumcivint.all$pptest_cdisc
#> [1] "AUMCint,all (IV dosing)"
#> 
#> $aumcivint.all$formula
#> NULL
#> 
#> $aumcivint.all$formula_note
#> NULL
#> 
#> $aumcivint.all$tier
#> [1] "uncommon"
#> 
#> $aumcivint.all$selection
#> $aumcivint.all$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aumcivint.all$by_route
#> list()
#> 
#> 
#> $c0
#> $c0$FUN
#> [1] "pk.calc.c0"
#> 
#> $c0$FUN_sparse
#> [1] NA
#> 
#> $c0$values
#> [1] FALSE  TRUE
#> 
#> $c0$unit_type
#> [1] "conc"
#> 
#> $c0$pretty_name
#> [1] "C0"
#> 
#> $c0$desc
#> [1] "Initial conc after IV bolus"
#> 
#> $c0$formalsmap
#> list()
#> 
#> $c0$formalsmap_sparse
#> list()
#> 
#> $c0$depends
#> NULL
#> 
#> $c0$datatype
#> [1] "interval"
#> 
#> $c0$pptestcd_cdisc
#> [1] "C0"
#> 
#> $c0$pptest_cdisc
#> [1] "Initial Conc"
#> 
#> $c0$formula
#> [1] "$C_0 = \\text{if measured and above } C_1\\text{, } C_{t=0}; \\text{ else, } C_0 = C_1 \\exp\\left(-\\frac{\\ln(C_2) - \\ln(C_1)}{t_2-t_1} (t_1 - t_{\\text{dose}})\\right)$"
#> 
#> $c0$formula_note
#> [1] "Methods are tried in order: c0_above_c1, logslope, c1, cmin, set0; the formula shows c0_above_c1 and logslope"
#> 
#> $c0$tier
#> [1] "common"
#> 
#> $c0$selection
#> list()
#> 
#> $c0$by_route
#> list()
#> 
#> 
#> $cmax
#> $cmax$FUN
#> [1] "pk.calc.cmax"
#> 
#> $cmax$FUN_sparse
#> [1] NA
#> 
#> $cmax$values
#> [1] FALSE  TRUE
#> 
#> $cmax$unit_type
#> [1] "conc"
#> 
#> $cmax$pretty_name
#> [1] "Cmax"
#> 
#> $cmax$desc
#> [1] "Maximum observed concentration"
#> 
#> $cmax$formalsmap
#> list()
#> 
#> $cmax$formalsmap_sparse
#> list()
#> 
#> $cmax$depends
#> NULL
#> 
#> $cmax$datatype
#> [1] "interval"
#> 
#> $cmax$pptestcd_cdisc
#> [1] "CMAX"
#> 
#> $cmax$pptest_cdisc
#> [1] "Max Conc"
#> 
#> $cmax$formula
#> [1] "$C_{\\max} = \\max_i C_i$"
#> 
#> $cmax$formula_note
#> NULL
#> 
#> $cmax$tier
#> [1] "common"
#> 
#> $cmax$selection
#> list()
#> 
#> $cmax$by_route
#> list()
#> 
#> 
#> $cmin
#> $cmin$FUN
#> [1] "pk.calc.cmin"
#> 
#> $cmin$FUN_sparse
#> [1] NA
#> 
#> $cmin$values
#> [1] FALSE  TRUE
#> 
#> $cmin$unit_type
#> [1] "conc"
#> 
#> $cmin$pretty_name
#> [1] "Cmin"
#> 
#> $cmin$desc
#> [1] "Minimum observed concentration"
#> 
#> $cmin$formalsmap
#> list()
#> 
#> $cmin$formalsmap_sparse
#> list()
#> 
#> $cmin$depends
#> NULL
#> 
#> $cmin$datatype
#> [1] "interval"
#> 
#> $cmin$pptestcd_cdisc
#> [1] "CMIN"
#> 
#> $cmin$pptest_cdisc
#> [1] "Min Conc"
#> 
#> $cmin$formula
#> [1] "$C_{\\min} = \\min_i C_i$"
#> 
#> $cmin$formula_note
#> NULL
#> 
#> $cmin$tier
#> [1] "uncommon"
#> 
#> $cmin$selection
#> list()
#> 
#> $cmin$by_route
#> list()
#> 
#> 
#> $tmax
#> $tmax$FUN
#> [1] "pk.calc.tmax"
#> 
#> $tmax$FUN_sparse
#> [1] NA
#> 
#> $tmax$values
#> [1] FALSE  TRUE
#> 
#> $tmax$unit_type
#> [1] "time"
#> 
#> $tmax$pretty_name
#> [1] "Tmax"
#> 
#> $tmax$desc
#> [1] "Time of maximum observed conc"
#> 
#> $tmax$formalsmap
#> list()
#> 
#> $tmax$formalsmap_sparse
#> list()
#> 
#> $tmax$depends
#> NULL
#> 
#> $tmax$datatype
#> [1] "interval"
#> 
#> $tmax$pptestcd_cdisc
#> [1] "TMAX"
#> 
#> $tmax$pptest_cdisc
#> [1] "Time of CMAX Observation"
#> 
#> $tmax$formula
#> [1] "$T_{\\max} = t_{i: C_i = C_{\\max}}$"
#> 
#> $tmax$formula_note
#> NULL
#> 
#> $tmax$tier
#> [1] "common"
#> 
#> $tmax$selection
#> list()
#> 
#> $tmax$by_route
#> list()
#> 
#> 
#> $tmin
#> $tmin$FUN
#> [1] "pk.calc.tmin"
#> 
#> $tmin$FUN_sparse
#> [1] NA
#> 
#> $tmin$values
#> [1] FALSE  TRUE
#> 
#> $tmin$unit_type
#> [1] "time"
#> 
#> $tmin$pretty_name
#> [1] "Tmin"
#> 
#> $tmin$desc
#> [1] "Time of minimum observed conc"
#> 
#> $tmin$formalsmap
#> list()
#> 
#> $tmin$formalsmap_sparse
#> list()
#> 
#> $tmin$depends
#> NULL
#> 
#> $tmin$datatype
#> [1] "interval"
#> 
#> $tmin$pptestcd_cdisc
#> [1] "TMIN"
#> 
#> $tmin$pptest_cdisc
#> [1] "Time of CMIN Observation"
#> 
#> $tmin$formula
#> NULL
#> 
#> $tmin$formula_note
#> NULL
#> 
#> $tmin$tier
#> [1] "uncommon"
#> 
#> $tmin$selection
#> list()
#> 
#> $tmin$by_route
#> list()
#> 
#> 
#> $tlast
#> $tlast$FUN
#> [1] "pk.calc.tlast"
#> 
#> $tlast$FUN_sparse
#> [1] NA
#> 
#> $tlast$values
#> [1] FALSE  TRUE
#> 
#> $tlast$unit_type
#> [1] "time"
#> 
#> $tlast$pretty_name
#> [1] "Tlast"
#> 
#> $tlast$desc
#> [1] "Time of last conc above LOQ"
#> 
#> $tlast$formalsmap
#> list()
#> 
#> $tlast$formalsmap_sparse
#> list()
#> 
#> $tlast$depends
#> NULL
#> 
#> $tlast$datatype
#> [1] "interval"
#> 
#> $tlast$pptestcd_cdisc
#> [1] "TLST"
#> 
#> $tlast$pptest_cdisc
#> [1] "Time of Last Nonzero Conc"
#> 
#> $tlast$formula
#> [1] "$T_{\\text{last}} = t_{i: C_i > 0, i = \\max}$"
#> 
#> $tlast$formula_note
#> NULL
#> 
#> $tlast$tier
#> [1] "uncommon"
#> 
#> $tlast$selection
#> list()
#> 
#> $tlast$by_route
#> list()
#> 
#> 
#> $tfirst
#> $tfirst$FUN
#> [1] "pk.calc.tfirst"
#> 
#> $tfirst$FUN_sparse
#> [1] NA
#> 
#> $tfirst$values
#> [1] FALSE  TRUE
#> 
#> $tfirst$unit_type
#> [1] "time"
#> 
#> $tfirst$pretty_name
#> [1] "Tfirst"
#> 
#> $tfirst$desc
#> [1] "Time of first conc above LOQ"
#> 
#> $tfirst$formalsmap
#> list()
#> 
#> $tfirst$formalsmap_sparse
#> list()
#> 
#> $tfirst$depends
#> NULL
#> 
#> $tfirst$datatype
#> [1] "interval"
#> 
#> $tfirst$pptestcd_cdisc
#> [1] "TFIRST"
#> 
#> $tfirst$pptest_cdisc
#> [1] "Time of First Nonzero Conc"
#> 
#> $tfirst$formula
#> [1] "$T_{\\text{first}} = t_{i: C_i > 0, i = \\min}$"
#> 
#> $tfirst$formula_note
#> NULL
#> 
#> $tfirst$tier
#> [1] "uncommon"
#> 
#> $tfirst$selection
#> list()
#> 
#> $tfirst$by_route
#> list()
#> 
#> 
#> $clast.obs
#> $clast.obs$FUN
#> [1] "pk.calc.clast.obs"
#> 
#> $clast.obs$FUN_sparse
#> [1] NA
#> 
#> $clast.obs$values
#> [1] FALSE  TRUE
#> 
#> $clast.obs$unit_type
#> [1] "conc"
#> 
#> $clast.obs$pretty_name
#> [1] "Clast"
#> 
#> $clast.obs$desc
#> [1] "Last conc observed above LOQ"
#> 
#> $clast.obs$formalsmap
#> list()
#> 
#> $clast.obs$formalsmap_sparse
#> list()
#> 
#> $clast.obs$depends
#> NULL
#> 
#> $clast.obs$datatype
#> [1] "interval"
#> 
#> $clast.obs$pptestcd_cdisc
#> [1] "CLST"
#> 
#> $clast.obs$pptest_cdisc
#> [1] "Last Nonzero Conc"
#> 
#> $clast.obs$formula
#> [1] "$C_{\\text{last,obs}} = C_{i: t_i = T_{\\text{last}}}$"
#> 
#> $clast.obs$formula_note
#> NULL
#> 
#> $clast.obs$tier
#> [1] "uncommon"
#> 
#> $clast.obs$selection
#> list()
#> 
#> $clast.obs$by_route
#> list()
#> 
#> 
#> $cl.last
#> $cl.last$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.last$FUN_sparse
#> [1] NA
#> 
#> $cl.last$values
#> [1] FALSE  TRUE
#> 
#> $cl.last$unit_type
#> [1] "clearance"
#> 
#> $cl.last$pretty_name
#> [1] "CL (based on AUClast)"
#> 
#> $cl.last$desc
#> [1] "CL (AUClast)"
#> 
#> $cl.last$formalsmap
#> $cl.last$formalsmap$auc
#> [1] "auclast"
#> 
#> 
#> $cl.last$formalsmap_sparse
#> list()
#> 
#> $cl.last$depends
#> [1] "auclast"
#> 
#> $cl.last$datatype
#> [1] "interval"
#> 
#> $cl.last$pptestcd_cdisc
#> $cl.last$pptestcd_cdisc$route
#> $cl.last$pptestcd_cdisc$route$extravascular
#> [1] "CLFLST"
#> 
#> $cl.last$pptestcd_cdisc$route$intravascular
#> [1] "CLLST"
#> 
#> 
#> 
#> $cl.last$pptest_cdisc
#> $cl.last$pptest_cdisc$route
#> $cl.last$pptest_cdisc$route$extravascular
#> [1] "CL by F (based on AUClast)"
#> 
#> $cl.last$pptest_cdisc$route$intravascular
#> [1] "CL (based on AUClast)"
#> 
#> 
#> 
#> $cl.last$formula
#> [1] "$CL_{\\text{last}} = \\frac{Dose}{AUC_{\\text{last}}}$"
#> 
#> $cl.last$formula_note
#> NULL
#> 
#> $cl.last$tier
#> [1] "uncommon"
#> 
#> $cl.last$selection
#> list()
#> 
#> $cl.last$by_route
#> list()
#> 
#> 
#> $cl.all
#> $cl.all$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.all$FUN_sparse
#> [1] NA
#> 
#> $cl.all$values
#> [1] FALSE  TRUE
#> 
#> $cl.all$unit_type
#> [1] "clearance"
#> 
#> $cl.all$pretty_name
#> [1] "CL (based on AUCall)"
#> 
#> $cl.all$desc
#> [1] "CL (AUCall)"
#> 
#> $cl.all$formalsmap
#> $cl.all$formalsmap$auc
#> [1] "aucall"
#> 
#> 
#> $cl.all$formalsmap_sparse
#> list()
#> 
#> $cl.all$depends
#> [1] "aucall"
#> 
#> $cl.all$datatype
#> [1] "interval"
#> 
#> $cl.all$pptestcd_cdisc
#> $cl.all$pptestcd_cdisc$route
#> $cl.all$pptestcd_cdisc$route$extravascular
#> [1] "CLFALL"
#> 
#> $cl.all$pptestcd_cdisc$route$intravascular
#> [1] "CLALL"
#> 
#> 
#> 
#> $cl.all$pptest_cdisc
#> $cl.all$pptest_cdisc$route
#> $cl.all$pptest_cdisc$route$extravascular
#> [1] "CL by F (based on AUCall)"
#> 
#> $cl.all$pptest_cdisc$route$intravascular
#> [1] "CL (based on AUCall)"
#> 
#> 
#> 
#> $cl.all$formula
#> [1] "$CL_{\\text{all}} = \\frac{Dose}{AUC_{\\text{all}}}$"
#> 
#> $cl.all$formula_note
#> NULL
#> 
#> $cl.all$tier
#> [1] "uncommon"
#> 
#> $cl.all$selection
#> list()
#> 
#> $cl.all$by_route
#> list()
#> 
#> 
#> $cl.int.last
#> $cl.int.last$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.int.last$FUN_sparse
#> [1] NA
#> 
#> $cl.int.last$values
#> [1] FALSE  TRUE
#> 
#> $cl.int.last$unit_type
#> [1] "clearance"
#> 
#> $cl.int.last$pretty_name
#> [1] "CL (based on AUCint,last)"
#> 
#> $cl.int.last$desc
#> [1] "CL (AUCint,last)"
#> 
#> $cl.int.last$formalsmap
#> $cl.int.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> 
#> $cl.int.last$formalsmap_sparse
#> list()
#> 
#> $cl.int.last$depends
#> [1] "aucint.last"
#> 
#> $cl.int.last$datatype
#> [1] "interval"
#> 
#> $cl.int.last$pptestcd_cdisc
#> [1] "CLIL"
#> 
#> $cl.int.last$pptest_cdisc
#> [1] "CL (AUCint,last)"
#> 
#> $cl.int.last$formula
#> [1] "$CL_{\\text{int},\\text{last}} = \\frac{Dose}{AUC_{\\text{int},\\text{last}}}$"
#> 
#> $cl.int.last$formula_note
#> NULL
#> 
#> $cl.int.last$tier
#> [1] "uncommon"
#> 
#> $cl.int.last$selection
#> $cl.int.last$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.int.last$by_route
#> list()
#> 
#> 
#> $cl.int.all
#> $cl.int.all$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.int.all$FUN_sparse
#> [1] NA
#> 
#> $cl.int.all$values
#> [1] FALSE  TRUE
#> 
#> $cl.int.all$unit_type
#> [1] "clearance"
#> 
#> $cl.int.all$pretty_name
#> [1] "CL (based on AUCint,all)"
#> 
#> $cl.int.all$desc
#> [1] "CL (AUCint,all)"
#> 
#> $cl.int.all$formalsmap
#> $cl.int.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> 
#> $cl.int.all$formalsmap_sparse
#> list()
#> 
#> $cl.int.all$depends
#> [1] "aucint.all"
#> 
#> $cl.int.all$datatype
#> [1] "interval"
#> 
#> $cl.int.all$pptestcd_cdisc
#> [1] "CLIA"
#> 
#> $cl.int.all$pptest_cdisc
#> [1] "CL (AUCint,all)"
#> 
#> $cl.int.all$formula
#> [1] "$CL_{\\text{int},\\text{all}} = \\frac{Dose}{AUC_{\\text{int},\\text{all}}}$"
#> 
#> $cl.int.all$formula_note
#> NULL
#> 
#> $cl.int.all$tier
#> [1] "uncommon"
#> 
#> $cl.int.all$selection
#> $cl.int.all$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.int.all$by_route
#> list()
#> 
#> 
#> $cl.ivint.last
#> $cl.ivint.last$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $cl.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $cl.ivint.last$unit_type
#> [1] "clearance"
#> 
#> $cl.ivint.last$pretty_name
#> [1] "CL (for IV dosing, based on AUCint,last)"
#> 
#> $cl.ivint.last$desc
#> [1] "CL (IV, AUCint,last)"
#> 
#> $cl.ivint.last$formalsmap
#> $cl.ivint.last$formalsmap$auc
#> [1] "aucivint.last"
#> 
#> 
#> $cl.ivint.last$formalsmap_sparse
#> list()
#> 
#> $cl.ivint.last$depends
#> [1] "aucivint.last"
#> 
#> $cl.ivint.last$datatype
#> [1] "interval"
#> 
#> $cl.ivint.last$pptestcd_cdisc
#> [1] "CLWL"
#> 
#> $cl.ivint.last$pptest_cdisc
#> [1] "CL (IV, AUCint,last)"
#> 
#> $cl.ivint.last$formula
#> [1] "$CL_{\\text{iv},\\text{int},\\text{last}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{int},\\text{last}}}$"
#> 
#> $cl.ivint.last$formula_note
#> NULL
#> 
#> $cl.ivint.last$tier
#> [1] "uncommon"
#> 
#> $cl.ivint.last$selection
#> $cl.ivint.last$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.ivint.last$by_route
#> list()
#> 
#> 
#> $cl.ivint.all
#> $cl.ivint.all$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $cl.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $cl.ivint.all$unit_type
#> [1] "clearance"
#> 
#> $cl.ivint.all$pretty_name
#> [1] "CL (for IV dosing, based on AUCint,all)"
#> 
#> $cl.ivint.all$desc
#> [1] "CL (IV, AUCint,all)"
#> 
#> $cl.ivint.all$formalsmap
#> $cl.ivint.all$formalsmap$auc
#> [1] "aucivint.all"
#> 
#> 
#> $cl.ivint.all$formalsmap_sparse
#> list()
#> 
#> $cl.ivint.all$depends
#> [1] "aucivint.all"
#> 
#> $cl.ivint.all$datatype
#> [1] "interval"
#> 
#> $cl.ivint.all$pptestcd_cdisc
#> [1] "CLWA"
#> 
#> $cl.ivint.all$pptest_cdisc
#> [1] "CL (IV, AUCint,all)"
#> 
#> $cl.ivint.all$formula
#> [1] "$CL_{\\text{iv},\\text{int},\\text{all}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{int},\\text{all}}}$"
#> 
#> $cl.ivint.all$formula_note
#> NULL
#> 
#> $cl.ivint.all$tier
#> [1] "uncommon"
#> 
#> $cl.ivint.all$selection
#> $cl.ivint.all$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.ivint.all$by_route
#> list()
#> 
#> 
#> $mrt.last
#> $mrt.last$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.last$FUN_sparse
#> [1] NA
#> 
#> $mrt.last$values
#> [1] FALSE  TRUE
#> 
#> $mrt.last$unit_type
#> [1] "time"
#> 
#> $mrt.last$pretty_name
#> [1] "MRT (based on AUClast)"
#> 
#> $mrt.last$desc
#> [1] "MRT (AUClast)"
#> 
#> $mrt.last$formalsmap
#> $mrt.last$formalsmap$auc
#> [1] "auclast"
#> 
#> $mrt.last$formalsmap$aumc
#> [1] "aumclast"
#> 
#> 
#> $mrt.last$formalsmap_sparse
#> list()
#> 
#> $mrt.last$depends
#> [1] "auclast"  "aumclast"
#> 
#> $mrt.last$datatype
#> [1] "interval"
#> 
#> $mrt.last$pptestcd_cdisc
#> $mrt.last$pptestcd_cdisc$route
#> $mrt.last$pptestcd_cdisc$route$extravascular
#> [1] "MRTEVLST"
#> 
#> $mrt.last$pptestcd_cdisc$route$intravascular
#> [1] "MRTICLST"
#> 
#> 
#> 
#> $mrt.last$pptest_cdisc
#> $mrt.last$pptest_cdisc$route
#> $mrt.last$pptest_cdisc$route$extravascular
#> [1] "MRT Extravasc to Last Nonzero Conc"
#> 
#> $mrt.last$pptest_cdisc$route$intravascular
#> [1] "MRT IV Cont Inf to Last Nonzero Conc"
#> 
#> 
#> 
#> $mrt.last$formula
#> [1] "$MRT_{\\text{last}} = \\frac{AUMC_{\\text{last}}}{AUC_{\\text{last}}}$"
#> 
#> $mrt.last$formula_note
#> NULL
#> 
#> $mrt.last$tier
#> [1] "uncommon"
#> 
#> $mrt.last$selection
#> list()
#> 
#> $mrt.last$by_route
#> list()
#> 
#> 
#> $mrt.all
#> $mrt.all$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.all$FUN_sparse
#> [1] NA
#> 
#> $mrt.all$values
#> [1] FALSE  TRUE
#> 
#> $mrt.all$unit_type
#> [1] "time"
#> 
#> $mrt.all$pretty_name
#> [1] "MRT (based on AUCall)"
#> 
#> $mrt.all$desc
#> [1] "MRT (AUCall)"
#> 
#> $mrt.all$formalsmap
#> $mrt.all$formalsmap$auc
#> [1] "aucall"
#> 
#> $mrt.all$formalsmap$aumc
#> [1] "aumcall"
#> 
#> 
#> $mrt.all$formalsmap_sparse
#> list()
#> 
#> $mrt.all$depends
#> [1] "aucall"  "aumcall"
#> 
#> $mrt.all$datatype
#> [1] "interval"
#> 
#> $mrt.all$pptestcd_cdisc
#> [1] "mrt.all"
#> 
#> $mrt.all$pptest_cdisc
#> [1] "MRT (AUCall)"
#> 
#> $mrt.all$formula
#> [1] "$MRT_{\\text{all}} = \\frac{AUMC_{\\text{all}}}{AUC_{\\text{all}}}$"
#> 
#> $mrt.all$formula_note
#> NULL
#> 
#> $mrt.all$tier
#> [1] "uncommon"
#> 
#> $mrt.all$selection
#> list()
#> 
#> $mrt.all$by_route
#> list()
#> 
#> 
#> $mrt.int.last
#> $mrt.int.last$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.int.last$FUN_sparse
#> [1] NA
#> 
#> $mrt.int.last$values
#> [1] FALSE  TRUE
#> 
#> $mrt.int.last$unit_type
#> [1] "time"
#> 
#> $mrt.int.last$pretty_name
#> [1] "MRT (based on AUCint,last)"
#> 
#> $mrt.int.last$desc
#> [1] "MRT (AUCint,last)"
#> 
#> $mrt.int.last$formalsmap
#> $mrt.int.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> $mrt.int.last$formalsmap$aumc
#> [1] "aumcint.last"
#> 
#> 
#> $mrt.int.last$formalsmap_sparse
#> list()
#> 
#> $mrt.int.last$depends
#> [1] "aucint.last"  "aumcint.last"
#> 
#> $mrt.int.last$datatype
#> [1] "interval"
#> 
#> $mrt.int.last$pptestcd_cdisc
#> [1] "MRTIL"
#> 
#> $mrt.int.last$pptest_cdisc
#> [1] "MRT (AUCint,last)"
#> 
#> $mrt.int.last$formula
#> [1] "$MRT_{\\text{int},\\text{last}} = \\frac{AUMC_{\\text{int},\\text{last}}}{AUC_{\\text{int},\\text{last}}}$"
#> 
#> $mrt.int.last$formula_note
#> NULL
#> 
#> $mrt.int.last$tier
#> [1] "uncommon"
#> 
#> $mrt.int.last$selection
#> list()
#> 
#> $mrt.int.last$by_route
#> list()
#> 
#> 
#> $mrt.int.all
#> $mrt.int.all$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.int.all$FUN_sparse
#> [1] NA
#> 
#> $mrt.int.all$values
#> [1] FALSE  TRUE
#> 
#> $mrt.int.all$unit_type
#> [1] "time"
#> 
#> $mrt.int.all$pretty_name
#> [1] "MRT (based on AUCint,all)"
#> 
#> $mrt.int.all$desc
#> [1] "MRT (AUCint,all)"
#> 
#> $mrt.int.all$formalsmap
#> $mrt.int.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> $mrt.int.all$formalsmap$aumc
#> [1] "aumcint.all"
#> 
#> 
#> $mrt.int.all$formalsmap_sparse
#> list()
#> 
#> $mrt.int.all$depends
#> [1] "aucint.all"  "aumcint.all"
#> 
#> $mrt.int.all$datatype
#> [1] "interval"
#> 
#> $mrt.int.all$pptestcd_cdisc
#> [1] "MRTIA"
#> 
#> $mrt.int.all$pptest_cdisc
#> [1] "MRT (AUCint,all)"
#> 
#> $mrt.int.all$formula
#> [1] "$MRT_{\\text{int},\\text{all}} = \\frac{AUMC_{\\text{int},\\text{all}}}{AUC_{\\text{int},\\text{all}}}$"
#> 
#> $mrt.int.all$formula_note
#> NULL
#> 
#> $mrt.int.all$tier
#> [1] "uncommon"
#> 
#> $mrt.int.all$selection
#> list()
#> 
#> $mrt.int.all$by_route
#> list()
#> 
#> 
#> $mrt.ivint.last
#> $mrt.ivint.last$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivint.last$unit_type
#> [1] "time"
#> 
#> $mrt.ivint.last$pretty_name
#> [1] "MRT (for IV dosing, based on AUCint,last)"
#> 
#> $mrt.ivint.last$desc
#> [1] "MRT (IV, AUCint,last)"
#> 
#> $mrt.ivint.last$formalsmap
#> $mrt.ivint.last$formalsmap$auc
#> [1] "aucivint.last"
#> 
#> $mrt.ivint.last$formalsmap$aumc
#> [1] "aumcivint.last"
#> 
#> 
#> $mrt.ivint.last$formalsmap_sparse
#> list()
#> 
#> $mrt.ivint.last$depends
#> [1] "aucivint.last"  "aumcivint.last"
#> 
#> $mrt.ivint.last$datatype
#> [1] "interval"
#> 
#> $mrt.ivint.last$pptestcd_cdisc
#> [1] "MRTWL"
#> 
#> $mrt.ivint.last$pptest_cdisc
#> [1] "MRT (IV, AUCint,last)"
#> 
#> $mrt.ivint.last$formula
#> [1] "$MRT_{\\text{iv},\\text{int},\\text{last}} = \\frac{AUMC_{\\text{iv},\\text{int},\\text{last}}}{AUC_{\\text{iv},\\text{int},\\text{last}}} - \\text{MIT}$"
#> 
#> $mrt.ivint.last$formula_note
#> NULL
#> 
#> $mrt.ivint.last$tier
#> [1] "uncommon"
#> 
#> $mrt.ivint.last$selection
#> list()
#> 
#> $mrt.ivint.last$by_route
#> list()
#> 
#> 
#> $mrt.ivint.all
#> $mrt.ivint.all$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivint.all$unit_type
#> [1] "time"
#> 
#> $mrt.ivint.all$pretty_name
#> [1] "MRT (for IV dosing, based on AUCint,all)"
#> 
#> $mrt.ivint.all$desc
#> [1] "MRT (IV, AUCint,all)"
#> 
#> $mrt.ivint.all$formalsmap
#> $mrt.ivint.all$formalsmap$auc
#> [1] "aucivint.all"
#> 
#> $mrt.ivint.all$formalsmap$aumc
#> [1] "aumcivint.all"
#> 
#> 
#> $mrt.ivint.all$formalsmap_sparse
#> list()
#> 
#> $mrt.ivint.all$depends
#> [1] "aucivint.all"  "aumcivint.all"
#> 
#> $mrt.ivint.all$datatype
#> [1] "interval"
#> 
#> $mrt.ivint.all$pptestcd_cdisc
#> [1] "MRTWA"
#> 
#> $mrt.ivint.all$pptest_cdisc
#> [1] "MRT (IV, AUCint,all)"
#> 
#> $mrt.ivint.all$formula
#> [1] "$MRT_{\\text{iv},\\text{int},\\text{all}} = \\frac{AUMC_{\\text{iv},\\text{int},\\text{all}}}{AUC_{\\text{iv},\\text{int},\\text{all}}} - \\text{MIT}$"
#> 
#> $mrt.ivint.all$formula_note
#> NULL
#> 
#> $mrt.ivint.all$tier
#> [1] "uncommon"
#> 
#> $mrt.ivint.all$selection
#> list()
#> 
#> $mrt.ivint.all$by_route
#> list()
#> 
#> 
#> $vss.last
#> $vss.last$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.last$FUN_sparse
#> [1] NA
#> 
#> $vss.last$values
#> [1] FALSE  TRUE
#> 
#> $vss.last$unit_type
#> [1] "volume"
#> 
#> $vss.last$pretty_name
#> [1] "Vss (based on AUClast)"
#> 
#> $vss.last$desc
#> [1] "Vss (AUClast)"
#> 
#> $vss.last$formalsmap
#> $vss.last$formalsmap$cl
#> [1] "cl.last"
#> 
#> $vss.last$formalsmap$mrt
#> [1] "mrt.last"
#> 
#> 
#> $vss.last$formalsmap_sparse
#> list()
#> 
#> $vss.last$depends
#> [1] "cl.last"  "mrt.last"
#> 
#> $vss.last$datatype
#> [1] "interval"
#> 
#> $vss.last$pptestcd_cdisc
#> $vss.last$pptestcd_cdisc$route
#> $vss.last$pptestcd_cdisc$route$extravascular
#> [1] "VSSFLST"
#> 
#> $vss.last$pptestcd_cdisc$route$intravascular
#> [1] "VSSLST"
#> 
#> 
#> 
#> $vss.last$pptest_cdisc
#> $vss.last$pptest_cdisc$route
#> $vss.last$pptest_cdisc$route$extravascular
#> [1] "Vss by F (based on AUClast)"
#> 
#> $vss.last$pptest_cdisc$route$intravascular
#> [1] "Vss (based on AUClast)"
#> 
#> 
#> 
#> $vss.last$formula
#> [1] "$V_{ss,\\text{last}} = CL_{\\text{last}} \\cdot MRT_{\\text{last}}$"
#> 
#> $vss.last$formula_note
#> NULL
#> 
#> $vss.last$tier
#> [1] "uncommon"
#> 
#> $vss.last$selection
#> list()
#> 
#> $vss.last$by_route
#> list()
#> 
#> 
#> $vss.all
#> $vss.all$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.all$FUN_sparse
#> [1] NA
#> 
#> $vss.all$values
#> [1] FALSE  TRUE
#> 
#> $vss.all$unit_type
#> [1] "volume"
#> 
#> $vss.all$pretty_name
#> [1] "Vss (based on AUCall)"
#> 
#> $vss.all$desc
#> [1] "Vss (AUCall)"
#> 
#> $vss.all$formalsmap
#> $vss.all$formalsmap$cl
#> [1] "cl.all"
#> 
#> $vss.all$formalsmap$mrt
#> [1] "mrt.all"
#> 
#> 
#> $vss.all$formalsmap_sparse
#> list()
#> 
#> $vss.all$depends
#> [1] "cl.all"  "mrt.all"
#> 
#> $vss.all$datatype
#> [1] "interval"
#> 
#> $vss.all$pptestcd_cdisc
#> [1] "vss.all"
#> 
#> $vss.all$pptest_cdisc
#> [1] "Vss (AUCall)"
#> 
#> $vss.all$formula
#> [1] "$V_{ss,\\text{all}} = CL_{\\text{all}} \\cdot MRT_{\\text{all}}$"
#> 
#> $vss.all$formula_note
#> NULL
#> 
#> $vss.all$tier
#> [1] "uncommon"
#> 
#> $vss.all$selection
#> list()
#> 
#> $vss.all$by_route
#> list()
#> 
#> 
#> $vss.int.last
#> $vss.int.last$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.int.last$FUN_sparse
#> [1] NA
#> 
#> $vss.int.last$values
#> [1] FALSE  TRUE
#> 
#> $vss.int.last$unit_type
#> [1] "volume"
#> 
#> $vss.int.last$pretty_name
#> [1] "Vss (based on AUCint,last)"
#> 
#> $vss.int.last$desc
#> [1] "Vss (AUCint,last)"
#> 
#> $vss.int.last$formalsmap
#> $vss.int.last$formalsmap$cl
#> [1] "cl.int.last"
#> 
#> $vss.int.last$formalsmap$mrt
#> [1] "mrt.int.last"
#> 
#> 
#> $vss.int.last$formalsmap_sparse
#> list()
#> 
#> $vss.int.last$depends
#> [1] "cl.int.last"  "mrt.int.last"
#> 
#> $vss.int.last$datatype
#> [1] "interval"
#> 
#> $vss.int.last$pptestcd_cdisc
#> [1] "VSSIL"
#> 
#> $vss.int.last$pptest_cdisc
#> [1] "Vss (AUCint,last)"
#> 
#> $vss.int.last$formula
#> [1] "$V_{ss,\\text{int},\\text{last}} = CL_{\\text{int},\\text{last}} \\cdot MRT_{\\text{int},\\text{last}}$"
#> 
#> $vss.int.last$formula_note
#> NULL
#> 
#> $vss.int.last$tier
#> [1] "uncommon"
#> 
#> $vss.int.last$selection
#> list()
#> 
#> $vss.int.last$by_route
#> list()
#> 
#> 
#> $vss.int.all
#> $vss.int.all$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.int.all$FUN_sparse
#> [1] NA
#> 
#> $vss.int.all$values
#> [1] FALSE  TRUE
#> 
#> $vss.int.all$unit_type
#> [1] "volume"
#> 
#> $vss.int.all$pretty_name
#> [1] "Vss (based on AUCint,all)"
#> 
#> $vss.int.all$desc
#> [1] "Vss (AUCint,all)"
#> 
#> $vss.int.all$formalsmap
#> $vss.int.all$formalsmap$cl
#> [1] "cl.int.all"
#> 
#> $vss.int.all$formalsmap$mrt
#> [1] "mrt.int.all"
#> 
#> 
#> $vss.int.all$formalsmap_sparse
#> list()
#> 
#> $vss.int.all$depends
#> [1] "cl.int.all"  "mrt.int.all"
#> 
#> $vss.int.all$datatype
#> [1] "interval"
#> 
#> $vss.int.all$pptestcd_cdisc
#> [1] "VSSIA"
#> 
#> $vss.int.all$pptest_cdisc
#> [1] "Vss (AUCint,all)"
#> 
#> $vss.int.all$formula
#> [1] "$V_{ss,\\text{int},\\text{all}} = CL_{\\text{int},\\text{all}} \\cdot MRT_{\\text{int},\\text{all}}$"
#> 
#> $vss.int.all$formula_note
#> NULL
#> 
#> $vss.int.all$tier
#> [1] "uncommon"
#> 
#> $vss.int.all$selection
#> list()
#> 
#> $vss.int.all$by_route
#> list()
#> 
#> 
#> $vss.ivint.last
#> $vss.ivint.last$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $vss.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivint.last$unit_type
#> [1] "volume"
#> 
#> $vss.ivint.last$pretty_name
#> [1] "Vss (for IV dosing, based on AUCint,last)"
#> 
#> $vss.ivint.last$desc
#> [1] "Vss (IV, AUCint,last)"
#> 
#> $vss.ivint.last$formalsmap
#> $vss.ivint.last$formalsmap$cl
#> [1] "cl.ivint.last"
#> 
#> $vss.ivint.last$formalsmap$mrt
#> [1] "mrt.ivint.last"
#> 
#> 
#> $vss.ivint.last$formalsmap_sparse
#> list()
#> 
#> $vss.ivint.last$depends
#> [1] "cl.ivint.last"  "mrt.ivint.last"
#> 
#> $vss.ivint.last$datatype
#> [1] "interval"
#> 
#> $vss.ivint.last$pptestcd_cdisc
#> [1] "VSSWL"
#> 
#> $vss.ivint.last$pptest_cdisc
#> [1] "Vss (IV, AUCint,last)"
#> 
#> $vss.ivint.last$formula
#> [1] "$V_{ss,\\text{iv},\\text{int},\\text{last}} = CL_{\\text{iv},\\text{int},\\text{last}} \\cdot MRT_{\\text{iv},\\text{int},\\text{last}}$"
#> 
#> $vss.ivint.last$formula_note
#> NULL
#> 
#> $vss.ivint.last$tier
#> [1] "uncommon"
#> 
#> $vss.ivint.last$selection
#> list()
#> 
#> $vss.ivint.last$by_route
#> list()
#> 
#> 
#> $vss.ivint.all
#> $vss.ivint.all$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $vss.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivint.all$unit_type
#> [1] "volume"
#> 
#> $vss.ivint.all$pretty_name
#> [1] "Vss (for IV dosing, based on AUCint,all)"
#> 
#> $vss.ivint.all$desc
#> [1] "Vss (IV, AUCint,all)"
#> 
#> $vss.ivint.all$formalsmap
#> $vss.ivint.all$formalsmap$cl
#> [1] "cl.ivint.all"
#> 
#> $vss.ivint.all$formalsmap$mrt
#> [1] "mrt.ivint.all"
#> 
#> 
#> $vss.ivint.all$formalsmap_sparse
#> list()
#> 
#> $vss.ivint.all$depends
#> [1] "cl.ivint.all"  "mrt.ivint.all"
#> 
#> $vss.ivint.all$datatype
#> [1] "interval"
#> 
#> $vss.ivint.all$pptestcd_cdisc
#> [1] "VSSWA"
#> 
#> $vss.ivint.all$pptest_cdisc
#> [1] "Vss (IV, AUCint,all)"
#> 
#> $vss.ivint.all$formula
#> [1] "$V_{ss,\\text{iv},\\text{int},\\text{all}} = CL_{\\text{iv},\\text{int},\\text{all}} \\cdot MRT_{\\text{iv},\\text{int},\\text{all}}$"
#> 
#> $vss.ivint.all$formula_note
#> NULL
#> 
#> $vss.ivint.all$tier
#> [1] "uncommon"
#> 
#> $vss.ivint.all$selection
#> list()
#> 
#> $vss.ivint.all$by_route
#> list()
#> 
#> 
#> $cav.last
#> $cav.last$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.last$FUN_sparse
#> [1] NA
#> 
#> $cav.last$values
#> [1] FALSE  TRUE
#> 
#> $cav.last$unit_type
#> [1] "conc"
#> 
#> $cav.last$pretty_name
#> [1] "Cav (based on AUClast)"
#> 
#> $cav.last$desc
#> [1] "Cav (AUClast)"
#> 
#> $cav.last$formalsmap
#> $cav.last$formalsmap$auc
#> [1] "auclast"
#> 
#> 
#> $cav.last$formalsmap_sparse
#> list()
#> 
#> $cav.last$depends
#> [1] "auclast"
#> 
#> $cav.last$datatype
#> [1] "interval"
#> 
#> $cav.last$pptestcd_cdisc
#> [1] "CAVG"
#> 
#> $cav.last$pptest_cdisc
#> [1] "Average Conc"
#> 
#> $cav.last$formula
#> [1] "$C_{av,\\text{last}} = \\frac{AUC_{\\text{last}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.last$formula_note
#> NULL
#> 
#> $cav.last$tier
#> [1] "uncommon"
#> 
#> $cav.last$selection
#> list()
#> 
#> $cav.last$by_route
#> list()
#> 
#> $cav.last$historical_names
#> [1] "cav"
#> 
#> 
#> $cav.all
#> $cav.all$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.all$FUN_sparse
#> [1] NA
#> 
#> $cav.all$values
#> [1] FALSE  TRUE
#> 
#> $cav.all$unit_type
#> [1] "conc"
#> 
#> $cav.all$pretty_name
#> [1] "Cav (based on AUCall)"
#> 
#> $cav.all$desc
#> [1] "Cav (AUCall)"
#> 
#> $cav.all$formalsmap
#> $cav.all$formalsmap$auc
#> [1] "aucall"
#> 
#> 
#> $cav.all$formalsmap_sparse
#> list()
#> 
#> $cav.all$depends
#> [1] "aucall"
#> 
#> $cav.all$datatype
#> [1] "interval"
#> 
#> $cav.all$pptestcd_cdisc
#> [1] "CAVGALL"
#> 
#> $cav.all$pptest_cdisc
#> [1] "Cav (AUCall)"
#> 
#> $cav.all$formula
#> [1] "$C_{av,\\text{all}} = \\frac{AUC_{\\text{all}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.all$formula_note
#> NULL
#> 
#> $cav.all$tier
#> [1] "uncommon"
#> 
#> $cav.all$selection
#> list()
#> 
#> $cav.all$by_route
#> list()
#> 
#> 
#> $cav.int.last
#> $cav.int.last$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.int.last$FUN_sparse
#> [1] NA
#> 
#> $cav.int.last$values
#> [1] FALSE  TRUE
#> 
#> $cav.int.last$unit_type
#> [1] "conc"
#> 
#> $cav.int.last$pretty_name
#> [1] "Cav (based on AUCint,last)"
#> 
#> $cav.int.last$desc
#> [1] "Cav (AUCint,last)"
#> 
#> $cav.int.last$formalsmap
#> $cav.int.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> 
#> $cav.int.last$formalsmap_sparse
#> list()
#> 
#> $cav.int.last$depends
#> [1] "aucint.last"
#> 
#> $cav.int.last$datatype
#> [1] "interval"
#> 
#> $cav.int.last$pptestcd_cdisc
#> [1] "CAVGINT"
#> 
#> $cav.int.last$pptest_cdisc
#> [1] "Average Conc from T1 to T2"
#> 
#> $cav.int.last$formula
#> [1] "$C_{av,\\text{int},\\text{last}} = \\frac{AUC_{\\text{int},\\text{last}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.int.last$formula_note
#> NULL
#> 
#> $cav.int.last$tier
#> [1] "uncommon"
#> 
#> $cav.int.last$selection
#> list()
#> 
#> $cav.int.last$by_route
#> list()
#> 
#> 
#> $cav.int.all
#> $cav.int.all$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.int.all$FUN_sparse
#> [1] NA
#> 
#> $cav.int.all$values
#> [1] FALSE  TRUE
#> 
#> $cav.int.all$unit_type
#> [1] "conc"
#> 
#> $cav.int.all$pretty_name
#> [1] "Cav (based on AUCint,all)"
#> 
#> $cav.int.all$desc
#> [1] "Cav (AUCint,all)"
#> 
#> $cav.int.all$formalsmap
#> $cav.int.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> 
#> $cav.int.all$formalsmap_sparse
#> list()
#> 
#> $cav.int.all$depends
#> [1] "aucint.all"
#> 
#> $cav.int.all$datatype
#> [1] "interval"
#> 
#> $cav.int.all$pptestcd_cdisc
#> [1] "CAVGINA"
#> 
#> $cav.int.all$pptest_cdisc
#> [1] "Cav (AUCint,all)"
#> 
#> $cav.int.all$formula
#> [1] "$C_{av,\\text{int},\\text{all}} = \\frac{AUC_{\\text{int},\\text{all}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.int.all$formula_note
#> NULL
#> 
#> $cav.int.all$tier
#> [1] "uncommon"
#> 
#> $cav.int.all$selection
#> list()
#> 
#> $cav.int.all$by_route
#> list()
#> 
#> 
#> $cav.ivint.last
#> $cav.ivint.last$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $cav.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $cav.ivint.last$unit_type
#> [1] "conc"
#> 
#> $cav.ivint.last$pretty_name
#> [1] "Cav (for IV dosing, based on AUCint,last)"
#> 
#> $cav.ivint.last$desc
#> [1] "Cav (IV, AUCint,last)"
#> 
#> $cav.ivint.last$formalsmap
#> $cav.ivint.last$formalsmap$auc
#> [1] "aucivint.last"
#> 
#> 
#> $cav.ivint.last$formalsmap_sparse
#> list()
#> 
#> $cav.ivint.last$depends
#> [1] "aucivint.last"
#> 
#> $cav.ivint.last$datatype
#> [1] "interval"
#> 
#> $cav.ivint.last$pptestcd_cdisc
#> [1] "CAVGIVIL"
#> 
#> $cav.ivint.last$pptest_cdisc
#> [1] "Cav (IV, AUCint,last)"
#> 
#> $cav.ivint.last$formula
#> [1] "$C_{av,\\text{iv},\\text{int},\\text{last}} = \\frac{AUC_{\\text{iv},\\text{int},\\text{last}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.ivint.last$formula_note
#> NULL
#> 
#> $cav.ivint.last$tier
#> [1] "uncommon"
#> 
#> $cav.ivint.last$selection
#> list()
#> 
#> $cav.ivint.last$by_route
#> list()
#> 
#> 
#> $cav.ivint.all
#> $cav.ivint.all$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $cav.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $cav.ivint.all$unit_type
#> [1] "conc"
#> 
#> $cav.ivint.all$pretty_name
#> [1] "Cav (for IV dosing, based on AUCint,all)"
#> 
#> $cav.ivint.all$desc
#> [1] "Cav (IV, AUCint,all)"
#> 
#> $cav.ivint.all$formalsmap
#> $cav.ivint.all$formalsmap$auc
#> [1] "aucivint.all"
#> 
#> 
#> $cav.ivint.all$formalsmap_sparse
#> list()
#> 
#> $cav.ivint.all$depends
#> [1] "aucivint.all"
#> 
#> $cav.ivint.all$datatype
#> [1] "interval"
#> 
#> $cav.ivint.all$pptestcd_cdisc
#> [1] "CAVGIVIA"
#> 
#> $cav.ivint.all$pptest_cdisc
#> [1] "Cav (IV, AUCint,all)"
#> 
#> $cav.ivint.all$formula
#> [1] "$C_{av,\\text{iv},\\text{int},\\text{all}} = \\frac{AUC_{\\text{iv},\\text{int},\\text{all}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.ivint.all$formula_note
#> NULL
#> 
#> $cav.ivint.all$tier
#> [1] "uncommon"
#> 
#> $cav.ivint.all$selection
#> list()
#> 
#> $cav.ivint.all$by_route
#> list()
#> 
#> 
#> $ctrough
#> $ctrough$FUN
#> [1] "pk.calc.ctrough"
#> 
#> $ctrough$FUN_sparse
#> [1] NA
#> 
#> $ctrough$values
#> [1] FALSE  TRUE
#> 
#> $ctrough$unit_type
#> [1] "conc"
#> 
#> $ctrough$pretty_name
#> [1] "Ctrough"
#> 
#> $ctrough$desc
#> [1] "Trough (end of interval) conc"
#> 
#> $ctrough$formalsmap
#> $ctrough$formalsmap$end
#> [1] "time.end"
#> 
#> 
#> $ctrough$formalsmap_sparse
#> list()
#> 
#> $ctrough$depends
#> NULL
#> 
#> $ctrough$datatype
#> [1] "interval"
#> 
#> $ctrough$pptestcd_cdisc
#> [1] "CTROUGH"
#> 
#> $ctrough$pptest_cdisc
#> [1] "Conc Trough"
#> 
#> $ctrough$formula
#> [1] "$C_{\\text{trough}} = C(t_{\\text{end}})$"
#> 
#> $ctrough$formula_note
#> NULL
#> 
#> $ctrough$tier
#> [1] "common"
#> 
#> $ctrough$selection
#> $ctrough$selection$dosing
#> [1] "multiple"     "steady_state"
#> 
#> 
#> $ctrough$by_route
#> list()
#> 
#> 
#> $cstart
#> $cstart$FUN
#> [1] "pk.calc.cstart"
#> 
#> $cstart$FUN_sparse
#> [1] NA
#> 
#> $cstart$values
#> [1] FALSE  TRUE
#> 
#> $cstart$unit_type
#> [1] "conc"
#> 
#> $cstart$pretty_name
#> [1] "Cstart"
#> 
#> $cstart$desc
#> [1] "The predose concentration"
#> 
#> $cstart$formalsmap
#> $cstart$formalsmap$start
#> [1] "time.start"
#> 
#> 
#> $cstart$formalsmap_sparse
#> list()
#> 
#> $cstart$depends
#> NULL
#> 
#> $cstart$datatype
#> [1] "interval"
#> 
#> $cstart$pptestcd_cdisc
#> [1] "CSTART"
#> 
#> $cstart$pptest_cdisc
#> [1] "Cstart"
#> 
#> $cstart$formula
#> [1] "$C_{\\text{start}} = C(t_{\\text{start}})$"
#> 
#> $cstart$formula_note
#> NULL
#> 
#> $cstart$tier
#> [1] "uncommon"
#> 
#> $cstart$selection
#> list()
#> 
#> $cstart$by_route
#> list()
#> 
#> 
#> $ptr
#> $ptr$FUN
#> [1] "pk.calc.ptr"
#> 
#> $ptr$FUN_sparse
#> [1] NA
#> 
#> $ptr$values
#> [1] FALSE  TRUE
#> 
#> $ptr$unit_type
#> [1] "unitless"
#> 
#> $ptr$pretty_name
#> [1] "Peak-to-trough ratio"
#> 
#> $ptr$desc
#> [1] "Peak-to-trough ratio"
#> 
#> $ptr$formalsmap
#> list()
#> 
#> $ptr$formalsmap_sparse
#> list()
#> 
#> $ptr$depends
#> [1] "cmax"    "ctrough"
#> 
#> $ptr$datatype
#> [1] "interval"
#> 
#> $ptr$pptestcd_cdisc
#> [1] "PTROUGHR"
#> 
#> $ptr$pptest_cdisc
#> [1] "Peak Trough Ratio"
#> 
#> $ptr$formula
#> [1] "$PTR = \\frac{C_{\\max}}{C_{\\text{trough}}}$"
#> 
#> $ptr$formula_note
#> NULL
#> 
#> $ptr$tier
#> [1] "uncommon"
#> 
#> $ptr$selection
#> list()
#> 
#> $ptr$by_route
#> list()
#> 
#> 
#> $tlag
#> $tlag$FUN
#> [1] "pk.calc.tlag"
#> 
#> $tlag$FUN_sparse
#> [1] NA
#> 
#> $tlag$values
#> [1] FALSE  TRUE
#> 
#> $tlag$unit_type
#> [1] "time"
#> 
#> $tlag$pretty_name
#> [1] "Tlag"
#> 
#> $tlag$desc
#> [1] "Lag time"
#> 
#> $tlag$formalsmap
#> list()
#> 
#> $tlag$formalsmap_sparse
#> list()
#> 
#> $tlag$depends
#> NULL
#> 
#> $tlag$datatype
#> [1] "interval"
#> 
#> $tlag$pptestcd_cdisc
#> [1] "TLAG"
#> 
#> $tlag$pptest_cdisc
#> [1] "Time Until First Nonzero Conc"
#> 
#> $tlag$formula
#> [1] "$T_{\\text{lag}} = t_{i: C_{i+1} > C_i, i = \\min}$"
#> 
#> $tlag$formula_note
#> NULL
#> 
#> $tlag$tier
#> [1] "uncommon"
#> 
#> $tlag$selection
#> $tlag$selection$route
#> [1] "extravascular"
#> 
#> 
#> $tlag$by_route
#> list()
#> 
#> 
#> $deg.fluc
#> $deg.fluc$FUN
#> [1] "pk.calc.deg.fluc"
#> 
#> $deg.fluc$FUN_sparse
#> [1] NA
#> 
#> $deg.fluc$values
#> [1] FALSE  TRUE
#> 
#> $deg.fluc$unit_type
#> [1] "%"
#> 
#> $deg.fluc$pretty_name
#> [1] "Degree of fluctuation"
#> 
#> $deg.fluc$desc
#> [1] "Degree of fluctuation"
#> 
#> $deg.fluc$formalsmap
#> $deg.fluc$formalsmap$cav
#> [1] "cav.last"
#> 
#> 
#> $deg.fluc$formalsmap_sparse
#> list()
#> 
#> $deg.fluc$depends
#> [1] "cmax"     "cmin"     "cav.last"
#> 
#> $deg.fluc$datatype
#> [1] "interval"
#> 
#> $deg.fluc$pptestcd_cdisc
#> [1] "DEGFLUC"
#> 
#> $deg.fluc$pptest_cdisc
#> [1] "Degree of fluctuation"
#> 
#> $deg.fluc$formula
#> [1] "$DF = 100 \\cdot \\frac{C_{\\max} - C_{\\min}}{C_{av}}$"
#> 
#> $deg.fluc$formula_note
#> NULL
#> 
#> $deg.fluc$tier
#> [1] "uncommon"
#> 
#> $deg.fluc$selection
#> $deg.fluc$selection$dosing
#> [1] "multiple"     "steady_state"
#> 
#> 
#> $deg.fluc$by_route
#> list()
#> 
#> 
#> $swing
#> $swing$FUN
#> [1] "pk.calc.swing"
#> 
#> $swing$FUN_sparse
#> [1] NA
#> 
#> $swing$values
#> [1] FALSE  TRUE
#> 
#> $swing$unit_type
#> [1] "%"
#> 
#> $swing$pretty_name
#> [1] "Swing"
#> 
#> $swing$desc
#> [1] "Swing relative to Cmin"
#> 
#> $swing$formalsmap
#> list()
#> 
#> $swing$formalsmap_sparse
#> list()
#> 
#> $swing$depends
#> [1] "cmax" "cmin"
#> 
#> $swing$datatype
#> [1] "interval"
#> 
#> $swing$pptestcd_cdisc
#> [1] "SWING"
#> 
#> $swing$pptest_cdisc
#> [1] "Swing"
#> 
#> $swing$formula
#> [1] "$Swing = 100 \\cdot \\frac{C_{\\max} - C_{\\min}}{C_{\\min}}$"
#> 
#> $swing$formula_note
#> NULL
#> 
#> $swing$tier
#> [1] "uncommon"
#> 
#> $swing$selection
#> $swing$selection$dosing
#> [1] "multiple"     "steady_state"
#> 
#> 
#> $swing$by_route
#> list()
#> 
#> 
#> $ceoi
#> $ceoi$FUN
#> [1] "pk.calc.ceoi"
#> 
#> $ceoi$FUN_sparse
#> [1] NA
#> 
#> $ceoi$values
#> [1] FALSE  TRUE
#> 
#> $ceoi$unit_type
#> [1] "conc"
#> 
#> $ceoi$pretty_name
#> [1] "Ceoi"
#> 
#> $ceoi$desc
#> [1] "Concentration at the end of infusion"
#> 
#> $ceoi$formalsmap
#> list()
#> 
#> $ceoi$formalsmap_sparse
#> list()
#> 
#> $ceoi$depends
#> NULL
#> 
#> $ceoi$datatype
#> [1] "interval"
#> 
#> $ceoi$pptestcd_cdisc
#> [1] "CONCEINF"
#> 
#> $ceoi$pptest_cdisc
#> [1] "Concentration at End Infusion"
#> 
#> $ceoi$formula
#> [1] "$C_{\\text{eoi}} = C(t = T_{\\text{inf}})$"
#> 
#> $ceoi$formula_note
#> NULL
#> 
#> $ceoi$tier
#> [1] "common"
#> 
#> $ceoi$selection
#> $ceoi$selection$route
#> [1] "iv_infusion"
#> 
#> 
#> $ceoi$by_route
#> list()
#> 
#> 
#> $aucabove.predose.all
#> $aucabove.predose.all$FUN
#> [1] "pk.calc.aucabove"
#> 
#> $aucabove.predose.all$FUN_sparse
#> [1] NA
#> 
#> $aucabove.predose.all$values
#> [1] FALSE  TRUE
#> 
#> $aucabove.predose.all$unit_type
#> [1] "auc"
#> 
#> $aucabove.predose.all$pretty_name
#> [1] "AUC above predose"
#> 
#> $aucabove.predose.all$desc
#> [1] "AUC above predose, floor at 0"
#> 
#> $aucabove.predose.all$formalsmap
#> $aucabove.predose.all$formalsmap$conc_above
#> [1] "cstart"
#> 
#> 
#> $aucabove.predose.all$formalsmap_sparse
#> list()
#> 
#> $aucabove.predose.all$depends
#> [1] "cstart"
#> 
#> $aucabove.predose.all$datatype
#> [1] "interval"
#> 
#> $aucabove.predose.all$pptestcd_cdisc
#> [1] "AUCABVPA"
#> 
#> $aucabove.predose.all$pptest_cdisc
#> [1] "AUC above predose"
#> 
#> $aucabove.predose.all$formula
#> [1] "$AUC_{\\text{above,predose}} = \\int \\max(C(t) - C_{\\text{start}},\\; 0)\\; dt$"
#> 
#> $aucabove.predose.all$formula_note
#> NULL
#> 
#> $aucabove.predose.all$tier
#> [1] "uncommon"
#> 
#> $aucabove.predose.all$selection
#> list()
#> 
#> $aucabove.predose.all$by_route
#> list()
#> 
#> 
#> $aucabove.trough.all
#> $aucabove.trough.all$FUN
#> [1] "pk.calc.aucabove"
#> 
#> $aucabove.trough.all$FUN_sparse
#> [1] NA
#> 
#> $aucabove.trough.all$values
#> [1] FALSE  TRUE
#> 
#> $aucabove.trough.all$unit_type
#> [1] "auc"
#> 
#> $aucabove.trough.all$pretty_name
#> [1] "AUC above trough"
#> 
#> $aucabove.trough.all$desc
#> [1] "AUC above trough, floor at 0"
#> 
#> $aucabove.trough.all$formalsmap
#> $aucabove.trough.all$formalsmap$conc_above
#> [1] "ctrough"
#> 
#> 
#> $aucabove.trough.all$formalsmap_sparse
#> list()
#> 
#> $aucabove.trough.all$depends
#> [1] "ctrough"
#> 
#> $aucabove.trough.all$datatype
#> [1] "interval"
#> 
#> $aucabove.trough.all$pptestcd_cdisc
#> [1] "AUCABVTA"
#> 
#> $aucabove.trough.all$pptest_cdisc
#> [1] "AUC above trough"
#> 
#> $aucabove.trough.all$formula
#> [1] "$AUC_{\\text{above,trough}} = \\int \\max(C(t) - C_{\\text{trough}},\\; 0)\\; dt$"
#> 
#> $aucabove.trough.all$formula_note
#> NULL
#> 
#> $aucabove.trough.all$tier
#> [1] "uncommon"
#> 
#> $aucabove.trough.all$selection
#> list()
#> 
#> $aucabove.trough.all$by_route
#> list()
#> 
#> 
#> $count.conc
#> $count.conc$FUN
#> [1] "pk.calc.count_conc"
#> 
#> $count.conc$FUN_sparse
#> [1] NA
#> 
#> $count.conc$values
#> [1] FALSE  TRUE
#> 
#> $count.conc$unit_type
#> [1] "count"
#> 
#> $count.conc$pretty_name
#> [1] "Concentration count"
#> 
#> $count.conc$desc
#> [1] "Count of non-missing conc"
#> 
#> $count.conc$formalsmap
#> list()
#> 
#> $count.conc$formalsmap_sparse
#> list()
#> 
#> $count.conc$depends
#> NULL
#> 
#> $count.conc$datatype
#> [1] "interval"
#> 
#> $count.conc$pptestcd_cdisc
#> [1] "CNTCONC"
#> 
#> $count.conc$pptest_cdisc
#> [1] "Concentration count"
#> 
#> $count.conc$formula
#> [1] "$n_{\\text{conc}} = \\sum_{i} \\mathbf{1}(C_i \\neq NA)$"
#> 
#> $count.conc$formula_note
#> NULL
#> 
#> $count.conc$tier
#> [1] "common"
#> 
#> $count.conc$selection
#> list()
#> 
#> $count.conc$by_route
#> list()
#> 
#> $count.conc$historical_names
#> [1] "count_conc"
#> 
#> 
#> $count.conc.measured
#> $count.conc.measured$FUN
#> [1] "pk.calc.count_conc_measured"
#> 
#> $count.conc.measured$FUN_sparse
#> [1] NA
#> 
#> $count.conc.measured$values
#> [1] FALSE  TRUE
#> 
#> $count.conc.measured$unit_type
#> [1] "count"
#> 
#> $count.conc.measured$pretty_name
#> [1] "Measured concentration count"
#> 
#> $count.conc.measured$desc
#> [1] "Count of measured, non-BLQ conc"
#> 
#> $count.conc.measured$formalsmap
#> list()
#> 
#> $count.conc.measured$formalsmap_sparse
#> list()
#> 
#> $count.conc.measured$depends
#> NULL
#> 
#> $count.conc.measured$datatype
#> [1] "interval"
#> 
#> $count.conc.measured$pptestcd_cdisc
#> [1] "count.conc.measured"
#> 
#> $count.conc.measured$pptest_cdisc
#> [1] "Count of measured, non-BLQ conc"
#> 
#> $count.conc.measured$formula
#> [1] "$n_{\\text{measured}} = \\sum_{i} \\mathbf{1}(C_i > 0)$"
#> 
#> $count.conc.measured$formula_note
#> NULL
#> 
#> $count.conc.measured$tier
#> [1] "uncommon"
#> 
#> $count.conc.measured$selection
#> list()
#> 
#> $count.conc.measured$by_route
#> list()
#> 
#> $count.conc.measured$historical_names
#> [1] "count_conc_measured"
#> 
#> 
#> $totdose
#> $totdose$FUN
#> [1] "pk.calc.totdose"
#> 
#> $totdose$FUN_sparse
#> [1] NA
#> 
#> $totdose$values
#> [1] FALSE  TRUE
#> 
#> $totdose$unit_type
#> [1] "dose"
#> 
#> $totdose$pretty_name
#> [1] "Total dose"
#> 
#> $totdose$desc
#> [1] "Total dose given in interval"
#> 
#> $totdose$formalsmap
#> list()
#> 
#> $totdose$formalsmap_sparse
#> list()
#> 
#> $totdose$depends
#> NULL
#> 
#> $totdose$datatype
#> [1] "interval"
#> 
#> $totdose$pptestcd_cdisc
#> [1] "TDOSE"
#> 
#> $totdose$pptest_cdisc
#> [1] "Total dose administered"
#> 
#> $totdose$formula
#> [1] "$Dose_{\\text{total}} = \\sum_i Dose_i$"
#> 
#> $totdose$formula_note
#> NULL
#> 
#> $totdose$tier
#> [1] "uncommon"
#> 
#> $totdose$selection
#> list()
#> 
#> $totdose$by_route
#> list()
#> 
#> 
#> $volpk
#> $volpk$FUN
#> [1] "pk.calc.volpk"
#> 
#> $volpk$FUN_sparse
#> [1] NA
#> 
#> $volpk$values
#> [1] FALSE  TRUE
#> 
#> $volpk$unit_type
#> [1] "collected_volume"
#> 
#> $volpk$pretty_name
#> [1] "Total urine volume"
#> 
#> $volpk$desc
#> [1] "Sum of urine volumes for interval"
#> 
#> $volpk$formalsmap
#> list()
#> 
#> $volpk$formalsmap_sparse
#> list()
#> 
#> $volpk$depends
#> NULL
#> 
#> $volpk$datatype
#> [1] "interval"
#> 
#> $volpk$pptestcd_cdisc
#> [1] "VOLPK"
#> 
#> $volpk$pptest_cdisc
#> [1] "Sum of Urine Vol"
#> 
#> $volpk$formula
#> [1] "$V_{\\text{urine}} = \\sum_i V_i$"
#> 
#> $volpk$formula_note
#> NULL
#> 
#> $volpk$tier
#> [1] "common"
#> 
#> $volpk$selection
#> list()
#> 
#> $volpk$by_route
#> list()
#> 
#> 
#> $ae
#> $ae$FUN
#> [1] "pk.calc.ae"
#> 
#> $ae$FUN_sparse
#> [1] NA
#> 
#> $ae$values
#> [1] FALSE  TRUE
#> 
#> $ae$unit_type
#> [1] "amount"
#> 
#> $ae$pretty_name
#> [1] "Amount excreted"
#> 
#> $ae$desc
#> [1] "Amount excreted (urine/feces)"
#> 
#> $ae$formalsmap
#> list()
#> 
#> $ae$formalsmap_sparse
#> list()
#> 
#> $ae$depends
#> NULL
#> 
#> $ae$datatype
#> [1] "interval"
#> 
#> $ae$pptestcd_cdisc
#> [1] "RCAMINT"
#> 
#> $ae$pptest_cdisc
#> [1] "Amt Rec from T1 to T2"
#> 
#> $ae$formula
#> [1] "$AE = \\sum_i C_i V_i$"
#> 
#> $ae$formula_note
#> NULL
#> 
#> $ae$tier
#> [1] "common"
#> 
#> $ae$selection
#> list()
#> 
#> $ae$by_route
#> list()
#> 
#> 
#> $clr.last
#> $clr.last$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.last$FUN_sparse
#> [1] NA
#> 
#> $clr.last$values
#> [1] FALSE  TRUE
#> 
#> $clr.last$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.last$pretty_name
#> [1] "Renal clearance (based on AUClast)"
#> 
#> $clr.last$desc
#> [1] "Renal clearance, AUClast"
#> 
#> $clr.last$formalsmap
#> $clr.last$formalsmap$auc
#> $param
#> [1] "auclast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.last$formalsmap_sparse
#> list()
#> 
#> $clr.last$depends
#> [1] "ae"
#> 
#> $clr.last$datatype
#> [1] "interval"
#> 
#> $clr.last$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.last$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.last$formula
#> [1] "$CL_{R,\\text{last}} = \\frac{AE}{AUC_{\\text{last}}}$"
#> 
#> $clr.last$formula_note
#> NULL
#> 
#> $clr.last$tier
#> [1] "uncommon"
#> 
#> $clr.last$selection
#> $clr.last$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.last$by_route
#> list()
#> 
#> 
#> $clr.int.inf.pred
#> $clr.int.inf.pred$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $clr.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $clr.int.inf.pred$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.int.inf.pred$pretty_name
#> [1] "Renal clearance (based on AUCint,inf,pred)"
#> 
#> $clr.int.inf.pred$desc
#> [1] "Renal clearance, AUCint,inf,pred"
#> 
#> $clr.int.inf.pred$formalsmap
#> $clr.int.inf.pred$formalsmap$auc
#> $param
#> [1] "aucint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $clr.int.inf.pred$depends
#> [1] "ae"
#> 
#> $clr.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $clr.int.inf.pred$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.int.inf.pred$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.int.inf.pred$formula
#> [1] "$CL_{R,\\text{int,inf,pred}} = \\frac{AE}{AUC_{\\text{int,inf,pred}}}$"
#> 
#> $clr.int.inf.pred$formula_note
#> NULL
#> 
#> $clr.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $clr.int.inf.pred$selection
#> $clr.int.inf.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.int.inf.pred$by_route
#> list()
#> 
#> 
#> $clr.int.inf.obs
#> $clr.int.inf.obs$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $clr.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $clr.int.inf.obs$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.int.inf.obs$pretty_name
#> [1] "Renal clearance (based on AUCint,inf,obs)"
#> 
#> $clr.int.inf.obs$desc
#> [1] "Renal clearance, AUCint,inf,obs"
#> 
#> $clr.int.inf.obs$formalsmap
#> $clr.int.inf.obs$formalsmap$auc
#> $param
#> [1] "aucint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $clr.int.inf.obs$depends
#> [1] "ae"
#> 
#> $clr.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $clr.int.inf.obs$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.int.inf.obs$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.int.inf.obs$formula
#> [1] "$CL_{R,\\text{int,inf,obs}} = \\frac{AE}{AUC_{\\text{int,inf,obs}}}$"
#> 
#> $clr.int.inf.obs$formula_note
#> NULL
#> 
#> $clr.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $clr.int.inf.obs$selection
#> $clr.int.inf.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.int.inf.obs$by_route
#> list()
#> 
#> 
#> $clr.int.all
#> $clr.int.all$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.int.all$FUN_sparse
#> [1] NA
#> 
#> $clr.int.all$values
#> [1] FALSE  TRUE
#> 
#> $clr.int.all$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.int.all$pretty_name
#> [1] "Renal clearance (based on AUCint,all)"
#> 
#> $clr.int.all$desc
#> [1] "Renal clearance, AUCint,all"
#> 
#> $clr.int.all$formalsmap
#> $clr.int.all$formalsmap$auc
#> $param
#> [1] "aucint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.int.all$formalsmap_sparse
#> list()
#> 
#> $clr.int.all$depends
#> [1] "ae"
#> 
#> $clr.int.all$datatype
#> [1] "interval"
#> 
#> $clr.int.all$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.int.all$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.int.all$formula
#> [1] "$CL_{R,\\text{int,all}} = \\frac{AE}{AUC_{\\text{int,all}}}$"
#> 
#> $clr.int.all$formula_note
#> NULL
#> 
#> $clr.int.all$tier
#> [1] "uncommon"
#> 
#> $clr.int.all$selection
#> $clr.int.all$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.int.all$by_route
#> list()
#> 
#> 
#> $clr.int.last
#> $clr.int.last$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.int.last$FUN_sparse
#> [1] NA
#> 
#> $clr.int.last$values
#> [1] FALSE  TRUE
#> 
#> $clr.int.last$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.int.last$pretty_name
#> [1] "Renal clearance (based on AUCint,last)"
#> 
#> $clr.int.last$desc
#> [1] "Renal clearance, AUCint,last"
#> 
#> $clr.int.last$formalsmap
#> $clr.int.last$formalsmap$auc
#> $param
#> [1] "aucint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.int.last$formalsmap_sparse
#> list()
#> 
#> $clr.int.last$depends
#> [1] "ae"
#> 
#> $clr.int.last$datatype
#> [1] "interval"
#> 
#> $clr.int.last$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.int.last$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.int.last$formula
#> [1] "$CL_{R,\\text{int,last}} = \\frac{AE}{AUC_{\\text{int,last}}}$"
#> 
#> $clr.int.last$formula_note
#> NULL
#> 
#> $clr.int.last$tier
#> [1] "uncommon"
#> 
#> $clr.int.last$selection
#> $clr.int.last$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.int.last$by_route
#> list()
#> 
#> 
#> $clr.all
#> $clr.all$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.all$FUN_sparse
#> [1] NA
#> 
#> $clr.all$values
#> [1] FALSE  TRUE
#> 
#> $clr.all$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.all$pretty_name
#> [1] "Renal clearance (based on AUCall)"
#> 
#> $clr.all$desc
#> [1] "Renal clearance, AUCall"
#> 
#> $clr.all$formalsmap
#> $clr.all$formalsmap$auc
#> $param
#> [1] "aucall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.all$formalsmap_sparse
#> list()
#> 
#> $clr.all$depends
#> [1] "ae"
#> 
#> $clr.all$datatype
#> [1] "interval"
#> 
#> $clr.all$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.all$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.all$formula
#> [1] "$CL_{R,\\text{all}} = \\frac{AE}{AUC_{\\text{all}}}$"
#> 
#> $clr.all$formula_note
#> NULL
#> 
#> $clr.all$tier
#> [1] "uncommon"
#> 
#> $clr.all$selection
#> $clr.all$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.all$by_route
#> list()
#> 
#> 
#> $clr.inf.obs
#> $clr.inf.obs$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $clr.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $clr.inf.obs$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.inf.obs$pretty_name
#> [1] "Renal clearance (based on AUCinf,obs)"
#> 
#> $clr.inf.obs$desc
#> [1] "Renal clearance, AUCinf,obs"
#> 
#> $clr.inf.obs$formalsmap
#> $clr.inf.obs$formalsmap$auc
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.inf.obs$formalsmap_sparse
#> list()
#> 
#> $clr.inf.obs$depends
#> [1] "ae"
#> 
#> $clr.inf.obs$datatype
#> [1] "interval"
#> 
#> $clr.inf.obs$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.inf.obs$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.inf.obs$formula
#> [1] "$CL_{R,\\text{obs}} = \\frac{AE}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $clr.inf.obs$formula_note
#> NULL
#> 
#> $clr.inf.obs$tier
#> [1] "common"
#> 
#> $clr.inf.obs$selection
#> $clr.inf.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.inf.obs$by_route
#> list()
#> 
#> $clr.inf.obs$historical_names
#> [1] "clr.obs"
#> 
#> 
#> $clr.inf.pred
#> $clr.inf.pred$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $clr.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $clr.inf.pred$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.inf.pred$pretty_name
#> [1] "Renal clearance (based on AUCinf,pred)"
#> 
#> $clr.inf.pred$desc
#> [1] "Renal clearance, AUCinf,pred"
#> 
#> $clr.inf.pred$formalsmap
#> $clr.inf.pred$formalsmap$auc
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.inf.pred$formalsmap_sparse
#> list()
#> 
#> $clr.inf.pred$depends
#> [1] "ae"
#> 
#> $clr.inf.pred$datatype
#> [1] "interval"
#> 
#> $clr.inf.pred$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.inf.pred$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.inf.pred$formula
#> [1] "$CL_{R,\\text{pred}} = \\frac{AE}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $clr.inf.pred$formula_note
#> NULL
#> 
#> $clr.inf.pred$tier
#> [1] "uncommon"
#> 
#> $clr.inf.pred$selection
#> $clr.inf.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.inf.pred$by_route
#> list()
#> 
#> $clr.inf.pred$historical_names
#> [1] "clr.pred"
#> 
#> 
#> $fe
#> $fe$FUN
#> [1] "pk.calc.fe"
#> 
#> $fe$FUN_sparse
#> [1] NA
#> 
#> $fe$values
#> [1] FALSE  TRUE
#> 
#> $fe$unit_type
#> [1] "amount_dose"
#> 
#> $fe$pretty_name
#> [1] "Fraction excreted"
#> 
#> $fe$desc
#> [1] "Fraction of dose excreted"
#> 
#> $fe$formalsmap
#> $fe$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $fe$formalsmap_sparse
#> list()
#> 
#> $fe$depends
#> [1] "ae"      "totdose"
#> 
#> $fe$datatype
#> [1] "interval"
#> 
#> $fe$pptestcd_cdisc
#> [1] "FREXINT"
#> 
#> $fe$pptest_cdisc
#> [1] "Fract Excr from T1 to T2"
#> 
#> $fe$formula
#> [1] "$f_e = \\frac{AE}{Dose}$"
#> 
#> $fe$formula_note
#> NULL
#> 
#> $fe$tier
#> [1] "common"
#> 
#> $fe$selection
#> list()
#> 
#> $fe$by_route
#> list()
#> 
#> 
#> $ertlst
#> $ertlst$FUN
#> [1] "pk.calc.ertlst"
#> 
#> $ertlst$FUN_sparse
#> [1] NA
#> 
#> $ertlst$values
#> [1] FALSE  TRUE
#> 
#> $ertlst$unit_type
#> [1] "time"
#> 
#> $ertlst$pretty_name
#> [1] "Tlast excretion rate"
#> 
#> $ertlst$desc
#> [1] "Midpoint time of last excr rate"
#> 
#> $ertlst$formalsmap
#> list()
#> 
#> $ertlst$formalsmap_sparse
#> list()
#> 
#> $ertlst$depends
#> NULL
#> 
#> $ertlst$datatype
#> [1] "interval"
#> 
#> $ertlst$pptestcd_cdisc
#> [1] "ERTLST"
#> 
#> $ertlst$pptest_cdisc
#> [1] "Midpoint of Interval of Last Nonzero ER"
#> 
#> $ertlst$formula
#> [1] "$T_{\\text{last,ER}} = t_{\\text{mid},i: ER_i > 0, i = \\max}$"
#> 
#> $ertlst$formula_note
#> NULL
#> 
#> $ertlst$tier
#> [1] "uncommon"
#> 
#> $ertlst$selection
#> list()
#> 
#> $ertlst$by_route
#> list()
#> 
#> 
#> $ermax
#> $ermax$FUN
#> [1] "pk.calc.ermax"
#> 
#> $ermax$FUN_sparse
#> [1] NA
#> 
#> $ermax$values
#> [1] FALSE  TRUE
#> 
#> $ermax$unit_type
#> [1] "amount_time"
#> 
#> $ermax$pretty_name
#> [1] "Maximum excretion rate"
#> 
#> $ermax$desc
#> [1] "Maximum excretion rate"
#> 
#> $ermax$formalsmap
#> list()
#> 
#> $ermax$formalsmap_sparse
#> list()
#> 
#> $ermax$depends
#> NULL
#> 
#> $ermax$datatype
#> [1] "interval"
#> 
#> $ermax$pptestcd_cdisc
#> [1] "ERMAX"
#> 
#> $ermax$pptest_cdisc
#> [1] "Max Excretion Rate"
#> 
#> $ermax$formula
#> [1] "$ER_{\\max} = \\max_i \\left( \\frac{C_i V_i}{d_i} \\right)$"
#> 
#> $ermax$formula_note
#> NULL
#> 
#> $ermax$tier
#> [1] "uncommon"
#> 
#> $ermax$selection
#> list()
#> 
#> $ermax$by_route
#> list()
#> 
#> 
#> $ertmax
#> $ertmax$FUN
#> [1] "pk.calc.ertmax"
#> 
#> $ertmax$FUN_sparse
#> [1] NA
#> 
#> $ertmax$values
#> [1] FALSE  TRUE
#> 
#> $ertmax$unit_type
#> [1] "time"
#> 
#> $ertmax$pretty_name
#> [1] "Tmax excretion rate"
#> 
#> $ertmax$desc
#> [1] "Midpoint time of max excr rate"
#> 
#> $ertmax$formalsmap
#> list()
#> 
#> $ertmax$formalsmap_sparse
#> list()
#> 
#> $ertmax$depends
#> NULL
#> 
#> $ertmax$datatype
#> [1] "interval"
#> 
#> $ertmax$pptestcd_cdisc
#> [1] "ERTMAX"
#> 
#> $ertmax$pptest_cdisc
#> [1] "Midpoint of Interval of Maximum ER"
#> 
#> $ertmax$formula
#> [1] "$T_{\\max,ER} = t_{\\text{mid},i: ER_i = ER_{\\max}}$"
#> 
#> $ertmax$formula_note
#> NULL
#> 
#> $ertmax$tier
#> [1] "uncommon"
#> 
#> $ertmax$selection
#> list()
#> 
#> $ertmax$by_route
#> list()
#> 
#> 
#> $erint
#> $erint$FUN
#> [1] "pk.calc.erint"
#> 
#> $erint$FUN_sparse
#> [1] NA
#> 
#> $erint$values
#> [1] FALSE  TRUE
#> 
#> $erint$unit_type
#> [1] "amount_time"
#> 
#> $erint$pretty_name
#> [1] "Excretion rate"
#> 
#> $erint$desc
#> [1] "Excretion rate from T1 to T2"
#> 
#> $erint$formalsmap
#> list()
#> 
#> $erint$formalsmap_sparse
#> list()
#> 
#> $erint$depends
#> [1] "ae"
#> 
#> $erint$datatype
#> [1] "interval"
#> 
#> $erint$pptestcd_cdisc
#> [1] "ERINT"
#> 
#> $erint$pptest_cdisc
#> [1] "Excret Rate from T1 to T2"
#> 
#> $erint$formula
#> [1] "$ER_{T_1 \\rightarrow T_2} = \\frac{A_e}{T_2 - T_1}$"
#> 
#> $erint$formula_note
#> [1] "Amount recovered during the interval divided by the interval duration"
#> 
#> $erint$tier
#> [1] "uncommon"
#> 
#> $erint$selection
#> list()
#> 
#> $erint$by_route
#> list()
#> 
#> 
#> $erlst
#> $erlst$FUN
#> [1] "pk.calc.erlst"
#> 
#> $erlst$FUN_sparse
#> [1] NA
#> 
#> $erlst$values
#> [1] FALSE  TRUE
#> 
#> $erlst$unit_type
#> [1] "amount_time"
#> 
#> $erlst$pretty_name
#> [1] "Last measurable excretion rate"
#> 
#> $erlst$desc
#> [1] "Last measurable excretion rate"
#> 
#> $erlst$formalsmap
#> list()
#> 
#> $erlst$formalsmap_sparse
#> list()
#> 
#> $erlst$depends
#> NULL
#> 
#> $erlst$datatype
#> [1] "interval"
#> 
#> $erlst$pptestcd_cdisc
#> [1] "ERLST"
#> 
#> $erlst$pptest_cdisc
#> [1] "Last Meas Excretion Rate"
#> 
#> $erlst$formula
#> [1] "$ER_{\\text{last}} = \\frac{C_l V_l}{d_l}$"
#> 
#> $erlst$formula_note
#> [1] "The last collection with a nonzero excretion rate, ordered by collection midpoint"
#> 
#> $erlst$tier
#> [1] "uncommon"
#> 
#> $erlst$selection
#> list()
#> 
#> $erlst$by_route
#> list()
#> 
#> 
#> $ratio.cmax
#> $ratio.cmax$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cmax$FUN_sparse
#> [1] NA
#> 
#> $ratio.cmax$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cmax$unit_type
#> [1] "unitless"
#> 
#> $ratio.cmax$pretty_name
#> [1] "Ratio of Cmax to reference"
#> 
#> $ratio.cmax$desc
#> [1] "Ratio of Cmax to reference"
#> 
#> $ratio.cmax$formalsmap
#> $ratio.cmax$formalsmap$test
#> [1] "cmax"
#> 
#> $ratio.cmax$formalsmap$reference
#> $param
#> [1] "cmax"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cmax$formalsmap_sparse
#> list()
#> 
#> $ratio.cmax$depends
#> [1] "cmax"
#> 
#> $ratio.cmax$datatype
#> [1] "interval"
#> 
#> $ratio.cmax$pptestcd_cdisc
#> [1] "RCMAX"
#> 
#> $ratio.cmax$pptest_cdisc
#> [1] "Ratio of Cmax to Reference"
#> 
#> $ratio.cmax$formula
#> NULL
#> 
#> $ratio.cmax$formula_note
#> NULL
#> 
#> $ratio.cmax$tier
#> [1] "uncommon"
#> 
#> $ratio.cmax$selection
#> $ratio.cmax$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cmax$by_route
#> list()
#> 
#> 
#> $ratio.auclast
#> $ratio.auclast$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.auclast$FUN_sparse
#> [1] NA
#> 
#> $ratio.auclast$values
#> [1] FALSE  TRUE
#> 
#> $ratio.auclast$unit_type
#> [1] "unitless"
#> 
#> $ratio.auclast$pretty_name
#> [1] "Ratio of AUClast to reference"
#> 
#> $ratio.auclast$desc
#> [1] "Ratio of AUClast to reference"
#> 
#> $ratio.auclast$formalsmap
#> $ratio.auclast$formalsmap$test
#> [1] "auclast"
#> 
#> $ratio.auclast$formalsmap$reference
#> $param
#> [1] "auclast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.auclast$formalsmap_sparse
#> list()
#> 
#> $ratio.auclast$depends
#> [1] "auclast"
#> 
#> $ratio.auclast$datatype
#> [1] "interval"
#> 
#> $ratio.auclast$pptestcd_cdisc
#> [1] "RAUCLST"
#> 
#> $ratio.auclast$pptest_cdisc
#> [1] "Ratio of AUClast to Reference"
#> 
#> $ratio.auclast$formula
#> NULL
#> 
#> $ratio.auclast$formula_note
#> NULL
#> 
#> $ratio.auclast$tier
#> [1] "uncommon"
#> 
#> $ratio.auclast$selection
#> $ratio.auclast$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.auclast$by_route
#> list()
#> 
#> 
#> $ratio.aucint.last
#> $ratio.aucint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucint.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucint.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucint.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucint.last$pretty_name
#> [1] "Ratio of AUCint,last to reference"
#> 
#> $ratio.aucint.last$desc
#> [1] "Ratio of AUCint,last to reference"
#> 
#> $ratio.aucint.last$formalsmap
#> $ratio.aucint.last$formalsmap$test
#> [1] "aucint.last"
#> 
#> $ratio.aucint.last$formalsmap$reference
#> $param
#> [1] "aucint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucint.last$formalsmap_sparse
#> list()
#> 
#> $ratio.aucint.last$depends
#> [1] "aucint.last"
#> 
#> $ratio.aucint.last$datatype
#> [1] "interval"
#> 
#> $ratio.aucint.last$pptestcd_cdisc
#> [1] "RAUCINL"
#> 
#> $ratio.aucint.last$pptest_cdisc
#> [1] "Ratio of AUCint,last to Reference"
#> 
#> $ratio.aucint.last$formula
#> NULL
#> 
#> $ratio.aucint.last$formula_note
#> NULL
#> 
#> $ratio.aucint.last$tier
#> [1] "uncommon"
#> 
#> $ratio.aucint.last$selection
#> $ratio.aucint.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucint.last$by_route
#> list()
#> 
#> 
#> $ratio.aucint.all
#> $ratio.aucint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucint.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucint.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucint.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucint.all$pretty_name
#> [1] "Ratio of AUCint,all to reference"
#> 
#> $ratio.aucint.all$desc
#> [1] "Ratio of AUCint,all to reference"
#> 
#> $ratio.aucint.all$formalsmap
#> $ratio.aucint.all$formalsmap$test
#> [1] "aucint.all"
#> 
#> $ratio.aucint.all$formalsmap$reference
#> $param
#> [1] "aucint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucint.all$formalsmap_sparse
#> list()
#> 
#> $ratio.aucint.all$depends
#> [1] "aucint.all"
#> 
#> $ratio.aucint.all$datatype
#> [1] "interval"
#> 
#> $ratio.aucint.all$pptestcd_cdisc
#> [1] "RAUCINA"
#> 
#> $ratio.aucint.all$pptest_cdisc
#> [1] "Ratio of AUCint,all to Reference"
#> 
#> $ratio.aucint.all$formula
#> NULL
#> 
#> $ratio.aucint.all$formula_note
#> NULL
#> 
#> $ratio.aucint.all$tier
#> [1] "uncommon"
#> 
#> $ratio.aucint.all$selection
#> $ratio.aucint.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucint.all$by_route
#> list()
#> 
#> 
#> $sparse_auclast
#> $sparse_auclast$FUN
#> [1] NA
#> 
#> $sparse_auclast$FUN_sparse
#> [1] "pk.calc.sparse_auclast"
#> 
#> $sparse_auclast$values
#> [1] FALSE  TRUE
#> 
#> $sparse_auclast$unit_type
#> [1] "auc"
#> 
#> $sparse_auclast$pretty_name
#> [1] "Sparse AUClast"
#> 
#> $sparse_auclast$desc
#> [1] "Sparse AUC to last conc above LOQ"
#> 
#> $sparse_auclast$formalsmap
#> list()
#> 
#> $sparse_auclast$formalsmap_sparse
#> list()
#> 
#> $sparse_auclast$depends
#> NULL
#> 
#> $sparse_auclast$datatype
#> [1] "interval"
#> 
#> $sparse_auclast$pptestcd_cdisc
#> [1] "AUCLST"
#> 
#> $sparse_auclast$pptest_cdisc
#> [1] "AUC to Last Nonzero Conc"
#> 
#> $sparse_auclast$formula
#> [1] "$AUC_{\\text{sparse}} = \\sum_k \\frac{\\bar{C}_k + \\bar{C}_{k+1}}{2} \\Delta t_k$"
#> 
#> $sparse_auclast$formula_note
#> [1] "Linear trapezoidal using population mean concentrations"
#> 
#> $sparse_auclast$tier
#> [1] "uncommon"
#> 
#> $sparse_auclast$selection
#> list()
#> 
#> $sparse_auclast$by_route
#> list()
#> 
#> 
#> $sparse_auc_se
#> $sparse_auc_se$FUN
#> [1] NA
#> 
#> $sparse_auc_se$FUN_sparse
#> [1] NA
#> 
#> $sparse_auc_se$values
#> [1] FALSE  TRUE
#> 
#> $sparse_auc_se$unit_type
#> [1] "auc"
#> 
#> $sparse_auc_se$pretty_name
#> [1] "Sparse AUClast standard error"
#> 
#> $sparse_auc_se$desc
#> [1] "SE of sparse AUC to last conc above LOQ"
#> 
#> $sparse_auc_se$formalsmap
#> list()
#> 
#> $sparse_auc_se$formalsmap_sparse
#> list()
#> 
#> $sparse_auc_se$depends
#> [1] "sparse_auclast"
#> 
#> $sparse_auc_se$datatype
#> [1] "interval"
#> 
#> $sparse_auc_se$pptestcd_cdisc
#> [1] "SPARSEAS"
#> 
#> $sparse_auc_se$pptest_cdisc
#> [1] "Sparse AUClast standard error"
#> 
#> $sparse_auc_se$formula
#> [1] "$SE(AUC_{\\text{sparse}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$"
#> 
#> $sparse_auc_se$formula_note
#> [1] "Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001)"
#> 
#> $sparse_auc_se$tier
#> [1] "uncommon"
#> 
#> $sparse_auc_se$selection
#> list()
#> 
#> $sparse_auc_se$by_route
#> list()
#> 
#> 
#> $sparse_auc_df
#> $sparse_auc_df$FUN
#> [1] NA
#> 
#> $sparse_auc_df$FUN_sparse
#> [1] NA
#> 
#> $sparse_auc_df$values
#> [1] FALSE  TRUE
#> 
#> $sparse_auc_df$unit_type
#> [1] "count"
#> 
#> $sparse_auc_df$pretty_name
#> [1] "Sparse AUClast degrees of freedom"
#> 
#> $sparse_auc_df$desc
#> [1] "DF for sparse AUC to last conc above LOQ"
#> 
#> $sparse_auc_df$formalsmap
#> list()
#> 
#> $sparse_auc_df$formalsmap_sparse
#> list()
#> 
#> $sparse_auc_df$depends
#> [1] "sparse_auclast"
#> 
#> $sparse_auc_df$datatype
#> [1] "interval"
#> 
#> $sparse_auc_df$pptestcd_cdisc
#> [1] "SPARSEAD"
#> 
#> $sparse_auc_df$pptest_cdisc
#> [1] "Sparse AUClast degrees of freedom"
#> 
#> $sparse_auc_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $sparse_auc_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $sparse_auc_df$tier
#> [1] "uncommon"
#> 
#> $sparse_auc_df$selection
#> list()
#> 
#> $sparse_auc_df$by_route
#> list()
#> 
#> 
#> $sparse_aumclast
#> $sparse_aumclast$FUN
#> [1] NA
#> 
#> $sparse_aumclast$FUN_sparse
#> [1] "pk.calc.sparse_aumclast"
#> 
#> $sparse_aumclast$values
#> [1] FALSE  TRUE
#> 
#> $sparse_aumclast$unit_type
#> [1] "aumc"
#> 
#> $sparse_aumclast$pretty_name
#> [1] "Sparse AUMClast"
#> 
#> $sparse_aumclast$desc
#> [1] "Sparse AUMC to last conc above LOQ"
#> 
#> $sparse_aumclast$formalsmap
#> list()
#> 
#> $sparse_aumclast$formalsmap_sparse
#> list()
#> 
#> $sparse_aumclast$depends
#> [1] "sparse_auclast"
#> 
#> $sparse_aumclast$datatype
#> [1] "interval"
#> 
#> $sparse_aumclast$pptestcd_cdisc
#> [1] "SPARSEML"
#> 
#> $sparse_aumclast$pptest_cdisc
#> [1] "Sparse AUMClast"
#> 
#> $sparse_aumclast$formula
#> NULL
#> 
#> $sparse_aumclast$formula_note
#> NULL
#> 
#> $sparse_aumclast$tier
#> [1] "uncommon"
#> 
#> $sparse_aumclast$selection
#> list()
#> 
#> $sparse_aumclast$by_route
#> list()
#> 
#> 
#> $sparse_aumc_se
#> $sparse_aumc_se$FUN
#> [1] NA
#> 
#> $sparse_aumc_se$FUN_sparse
#> [1] NA
#> 
#> $sparse_aumc_se$values
#> [1] FALSE  TRUE
#> 
#> $sparse_aumc_se$unit_type
#> [1] "aumc"
#> 
#> $sparse_aumc_se$pretty_name
#> [1] "Sparse AUMClast standard error"
#> 
#> $sparse_aumc_se$desc
#> [1] "SE of sparse AUMC to last conc above LOQ"
#> 
#> $sparse_aumc_se$formalsmap
#> list()
#> 
#> $sparse_aumc_se$formalsmap_sparse
#> list()
#> 
#> $sparse_aumc_se$depends
#> [1] "sparse_aumclast"
#> 
#> $sparse_aumc_se$datatype
#> [1] "interval"
#> 
#> $sparse_aumc_se$pptestcd_cdisc
#> [1] "SPARSEMS"
#> 
#> $sparse_aumc_se$pptest_cdisc
#> [1] "Sparse AUMClast standard error"
#> 
#> $sparse_aumc_se$formula
#> NULL
#> 
#> $sparse_aumc_se$formula_note
#> NULL
#> 
#> $sparse_aumc_se$tier
#> [1] "uncommon"
#> 
#> $sparse_aumc_se$selection
#> list()
#> 
#> $sparse_aumc_se$by_route
#> list()
#> 
#> 
#> $sparse_aumc_df
#> $sparse_aumc_df$FUN
#> [1] NA
#> 
#> $sparse_aumc_df$FUN_sparse
#> [1] NA
#> 
#> $sparse_aumc_df$values
#> [1] FALSE  TRUE
#> 
#> $sparse_aumc_df$unit_type
#> [1] "count"
#> 
#> $sparse_aumc_df$pretty_name
#> [1] "Sparse AUMClast degrees of freedom"
#> 
#> $sparse_aumc_df$desc
#> [1] "DF for sparse AUMClast"
#> 
#> $sparse_aumc_df$formalsmap
#> list()
#> 
#> $sparse_aumc_df$formalsmap_sparse
#> list()
#> 
#> $sparse_aumc_df$depends
#> [1] "sparse_aumclast"
#> 
#> $sparse_aumc_df$datatype
#> [1] "interval"
#> 
#> $sparse_aumc_df$pptestcd_cdisc
#> [1] "SPARSEMD"
#> 
#> $sparse_aumc_df$pptest_cdisc
#> [1] "Sparse AUMClast degrees of freedom"
#> 
#> $sparse_aumc_df$formula
#> NULL
#> 
#> $sparse_aumc_df$formula_note
#> NULL
#> 
#> $sparse_aumc_df$tier
#> [1] "uncommon"
#> 
#> $sparse_aumc_df$selection
#> list()
#> 
#> $sparse_aumc_df$by_route
#> list()
#> 
#> 
#> $time.above
#> $time.above$FUN
#> [1] "pk.calc.time_above"
#> 
#> $time.above$FUN_sparse
#> [1] NA
#> 
#> $time.above$values
#> [1] FALSE  TRUE
#> 
#> $time.above$unit_type
#> [1] "time"
#> 
#> $time.above$pretty_name
#> [1] "Time above concentration"
#> 
#> $time.above$desc
#> [1] "Time above a given concentration"
#> 
#> $time.above$formalsmap
#> list()
#> 
#> $time.above$formalsmap_sparse
#> list()
#> 
#> $time.above$depends
#> NULL
#> 
#> $time.above$datatype
#> [1] "interval"
#> 
#> $time.above$pptestcd_cdisc
#> [1] "TAT"
#> 
#> $time.above$pptest_cdisc
#> [1] "Time Above Threshold"
#> 
#> $time.above$formula
#> [1] "$T_{\\text{above}} = \\sum \\Delta t_{i: C_i \\geq C_{\\text{ref}}}$"
#> 
#> $time.above$formula_note
#> [1] "Crossing times interpolated using the AUC method (linear or log-linear)"
#> 
#> $time.above$tier
#> [1] "uncommon"
#> 
#> $time.above$selection
#> list()
#> 
#> $time.above$by_route
#> list()
#> 
#> $time.above$historical_names
#> [1] "time_above"
#> 
#> 
#> $aucivlast
#> $aucivlast$FUN
#> [1] "pk.calc.auciv"
#> 
#> $aucivlast$FUN_sparse
#> [1] "pk.calc.aucivlast_sparse"
#> 
#> $aucivlast$values
#> [1] FALSE  TRUE
#> 
#> $aucivlast$unit_type
#> [1] "auc"
#> 
#> $aucivlast$pretty_name
#> [1] "AUClast (IV dosing)"
#> 
#> $aucivlast$desc
#> [1] "AUClast, IV back-extrap C0"
#> 
#> $aucivlast$formalsmap
#> $aucivlast$formalsmap$auc
#> [1] "auclast"
#> 
#> $aucivlast$formalsmap$auc.type
#> [1] "AUClast"
#> 
#> $aucivlast$formalsmap$lambda.z
#> NULL
#> 
#> $aucivlast$formalsmap$clast
#> NULL
#> 
#> 
#> $aucivlast$formalsmap_sparse
#> list()
#> 
#> $aucivlast$depends
#> [1] "auclast" "c0"     
#> 
#> $aucivlast$datatype
#> [1] "interval"
#> 
#> $aucivlast$pptestcd_cdisc
#> [1] "AUCLST"
#> 
#> $aucivlast$pptest_cdisc
#> [1] "AUC to Last Nonzero Conc"
#> 
#> $aucivlast$formula
#> [1] "$AUC_{\\text{iv,last}} = AUC_{\\text{last}} + AUC(C_0, t_1) - AUC(C(0), t_1)$"
#> 
#> $aucivlast$formula_note
#> NULL
#> 
#> $aucivlast$tier
#> [1] "common"
#> 
#> $aucivlast$selection
#> list()
#> 
#> $aucivlast$by_route
#> list()
#> 
#> 
#> $aucivlast_se
#> $aucivlast_se$FUN
#> [1] NA
#> 
#> $aucivlast_se$FUN_sparse
#> [1] NA
#> 
#> $aucivlast_se$values
#> [1] FALSE  TRUE
#> 
#> $aucivlast_se$unit_type
#> [1] "auc"
#> 
#> $aucivlast_se$pretty_name
#> [1] "AUClast (IV dosing) standard error"
#> 
#> $aucivlast_se$desc
#> [1] "SE of AUClast IV (sparse PK only)"
#> 
#> $aucivlast_se$formalsmap
#> list()
#> 
#> $aucivlast_se$formalsmap_sparse
#> list()
#> 
#> $aucivlast_se$depends
#> [1] "aucivlast"
#> 
#> $aucivlast_se$datatype
#> [1] "interval"
#> 
#> $aucivlast_se$pptestcd_cdisc
#> [1] "AUCIVLSE"
#> 
#> $aucivlast_se$pptest_cdisc
#> [1] "Sparse AUClast IV standard error"
#> 
#> $aucivlast_se$formula
#> NULL
#> 
#> $aucivlast_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0"
#> 
#> $aucivlast_se$tier
#> [1] "uncommon"
#> 
#> $aucivlast_se$selection
#> list()
#> 
#> $aucivlast_se$by_route
#> list()
#> 
#> 
#> $aucivlast_df
#> $aucivlast_df$FUN
#> [1] NA
#> 
#> $aucivlast_df$FUN_sparse
#> [1] NA
#> 
#> $aucivlast_df$values
#> [1] FALSE  TRUE
#> 
#> $aucivlast_df$unit_type
#> [1] "count"
#> 
#> $aucivlast_df$pretty_name
#> [1] "AUClast (IV dosing) degrees of freedom"
#> 
#> $aucivlast_df$desc
#> [1] "DF for AUClast IV (sparse PK only)"
#> 
#> $aucivlast_df$formalsmap
#> list()
#> 
#> $aucivlast_df$formalsmap_sparse
#> list()
#> 
#> $aucivlast_df$depends
#> [1] "aucivlast"
#> 
#> $aucivlast_df$datatype
#> [1] "interval"
#> 
#> $aucivlast_df$pptestcd_cdisc
#> [1] "AUCIVLDF"
#> 
#> $aucivlast_df$pptest_cdisc
#> [1] "Sparse AUClast IV degrees of freedom"
#> 
#> $aucivlast_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aucivlast_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aucivlast_df$tier
#> [1] "uncommon"
#> 
#> $aucivlast_df$selection
#> list()
#> 
#> $aucivlast_df$by_route
#> list()
#> 
#> 
#> $aucivall
#> $aucivall$FUN
#> [1] "pk.calc.auciv"
#> 
#> $aucivall$FUN_sparse
#> [1] "pk.calc.aucivall_sparse"
#> 
#> $aucivall$values
#> [1] FALSE  TRUE
#> 
#> $aucivall$unit_type
#> [1] "auc"
#> 
#> $aucivall$pretty_name
#> [1] "AUCall (IV dosing)"
#> 
#> $aucivall$desc
#> [1] "AUCall, IV back-extrap C0"
#> 
#> $aucivall$formalsmap
#> $aucivall$formalsmap$auc
#> [1] "aucall"
#> 
#> $aucivall$formalsmap$auc.type
#> [1] "AUCall"
#> 
#> $aucivall$formalsmap$lambda.z
#> NULL
#> 
#> $aucivall$formalsmap$clast
#> NULL
#> 
#> 
#> $aucivall$formalsmap_sparse
#> list()
#> 
#> $aucivall$depends
#> [1] "aucall" "c0"    
#> 
#> $aucivall$datatype
#> [1] "interval"
#> 
#> $aucivall$pptestcd_cdisc
#> [1] "AUCALL"
#> 
#> $aucivall$pptest_cdisc
#> [1] "AUC All"
#> 
#> $aucivall$formula
#> [1] "$AUC_{\\text{iv,all}} = AUC_{\\text{all}} + AUC(C_0, t_1) - AUC(C(0), t_1)$"
#> 
#> $aucivall$formula_note
#> NULL
#> 
#> $aucivall$tier
#> [1] "uncommon"
#> 
#> $aucivall$selection
#> list()
#> 
#> $aucivall$by_route
#> list()
#> 
#> 
#> $aucivall_se
#> $aucivall_se$FUN
#> [1] NA
#> 
#> $aucivall_se$FUN_sparse
#> [1] NA
#> 
#> $aucivall_se$values
#> [1] FALSE  TRUE
#> 
#> $aucivall_se$unit_type
#> [1] "auc"
#> 
#> $aucivall_se$pretty_name
#> [1] "AUCall (IV dosing) standard error"
#> 
#> $aucivall_se$desc
#> [1] "SE of AUCall IV (sparse PK only)"
#> 
#> $aucivall_se$formalsmap
#> list()
#> 
#> $aucivall_se$formalsmap_sparse
#> list()
#> 
#> $aucivall_se$depends
#> [1] "aucivall"
#> 
#> $aucivall_se$datatype
#> [1] "interval"
#> 
#> $aucivall_se$pptestcd_cdisc
#> [1] "AUCIVASE"
#> 
#> $aucivall_se$pptest_cdisc
#> [1] "Sparse AUCall IV standard error"
#> 
#> $aucivall_se$formula
#> NULL
#> 
#> $aucivall_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0"
#> 
#> $aucivall_se$tier
#> [1] "uncommon"
#> 
#> $aucivall_se$selection
#> list()
#> 
#> $aucivall_se$by_route
#> list()
#> 
#> 
#> $aucivall_df
#> $aucivall_df$FUN
#> [1] NA
#> 
#> $aucivall_df$FUN_sparse
#> [1] NA
#> 
#> $aucivall_df$values
#> [1] FALSE  TRUE
#> 
#> $aucivall_df$unit_type
#> [1] "count"
#> 
#> $aucivall_df$pretty_name
#> [1] "AUCall (IV dosing) degrees of freedom"
#> 
#> $aucivall_df$desc
#> [1] "DF for AUCall IV (sparse PK only)"
#> 
#> $aucivall_df$formalsmap
#> list()
#> 
#> $aucivall_df$formalsmap_sparse
#> list()
#> 
#> $aucivall_df$depends
#> [1] "aucivall"
#> 
#> $aucivall_df$datatype
#> [1] "interval"
#> 
#> $aucivall_df$pptestcd_cdisc
#> [1] "AUCIVADF"
#> 
#> $aucivall_df$pptest_cdisc
#> [1] "Sparse AUCall IV degrees of freedom"
#> 
#> $aucivall_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aucivall_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aucivall_df$tier
#> [1] "uncommon"
#> 
#> $aucivall_df$selection
#> list()
#> 
#> $aucivall_df$by_route
#> list()
#> 
#> 
#> $aucivpbext.last
#> $aucivpbext.last$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.last$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.last$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.last$unit_type
#> [1] "%"
#> 
#> $aucivpbext.last$pretty_name
#> [1] "AUCbext (based on AUClast)"
#> 
#> $aucivpbext.last$desc
#> [1] "Back-extrap %, IV, AUClast"
#> 
#> $aucivpbext.last$formalsmap
#> $aucivpbext.last$formalsmap$auc
#> [1] "auclast"
#> 
#> $aucivpbext.last$formalsmap$auciv
#> [1] "aucivlast"
#> 
#> 
#> $aucivpbext.last$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.last$depends
#> [1] "auclast"   "aucivlast"
#> 
#> $aucivpbext.last$datatype
#> [1] "interval"
#> 
#> $aucivpbext.last$pptestcd_cdisc
#> [1] "AUCIVPLT"
#> 
#> $aucivpbext.last$pptest_cdisc
#> [1] "AUCbext (based on AUClast)"
#> 
#> $aucivpbext.last$formula
#> [1] "$\\%AUC_{\\text{bext,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\text{iv,last}}}\\right)$"
#> 
#> $aucivpbext.last$formula_note
#> NULL
#> 
#> $aucivpbext.last$tier
#> [1] "uncommon"
#> 
#> $aucivpbext.last$selection
#> list()
#> 
#> $aucivpbext.last$by_route
#> list()
#> 
#> $aucivpbext.last$historical_names
#> [1] "aucivpbextlast"
#> 
#> 
#> $aucivpbext.all
#> $aucivpbext.all$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.all$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.all$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.all$unit_type
#> [1] "%"
#> 
#> $aucivpbext.all$pretty_name
#> [1] "AUCbext (based on AUCall)"
#> 
#> $aucivpbext.all$desc
#> [1] "Back-extrap %, IV, AUCall"
#> 
#> $aucivpbext.all$formalsmap
#> $aucivpbext.all$formalsmap$auc
#> [1] "aucall"
#> 
#> $aucivpbext.all$formalsmap$auciv
#> [1] "aucivall"
#> 
#> 
#> $aucivpbext.all$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.all$depends
#> [1] "aucall"   "aucivall"
#> 
#> $aucivpbext.all$datatype
#> [1] "interval"
#> 
#> $aucivpbext.all$pptestcd_cdisc
#> [1] "AUCIVPEA"
#> 
#> $aucivpbext.all$pptest_cdisc
#> [1] "AUCbext (based on AUCall)"
#> 
#> $aucivpbext.all$formula
#> [1] "$\\%AUC_{\\text{bext,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{all}}}{AUC_{\\text{iv,all}}}\\right)$"
#> 
#> $aucivpbext.all$formula_note
#> NULL
#> 
#> $aucivpbext.all$tier
#> [1] "uncommon"
#> 
#> $aucivpbext.all$selection
#> list()
#> 
#> $aucivpbext.all$by_route
#> list()
#> 
#> $aucivpbext.all$historical_names
#> [1] "aucivpbextall"
#> 
#> 
#> $aumcivlast
#> $aumcivlast$FUN
#> [1] "pk.calc.aumciv"
#> 
#> $aumcivlast$FUN_sparse
#> [1] "pk.calc.aumcivlast_sparse"
#> 
#> $aumcivlast$values
#> [1] FALSE  TRUE
#> 
#> $aumcivlast$unit_type
#> [1] "aumc"
#> 
#> $aumcivlast$pretty_name
#> [1] "AUMClast (IV dosing)"
#> 
#> $aumcivlast$desc
#> [1] "AUMClast, IV back-extrap C0"
#> 
#> $aumcivlast$formalsmap
#> $aumcivlast$formalsmap$aumc
#> [1] "aumclast"
#> 
#> $aumcivlast$formalsmap$auc.type
#> [1] "AUClast"
#> 
#> $aumcivlast$formalsmap$lambda.z
#> NULL
#> 
#> $aumcivlast$formalsmap$clast
#> NULL
#> 
#> 
#> $aumcivlast$formalsmap_sparse
#> list()
#> 
#> $aumcivlast$depends
#> [1] "aumclast" "c0"      
#> 
#> $aumcivlast$datatype
#> [1] "interval"
#> 
#> $aumcivlast$pptestcd_cdisc
#> [1] "AUMCLST"
#> 
#> $aumcivlast$pptest_cdisc
#> [1] "AUMC to Last Nonzero Conc"
#> 
#> $aumcivlast$formula
#> NULL
#> 
#> $aumcivlast$formula_note
#> NULL
#> 
#> $aumcivlast$tier
#> [1] "uncommon"
#> 
#> $aumcivlast$selection
#> list()
#> 
#> $aumcivlast$by_route
#> list()
#> 
#> 
#> $aumcivlast_se
#> $aumcivlast_se$FUN
#> [1] NA
#> 
#> $aumcivlast_se$FUN_sparse
#> [1] NA
#> 
#> $aumcivlast_se$values
#> [1] FALSE  TRUE
#> 
#> $aumcivlast_se$unit_type
#> [1] "aumc"
#> 
#> $aumcivlast_se$pretty_name
#> [1] "AUMClast (IV dosing) standard error"
#> 
#> $aumcivlast_se$desc
#> [1] "SE of AUMClast IV (sparse PK only)"
#> 
#> $aumcivlast_se$formalsmap
#> list()
#> 
#> $aumcivlast_se$formalsmap_sparse
#> list()
#> 
#> $aumcivlast_se$depends
#> [1] "aumcivlast"
#> 
#> $aumcivlast_se$datatype
#> [1] "interval"
#> 
#> $aumcivlast_se$pptestcd_cdisc
#> [1] "AUMIVLSE"
#> 
#> $aumcivlast_se$pptest_cdisc
#> [1] "Sparse AUMClast IV standard error"
#> 
#> $aumcivlast_se$formula
#> NULL
#> 
#> $aumcivlast_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule)"
#> 
#> $aumcivlast_se$tier
#> [1] "uncommon"
#> 
#> $aumcivlast_se$selection
#> list()
#> 
#> $aumcivlast_se$by_route
#> list()
#> 
#> 
#> $aumcivlast_df
#> $aumcivlast_df$FUN
#> [1] NA
#> 
#> $aumcivlast_df$FUN_sparse
#> [1] NA
#> 
#> $aumcivlast_df$values
#> [1] FALSE  TRUE
#> 
#> $aumcivlast_df$unit_type
#> [1] "count"
#> 
#> $aumcivlast_df$pretty_name
#> [1] "AUMClast (IV dosing) degrees of freedom"
#> 
#> $aumcivlast_df$desc
#> [1] "DF for AUMClast IV (sparse PK only)"
#> 
#> $aumcivlast_df$formalsmap
#> list()
#> 
#> $aumcivlast_df$formalsmap_sparse
#> list()
#> 
#> $aumcivlast_df$depends
#> [1] "aumcivlast"
#> 
#> $aumcivlast_df$datatype
#> [1] "interval"
#> 
#> $aumcivlast_df$pptestcd_cdisc
#> [1] "AUMIVLDF"
#> 
#> $aumcivlast_df$pptest_cdisc
#> [1] "Sparse AUMClast IV degrees of freedom"
#> 
#> $aumcivlast_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumcivlast_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumcivlast_df$tier
#> [1] "uncommon"
#> 
#> $aumcivlast_df$selection
#> list()
#> 
#> $aumcivlast_df$by_route
#> list()
#> 
#> 
#> $aumcivall
#> $aumcivall$FUN
#> [1] "pk.calc.aumciv"
#> 
#> $aumcivall$FUN_sparse
#> [1] "pk.calc.aumcivall_sparse"
#> 
#> $aumcivall$values
#> [1] FALSE  TRUE
#> 
#> $aumcivall$unit_type
#> [1] "aumc"
#> 
#> $aumcivall$pretty_name
#> [1] "AUMCall (IV dosing)"
#> 
#> $aumcivall$desc
#> [1] "AUMCall, IV back-extrap C0"
#> 
#> $aumcivall$formalsmap
#> $aumcivall$formalsmap$aumc
#> [1] "aumcall"
#> 
#> $aumcivall$formalsmap$auc.type
#> [1] "AUCall"
#> 
#> $aumcivall$formalsmap$lambda.z
#> NULL
#> 
#> $aumcivall$formalsmap$clast
#> NULL
#> 
#> 
#> $aumcivall$formalsmap_sparse
#> list()
#> 
#> $aumcivall$depends
#> [1] "aumcall" "c0"     
#> 
#> $aumcivall$datatype
#> [1] "interval"
#> 
#> $aumcivall$pptestcd_cdisc
#> [1] "AUMCIVA"
#> 
#> $aumcivall$pptest_cdisc
#> [1] "AUMCall (IV dosing)"
#> 
#> $aumcivall$formula
#> NULL
#> 
#> $aumcivall$formula_note
#> NULL
#> 
#> $aumcivall$tier
#> [1] "uncommon"
#> 
#> $aumcivall$selection
#> list()
#> 
#> $aumcivall$by_route
#> list()
#> 
#> 
#> $aumcivall_se
#> $aumcivall_se$FUN
#> [1] NA
#> 
#> $aumcivall_se$FUN_sparse
#> [1] NA
#> 
#> $aumcivall_se$values
#> [1] FALSE  TRUE
#> 
#> $aumcivall_se$unit_type
#> [1] "aumc"
#> 
#> $aumcivall_se$pretty_name
#> [1] "AUMCall (IV dosing) standard error"
#> 
#> $aumcivall_se$desc
#> [1] "SE of AUMCall IV (sparse PK only)"
#> 
#> $aumcivall_se$formalsmap
#> list()
#> 
#> $aumcivall_se$formalsmap_sparse
#> list()
#> 
#> $aumcivall_se$depends
#> [1] "aumcivall"
#> 
#> $aumcivall_se$datatype
#> [1] "interval"
#> 
#> $aumcivall_se$pptestcd_cdisc
#> [1] "AUMIVASE"
#> 
#> $aumcivall_se$pptest_cdisc
#> [1] "Sparse AUMCall IV standard error"
#> 
#> $aumcivall_se$formula
#> NULL
#> 
#> $aumcivall_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule)"
#> 
#> $aumcivall_se$tier
#> [1] "uncommon"
#> 
#> $aumcivall_se$selection
#> list()
#> 
#> $aumcivall_se$by_route
#> list()
#> 
#> 
#> $aumcivall_df
#> $aumcivall_df$FUN
#> [1] NA
#> 
#> $aumcivall_df$FUN_sparse
#> [1] NA
#> 
#> $aumcivall_df$values
#> [1] FALSE  TRUE
#> 
#> $aumcivall_df$unit_type
#> [1] "count"
#> 
#> $aumcivall_df$pretty_name
#> [1] "AUMCall (IV dosing) degrees of freedom"
#> 
#> $aumcivall_df$desc
#> [1] "DF for AUMCall IV (sparse PK only)"
#> 
#> $aumcivall_df$formalsmap
#> list()
#> 
#> $aumcivall_df$formalsmap_sparse
#> list()
#> 
#> $aumcivall_df$depends
#> [1] "aumcivall"
#> 
#> $aumcivall_df$datatype
#> [1] "interval"
#> 
#> $aumcivall_df$pptestcd_cdisc
#> [1] "AUMIVADF"
#> 
#> $aumcivall_df$pptest_cdisc
#> [1] "Sparse AUMCall IV degrees of freedom"
#> 
#> $aumcivall_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumcivall_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumcivall_df$tier
#> [1] "uncommon"
#> 
#> $aumcivall_df$selection
#> list()
#> 
#> $aumcivall_df$by_route
#> list()
#> 
#> 
#> $half.life
#> $half.life$FUN
#> [1] "pk.calc.half.life"
#> 
#> $half.life$FUN_sparse
#> [1] NA
#> 
#> $half.life$values
#> [1] FALSE  TRUE
#> 
#> $half.life$unit_type
#> [1] "time"
#> 
#> $half.life$pretty_name
#> [1] "Half-life"
#> 
#> $half.life$desc
#> [1] "The (terminal) half-life"
#> 
#> $half.life$formalsmap
#> list()
#> 
#> $half.life$formalsmap_sparse
#> list()
#> 
#> $half.life$depends
#> [1] "tmax"  "tlast"
#> 
#> $half.life$datatype
#> [1] "interval"
#> 
#> $half.life$pptestcd_cdisc
#> [1] "LAMZHL"
#> 
#> $half.life$pptest_cdisc
#> [1] "Half-Life Lambda z"
#> 
#> $half.life$formula
#> [1] "$t_{1/2} = \\frac{\\ln(2)}{\\lambda_z}$"
#> 
#> $half.life$formula_note
#> NULL
#> 
#> $half.life$tier
#> [1] "common"
#> 
#> $half.life$selection
#> $half.life$selection$dosing
#> [1] "single"       "multiple"     "steady_state"
#> 
#> $half.life$selection$dosing_propagates
#> [1] FALSE
#> 
#> 
#> $half.life$by_route
#> list()
#> 
#> 
#> $r.squared
#> $r.squared$FUN
#> [1] NA
#> 
#> $r.squared$FUN_sparse
#> [1] NA
#> 
#> $r.squared$values
#> [1] FALSE  TRUE
#> 
#> $r.squared$unit_type
#> [1] "unitless"
#> 
#> $r.squared$pretty_name
#> [1] "$r^2$"
#> 
#> $r.squared$desc
#> [1] "R-squared of half-life fit"
#> 
#> $r.squared$formalsmap
#> list()
#> 
#> $r.squared$formalsmap_sparse
#> list()
#> 
#> $r.squared$depends
#> [1] "half.life"
#> 
#> $r.squared$datatype
#> [1] "interval"
#> 
#> $r.squared$pptestcd_cdisc
#> [1] "R2"
#> 
#> $r.squared$pptest_cdisc
#> [1] "R Squared"
#> 
#> $r.squared$formula
#> [1] "$r^2 = 1 - \\frac{\\sum_{i \\in \\lambda_z} (y_i - \\hat{y}_i)^2}{\\sum_{i \\in \\lambda_z} (y_i - \\bar{y})^2}$"
#> 
#> $r.squared$formula_note
#> [1] "Regression of $y = \\log C$ on time over the terminal points"
#> 
#> $r.squared$tier
#> [1] "uncommon"
#> 
#> $r.squared$selection
#> list()
#> 
#> $r.squared$by_route
#> list()
#> 
#> 
#> $adj.r.squared
#> $adj.r.squared$FUN
#> [1] NA
#> 
#> $adj.r.squared$FUN_sparse
#> [1] NA
#> 
#> $adj.r.squared$values
#> [1] FALSE  TRUE
#> 
#> $adj.r.squared$unit_type
#> [1] "unitless"
#> 
#> $adj.r.squared$pretty_name
#> [1] "$r^2_{adj}$"
#> 
#> $adj.r.squared$desc
#> [1] "Adjusted R-sq of half-life fit"
#> 
#> $adj.r.squared$formalsmap
#> list()
#> 
#> $adj.r.squared$formalsmap_sparse
#> list()
#> 
#> $adj.r.squared$depends
#> [1] "half.life"
#> 
#> $adj.r.squared$datatype
#> [1] "interval"
#> 
#> $adj.r.squared$pptestcd_cdisc
#> [1] "R2ADJ"
#> 
#> $adj.r.squared$pptest_cdisc
#> [1] "R Squared Adjusted"
#> 
#> $adj.r.squared$formula
#> [1] "$r^2_{adj} = 1 - (1 - r^2) \\frac{n-1}{n-2}$"
#> 
#> $adj.r.squared$formula_note
#> NULL
#> 
#> $adj.r.squared$tier
#> [1] "uncommon"
#> 
#> $adj.r.squared$selection
#> list()
#> 
#> $adj.r.squared$by_route
#> list()
#> 
#> 
#> $lambda.z.corrxy
#> $lambda.z.corrxy$FUN
#> [1] NA
#> 
#> $lambda.z.corrxy$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.corrxy$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.corrxy$unit_type
#> [1] "unitless"
#> 
#> $lambda.z.corrxy$pretty_name
#> [1] "Correlation (time, log-conc)"
#> 
#> $lambda.z.corrxy$desc
#> [1] "Corr(time,log-conc) for lambda.z"
#> 
#> $lambda.z.corrxy$formalsmap
#> list()
#> 
#> $lambda.z.corrxy$formalsmap_sparse
#> list()
#> 
#> $lambda.z.corrxy$depends
#> [1] "half.life"
#> 
#> $lambda.z.corrxy$datatype
#> [1] "interval"
#> 
#> $lambda.z.corrxy$pptestcd_cdisc
#> [1] "CORRXY"
#> 
#> $lambda.z.corrxy$pptest_cdisc
#> [1] "Correlation Between TimeX and Log ConcY"
#> 
#> $lambda.z.corrxy$formula
#> [1] "$r_{t,\\log C} = \\text{cor}(t_{\\lambda_z}, \\log C_{\\lambda_z})$"
#> 
#> $lambda.z.corrxy$formula_note
#> NULL
#> 
#> $lambda.z.corrxy$tier
#> [1] "uncommon"
#> 
#> $lambda.z.corrxy$selection
#> list()
#> 
#> $lambda.z.corrxy$by_route
#> list()
#> 
#> 
#> $lambda.z
#> $lambda.z$FUN
#> [1] NA
#> 
#> $lambda.z$FUN_sparse
#> [1] NA
#> 
#> $lambda.z$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z$unit_type
#> [1] "inverse_time"
#> 
#> $lambda.z$pretty_name
#> [1] "$\\lambda_z$"
#> 
#> $lambda.z$desc
#> [1] "Terminal elim rate (lambda.z)"
#> 
#> $lambda.z$formalsmap
#> list()
#> 
#> $lambda.z$formalsmap_sparse
#> list()
#> 
#> $lambda.z$depends
#> [1] "half.life"
#> 
#> $lambda.z$datatype
#> [1] "interval"
#> 
#> $lambda.z$pptestcd_cdisc
#> [1] "LAMZ"
#> 
#> $lambda.z$pptest_cdisc
#> [1] "Lambda z"
#> 
#> $lambda.z$formula
#> [1] "$\\lambda_z = -\\text{slope of } \\log(C) \\text{ vs } t$"
#> 
#> $lambda.z$formula_note
#> NULL
#> 
#> $lambda.z$tier
#> [1] "uncommon"
#> 
#> $lambda.z$selection
#> list()
#> 
#> $lambda.z$by_route
#> list()
#> 
#> 
#> $lambda.z.time.first
#> $lambda.z.time.first$FUN
#> [1] NA
#> 
#> $lambda.z.time.first$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.time.first$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.time.first$unit_type
#> [1] "time"
#> 
#> $lambda.z.time.first$pretty_name
#> [1] "First time for $\\lambda_z$"
#> 
#> $lambda.z.time.first$desc
#> [1] "First time point for lambda.z"
#> 
#> $lambda.z.time.first$formalsmap
#> list()
#> 
#> $lambda.z.time.first$formalsmap_sparse
#> list()
#> 
#> $lambda.z.time.first$depends
#> [1] "half.life"
#> 
#> $lambda.z.time.first$datatype
#> [1] "interval"
#> 
#> $lambda.z.time.first$pptestcd_cdisc
#> [1] "LAMZLL"
#> 
#> $lambda.z.time.first$pptest_cdisc
#> [1] "Lambda z Lower Limit"
#> 
#> $lambda.z.time.first$formula
#> [1] "$\\lambda_z t_{\\text{first}} = \\min\\left(t_{\\lambda_z}\\right)$"
#> 
#> $lambda.z.time.first$formula_note
#> NULL
#> 
#> $lambda.z.time.first$tier
#> [1] "uncommon"
#> 
#> $lambda.z.time.first$selection
#> list()
#> 
#> $lambda.z.time.first$by_route
#> list()
#> 
#> 
#> $lambda.z.time.last
#> $lambda.z.time.last$FUN
#> [1] NA
#> 
#> $lambda.z.time.last$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.time.last$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.time.last$unit_type
#> [1] "time"
#> 
#> $lambda.z.time.last$pretty_name
#> [1] "Last time for $\\lambda_z$"
#> 
#> $lambda.z.time.last$desc
#> [1] "Last time point for lambda.z"
#> 
#> $lambda.z.time.last$formalsmap
#> list()
#> 
#> $lambda.z.time.last$formalsmap_sparse
#> list()
#> 
#> $lambda.z.time.last$depends
#> [1] "half.life"
#> 
#> $lambda.z.time.last$datatype
#> [1] "interval"
#> 
#> $lambda.z.time.last$pptestcd_cdisc
#> [1] "LAMZUL"
#> 
#> $lambda.z.time.last$pptest_cdisc
#> [1] "Lambda z Upper Limit"
#> 
#> $lambda.z.time.last$formula
#> [1] "$\\lambda_z t_{\\text{last}} = \\max\\left(t_{\\lambda_z}\\right)$"
#> 
#> $lambda.z.time.last$formula_note
#> NULL
#> 
#> $lambda.z.time.last$tier
#> [1] "uncommon"
#> 
#> $lambda.z.time.last$selection
#> list()
#> 
#> $lambda.z.time.last$by_route
#> list()
#> 
#> 
#> $lambda.z.n.points
#> $lambda.z.n.points$FUN
#> [1] NA
#> 
#> $lambda.z.n.points$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.n.points$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.n.points$unit_type
#> [1] "count"
#> 
#> $lambda.z.n.points$pretty_name
#> [1] "Number of points used for $\\lambda_z$"
#> 
#> $lambda.z.n.points$desc
#> [1] "Number of points used, lambda.z"
#> 
#> $lambda.z.n.points$formalsmap
#> list()
#> 
#> $lambda.z.n.points$formalsmap_sparse
#> list()
#> 
#> $lambda.z.n.points$depends
#> [1] "half.life"
#> 
#> $lambda.z.n.points$datatype
#> [1] "interval"
#> 
#> $lambda.z.n.points$pptestcd_cdisc
#> [1] "LAMZNPT"
#> 
#> $lambda.z.n.points$pptest_cdisc
#> [1] "Number of Points for Lambda z"
#> 
#> $lambda.z.n.points$formula
#> [1] "$n_{\\lambda_z} = \\left| t_{\\lambda_z} \\right|$"
#> 
#> $lambda.z.n.points$formula_note
#> NULL
#> 
#> $lambda.z.n.points$tier
#> [1] "uncommon"
#> 
#> $lambda.z.n.points$selection
#> list()
#> 
#> $lambda.z.n.points$by_route
#> list()
#> 
#> 
#> $clast.pred
#> $clast.pred$FUN
#> [1] NA
#> 
#> $clast.pred$FUN_sparse
#> [1] NA
#> 
#> $clast.pred$values
#> [1] FALSE  TRUE
#> 
#> $clast.pred$unit_type
#> [1] "conc"
#> 
#> $clast.pred$pretty_name
#> [1] "Clast,pred"
#> 
#> $clast.pred$desc
#> [1] "Predicted Clast from half-life"
#> 
#> $clast.pred$formalsmap
#> list()
#> 
#> $clast.pred$formalsmap_sparse
#> list()
#> 
#> $clast.pred$depends
#> [1] "half.life"
#> 
#> $clast.pred$datatype
#> [1] "interval"
#> 
#> $clast.pred$pptestcd_cdisc
#> [1] "CLSTP"
#> 
#> $clast.pred$pptest_cdisc
#> [1] "Clast pred"
#> 
#> $clast.pred$formula
#> [1] "$C_{\\text{last,pred}} = e^{\\text{intercept} - \\lambda_z \\cdot t_{\\text{last}}}$"
#> 
#> $clast.pred$formula_note
#> NULL
#> 
#> $clast.pred$tier
#> [1] "uncommon"
#> 
#> $clast.pred$selection
#> $clast.pred$selection$concept
#> [1] "last_conc"
#> 
#> 
#> $clast.pred$by_route
#> list()
#> 
#> 
#> $span.ratio
#> $span.ratio$FUN
#> [1] NA
#> 
#> $span.ratio$FUN_sparse
#> [1] NA
#> 
#> $span.ratio$values
#> [1] FALSE  TRUE
#> 
#> $span.ratio$unit_type
#> [1] "unitless"
#> 
#> $span.ratio$pretty_name
#> [1] "Span ratio"
#> 
#> $span.ratio$desc
#> [1] "Ratio of lambda.z time span to half-life"
#> 
#> $span.ratio$formalsmap
#> list()
#> 
#> $span.ratio$formalsmap_sparse
#> list()
#> 
#> $span.ratio$depends
#> [1] "half.life"
#> 
#> $span.ratio$datatype
#> [1] "interval"
#> 
#> $span.ratio$pptestcd_cdisc
#> [1] "LAMZSPN"
#> 
#> $span.ratio$pptest_cdisc
#> [1] "Lambda z Span"
#> 
#> $span.ratio$formula
#> [1] "$\\text{span ratio} = \\frac{t_{\\lambda_z,\\text{last}} - t_{\\lambda_z,\\text{first}}}{t_{1/2}}$"
#> 
#> $span.ratio$formula_note
#> [1] "For hl_method = \"tobit\", the time span uses only the above-LLOQ observations in the fit"
#> 
#> $span.ratio$tier
#> [1] "uncommon"
#> 
#> $span.ratio$selection
#> list()
#> 
#> $span.ratio$by_route
#> list()
#> 
#> 
#> $tobit.residual
#> $tobit.residual$FUN
#> [1] NA
#> 
#> $tobit.residual$FUN_sparse
#> [1] NA
#> 
#> $tobit.residual$values
#> [1] FALSE  TRUE
#> 
#> $tobit.residual$unit_type
#> [1] "unitless"
#> 
#> $tobit.residual$pretty_name
#> [1] "Tobit residual SD"
#> 
#> $tobit.residual$desc
#> [1] "Tobit fit residual SD, log-conc"
#> 
#> $tobit.residual$formalsmap
#> list()
#> 
#> $tobit.residual$formalsmap_sparse
#> list()
#> 
#> $tobit.residual$depends
#> [1] "half.life"
#> 
#> $tobit.residual$datatype
#> [1] "interval"
#> 
#> $tobit.residual$pptestcd_cdisc
#> [1] "TOBITRSD"
#> 
#> $tobit.residual$pptest_cdisc
#> [1] "Tobit residual SD"
#> 
#> $tobit.residual$formula
#> [1] "$\\hat{\\sigma}_{\\text{Tobit}}$"
#> 
#> $tobit.residual$formula_note
#> [1] "Maximum-likelihood residual standard deviation of $\\log C$ vs time from the censored Tobit regression"
#> 
#> $tobit.residual$tier
#> [1] "uncommon"
#> 
#> $tobit.residual$selection
#> list()
#> 
#> $tobit.residual$by_route
#> list()
#> 
#> $tobit.residual$historical_names
#> [1] "tobit_residual"
#> 
#> 
#> $adj.tobit.residual
#> $adj.tobit.residual$FUN
#> [1] NA
#> 
#> $adj.tobit.residual$FUN_sparse
#> [1] NA
#> 
#> $adj.tobit.residual$values
#> [1] FALSE  TRUE
#> 
#> $adj.tobit.residual$unit_type
#> [1] "unitless"
#> 
#> $adj.tobit.residual$pretty_name
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj.tobit.residual$desc
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj.tobit.residual$formalsmap
#> list()
#> 
#> $adj.tobit.residual$formalsmap_sparse
#> list()
#> 
#> $adj.tobit.residual$depends
#> [1] "half.life"
#> 
#> $adj.tobit.residual$datatype
#> [1] "interval"
#> 
#> $adj.tobit.residual$pptestcd_cdisc
#> [1] "ATOBITRD"
#> 
#> $adj.tobit.residual$pptest_cdisc
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj.tobit.residual$formula
#> [1] "$\\hat{\\sigma}_{\\text{Tobit,adj}} = \\hat{\\sigma}_{\\text{Tobit}} \\sqrt{\\frac{n-1}{n-2}}$"
#> 
#> $adj.tobit.residual$formula_note
#> [1] "Square root of the adjusted $r^2$ degrees-of-freedom factor $(n-1)/(n-2)$ applied to the residual SD, where $n$ is the number of window points at or before $t_{\\text{last}}$ (all points when $t_{\\text{last}}$ is NA); NA when $n \\le 2$"
#> 
#> $adj.tobit.residual$tier
#> [1] "uncommon"
#> 
#> $adj.tobit.residual$selection
#> list()
#> 
#> $adj.tobit.residual$by_route
#> list()
#> 
#> $adj.tobit.residual$historical_names
#> [1] "adj_tobit_residual"
#> 
#> 
#> $lambda.z.n.points.blq
#> $lambda.z.n.points.blq$FUN
#> [1] NA
#> 
#> $lambda.z.n.points.blq$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.n.points.blq$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.n.points.blq$unit_type
#> [1] "count"
#> 
#> $lambda.z.n.points.blq$pretty_name
#> [1] "Number of BLQ points for $\\lambda_z$ (Tobit)"
#> 
#> $lambda.z.n.points.blq$desc
#> [1] "BLQ points in Tobit lambda.z"
#> 
#> $lambda.z.n.points.blq$formalsmap
#> list()
#> 
#> $lambda.z.n.points.blq$formalsmap_sparse
#> list()
#> 
#> $lambda.z.n.points.blq$depends
#> [1] "half.life"
#> 
#> $lambda.z.n.points.blq$datatype
#> [1] "interval"
#> 
#> $lambda.z.n.points.blq$pptestcd_cdisc
#> [1] "LAMZNBLQ"
#> 
#> $lambda.z.n.points.blq$pptest_cdisc
#> [1] "Number of BLQ Points for Lambda z"
#> 
#> $lambda.z.n.points.blq$formula
#> [1] "$n_{\\lambda_z,\\text{BLQ}} = \\left| \\{i \\in \\lambda_z : C_i < \\text{LLOQ}_i\\} \\right|$"
#> 
#> $lambda.z.n.points.blq$formula_note
#> [1] "Count of left-censored (below-LLOQ) observations included in the Tobit half-life fit"
#> 
#> $lambda.z.n.points.blq$tier
#> [1] "uncommon"
#> 
#> $lambda.z.n.points.blq$selection
#> list()
#> 
#> $lambda.z.n.points.blq$by_route
#> list()
#> 
#> $lambda.z.n.points.blq$historical_names
#> [1] "lambda.z.n.points_blq"
#> 
#> 
#> $thalf.eff.last
#> $thalf.eff.last$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.last$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.last$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.last$unit_type
#> [1] "time"
#> 
#> $thalf.eff.last$pretty_name
#> [1] "Effective half-life (based on MRTlast)"
#> 
#> $thalf.eff.last$desc
#> [1] "Effective HL (AUClast)"
#> 
#> $thalf.eff.last$formalsmap
#> $thalf.eff.last$formalsmap$mrt
#> [1] "mrt.last"
#> 
#> 
#> $thalf.eff.last$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.last$depends
#> [1] "mrt.last"
#> 
#> $thalf.eff.last$datatype
#> [1] "interval"
#> 
#> $thalf.eff.last$pptestcd_cdisc
#> [1] "EFFHL"
#> 
#> $thalf.eff.last$pptest_cdisc
#> [1] "Effective Half-Life (based on AUClast)"
#> 
#> $thalf.eff.last$formula
#> [1] "$t_{1/2,\\text{eff},\\text{last}} = \\ln(2) \\cdot MRT_{\\text{last}}$"
#> 
#> $thalf.eff.last$formula_note
#> NULL
#> 
#> $thalf.eff.last$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.last$selection
#> list()
#> 
#> $thalf.eff.last$by_route
#> list()
#> 
#> 
#> $thalf.eff.all
#> $thalf.eff.all$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.all$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.all$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.all$unit_type
#> [1] "time"
#> 
#> $thalf.eff.all$pretty_name
#> [1] "Effective half-life (based on MRTall)"
#> 
#> $thalf.eff.all$desc
#> [1] "Effective HL (AUCall)"
#> 
#> $thalf.eff.all$formalsmap
#> $thalf.eff.all$formalsmap$mrt
#> [1] "mrt.all"
#> 
#> 
#> $thalf.eff.all$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.all$depends
#> [1] "mrt.all"
#> 
#> $thalf.eff.all$datatype
#> [1] "interval"
#> 
#> $thalf.eff.all$pptestcd_cdisc
#> [1] "EFFAHL"
#> 
#> $thalf.eff.all$pptest_cdisc
#> [1] "Effective HL (AUCall)"
#> 
#> $thalf.eff.all$formula
#> [1] "$t_{1/2,\\text{eff},\\text{all}} = \\ln(2) \\cdot MRT_{\\text{all}}$"
#> 
#> $thalf.eff.all$formula_note
#> NULL
#> 
#> $thalf.eff.all$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.all$selection
#> list()
#> 
#> $thalf.eff.all$by_route
#> list()
#> 
#> 
#> $thalf.eff.int.last
#> $thalf.eff.int.last$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.int.last$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.int.last$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.int.last$unit_type
#> [1] "time"
#> 
#> $thalf.eff.int.last$pretty_name
#> [1] "Effective half-life (based on MRTint,last)"
#> 
#> $thalf.eff.int.last$desc
#> [1] "Effective HL (AUCint,last)"
#> 
#> $thalf.eff.int.last$formalsmap
#> $thalf.eff.int.last$formalsmap$mrt
#> [1] "mrt.int.last"
#> 
#> 
#> $thalf.eff.int.last$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.int.last$depends
#> [1] "mrt.int.last"
#> 
#> $thalf.eff.int.last$datatype
#> [1] "interval"
#> 
#> $thalf.eff.int.last$pptestcd_cdisc
#> [1] "EFFILHL"
#> 
#> $thalf.eff.int.last$pptest_cdisc
#> [1] "Effective HL (AUCint,last)"
#> 
#> $thalf.eff.int.last$formula
#> [1] "$t_{1/2,\\text{eff},\\text{int},\\text{last}} = \\ln(2) \\cdot MRT_{\\text{int},\\text{last}}$"
#> 
#> $thalf.eff.int.last$formula_note
#> NULL
#> 
#> $thalf.eff.int.last$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.int.last$selection
#> list()
#> 
#> $thalf.eff.int.last$by_route
#> list()
#> 
#> 
#> $thalf.eff.int.all
#> $thalf.eff.int.all$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.int.all$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.int.all$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.int.all$unit_type
#> [1] "time"
#> 
#> $thalf.eff.int.all$pretty_name
#> [1] "Effective half-life (based on MRTint,all)"
#> 
#> $thalf.eff.int.all$desc
#> [1] "Effective HL (AUCint,all)"
#> 
#> $thalf.eff.int.all$formalsmap
#> $thalf.eff.int.all$formalsmap$mrt
#> [1] "mrt.int.all"
#> 
#> 
#> $thalf.eff.int.all$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.int.all$depends
#> [1] "mrt.int.all"
#> 
#> $thalf.eff.int.all$datatype
#> [1] "interval"
#> 
#> $thalf.eff.int.all$pptestcd_cdisc
#> [1] "EFFIAHL"
#> 
#> $thalf.eff.int.all$pptest_cdisc
#> [1] "Effective HL (AUCint,all)"
#> 
#> $thalf.eff.int.all$formula
#> [1] "$t_{1/2,\\text{eff},\\text{int},\\text{all}} = \\ln(2) \\cdot MRT_{\\text{int},\\text{all}}$"
#> 
#> $thalf.eff.int.all$formula_note
#> NULL
#> 
#> $thalf.eff.int.all$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.int.all$selection
#> list()
#> 
#> $thalf.eff.int.all$by_route
#> list()
#> 
#> 
#> $thalf.eff.ivint.last
#> $thalf.eff.ivint.last$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.ivint.last$unit_type
#> [1] "time"
#> 
#> $thalf.eff.ivint.last$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTint,last)"
#> 
#> $thalf.eff.ivint.last$desc
#> [1] "Effective HL (IV, AUCint,last)"
#> 
#> $thalf.eff.ivint.last$formalsmap
#> $thalf.eff.ivint.last$formalsmap$mrt
#> [1] "mrt.ivint.last"
#> 
#> 
#> $thalf.eff.ivint.last$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.ivint.last$depends
#> [1] "mrt.ivint.last"
#> 
#> $thalf.eff.ivint.last$datatype
#> [1] "interval"
#> 
#> $thalf.eff.ivint.last$pptestcd_cdisc
#> [1] "EFFWLHL"
#> 
#> $thalf.eff.ivint.last$pptest_cdisc
#> [1] "Effective HL (IV, AUCint,last)"
#> 
#> $thalf.eff.ivint.last$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{int},\\text{last}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{int},\\text{last}}$"
#> 
#> $thalf.eff.ivint.last$formula_note
#> NULL
#> 
#> $thalf.eff.ivint.last$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.ivint.last$selection
#> list()
#> 
#> $thalf.eff.ivint.last$by_route
#> list()
#> 
#> 
#> $thalf.eff.ivint.all
#> $thalf.eff.ivint.all$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.ivint.all$unit_type
#> [1] "time"
#> 
#> $thalf.eff.ivint.all$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTint,all)"
#> 
#> $thalf.eff.ivint.all$desc
#> [1] "Effective HL (IV, AUCint,all)"
#> 
#> $thalf.eff.ivint.all$formalsmap
#> $thalf.eff.ivint.all$formalsmap$mrt
#> [1] "mrt.ivint.all"
#> 
#> 
#> $thalf.eff.ivint.all$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.ivint.all$depends
#> [1] "mrt.ivint.all"
#> 
#> $thalf.eff.ivint.all$datatype
#> [1] "interval"
#> 
#> $thalf.eff.ivint.all$pptestcd_cdisc
#> [1] "EFFWAHL"
#> 
#> $thalf.eff.ivint.all$pptest_cdisc
#> [1] "Effective HL (IV, AUCint,all)"
#> 
#> $thalf.eff.ivint.all$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{int},\\text{all}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{int},\\text{all}}$"
#> 
#> $thalf.eff.ivint.all$formula_note
#> NULL
#> 
#> $thalf.eff.ivint.all$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.ivint.all$selection
#> list()
#> 
#> $thalf.eff.ivint.all$by_route
#> list()
#> 
#> 
#> $kel.last
#> $kel.last$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.last$FUN_sparse
#> [1] NA
#> 
#> $kel.last$values
#> [1] FALSE  TRUE
#> 
#> $kel.last$unit_type
#> [1] "inverse_time"
#> 
#> $kel.last$pretty_name
#> [1] "Kel (based on AUClast)"
#> 
#> $kel.last$desc
#> [1] "Kel (AUClast)"
#> 
#> $kel.last$formalsmap
#> $kel.last$formalsmap$mrt
#> [1] "mrt.last"
#> 
#> 
#> $kel.last$formalsmap_sparse
#> list()
#> 
#> $kel.last$depends
#> [1] "mrt.last"
#> 
#> $kel.last$datatype
#> [1] "interval"
#> 
#> $kel.last$pptestcd_cdisc
#> [1] "KELLST"
#> 
#> $kel.last$pptest_cdisc
#> [1] "Kel (AUClast)"
#> 
#> $kel.last$formula
#> [1] "$k_{el,\\text{last}} = \\frac{1}{MRT_{\\text{last}}}$"
#> 
#> $kel.last$formula_note
#> NULL
#> 
#> $kel.last$tier
#> [1] "uncommon"
#> 
#> $kel.last$selection
#> list()
#> 
#> $kel.last$by_route
#> list()
#> 
#> 
#> $kel.all
#> $kel.all$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.all$FUN_sparse
#> [1] NA
#> 
#> $kel.all$values
#> [1] FALSE  TRUE
#> 
#> $kel.all$unit_type
#> [1] "inverse_time"
#> 
#> $kel.all$pretty_name
#> [1] "Kel (based on AUCall)"
#> 
#> $kel.all$desc
#> [1] "Kel (AUCall)"
#> 
#> $kel.all$formalsmap
#> $kel.all$formalsmap$mrt
#> [1] "mrt.all"
#> 
#> 
#> $kel.all$formalsmap_sparse
#> list()
#> 
#> $kel.all$depends
#> [1] "mrt.all"
#> 
#> $kel.all$datatype
#> [1] "interval"
#> 
#> $kel.all$pptestcd_cdisc
#> [1] "kel.all"
#> 
#> $kel.all$pptest_cdisc
#> [1] "Kel (AUCall)"
#> 
#> $kel.all$formula
#> [1] "$k_{el,\\text{all}} = \\frac{1}{MRT_{\\text{all}}}$"
#> 
#> $kel.all$formula_note
#> NULL
#> 
#> $kel.all$tier
#> [1] "uncommon"
#> 
#> $kel.all$selection
#> list()
#> 
#> $kel.all$by_route
#> list()
#> 
#> 
#> $kel.int.last
#> $kel.int.last$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.int.last$FUN_sparse
#> [1] NA
#> 
#> $kel.int.last$values
#> [1] FALSE  TRUE
#> 
#> $kel.int.last$unit_type
#> [1] "inverse_time"
#> 
#> $kel.int.last$pretty_name
#> [1] "Kel (based on AUCint,last)"
#> 
#> $kel.int.last$desc
#> [1] "Kel (AUCint,last)"
#> 
#> $kel.int.last$formalsmap
#> $kel.int.last$formalsmap$mrt
#> [1] "mrt.int.last"
#> 
#> 
#> $kel.int.last$formalsmap_sparse
#> list()
#> 
#> $kel.int.last$depends
#> [1] "mrt.int.last"
#> 
#> $kel.int.last$datatype
#> [1] "interval"
#> 
#> $kel.int.last$pptestcd_cdisc
#> [1] "KELIL"
#> 
#> $kel.int.last$pptest_cdisc
#> [1] "Kel (AUCint,last)"
#> 
#> $kel.int.last$formula
#> [1] "$k_{el,\\text{int},\\text{last}} = \\frac{1}{MRT_{\\text{int},\\text{last}}}$"
#> 
#> $kel.int.last$formula_note
#> NULL
#> 
#> $kel.int.last$tier
#> [1] "uncommon"
#> 
#> $kel.int.last$selection
#> list()
#> 
#> $kel.int.last$by_route
#> list()
#> 
#> 
#> $kel.int.all
#> $kel.int.all$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.int.all$FUN_sparse
#> [1] NA
#> 
#> $kel.int.all$values
#> [1] FALSE  TRUE
#> 
#> $kel.int.all$unit_type
#> [1] "inverse_time"
#> 
#> $kel.int.all$pretty_name
#> [1] "Kel (based on AUCint,all)"
#> 
#> $kel.int.all$desc
#> [1] "Kel (AUCint,all)"
#> 
#> $kel.int.all$formalsmap
#> $kel.int.all$formalsmap$mrt
#> [1] "mrt.int.all"
#> 
#> 
#> $kel.int.all$formalsmap_sparse
#> list()
#> 
#> $kel.int.all$depends
#> [1] "mrt.int.all"
#> 
#> $kel.int.all$datatype
#> [1] "interval"
#> 
#> $kel.int.all$pptestcd_cdisc
#> [1] "KELIA"
#> 
#> $kel.int.all$pptest_cdisc
#> [1] "Kel (AUCint,all)"
#> 
#> $kel.int.all$formula
#> [1] "$k_{el,\\text{int},\\text{all}} = \\frac{1}{MRT_{\\text{int},\\text{all}}}$"
#> 
#> $kel.int.all$formula_note
#> NULL
#> 
#> $kel.int.all$tier
#> [1] "uncommon"
#> 
#> $kel.int.all$selection
#> list()
#> 
#> $kel.int.all$by_route
#> list()
#> 
#> 
#> $kel.ivint.last
#> $kel.ivint.last$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $kel.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $kel.ivint.last$unit_type
#> [1] "inverse_time"
#> 
#> $kel.ivint.last$pretty_name
#> [1] "Kel (for IV dosing, based on AUCint,last)"
#> 
#> $kel.ivint.last$desc
#> [1] "Kel (IV, AUCint,last)"
#> 
#> $kel.ivint.last$formalsmap
#> $kel.ivint.last$formalsmap$mrt
#> [1] "mrt.ivint.last"
#> 
#> 
#> $kel.ivint.last$formalsmap_sparse
#> list()
#> 
#> $kel.ivint.last$depends
#> [1] "mrt.ivint.last"
#> 
#> $kel.ivint.last$datatype
#> [1] "interval"
#> 
#> $kel.ivint.last$pptestcd_cdisc
#> [1] "KELWL"
#> 
#> $kel.ivint.last$pptest_cdisc
#> [1] "Kel (IV, AUCint,last)"
#> 
#> $kel.ivint.last$formula
#> [1] "$k_{el,\\text{iv},\\text{int},\\text{last}} = \\frac{1}{MRT_{\\text{iv},\\text{int},\\text{last}}}$"
#> 
#> $kel.ivint.last$formula_note
#> NULL
#> 
#> $kel.ivint.last$tier
#> [1] "uncommon"
#> 
#> $kel.ivint.last$selection
#> list()
#> 
#> $kel.ivint.last$by_route
#> list()
#> 
#> 
#> $kel.ivint.all
#> $kel.ivint.all$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $kel.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $kel.ivint.all$unit_type
#> [1] "inverse_time"
#> 
#> $kel.ivint.all$pretty_name
#> [1] "Kel (for IV dosing, based on AUCint,all)"
#> 
#> $kel.ivint.all$desc
#> [1] "Kel (IV, AUCint,all)"
#> 
#> $kel.ivint.all$formalsmap
#> $kel.ivint.all$formalsmap$mrt
#> [1] "mrt.ivint.all"
#> 
#> 
#> $kel.ivint.all$formalsmap_sparse
#> list()
#> 
#> $kel.ivint.all$depends
#> [1] "mrt.ivint.all"
#> 
#> $kel.ivint.all$datatype
#> [1] "interval"
#> 
#> $kel.ivint.all$pptestcd_cdisc
#> [1] "KELWA"
#> 
#> $kel.ivint.all$pptest_cdisc
#> [1] "Kel (IV, AUCint,all)"
#> 
#> $kel.ivint.all$formula
#> [1] "$k_{el,\\text{iv},\\text{int},\\text{all}} = \\frac{1}{MRT_{\\text{iv},\\text{int},\\text{all}}}$"
#> 
#> $kel.ivint.all$formula_note
#> NULL
#> 
#> $kel.ivint.all$tier
#> [1] "uncommon"
#> 
#> $kel.ivint.all$selection
#> list()
#> 
#> $kel.ivint.all$by_route
#> list()
#> 
#> 
#> $cl.iv.last
#> $cl.iv.last$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.last$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.last$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.last$pretty_name
#> [1] "CL (for IV dosing, based on AUClast)"
#> 
#> $cl.iv.last$desc
#> [1] "CL (IV, AUClast)"
#> 
#> $cl.iv.last$formalsmap
#> $cl.iv.last$formalsmap$auc
#> [1] "aucivlast"
#> 
#> 
#> $cl.iv.last$formalsmap_sparse
#> list()
#> 
#> $cl.iv.last$depends
#> [1] "aucivlast"
#> 
#> $cl.iv.last$datatype
#> [1] "interval"
#> 
#> $cl.iv.last$pptestcd_cdisc
#> [1] "CLVL"
#> 
#> $cl.iv.last$pptest_cdisc
#> [1] "CL (IV, AUClast)"
#> 
#> $cl.iv.last$formula
#> [1] "$CL_{\\text{iv},\\text{last}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{last}}}$"
#> 
#> $cl.iv.last$formula_note
#> NULL
#> 
#> $cl.iv.last$tier
#> [1] "uncommon"
#> 
#> $cl.iv.last$selection
#> list()
#> 
#> $cl.iv.last$by_route
#> list()
#> 
#> 
#> $cl.iv.all
#> $cl.iv.all$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.all$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.all$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.all$pretty_name
#> [1] "CL (for IV dosing, based on AUCall)"
#> 
#> $cl.iv.all$desc
#> [1] "CL (IV, AUCall)"
#> 
#> $cl.iv.all$formalsmap
#> $cl.iv.all$formalsmap$auc
#> [1] "aucivall"
#> 
#> 
#> $cl.iv.all$formalsmap_sparse
#> list()
#> 
#> $cl.iv.all$depends
#> [1] "aucivall"
#> 
#> $cl.iv.all$datatype
#> [1] "interval"
#> 
#> $cl.iv.all$pptestcd_cdisc
#> [1] "CLVA"
#> 
#> $cl.iv.all$pptest_cdisc
#> [1] "CL (IV, AUCall)"
#> 
#> $cl.iv.all$formula
#> [1] "$CL_{\\text{iv},\\text{all}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{all}}}$"
#> 
#> $cl.iv.all$formula_note
#> NULL
#> 
#> $cl.iv.all$tier
#> [1] "uncommon"
#> 
#> $cl.iv.all$selection
#> list()
#> 
#> $cl.iv.all$by_route
#> list()
#> 
#> 
#> $cl.sparse.last
#> $cl.sparse.last$FUN
#> [1] NA
#> 
#> $cl.sparse.last$FUN_sparse
#> [1] "pk.calc.cl"
#> 
#> $cl.sparse.last$values
#> [1] FALSE  TRUE
#> 
#> $cl.sparse.last$unit_type
#> [1] "clearance"
#> 
#> $cl.sparse.last$pretty_name
#> [1] "CL (for sparse data, based on AUClast)"
#> 
#> $cl.sparse.last$desc
#> [1] "CL (sparse, AUClast)"
#> 
#> $cl.sparse.last$formalsmap
#> list()
#> 
#> $cl.sparse.last$formalsmap_sparse
#> $cl.sparse.last$formalsmap_sparse$auc
#> [1] "sparse_auclast"
#> 
#> 
#> $cl.sparse.last$depends
#> [1] "sparse_auclast"
#> 
#> $cl.sparse.last$datatype
#> [1] "interval"
#> 
#> $cl.sparse.last$pptestcd_cdisc
#> [1] "CLSL"
#> 
#> $cl.sparse.last$pptest_cdisc
#> [1] "CL (sparse, AUClast)"
#> 
#> $cl.sparse.last$formula
#> [1] "$CL_{\\text{sparse},\\text{last}} = \\frac{Dose}{AUC_{\\text{sparse},\\text{last}}}$"
#> 
#> $cl.sparse.last$formula_note
#> NULL
#> 
#> $cl.sparse.last$tier
#> [1] "uncommon"
#> 
#> $cl.sparse.last$selection
#> list()
#> 
#> $cl.sparse.last$by_route
#> list()
#> 
#> 
#> $f.last
#> $f.last$FUN
#> [1] "pk.calc.f"
#> 
#> $f.last$FUN_sparse
#> [1] NA
#> 
#> $f.last$values
#> [1] FALSE  TRUE
#> 
#> $f.last$unit_type
#> [1] "fraction"
#> 
#> $f.last$pretty_name
#> [1] "Bioavailability (based on AUClast)"
#> 
#> $f.last$desc
#> [1] "Bioavailability (AUClast)"
#> 
#> $f.last$formalsmap
#> $f.last$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.last$formalsmap$auc1
#> $param
#> [1] "auclast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.last$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.last$formalsmap$auc2
#> [1] "auclast"
#> 
#> 
#> $f.last$formalsmap_sparse
#> list()
#> 
#> $f.last$depends
#> [1] "totdose" "auclast"
#> 
#> $f.last$datatype
#> [1] "interval"
#> 
#> $f.last$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.last$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.last$formula
#> [1] "$F_{\\text{last}} = \\frac{AUC_{\\text{last},2} / Dose_2}{AUC_{\\text{last},1} / Dose_1}$"
#> 
#> $f.last$formula_note
#> NULL
#> 
#> $f.last$tier
#> [1] "uncommon"
#> 
#> $f.last$selection
#> $f.last$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.last$by_route
#> list()
#> 
#> 
#> $f.all
#> $f.all$FUN
#> [1] "pk.calc.f"
#> 
#> $f.all$FUN_sparse
#> [1] NA
#> 
#> $f.all$values
#> [1] FALSE  TRUE
#> 
#> $f.all$unit_type
#> [1] "fraction"
#> 
#> $f.all$pretty_name
#> [1] "Bioavailability (based on AUCall)"
#> 
#> $f.all$desc
#> [1] "Bioavailability (AUCall)"
#> 
#> $f.all$formalsmap
#> $f.all$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.all$formalsmap$auc1
#> $param
#> [1] "aucall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.all$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.all$formalsmap$auc2
#> [1] "aucall"
#> 
#> 
#> $f.all$formalsmap_sparse
#> list()
#> 
#> $f.all$depends
#> [1] "totdose" "aucall" 
#> 
#> $f.all$datatype
#> [1] "interval"
#> 
#> $f.all$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.all$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.all$formula
#> [1] "$F_{\\text{all}} = \\frac{AUC_{\\text{all},2} / Dose_2}{AUC_{\\text{all},1} / Dose_1}$"
#> 
#> $f.all$formula_note
#> NULL
#> 
#> $f.all$tier
#> [1] "uncommon"
#> 
#> $f.all$selection
#> $f.all$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.all$by_route
#> list()
#> 
#> 
#> $f.int.last
#> $f.int.last$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.last$FUN_sparse
#> [1] NA
#> 
#> $f.int.last$values
#> [1] FALSE  TRUE
#> 
#> $f.int.last$unit_type
#> [1] "fraction"
#> 
#> $f.int.last$pretty_name
#> [1] "Bioavailability (based on AUCint,last)"
#> 
#> $f.int.last$desc
#> [1] "Bioavailability (AUCint,last)"
#> 
#> $f.int.last$formalsmap
#> $f.int.last$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.last$formalsmap$auc1
#> $param
#> [1] "aucint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.last$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.last$formalsmap$auc2
#> [1] "aucint.last"
#> 
#> 
#> $f.int.last$formalsmap_sparse
#> list()
#> 
#> $f.int.last$depends
#> [1] "totdose"     "aucint.last"
#> 
#> $f.int.last$datatype
#> [1] "interval"
#> 
#> $f.int.last$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.last$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.last$formula
#> [1] "$F_{\\text{int},\\text{last}} = \\frac{AUC_{\\text{int},\\text{last},2} / Dose_2}{AUC_{\\text{int},\\text{last},1} / Dose_1}$"
#> 
#> $f.int.last$formula_note
#> NULL
#> 
#> $f.int.last$tier
#> [1] "uncommon"
#> 
#> $f.int.last$selection
#> $f.int.last$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.last$by_route
#> list()
#> 
#> 
#> $f.int.all
#> $f.int.all$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.all$FUN_sparse
#> [1] NA
#> 
#> $f.int.all$values
#> [1] FALSE  TRUE
#> 
#> $f.int.all$unit_type
#> [1] "fraction"
#> 
#> $f.int.all$pretty_name
#> [1] "Bioavailability (based on AUCint,all)"
#> 
#> $f.int.all$desc
#> [1] "Bioavailability (AUCint,all)"
#> 
#> $f.int.all$formalsmap
#> $f.int.all$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.all$formalsmap$auc1
#> $param
#> [1] "aucint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.all$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.all$formalsmap$auc2
#> [1] "aucint.all"
#> 
#> 
#> $f.int.all$formalsmap_sparse
#> list()
#> 
#> $f.int.all$depends
#> [1] "totdose"    "aucint.all"
#> 
#> $f.int.all$datatype
#> [1] "interval"
#> 
#> $f.int.all$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.all$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.all$formula
#> [1] "$F_{\\text{int},\\text{all}} = \\frac{AUC_{\\text{int},\\text{all},2} / Dose_2}{AUC_{\\text{int},\\text{all},1} / Dose_1}$"
#> 
#> $f.int.all$formula_note
#> NULL
#> 
#> $f.int.all$tier
#> [1] "uncommon"
#> 
#> $f.int.all$selection
#> $f.int.all$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.all$by_route
#> list()
#> 
#> 
#> $mrt.iv.last
#> $mrt.iv.last$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.last$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.last$unit_type
#> [1] "time"
#> 
#> $mrt.iv.last$pretty_name
#> [1] "MRT (for IV dosing, based on AUClast)"
#> 
#> $mrt.iv.last$desc
#> [1] "MRT (IV, AUClast)"
#> 
#> $mrt.iv.last$formalsmap
#> $mrt.iv.last$formalsmap$auc
#> [1] "auclast"
#> 
#> $mrt.iv.last$formalsmap$aumc
#> [1] "aumclast"
#> 
#> 
#> $mrt.iv.last$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.last$depends
#> [1] "auclast"  "aumclast"
#> 
#> $mrt.iv.last$datatype
#> [1] "interval"
#> 
#> $mrt.iv.last$pptestcd_cdisc
#> [1] "MRTIBLST"
#> 
#> $mrt.iv.last$pptest_cdisc
#> [1] "MRT Intravasc to Last Nonzero Conc"
#> 
#> $mrt.iv.last$formula
#> [1] "$MRT_{\\text{iv},\\text{last}} = \\frac{AUMC_{\\text{last}}}{AUC_{\\text{last}}} - \\text{MIT}$"
#> 
#> $mrt.iv.last$formula_note
#> NULL
#> 
#> $mrt.iv.last$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.last$selection
#> list()
#> 
#> $mrt.iv.last$by_route
#> $mrt.iv.last$by_route$iv_bolus
#> $mrt.iv.last$by_route$iv_bolus$formalsmap
#> $mrt.iv.last$by_route$iv_bolus$formalsmap$auc
#> [1] "aucivlast"
#> 
#> $mrt.iv.last$by_route$iv_bolus$formalsmap$aumc
#> [1] "aumcivlast"
#> 
#> 
#> $mrt.iv.last$by_route$iv_bolus$depends
#> [1] "aucivlast"  "aumcivlast"
#> 
#> 
#> 
#> 
#> $mrt.iv.all
#> $mrt.iv.all$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.all$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.all$unit_type
#> [1] "time"
#> 
#> $mrt.iv.all$pretty_name
#> [1] "MRT (for IV dosing, based on AUCall)"
#> 
#> $mrt.iv.all$desc
#> [1] "MRT (IV, AUCall)"
#> 
#> $mrt.iv.all$formalsmap
#> $mrt.iv.all$formalsmap$auc
#> [1] "aucivall"
#> 
#> $mrt.iv.all$formalsmap$aumc
#> [1] "aumcivall"
#> 
#> 
#> $mrt.iv.all$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.all$depends
#> [1] "aucivall"  "aumcivall"
#> 
#> $mrt.iv.all$datatype
#> [1] "interval"
#> 
#> $mrt.iv.all$pptestcd_cdisc
#> [1] "MRTVA"
#> 
#> $mrt.iv.all$pptest_cdisc
#> [1] "MRT (IV, AUCall)"
#> 
#> $mrt.iv.all$formula
#> [1] "$MRT_{\\text{iv},\\text{all}} = \\frac{AUMC_{\\text{iv},\\text{all}}}{AUC_{\\text{iv},\\text{all}}} - \\text{MIT}$"
#> 
#> $mrt.iv.all$formula_note
#> NULL
#> 
#> $mrt.iv.all$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.all$selection
#> list()
#> 
#> $mrt.iv.all$by_route
#> list()
#> 
#> 
#> $mrt.sparse.last
#> $mrt.sparse.last$FUN
#> [1] NA
#> 
#> $mrt.sparse.last$FUN_sparse
#> [1] "pk.calc.mrt"
#> 
#> $mrt.sparse.last$values
#> [1] FALSE  TRUE
#> 
#> $mrt.sparse.last$unit_type
#> [1] "time"
#> 
#> $mrt.sparse.last$pretty_name
#> [1] "MRT (for sparse data, based on AUClast)"
#> 
#> $mrt.sparse.last$desc
#> [1] "MRT (sparse, AUClast)"
#> 
#> $mrt.sparse.last$formalsmap
#> list()
#> 
#> $mrt.sparse.last$formalsmap_sparse
#> $mrt.sparse.last$formalsmap_sparse$auc
#> [1] "sparse_auclast"
#> 
#> $mrt.sparse.last$formalsmap_sparse$aumc
#> [1] "sparse_aumclast"
#> 
#> 
#> $mrt.sparse.last$depends
#> [1] "sparse_auclast"  "sparse_aumclast"
#> 
#> $mrt.sparse.last$datatype
#> [1] "interval"
#> 
#> $mrt.sparse.last$pptestcd_cdisc
#> [1] "MRTSL"
#> 
#> $mrt.sparse.last$pptest_cdisc
#> [1] "MRT (sparse, AUClast)"
#> 
#> $mrt.sparse.last$formula
#> [1] "$MRT_{\\text{sparse},\\text{last}} = \\frac{AUMC_{\\text{sparse},\\text{last}}}{AUC_{\\text{sparse},\\text{last}}}$"
#> 
#> $mrt.sparse.last$formula_note
#> NULL
#> 
#> $mrt.sparse.last$tier
#> [1] "uncommon"
#> 
#> $mrt.sparse.last$selection
#> list()
#> 
#> $mrt.sparse.last$by_route
#> list()
#> 
#> 
#> $vz.last
#> $vz.last$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.last$FUN_sparse
#> [1] NA
#> 
#> $vz.last$values
#> [1] FALSE  TRUE
#> 
#> $vz.last$unit_type
#> [1] "volume"
#> 
#> $vz.last$pretty_name
#> [1] "Vz (based on AUClast)"
#> 
#> $vz.last$desc
#> [1] "Vz (AUClast)"
#> 
#> $vz.last$formalsmap
#> $vz.last$formalsmap$cl
#> [1] "cl.last"
#> 
#> 
#> $vz.last$formalsmap_sparse
#> list()
#> 
#> $vz.last$depends
#> [1] "cl.last"  "lambda.z"
#> 
#> $vz.last$datatype
#> [1] "interval"
#> 
#> $vz.last$pptestcd_cdisc
#> [1] "vz.last"
#> 
#> $vz.last$pptest_cdisc
#> [1] "Vz (AUClast)"
#> 
#> $vz.last$formula
#> [1] "$V_{z,\\text{last}} = \\frac{CL_{\\text{last}}}{\\lambda_z}$"
#> 
#> $vz.last$formula_note
#> NULL
#> 
#> $vz.last$tier
#> [1] "uncommon"
#> 
#> $vz.last$selection
#> list()
#> 
#> $vz.last$by_route
#> list()
#> 
#> 
#> $vz.all
#> $vz.all$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.all$FUN_sparse
#> [1] NA
#> 
#> $vz.all$values
#> [1] FALSE  TRUE
#> 
#> $vz.all$unit_type
#> [1] "volume"
#> 
#> $vz.all$pretty_name
#> [1] "Vz (based on AUCall)"
#> 
#> $vz.all$desc
#> [1] "Vz (AUCall)"
#> 
#> $vz.all$formalsmap
#> $vz.all$formalsmap$cl
#> [1] "cl.all"
#> 
#> 
#> $vz.all$formalsmap_sparse
#> list()
#> 
#> $vz.all$depends
#> [1] "cl.all"   "lambda.z"
#> 
#> $vz.all$datatype
#> [1] "interval"
#> 
#> $vz.all$pptestcd_cdisc
#> [1] "vz.all"
#> 
#> $vz.all$pptest_cdisc
#> [1] "Vz (AUCall)"
#> 
#> $vz.all$formula
#> [1] "$V_{z,\\text{all}} = \\frac{CL_{\\text{all}}}{\\lambda_z}$"
#> 
#> $vz.all$formula_note
#> NULL
#> 
#> $vz.all$tier
#> [1] "uncommon"
#> 
#> $vz.all$selection
#> list()
#> 
#> $vz.all$by_route
#> list()
#> 
#> 
#> $vz.int.last
#> $vz.int.last$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.int.last$FUN_sparse
#> [1] NA
#> 
#> $vz.int.last$values
#> [1] FALSE  TRUE
#> 
#> $vz.int.last$unit_type
#> [1] "volume"
#> 
#> $vz.int.last$pretty_name
#> [1] "Vz (based on AUCint,last)"
#> 
#> $vz.int.last$desc
#> [1] "Vz (AUCint,last)"
#> 
#> $vz.int.last$formalsmap
#> $vz.int.last$formalsmap$cl
#> [1] "cl.int.last"
#> 
#> 
#> $vz.int.last$formalsmap_sparse
#> list()
#> 
#> $vz.int.last$depends
#> [1] "cl.int.last" "lambda.z"   
#> 
#> $vz.int.last$datatype
#> [1] "interval"
#> 
#> $vz.int.last$pptestcd_cdisc
#> [1] "VZIL"
#> 
#> $vz.int.last$pptest_cdisc
#> [1] "Vz (AUCint,last)"
#> 
#> $vz.int.last$formula
#> [1] "$V_{z,\\text{int},\\text{last}} = \\frac{CL_{\\text{int},\\text{last}}}{\\lambda_z}$"
#> 
#> $vz.int.last$formula_note
#> NULL
#> 
#> $vz.int.last$tier
#> [1] "uncommon"
#> 
#> $vz.int.last$selection
#> list()
#> 
#> $vz.int.last$by_route
#> list()
#> 
#> 
#> $vz.int.all
#> $vz.int.all$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.int.all$FUN_sparse
#> [1] NA
#> 
#> $vz.int.all$values
#> [1] FALSE  TRUE
#> 
#> $vz.int.all$unit_type
#> [1] "volume"
#> 
#> $vz.int.all$pretty_name
#> [1] "Vz (based on AUCint,all)"
#> 
#> $vz.int.all$desc
#> [1] "Vz (AUCint,all)"
#> 
#> $vz.int.all$formalsmap
#> $vz.int.all$formalsmap$cl
#> [1] "cl.int.all"
#> 
#> 
#> $vz.int.all$formalsmap_sparse
#> list()
#> 
#> $vz.int.all$depends
#> [1] "cl.int.all" "lambda.z"  
#> 
#> $vz.int.all$datatype
#> [1] "interval"
#> 
#> $vz.int.all$pptestcd_cdisc
#> [1] "VZIA"
#> 
#> $vz.int.all$pptest_cdisc
#> [1] "Vz (AUCint,all)"
#> 
#> $vz.int.all$formula
#> [1] "$V_{z,\\text{int},\\text{all}} = \\frac{CL_{\\text{int},\\text{all}}}{\\lambda_z}$"
#> 
#> $vz.int.all$formula_note
#> NULL
#> 
#> $vz.int.all$tier
#> [1] "uncommon"
#> 
#> $vz.int.all$selection
#> list()
#> 
#> $vz.int.all$by_route
#> list()
#> 
#> 
#> $vz.iv.last
#> $vz.iv.last$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.last$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.last$unit_type
#> [1] "volume"
#> 
#> $vz.iv.last$pretty_name
#> [1] "Vz (for IV dosing, based on AUClast)"
#> 
#> $vz.iv.last$desc
#> [1] "Vz (IV, AUClast)"
#> 
#> $vz.iv.last$formalsmap
#> $vz.iv.last$formalsmap$cl
#> [1] "cl.iv.last"
#> 
#> 
#> $vz.iv.last$formalsmap_sparse
#> list()
#> 
#> $vz.iv.last$depends
#> [1] "cl.iv.last" "lambda.z"  
#> 
#> $vz.iv.last$datatype
#> [1] "interval"
#> 
#> $vz.iv.last$pptestcd_cdisc
#> [1] "VZVL"
#> 
#> $vz.iv.last$pptest_cdisc
#> [1] "Vz (IV, AUClast)"
#> 
#> $vz.iv.last$formula
#> [1] "$V_{z,\\text{iv},\\text{last}} = \\frac{CL_{\\text{iv},\\text{last}}}{\\lambda_z}$"
#> 
#> $vz.iv.last$formula_note
#> NULL
#> 
#> $vz.iv.last$tier
#> [1] "uncommon"
#> 
#> $vz.iv.last$selection
#> list()
#> 
#> $vz.iv.last$by_route
#> list()
#> 
#> 
#> $vz.iv.all
#> $vz.iv.all$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.all$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.all$unit_type
#> [1] "volume"
#> 
#> $vz.iv.all$pretty_name
#> [1] "Vz (for IV dosing, based on AUCall)"
#> 
#> $vz.iv.all$desc
#> [1] "Vz (IV, AUCall)"
#> 
#> $vz.iv.all$formalsmap
#> $vz.iv.all$formalsmap$cl
#> [1] "cl.iv.all"
#> 
#> 
#> $vz.iv.all$formalsmap_sparse
#> list()
#> 
#> $vz.iv.all$depends
#> [1] "cl.iv.all" "lambda.z" 
#> 
#> $vz.iv.all$datatype
#> [1] "interval"
#> 
#> $vz.iv.all$pptestcd_cdisc
#> [1] "VZVA"
#> 
#> $vz.iv.all$pptest_cdisc
#> [1] "Vz (IV, AUCall)"
#> 
#> $vz.iv.all$formula
#> [1] "$V_{z,\\text{iv},\\text{all}} = \\frac{CL_{\\text{iv},\\text{all}}}{\\lambda_z}$"
#> 
#> $vz.iv.all$formula_note
#> NULL
#> 
#> $vz.iv.all$tier
#> [1] "uncommon"
#> 
#> $vz.iv.all$selection
#> list()
#> 
#> $vz.iv.all$by_route
#> list()
#> 
#> 
#> $vz.ivint.last
#> $vz.ivint.last$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $vz.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $vz.ivint.last$unit_type
#> [1] "volume"
#> 
#> $vz.ivint.last$pretty_name
#> [1] "Vz (for IV dosing, based on AUCint,last)"
#> 
#> $vz.ivint.last$desc
#> [1] "Vz (IV, AUCint,last)"
#> 
#> $vz.ivint.last$formalsmap
#> $vz.ivint.last$formalsmap$cl
#> [1] "cl.ivint.last"
#> 
#> 
#> $vz.ivint.last$formalsmap_sparse
#> list()
#> 
#> $vz.ivint.last$depends
#> [1] "cl.ivint.last" "lambda.z"     
#> 
#> $vz.ivint.last$datatype
#> [1] "interval"
#> 
#> $vz.ivint.last$pptestcd_cdisc
#> [1] "VZWL"
#> 
#> $vz.ivint.last$pptest_cdisc
#> [1] "Vz (IV, AUCint,last)"
#> 
#> $vz.ivint.last$formula
#> [1] "$V_{z,\\text{iv},\\text{int},\\text{last}} = \\frac{CL_{\\text{iv},\\text{int},\\text{last}}}{\\lambda_z}$"
#> 
#> $vz.ivint.last$formula_note
#> NULL
#> 
#> $vz.ivint.last$tier
#> [1] "uncommon"
#> 
#> $vz.ivint.last$selection
#> list()
#> 
#> $vz.ivint.last$by_route
#> list()
#> 
#> 
#> $vz.ivint.all
#> $vz.ivint.all$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $vz.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $vz.ivint.all$unit_type
#> [1] "volume"
#> 
#> $vz.ivint.all$pretty_name
#> [1] "Vz (for IV dosing, based on AUCint,all)"
#> 
#> $vz.ivint.all$desc
#> [1] "Vz (IV, AUCint,all)"
#> 
#> $vz.ivint.all$formalsmap
#> $vz.ivint.all$formalsmap$cl
#> [1] "cl.ivint.all"
#> 
#> 
#> $vz.ivint.all$formalsmap_sparse
#> list()
#> 
#> $vz.ivint.all$depends
#> [1] "cl.ivint.all" "lambda.z"    
#> 
#> $vz.ivint.all$datatype
#> [1] "interval"
#> 
#> $vz.ivint.all$pptestcd_cdisc
#> [1] "VZWA"
#> 
#> $vz.ivint.all$pptest_cdisc
#> [1] "Vz (IV, AUCint,all)"
#> 
#> $vz.ivint.all$formula
#> [1] "$V_{z,\\text{iv},\\text{int},\\text{all}} = \\frac{CL_{\\text{iv},\\text{int},\\text{all}}}{\\lambda_z}$"
#> 
#> $vz.ivint.all$formula_note
#> NULL
#> 
#> $vz.ivint.all$tier
#> [1] "uncommon"
#> 
#> $vz.ivint.all$selection
#> list()
#> 
#> $vz.ivint.all$by_route
#> list()
#> 
#> 
#> $vz.sparse.last
#> $vz.sparse.last$FUN
#> [1] NA
#> 
#> $vz.sparse.last$FUN_sparse
#> [1] "pk.calc.vz"
#> 
#> $vz.sparse.last$values
#> [1] FALSE  TRUE
#> 
#> $vz.sparse.last$unit_type
#> [1] "volume"
#> 
#> $vz.sparse.last$pretty_name
#> [1] "Vz (for sparse data, based on AUClast)"
#> 
#> $vz.sparse.last$desc
#> [1] "Vz (sparse, AUClast)"
#> 
#> $vz.sparse.last$formalsmap
#> list()
#> 
#> $vz.sparse.last$formalsmap_sparse
#> $vz.sparse.last$formalsmap_sparse$cl
#> [1] "cl.sparse.last"
#> 
#> 
#> $vz.sparse.last$depends
#> [1] "cl.sparse.last" "lambda.z"      
#> 
#> $vz.sparse.last$datatype
#> [1] "interval"
#> 
#> $vz.sparse.last$pptestcd_cdisc
#> [1] "VZSL"
#> 
#> $vz.sparse.last$pptest_cdisc
#> [1] "Vz (sparse, AUClast)"
#> 
#> $vz.sparse.last$formula
#> [1] "$V_{z,\\text{sparse},\\text{last}} = \\frac{CL_{\\text{sparse},\\text{last}}}{\\lambda_z}$"
#> 
#> $vz.sparse.last$formula_note
#> NULL
#> 
#> $vz.sparse.last$tier
#> [1] "uncommon"
#> 
#> $vz.sparse.last$selection
#> list()
#> 
#> $vz.sparse.last$by_route
#> list()
#> 
#> 
#> $vss.iv.last
#> $vss.iv.last$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.last$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.last$unit_type
#> [1] "volume"
#> 
#> $vss.iv.last$pretty_name
#> [1] "Vss (for IV dosing, based on AUClast)"
#> 
#> $vss.iv.last$desc
#> [1] "Vss (IV, AUClast)"
#> 
#> $vss.iv.last$formalsmap
#> $vss.iv.last$formalsmap$cl
#> [1] "cl.last"
#> 
#> $vss.iv.last$formalsmap$mrt
#> [1] "mrt.iv.last"
#> 
#> 
#> $vss.iv.last$formalsmap_sparse
#> list()
#> 
#> $vss.iv.last$depends
#> [1] "cl.last"     "mrt.iv.last"
#> 
#> $vss.iv.last$datatype
#> [1] "interval"
#> 
#> $vss.iv.last$pptestcd_cdisc
#> [1] "VSSIVLST"
#> 
#> $vss.iv.last$pptest_cdisc
#> [1] "Vss (IV, AUClast)"
#> 
#> $vss.iv.last$formula
#> [1] "$V_{ss,\\text{iv},\\text{last}} = CL_{\\text{last}} \\cdot MRT_{\\text{iv},\\text{last}}$"
#> 
#> $vss.iv.last$formula_note
#> NULL
#> 
#> $vss.iv.last$tier
#> [1] "uncommon"
#> 
#> $vss.iv.last$selection
#> list()
#> 
#> $vss.iv.last$by_route
#> $vss.iv.last$by_route$iv_bolus
#> $vss.iv.last$by_route$iv_bolus$formalsmap
#> $vss.iv.last$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.iv.last"
#> 
#> $vss.iv.last$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.iv.last"
#> 
#> 
#> $vss.iv.last$by_route$iv_bolus$depends
#> [1] "cl.iv.last"  "mrt.iv.last"
#> 
#> 
#> 
#> 
#> $vss.iv.all
#> $vss.iv.all$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.all$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.all$unit_type
#> [1] "volume"
#> 
#> $vss.iv.all$pretty_name
#> [1] "Vss (for IV dosing, based on AUCall)"
#> 
#> $vss.iv.all$desc
#> [1] "Vss (IV, AUCall)"
#> 
#> $vss.iv.all$formalsmap
#> $vss.iv.all$formalsmap$cl
#> [1] "cl.iv.all"
#> 
#> $vss.iv.all$formalsmap$mrt
#> [1] "mrt.iv.all"
#> 
#> 
#> $vss.iv.all$formalsmap_sparse
#> list()
#> 
#> $vss.iv.all$depends
#> [1] "cl.iv.all"  "mrt.iv.all"
#> 
#> $vss.iv.all$datatype
#> [1] "interval"
#> 
#> $vss.iv.all$pptestcd_cdisc
#> [1] "VSSVA"
#> 
#> $vss.iv.all$pptest_cdisc
#> [1] "Vss (IV, AUCall)"
#> 
#> $vss.iv.all$formula
#> [1] "$V_{ss,\\text{iv},\\text{all}} = CL_{\\text{iv},\\text{all}} \\cdot MRT_{\\text{iv},\\text{all}}$"
#> 
#> $vss.iv.all$formula_note
#> NULL
#> 
#> $vss.iv.all$tier
#> [1] "uncommon"
#> 
#> $vss.iv.all$selection
#> list()
#> 
#> $vss.iv.all$by_route
#> list()
#> 
#> 
#> $vss.sparse.last
#> $vss.sparse.last$FUN
#> [1] NA
#> 
#> $vss.sparse.last$FUN_sparse
#> [1] "pk.calc.vss"
#> 
#> $vss.sparse.last$values
#> [1] FALSE  TRUE
#> 
#> $vss.sparse.last$unit_type
#> [1] "volume"
#> 
#> $vss.sparse.last$pretty_name
#> [1] "Vss (for sparse data, based on AUClast)"
#> 
#> $vss.sparse.last$desc
#> [1] "Vss (sparse, AUClast)"
#> 
#> $vss.sparse.last$formalsmap
#> list()
#> 
#> $vss.sparse.last$formalsmap_sparse
#> $vss.sparse.last$formalsmap_sparse$cl
#> [1] "cl.sparse.last"
#> 
#> $vss.sparse.last$formalsmap_sparse$mrt
#> [1] "mrt.sparse.last"
#> 
#> 
#> $vss.sparse.last$depends
#> [1] "cl.sparse.last"  "mrt.sparse.last"
#> 
#> $vss.sparse.last$datatype
#> [1] "interval"
#> 
#> $vss.sparse.last$pptestcd_cdisc
#> [1] "VSSSL"
#> 
#> $vss.sparse.last$pptest_cdisc
#> [1] "Vss (sparse, AUClast)"
#> 
#> $vss.sparse.last$formula
#> [1] "$V_{ss,\\text{sparse},\\text{last}} = CL_{\\text{sparse},\\text{last}} \\cdot MRT_{\\text{sparse},\\text{last}}$"
#> 
#> $vss.sparse.last$formula_note
#> NULL
#> 
#> $vss.sparse.last$tier
#> [1] "uncommon"
#> 
#> $vss.sparse.last$selection
#> list()
#> 
#> $vss.sparse.last$by_route
#> list()
#> 
#> 
#> $cav.iv.last
#> $cav.iv.last$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.iv.last$FUN_sparse
#> [1] NA
#> 
#> $cav.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $cav.iv.last$unit_type
#> [1] "conc"
#> 
#> $cav.iv.last$pretty_name
#> [1] "Cav (for IV dosing, based on AUClast)"
#> 
#> $cav.iv.last$desc
#> [1] "Cav (IV, AUClast)"
#> 
#> $cav.iv.last$formalsmap
#> $cav.iv.last$formalsmap$auc
#> [1] "aucivlast"
#> 
#> 
#> $cav.iv.last$formalsmap_sparse
#> list()
#> 
#> $cav.iv.last$depends
#> [1] "aucivlast"
#> 
#> $cav.iv.last$datatype
#> [1] "interval"
#> 
#> $cav.iv.last$pptestcd_cdisc
#> [1] "CAVGIVL"
#> 
#> $cav.iv.last$pptest_cdisc
#> [1] "Cav (IV, AUClast)"
#> 
#> $cav.iv.last$formula
#> [1] "$C_{av,\\text{iv},\\text{last}} = \\frac{AUC_{\\text{iv},\\text{last}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.iv.last$formula_note
#> NULL
#> 
#> $cav.iv.last$tier
#> [1] "uncommon"
#> 
#> $cav.iv.last$selection
#> list()
#> 
#> $cav.iv.last$by_route
#> list()
#> 
#> 
#> $cav.iv.all
#> $cav.iv.all$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.iv.all$FUN_sparse
#> [1] NA
#> 
#> $cav.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $cav.iv.all$unit_type
#> [1] "conc"
#> 
#> $cav.iv.all$pretty_name
#> [1] "Cav (for IV dosing, based on AUCall)"
#> 
#> $cav.iv.all$desc
#> [1] "Cav (IV, AUCall)"
#> 
#> $cav.iv.all$formalsmap
#> $cav.iv.all$formalsmap$auc
#> [1] "aucivall"
#> 
#> 
#> $cav.iv.all$formalsmap_sparse
#> list()
#> 
#> $cav.iv.all$depends
#> [1] "aucivall"
#> 
#> $cav.iv.all$datatype
#> [1] "interval"
#> 
#> $cav.iv.all$pptestcd_cdisc
#> [1] "CAVGIVA"
#> 
#> $cav.iv.all$pptest_cdisc
#> [1] "Cav (IV, AUCall)"
#> 
#> $cav.iv.all$formula
#> [1] "$C_{av,\\text{iv},\\text{all}} = \\frac{AUC_{\\text{iv},\\text{all}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.iv.all$formula_note
#> NULL
#> 
#> $cav.iv.all$tier
#> [1] "uncommon"
#> 
#> $cav.iv.all$selection
#> list()
#> 
#> $cav.iv.all$by_route
#> list()
#> 
#> 
#> $aucinf.obs
#> $aucinf.obs$FUN
#> [1] "pk.calc.auc.inf.obs"
#> 
#> $aucinf.obs$FUN_sparse
#> [1] "pk.calc.aucinf.obs_sparse"
#> 
#> $aucinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.obs$unit_type
#> [1] "auc"
#> 
#> $aucinf.obs$pretty_name
#> [1] "AUCinf,obs"
#> 
#> $aucinf.obs$desc
#> [1] "AUC start to inf, obs Clast extrap"
#> 
#> $aucinf.obs$formalsmap
#> list()
#> 
#> $aucinf.obs$formalsmap_sparse
#> list()
#> 
#> $aucinf.obs$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aucinf.obs$datatype
#> [1] "interval"
#> 
#> $aucinf.obs$pptestcd_cdisc
#> [1] "AUCIFO"
#> 
#> $aucinf.obs$pptest_cdisc
#> [1] "AUC Infinity Obs"
#> 
#> $aucinf.obs$formula
#> [1] "$AUC_{\\infty,\\text{obs}} = AUC_{0-\\text{last}} + \\frac{C_{\\text{last,obs}}}{\\lambda_z}$"
#> 
#> $aucinf.obs$formula_note
#> NULL
#> 
#> $aucinf.obs$tier
#> [1] "common"
#> 
#> $aucinf.obs$selection
#> list()
#> 
#> $aucinf.obs$by_route
#> list()
#> 
#> 
#> $aucinf.obs_se
#> $aucinf.obs_se$FUN
#> [1] NA
#> 
#> $aucinf.obs_se$FUN_sparse
#> [1] NA
#> 
#> $aucinf.obs_se$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.obs_se$unit_type
#> [1] "auc"
#> 
#> $aucinf.obs_se$pretty_name
#> [1] "AUCinf,obs standard error"
#> 
#> $aucinf.obs_se$desc
#> [1] "SE of AUCinf,obs (sparse PK only)"
#> 
#> $aucinf.obs_se$formalsmap
#> list()
#> 
#> $aucinf.obs_se$formalsmap_sparse
#> list()
#> 
#> $aucinf.obs_se$depends
#> [1] "aucinf.obs"
#> 
#> $aucinf.obs_se$datatype
#> [1] "interval"
#> 
#> $aucinf.obs_se$pptestcd_cdisc
#> [1] "AUCIFOSE"
#> 
#> $aucinf.obs_se$pptest_cdisc
#> [1] "Sparse AUCinf obs standard error"
#> 
#> $aucinf.obs_se$formula
#> [1] "$SE(AUC_{\\infty,\\text{obs}}) = \\sqrt{\\sum_{i,j} g_i g_j \\hat{\\sigma}_{ij} r_{ij} / (r_i r_j)}$"
#> 
#> $aucinf.obs_se$formula_note
#> [1] "Weights g are the trapezoidal weights plus the extrapolation weight at tlast (Yuan 1993), with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\""
#> 
#> $aucinf.obs_se$tier
#> [1] "uncommon"
#> 
#> $aucinf.obs_se$selection
#> list()
#> 
#> $aucinf.obs_se$by_route
#> list()
#> 
#> 
#> $aucinf.obs_df
#> $aucinf.obs_df$FUN
#> [1] NA
#> 
#> $aucinf.obs_df$FUN_sparse
#> [1] NA
#> 
#> $aucinf.obs_df$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.obs_df$unit_type
#> [1] "count"
#> 
#> $aucinf.obs_df$pretty_name
#> [1] "AUCinf,obs degrees of freedom"
#> 
#> $aucinf.obs_df$desc
#> [1] "DF for AUCinf,obs (sparse PK only)"
#> 
#> $aucinf.obs_df$formalsmap
#> list()
#> 
#> $aucinf.obs_df$formalsmap_sparse
#> list()
#> 
#> $aucinf.obs_df$depends
#> [1] "aucinf.obs"
#> 
#> $aucinf.obs_df$datatype
#> [1] "interval"
#> 
#> $aucinf.obs_df$pptestcd_cdisc
#> [1] "AUCIFODF"
#> 
#> $aucinf.obs_df$pptest_cdisc
#> [1] "Sparse AUCinf obs degrees of freedom"
#> 
#> $aucinf.obs_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aucinf.obs_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aucinf.obs_df$tier
#> [1] "uncommon"
#> 
#> $aucinf.obs_df$selection
#> list()
#> 
#> $aucinf.obs_df$by_route
#> list()
#> 
#> 
#> $aucinf.pred
#> $aucinf.pred$FUN
#> [1] "pk.calc.auc.inf.pred"
#> 
#> $aucinf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.pred$unit_type
#> [1] "auc"
#> 
#> $aucinf.pred$pretty_name
#> [1] "AUCinf,pred"
#> 
#> $aucinf.pred$desc
#> [1] "AUC start to inf, pred Clast extrap"
#> 
#> $aucinf.pred$formalsmap
#> list()
#> 
#> $aucinf.pred$formalsmap_sparse
#> list()
#> 
#> $aucinf.pred$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aucinf.pred$datatype
#> [1] "interval"
#> 
#> $aucinf.pred$pptestcd_cdisc
#> [1] "AUCIFP"
#> 
#> $aucinf.pred$pptest_cdisc
#> [1] "AUC Infinity Pred"
#> 
#> $aucinf.pred$formula
#> [1] "$AUC_{\\infty,\\text{pred}} = AUC_{0-\\text{last}} + \\frac{C_{\\text{last,pred}}}{\\lambda_z}$"
#> 
#> $aucinf.pred$formula_note
#> NULL
#> 
#> $aucinf.pred$tier
#> [1] "uncommon"
#> 
#> $aucinf.pred$selection
#> list()
#> 
#> $aucinf.pred$by_route
#> list()
#> 
#> 
#> $aumcinf.obs
#> $aumcinf.obs$FUN
#> [1] "pk.calc.aumc.inf.obs"
#> 
#> $aumcinf.obs$FUN_sparse
#> [1] "pk.calc.aumcinf.obs_sparse"
#> 
#> $aumcinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.obs$unit_type
#> [1] "aumc"
#> 
#> $aumcinf.obs$pretty_name
#> [1] "AUMCinf,obs"
#> 
#> $aumcinf.obs$desc
#> [1] "AUMC start to inf, obs Clast extrap"
#> 
#> $aumcinf.obs$formalsmap
#> list()
#> 
#> $aumcinf.obs$formalsmap_sparse
#> list()
#> 
#> $aumcinf.obs$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aumcinf.obs$datatype
#> [1] "interval"
#> 
#> $aumcinf.obs$pptestcd_cdisc
#> [1] "AUMCIFO"
#> 
#> $aumcinf.obs$pptest_cdisc
#> [1] "AUMC Infinity Obs"
#> 
#> $aumcinf.obs$formula
#> [1] "$AUMC_{\\infty,\\text{obs}} = AUMC_{0-\\text{last}} + \\frac{C_{\\text{last,obs}} T_{\\text{last}}}{\\lambda_z} + \\frac{C_{\\text{last,obs}}}{\\lambda_z^2}$"
#> 
#> $aumcinf.obs$formula_note
#> NULL
#> 
#> $aumcinf.obs$tier
#> [1] "uncommon"
#> 
#> $aumcinf.obs$selection
#> list()
#> 
#> $aumcinf.obs$by_route
#> list()
#> 
#> 
#> $aumcinf.obs_se
#> $aumcinf.obs_se$FUN
#> [1] NA
#> 
#> $aumcinf.obs_se$FUN_sparse
#> [1] NA
#> 
#> $aumcinf.obs_se$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.obs_se$unit_type
#> [1] "aumc"
#> 
#> $aumcinf.obs_se$pretty_name
#> [1] "AUMCinf,obs standard error"
#> 
#> $aumcinf.obs_se$desc
#> [1] "SE of AUMCinf,obs (sparse PK only)"
#> 
#> $aumcinf.obs_se$formalsmap
#> list()
#> 
#> $aumcinf.obs_se$formalsmap_sparse
#> list()
#> 
#> $aumcinf.obs_se$depends
#> [1] "aumcinf.obs"
#> 
#> $aumcinf.obs_se$datatype
#> [1] "interval"
#> 
#> $aumcinf.obs_se$pptestcd_cdisc
#> [1] "AUMIFOSE"
#> 
#> $aumcinf.obs_se$pptest_cdisc
#> [1] "Sparse AUMCinf obs standard error"
#> 
#> $aumcinf.obs_se$formula
#> [1] "$SE(AUMC_{\\infty,\\text{obs}}) = \\sqrt{\\sum_{i,j} g_i g_j \\hat{\\sigma}^{m}_{ij} r_{ij} / (r_i r_j)}$"
#> 
#> $aumcinf.obs_se$formula_note
#> [1] "Weights g on the moment means are the trapezoidal weights plus the extrapolation weight at tlast, with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\""
#> 
#> $aumcinf.obs_se$tier
#> [1] "uncommon"
#> 
#> $aumcinf.obs_se$selection
#> list()
#> 
#> $aumcinf.obs_se$by_route
#> list()
#> 
#> 
#> $aumcinf.obs_df
#> $aumcinf.obs_df$FUN
#> [1] NA
#> 
#> $aumcinf.obs_df$FUN_sparse
#> [1] NA
#> 
#> $aumcinf.obs_df$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.obs_df$unit_type
#> [1] "count"
#> 
#> $aumcinf.obs_df$pretty_name
#> [1] "AUMCinf,obs degrees of freedom"
#> 
#> $aumcinf.obs_df$desc
#> [1] "DF for AUMCinf,obs (sparse PK only)"
#> 
#> $aumcinf.obs_df$formalsmap
#> list()
#> 
#> $aumcinf.obs_df$formalsmap_sparse
#> list()
#> 
#> $aumcinf.obs_df$depends
#> [1] "aumcinf.obs"
#> 
#> $aumcinf.obs_df$datatype
#> [1] "interval"
#> 
#> $aumcinf.obs_df$pptestcd_cdisc
#> [1] "AUMIFODF"
#> 
#> $aumcinf.obs_df$pptest_cdisc
#> [1] "Sparse AUMCinf obs degrees of freedom"
#> 
#> $aumcinf.obs_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumcinf.obs_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumcinf.obs_df$tier
#> [1] "uncommon"
#> 
#> $aumcinf.obs_df$selection
#> list()
#> 
#> $aumcinf.obs_df$by_route
#> list()
#> 
#> 
#> $aumcinf.pred
#> $aumcinf.pred$FUN
#> [1] "pk.calc.aumc.inf.pred"
#> 
#> $aumcinf.pred$FUN_sparse
#> [1] NA
#> 
#> $aumcinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.pred$unit_type
#> [1] "aumc"
#> 
#> $aumcinf.pred$pretty_name
#> [1] "AUMCinf,pred"
#> 
#> $aumcinf.pred$desc
#> [1] "AUMC start to inf, pred Clast extrap"
#> 
#> $aumcinf.pred$formalsmap
#> list()
#> 
#> $aumcinf.pred$formalsmap_sparse
#> list()
#> 
#> $aumcinf.pred$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aumcinf.pred$datatype
#> [1] "interval"
#> 
#> $aumcinf.pred$pptestcd_cdisc
#> [1] "AUMCIFP"
#> 
#> $aumcinf.pred$pptest_cdisc
#> [1] "AUMC Infinity Pred"
#> 
#> $aumcinf.pred$formula
#> [1] "$AUMC_{\\infty,\\text{pred}} = AUMC_{0-\\text{last}} + \\frac{C_{\\text{last,pred}} T_{\\text{last}}}{\\lambda_z} + \\frac{C_{\\text{last,pred}}}{\\lambda_z^2}$"
#> 
#> $aumcinf.pred$formula_note
#> NULL
#> 
#> $aumcinf.pred$tier
#> [1] "uncommon"
#> 
#> $aumcinf.pred$selection
#> list()
#> 
#> $aumcinf.pred$by_route
#> list()
#> 
#> 
#> $aucint.inf.obs
#> $aucint.inf.obs$FUN
#> [1] "pk.calc.aucint.inf.obs"
#> 
#> $aucint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucint.inf.obs$unit_type
#> [1] "auc"
#> 
#> $aucint.inf.obs$pretty_name
#> [1] "AUCint (based on AUCinf,obs extrapolation)"
#> 
#> $aucint.inf.obs$desc
#> [1] "AUC from T1 to T2 (AUCinf,obs extrap)"
#> 
#> $aucint.inf.obs$formalsmap
#> $aucint.inf.obs$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.inf.obs$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.inf.obs$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.inf.obs$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.inf.obs$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aucint.inf.obs$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aucint.inf.obs$datatype
#> [1] "interval"
#> 
#> $aucint.inf.obs$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucint.inf.obs$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucint.inf.obs$formula
#> [1] "$AUC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.inf.obs$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.inf.obs$tier
#> [1] "common"
#> 
#> $aucint.inf.obs$selection
#> list()
#> 
#> $aucint.inf.obs$by_route
#> list()
#> 
#> $aucint.inf.obs$historical_names
#> [1] "aucint.inf.obs.dose"
#> 
#> 
#> $aucint.inf.pred
#> $aucint.inf.pred$FUN
#> [1] "pk.calc.aucint.inf.pred"
#> 
#> $aucint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucint.inf.pred$unit_type
#> [1] "auc"
#> 
#> $aucint.inf.pred$pretty_name
#> [1] "AUCint (based on AUCinf,pred extrapolation)"
#> 
#> $aucint.inf.pred$desc
#> [1] "AUC from T1 to T2 (AUCinf,pred extrap)"
#> 
#> $aucint.inf.pred$formalsmap
#> $aucint.inf.pred$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.inf.pred$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.inf.pred$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.inf.pred$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.inf.pred$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aucint.inf.pred$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aucint.inf.pred$datatype
#> [1] "interval"
#> 
#> $aucint.inf.pred$pptestcd_cdisc
#> [1] "AUCINTIP"
#> 
#> $aucint.inf.pred$pptest_cdisc
#> [1] "AUCint (AUCinf,pred extrapolation)"
#> 
#> $aucint.inf.pred$formula
#> [1] "$AUC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.inf.pred$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aucint.inf.pred$selection
#> list()
#> 
#> $aucint.inf.pred$by_route
#> list()
#> 
#> $aucint.inf.pred$historical_names
#> [1] "aucint.inf.pred.dose"
#> 
#> 
#> $aumcint.inf.obs
#> $aumcint.inf.obs$FUN
#> [1] "pk.calc.aumcint.inf.obs"
#> 
#> $aumcint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aumcint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.inf.obs$unit_type
#> [1] "aumc"
#> 
#> $aumcint.inf.obs$pretty_name
#> [1] "AUMCint (based on AUMCinf,obs extrapolation)"
#> 
#> $aumcint.inf.obs$desc
#> [1] "AUMC from T1 to T2 (AUMCinf,obs extrap)"
#> 
#> $aumcint.inf.obs$formalsmap
#> $aumcint.inf.obs$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.inf.obs$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.inf.obs$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.inf.obs$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.inf.obs$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aumcint.inf.obs$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aumcint.inf.obs$datatype
#> [1] "interval"
#> 
#> $aumcint.inf.obs$pptestcd_cdisc
#> [1] "AUMCINTS"
#> 
#> $aumcint.inf.obs$pptest_cdisc
#> [1] "AUMCint (AUMCinf,obs extrapolation)"
#> 
#> $aumcint.inf.obs$formula
#> [1] "$AUMC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.inf.obs$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $aumcint.inf.obs$selection
#> list()
#> 
#> $aumcint.inf.obs$by_route
#> list()
#> 
#> $aumcint.inf.obs$historical_names
#> [1] "aumcint.inf.obs.dose"
#> 
#> 
#> $aumcint.inf.pred
#> $aumcint.inf.pred$FUN
#> [1] "pk.calc.aumcint.inf.pred"
#> 
#> $aumcint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aumcint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.inf.pred$unit_type
#> [1] "aumc"
#> 
#> $aumcint.inf.pred$pretty_name
#> [1] "AUMCint (based on AUMCinf,pred extrapolation)"
#> 
#> $aumcint.inf.pred$desc
#> [1] "AUMC from T1 to T2 (AUMCinf,pred extrap)"
#> 
#> $aumcint.inf.pred$formalsmap
#> $aumcint.inf.pred$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.inf.pred$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.inf.pred$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.inf.pred$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.inf.pred$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aumcint.inf.pred$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aumcint.inf.pred$datatype
#> [1] "interval"
#> 
#> $aumcint.inf.pred$pptestcd_cdisc
#> [1] "AUMCINTP"
#> 
#> $aumcint.inf.pred$pptest_cdisc
#> [1] "AUMCint (AUMCinf,pred extrapolation)"
#> 
#> $aumcint.inf.pred$formula
#> [1] "$AUMC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.inf.pred$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aumcint.inf.pred$selection
#> list()
#> 
#> $aumcint.inf.pred$by_route
#> list()
#> 
#> $aumcint.inf.pred$historical_names
#> [1] "aumcint.inf.pred.dose"
#> 
#> 
#> $aucivint.inf.obs
#> $aucivint.inf.obs$FUN
#> [1] "pk.calc.auciv.int"
#> 
#> $aucivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucivint.inf.obs$unit_type
#> [1] "auc"
#> 
#> $aucivint.inf.obs$pretty_name
#> [1] "AUCint,inf,obs (IV dosing)"
#> 
#> $aucivint.inf.obs$desc
#> [1] "AUCint,inf,obs, IV back-extrap C0"
#> 
#> $aucivint.inf.obs$formalsmap
#> $aucivint.inf.obs$formalsmap$auc
#> [1] "aucint.inf.obs"
#> 
#> $aucivint.inf.obs$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucivint.inf.obs$formalsmap$time
#> [1] "time.group"
#> 
#> $aucivint.inf.obs$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucivint.inf.obs$formalsmap$route
#> [1] "route.group"
#> 
#> $aucivint.inf.obs$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aucivint.inf.obs$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aucivint.inf.obs$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> $aucivint.inf.obs$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aucivint.inf.obs$formalsmap$lambda.z
#> [1] "lambda.z"
#> 
#> $aucivint.inf.obs$formalsmap$clast
#> [1] "clast.obs"
#> 
#> 
#> $aucivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aucivint.inf.obs$depends
#> [1] "aucint.inf.obs"
#> 
#> $aucivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $aucivint.inf.obs$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucivint.inf.obs$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucivint.inf.obs$formula
#> [1] "$AUC_{\\text{iv,int,}\\infty\\text{,obs}} = AUC_{\\text{int,}\\infty\\text{,obs}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)$"
#> 
#> $aucivint.inf.obs$formula_note
#> NULL
#> 
#> $aucivint.inf.obs$tier
#> [1] "common"
#> 
#> $aucivint.inf.obs$selection
#> $aucivint.inf.obs$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aucivint.inf.obs$by_route
#> list()
#> 
#> 
#> $aucivint.inf.pred
#> $aucivint.inf.pred$FUN
#> [1] "pk.calc.auciv.int"
#> 
#> $aucivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucivint.inf.pred$unit_type
#> [1] "auc"
#> 
#> $aucivint.inf.pred$pretty_name
#> [1] "AUCint,inf,pred (IV dosing)"
#> 
#> $aucivint.inf.pred$desc
#> [1] "AUCint,inf,pred, IV back-extrap C0"
#> 
#> $aucivint.inf.pred$formalsmap
#> $aucivint.inf.pred$formalsmap$auc
#> [1] "aucint.inf.pred"
#> 
#> $aucivint.inf.pred$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucivint.inf.pred$formalsmap$time
#> [1] "time.group"
#> 
#> $aucivint.inf.pred$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucivint.inf.pred$formalsmap$route
#> [1] "route.group"
#> 
#> $aucivint.inf.pred$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aucivint.inf.pred$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aucivint.inf.pred$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> $aucivint.inf.pred$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aucivint.inf.pred$formalsmap$lambda.z
#> [1] "lambda.z"
#> 
#> $aucivint.inf.pred$formalsmap$clast
#> [1] "clast.pred"
#> 
#> 
#> $aucivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aucivint.inf.pred$depends
#> [1] "aucint.inf.pred"
#> 
#> $aucivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $aucivint.inf.pred$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucivint.inf.pred$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucivint.inf.pred$formula
#> [1] "$AUC_{\\text{iv,int,}\\infty\\text{,pred}} = AUC_{\\text{int,}\\infty\\text{,pred}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)$"
#> 
#> $aucivint.inf.pred$formula_note
#> NULL
#> 
#> $aucivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aucivint.inf.pred$selection
#> $aucivint.inf.pred$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aucivint.inf.pred$by_route
#> list()
#> 
#> 
#> $aucivinf.obs
#> $aucivinf.obs$FUN
#> [1] "pk.calc.auciv"
#> 
#> $aucivinf.obs$FUN_sparse
#> [1] "pk.calc.aucivinf.obs_sparse"
#> 
#> $aucivinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucivinf.obs$unit_type
#> [1] "auc"
#> 
#> $aucivinf.obs$pretty_name
#> [1] "AUCinf,obs (IV dosing)"
#> 
#> $aucivinf.obs$desc
#> [1] "AUCinf,obs, IV back-extrap C0"
#> 
#> $aucivinf.obs$formalsmap
#> $aucivinf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $aucivinf.obs$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aucivinf.obs$formalsmap$clast
#> [1] "clast.obs"
#> 
#> 
#> $aucivinf.obs$formalsmap_sparse
#> list()
#> 
#> $aucivinf.obs$depends
#> [1] "aucinf.obs" "c0"         "lambda.z"   "clast.obs" 
#> 
#> $aucivinf.obs$datatype
#> [1] "interval"
#> 
#> $aucivinf.obs$pptestcd_cdisc
#> [1] "AUCIFO"
#> 
#> $aucivinf.obs$pptest_cdisc
#> [1] "AUC Infinity Obs"
#> 
#> $aucivinf.obs$formula
#> [1] "$AUC_{\\text{iv,}\\infty\\text{,obs}} = AUC_{\\infty,\\text{obs}} + AUC(C_0, t_1) - AUC(C(0), t_1)$"
#> 
#> $aucivinf.obs$formula_note
#> NULL
#> 
#> $aucivinf.obs$tier
#> [1] "common"
#> 
#> $aucivinf.obs$selection
#> list()
#> 
#> $aucivinf.obs$by_route
#> list()
#> 
#> 
#> $aucivinf.obs_se
#> $aucivinf.obs_se$FUN
#> [1] NA
#> 
#> $aucivinf.obs_se$FUN_sparse
#> [1] NA
#> 
#> $aucivinf.obs_se$values
#> [1] FALSE  TRUE
#> 
#> $aucivinf.obs_se$unit_type
#> [1] "auc"
#> 
#> $aucivinf.obs_se$pretty_name
#> [1] "AUCinf,obs (IV dosing) standard error"
#> 
#> $aucivinf.obs_se$desc
#> [1] "SE of AUCinf,obs IV (sparse PK only)"
#> 
#> $aucivinf.obs_se$formalsmap
#> list()
#> 
#> $aucivinf.obs_se$formalsmap_sparse
#> list()
#> 
#> $aucivinf.obs_se$depends
#> [1] "aucivinf.obs"
#> 
#> $aucivinf.obs_se$datatype
#> [1] "interval"
#> 
#> $aucivinf.obs_se$pptestcd_cdisc
#> [1] "AUCIVISE"
#> 
#> $aucivinf.obs_se$pptest_cdisc
#> [1] "Sparse AUCinf obs IV standard error"
#> 
#> $aucivinf.obs_se$formula
#> NULL
#> 
#> $aucivinf.obs_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0, the extrapolation weight at tlast, and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\""
#> 
#> $aucivinf.obs_se$tier
#> [1] "uncommon"
#> 
#> $aucivinf.obs_se$selection
#> list()
#> 
#> $aucivinf.obs_se$by_route
#> list()
#> 
#> 
#> $aucivinf.obs_df
#> $aucivinf.obs_df$FUN
#> [1] NA
#> 
#> $aucivinf.obs_df$FUN_sparse
#> [1] NA
#> 
#> $aucivinf.obs_df$values
#> [1] FALSE  TRUE
#> 
#> $aucivinf.obs_df$unit_type
#> [1] "count"
#> 
#> $aucivinf.obs_df$pretty_name
#> [1] "AUCinf,obs (IV dosing) degrees of freedom"
#> 
#> $aucivinf.obs_df$desc
#> [1] "DF for AUCinf,obs IV (sparse PK only)"
#> 
#> $aucivinf.obs_df$formalsmap
#> list()
#> 
#> $aucivinf.obs_df$formalsmap_sparse
#> list()
#> 
#> $aucivinf.obs_df$depends
#> [1] "aucivinf.obs"
#> 
#> $aucivinf.obs_df$datatype
#> [1] "interval"
#> 
#> $aucivinf.obs_df$pptestcd_cdisc
#> [1] "AUCIVIDF"
#> 
#> $aucivinf.obs_df$pptest_cdisc
#> [1] "Sparse AUCinf obs IV degrees of freedom"
#> 
#> $aucivinf.obs_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aucivinf.obs_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aucivinf.obs_df$tier
#> [1] "uncommon"
#> 
#> $aucivinf.obs_df$selection
#> list()
#> 
#> $aucivinf.obs_df$by_route
#> list()
#> 
#> 
#> $aucivinf.pred
#> $aucivinf.pred$FUN
#> [1] "pk.calc.auciv"
#> 
#> $aucivinf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucivinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucivinf.pred$unit_type
#> [1] "auc"
#> 
#> $aucivinf.pred$pretty_name
#> [1] "AUCinf,pred (IV dosing)"
#> 
#> $aucivinf.pred$desc
#> [1] "AUCinf,pred, IV back-extrap C0"
#> 
#> $aucivinf.pred$formalsmap
#> $aucivinf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $aucivinf.pred$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aucivinf.pred$formalsmap$clast
#> [1] "clast.pred"
#> 
#> 
#> $aucivinf.pred$formalsmap_sparse
#> list()
#> 
#> $aucivinf.pred$depends
#> [1] "aucinf.pred" "c0"          "lambda.z"    "clast.pred" 
#> 
#> $aucivinf.pred$datatype
#> [1] "interval"
#> 
#> $aucivinf.pred$pptestcd_cdisc
#> [1] "AUCIFP"
#> 
#> $aucivinf.pred$pptest_cdisc
#> [1] "AUC Infinity Pred"
#> 
#> $aucivinf.pred$formula
#> [1] "$AUC_{\\text{iv,}\\infty\\text{,pred}} = AUC_{\\infty,\\text{pred}} + AUC(C_0, t_1) - AUC(C(0), t_1)$"
#> 
#> $aucivinf.pred$formula_note
#> NULL
#> 
#> $aucivinf.pred$tier
#> [1] "uncommon"
#> 
#> $aucivinf.pred$selection
#> list()
#> 
#> $aucivinf.pred$by_route
#> list()
#> 
#> 
#> $aucivpbext.inf.obs
#> $aucivpbext.inf.obs$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.inf.obs$unit_type
#> [1] "%"
#> 
#> $aucivpbext.inf.obs$pretty_name
#> [1] "AUCbext (based on AUCinf,obs)"
#> 
#> $aucivpbext.inf.obs$desc
#> [1] "Back-extrap %, IV, AUCinf,obs"
#> 
#> $aucivpbext.inf.obs$formalsmap
#> $aucivpbext.inf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $aucivpbext.inf.obs$formalsmap$auciv
#> [1] "aucivinf.obs"
#> 
#> 
#> $aucivpbext.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.inf.obs$depends
#> [1] "aucinf.obs"   "aucivinf.obs"
#> 
#> $aucivpbext.inf.obs$datatype
#> [1] "interval"
#> 
#> $aucivpbext.inf.obs$pptestcd_cdisc
#> [1] "AUCPBEO"
#> 
#> $aucivpbext.inf.obs$pptest_cdisc
#> [1] "AUC %Back Extrapolation Obs"
#> 
#> $aucivpbext.inf.obs$formula
#> [1] "$\\%AUC_{\\text{bext,}\\infty\\text{,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{obs}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}\\right)$"
#> 
#> $aucivpbext.inf.obs$formula_note
#> NULL
#> 
#> $aucivpbext.inf.obs$tier
#> [1] "common"
#> 
#> $aucivpbext.inf.obs$selection
#> list()
#> 
#> $aucivpbext.inf.obs$by_route
#> list()
#> 
#> $aucivpbext.inf.obs$historical_names
#> [1] "aucivpbextinf.obs"
#> 
#> 
#> $aucivpbext.inf.pred
#> $aucivpbext.inf.pred$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbext.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucivpbext.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbext.inf.pred$unit_type
#> [1] "%"
#> 
#> $aucivpbext.inf.pred$pretty_name
#> [1] "AUCbext (based on AUCinf,pred)"
#> 
#> $aucivpbext.inf.pred$desc
#> [1] "Back-extrap %, IV, AUCinf,pred"
#> 
#> $aucivpbext.inf.pred$formalsmap
#> $aucivpbext.inf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $aucivpbext.inf.pred$formalsmap$auciv
#> [1] "aucivinf.pred"
#> 
#> 
#> $aucivpbext.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aucivpbext.inf.pred$depends
#> [1] "aucinf.pred"   "aucivinf.pred"
#> 
#> $aucivpbext.inf.pred$datatype
#> [1] "interval"
#> 
#> $aucivpbext.inf.pred$pptestcd_cdisc
#> [1] "AUCPBEP"
#> 
#> $aucivpbext.inf.pred$pptest_cdisc
#> [1] "AUC %Back Extrapolation Pred"
#> 
#> $aucivpbext.inf.pred$formula
#> [1] "$\\%AUC_{\\text{bext,}\\infty\\text{,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{pred}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}\\right)$"
#> 
#> $aucivpbext.inf.pred$formula_note
#> NULL
#> 
#> $aucivpbext.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aucivpbext.inf.pred$selection
#> list()
#> 
#> $aucivpbext.inf.pred$by_route
#> list()
#> 
#> $aucivpbext.inf.pred$historical_names
#> [1] "aucivpbextinf.pred"
#> 
#> 
#> $aumcivint.inf.pred
#> $aumcivint.inf.pred$FUN
#> [1] "pk.calc.aumciv.int"
#> 
#> $aumcivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aumcivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aumcivint.inf.pred$unit_type
#> [1] "aumc"
#> 
#> $aumcivint.inf.pred$pretty_name
#> [1] "AUMCint,inf,pred (IV dosing)"
#> 
#> $aumcivint.inf.pred$desc
#> [1] "AUMCint,inf,pred, IV back-extrap C0"
#> 
#> $aumcivint.inf.pred$formalsmap
#> $aumcivint.inf.pred$formalsmap$aumc
#> [1] "aumcint.inf.pred"
#> 
#> $aumcivint.inf.pred$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcivint.inf.pred$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcivint.inf.pred$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcivint.inf.pred$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcivint.inf.pred$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aumcivint.inf.pred$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aumcivint.inf.pred$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> $aumcivint.inf.pred$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aumcivint.inf.pred$formalsmap$lambda.z
#> [1] "lambda.z"
#> 
#> $aumcivint.inf.pred$formalsmap$clast
#> [1] "clast.pred"
#> 
#> 
#> $aumcivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aumcivint.inf.pred$depends
#> [1] "aumcint.inf.pred"
#> 
#> $aumcivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $aumcivint.inf.pred$pptestcd_cdisc
#> [1] "AUMIVIIP"
#> 
#> $aumcivint.inf.pred$pptest_cdisc
#> [1] "AUMCint,inf,pred (IV dosing)"
#> 
#> $aumcivint.inf.pred$formula
#> NULL
#> 
#> $aumcivint.inf.pred$formula_note
#> NULL
#> 
#> $aumcivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aumcivint.inf.pred$selection
#> $aumcivint.inf.pred$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aumcivint.inf.pred$by_route
#> list()
#> 
#> 
#> $aumcivint.inf.obs
#> $aumcivint.inf.obs$FUN
#> [1] "pk.calc.aumciv.int"
#> 
#> $aumcivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aumcivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aumcivint.inf.obs$unit_type
#> [1] "aumc"
#> 
#> $aumcivint.inf.obs$pretty_name
#> [1] "AUMCint,inf,obs (IV dosing)"
#> 
#> $aumcivint.inf.obs$desc
#> [1] "AUMCint,inf,obs, IV back-extrap C0"
#> 
#> $aumcivint.inf.obs$formalsmap
#> $aumcivint.inf.obs$formalsmap$aumc
#> [1] "aumcint.inf.obs"
#> 
#> $aumcivint.inf.obs$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcivint.inf.obs$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcivint.inf.obs$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcivint.inf.obs$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcivint.inf.obs$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> $aumcivint.inf.obs$formalsmap$conc.measured
#> [1] "conc.group.measured"
#> 
#> $aumcivint.inf.obs$formalsmap$time.measured
#> [1] "time.group.measured"
#> 
#> $aumcivint.inf.obs$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aumcivint.inf.obs$formalsmap$lambda.z
#> [1] "lambda.z"
#> 
#> $aumcivint.inf.obs$formalsmap$clast
#> [1] "clast.obs"
#> 
#> 
#> $aumcivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aumcivint.inf.obs$depends
#> [1] "aumcint.inf.obs"
#> 
#> $aumcivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $aumcivint.inf.obs$pptestcd_cdisc
#> [1] "AUMIVIIO"
#> 
#> $aumcivint.inf.obs$pptest_cdisc
#> [1] "AUMCint,inf,obs (IV dosing)"
#> 
#> $aumcivint.inf.obs$formula
#> NULL
#> 
#> $aumcivint.inf.obs$formula_note
#> NULL
#> 
#> $aumcivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $aumcivint.inf.obs$selection
#> $aumcivint.inf.obs$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $aumcivint.inf.obs$by_route
#> list()
#> 
#> 
#> $aumcivinf.obs
#> $aumcivinf.obs$FUN
#> [1] "pk.calc.aumciv"
#> 
#> $aumcivinf.obs$FUN_sparse
#> [1] "pk.calc.aumcivinf.obs_sparse"
#> 
#> $aumcivinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aumcivinf.obs$unit_type
#> [1] "aumc"
#> 
#> $aumcivinf.obs$pretty_name
#> [1] "AUMCinf,obs (IV dosing)"
#> 
#> $aumcivinf.obs$desc
#> [1] "AUMCinf,obs, IV back-extrap C0"
#> 
#> $aumcivinf.obs$formalsmap
#> $aumcivinf.obs$formalsmap$aumc
#> [1] "aumcinf.obs"
#> 
#> $aumcivinf.obs$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aumcivinf.obs$formalsmap$clast
#> [1] "clast.obs"
#> 
#> 
#> $aumcivinf.obs$formalsmap_sparse
#> list()
#> 
#> $aumcivinf.obs$depends
#> [1] "aumcinf.obs" "c0"          "lambda.z"    "clast.obs"  
#> 
#> $aumcivinf.obs$datatype
#> [1] "interval"
#> 
#> $aumcivinf.obs$pptestcd_cdisc
#> [1] "AUMCIFO"
#> 
#> $aumcivinf.obs$pptest_cdisc
#> [1] "AUMC Infinity Obs"
#> 
#> $aumcivinf.obs$formula
#> NULL
#> 
#> $aumcivinf.obs$formula_note
#> NULL
#> 
#> $aumcivinf.obs$tier
#> [1] "uncommon"
#> 
#> $aumcivinf.obs$selection
#> list()
#> 
#> $aumcivinf.obs$by_route
#> list()
#> 
#> 
#> $aumcivinf.obs_se
#> $aumcivinf.obs_se$FUN
#> [1] NA
#> 
#> $aumcivinf.obs_se$FUN_sparse
#> [1] NA
#> 
#> $aumcivinf.obs_se$values
#> [1] FALSE  TRUE
#> 
#> $aumcivinf.obs_se$unit_type
#> [1] "aumc"
#> 
#> $aumcivinf.obs_se$pretty_name
#> [1] "AUMCinf,obs (IV dosing) standard error"
#> 
#> $aumcivinf.obs_se$desc
#> [1] "SE of AUMCinf,obs IV (sparse PK only)"
#> 
#> $aumcivinf.obs_se$formalsmap
#> list()
#> 
#> $aumcivinf.obs_se$formalsmap_sparse
#> list()
#> 
#> $aumcivinf.obs_se$depends
#> [1] "aumcivinf.obs"
#> 
#> $aumcivinf.obs_se$datatype
#> [1] "interval"
#> 
#> $aumcivinf.obs_se$pptestcd_cdisc
#> [1] "AUMIVISE"
#> 
#> $aumcivinf.obs_se$pptest_cdisc
#> [1] "Sparse AUMCinf obs IV standard error"
#> 
#> $aumcivinf.obs_se$formula
#> NULL
#> 
#> $aumcivinf.obs_se$formula_note
#> [1] "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule), plus the extrapolation weight at tlast and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\""
#> 
#> $aumcivinf.obs_se$tier
#> [1] "uncommon"
#> 
#> $aumcivinf.obs_se$selection
#> list()
#> 
#> $aumcivinf.obs_se$by_route
#> list()
#> 
#> 
#> $aumcivinf.obs_df
#> $aumcivinf.obs_df$FUN
#> [1] NA
#> 
#> $aumcivinf.obs_df$FUN_sparse
#> [1] NA
#> 
#> $aumcivinf.obs_df$values
#> [1] FALSE  TRUE
#> 
#> $aumcivinf.obs_df$unit_type
#> [1] "count"
#> 
#> $aumcivinf.obs_df$pretty_name
#> [1] "AUMCinf,obs (IV dosing) degrees of freedom"
#> 
#> $aumcivinf.obs_df$desc
#> [1] "DF for AUMCinf,obs IV (sparse PK only)"
#> 
#> $aumcivinf.obs_df$formalsmap
#> list()
#> 
#> $aumcivinf.obs_df$formalsmap_sparse
#> list()
#> 
#> $aumcivinf.obs_df$depends
#> [1] "aumcivinf.obs"
#> 
#> $aumcivinf.obs_df$datatype
#> [1] "interval"
#> 
#> $aumcivinf.obs_df$pptestcd_cdisc
#> [1] "AUMIVIDF"
#> 
#> $aumcivinf.obs_df$pptest_cdisc
#> [1] "Sparse AUMCinf obs IV degrees of freedom"
#> 
#> $aumcivinf.obs_df$formula
#> [1] "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
#> 
#> $aumcivinf.obs_df$formula_note
#> [1] "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)"
#> 
#> $aumcivinf.obs_df$tier
#> [1] "uncommon"
#> 
#> $aumcivinf.obs_df$selection
#> list()
#> 
#> $aumcivinf.obs_df$by_route
#> list()
#> 
#> 
#> $aumcivinf.pred
#> $aumcivinf.pred$FUN
#> [1] "pk.calc.aumciv"
#> 
#> $aumcivinf.pred$FUN_sparse
#> [1] NA
#> 
#> $aumcivinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aumcivinf.pred$unit_type
#> [1] "aumc"
#> 
#> $aumcivinf.pred$pretty_name
#> [1] "AUMCinf,pred (IV dosing)"
#> 
#> $aumcivinf.pred$desc
#> [1] "AUMCinf,pred, IV back-extrap C0"
#> 
#> $aumcivinf.pred$formalsmap
#> $aumcivinf.pred$formalsmap$aumc
#> [1] "aumcinf.pred"
#> 
#> $aumcivinf.pred$formalsmap$auc.type
#> [1] "AUCinf"
#> 
#> $aumcivinf.pred$formalsmap$clast
#> [1] "clast.pred"
#> 
#> 
#> $aumcivinf.pred$formalsmap_sparse
#> list()
#> 
#> $aumcivinf.pred$depends
#> [1] "aumcinf.pred" "c0"           "lambda.z"     "clast.pred"  
#> 
#> $aumcivinf.pred$datatype
#> [1] "interval"
#> 
#> $aumcivinf.pred$pptestcd_cdisc
#> [1] "AUMCIFP"
#> 
#> $aumcivinf.pred$pptest_cdisc
#> [1] "AUMC Infinity Pred"
#> 
#> $aumcivinf.pred$formula
#> NULL
#> 
#> $aumcivinf.pred$formula_note
#> NULL
#> 
#> $aumcivinf.pred$tier
#> [1] "uncommon"
#> 
#> $aumcivinf.pred$selection
#> list()
#> 
#> $aumcivinf.pred$by_route
#> list()
#> 
#> 
#> $thalf.eff.iv.last
#> $thalf.eff.iv.last$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.last$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.last$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.last$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTlast)"
#> 
#> $thalf.eff.iv.last$desc
#> [1] "Effective HL (IV, AUClast)"
#> 
#> $thalf.eff.iv.last$formalsmap
#> $thalf.eff.iv.last$formalsmap$mrt
#> [1] "mrt.iv.last"
#> 
#> 
#> $thalf.eff.iv.last$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.last$depends
#> [1] "mrt.iv.last"
#> 
#> $thalf.eff.iv.last$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.last$pptestcd_cdisc
#> [1] "EFFIVLHL"
#> 
#> $thalf.eff.iv.last$pptest_cdisc
#> [1] "Effective HL (IV, AUClast)"
#> 
#> $thalf.eff.iv.last$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{last}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{last}}$"
#> 
#> $thalf.eff.iv.last$formula_note
#> NULL
#> 
#> $thalf.eff.iv.last$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.last$selection
#> list()
#> 
#> $thalf.eff.iv.last$by_route
#> list()
#> 
#> 
#> $thalf.eff.iv.all
#> $thalf.eff.iv.all$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.all$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.all$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.all$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTall)"
#> 
#> $thalf.eff.iv.all$desc
#> [1] "Effective HL (IV, AUCall)"
#> 
#> $thalf.eff.iv.all$formalsmap
#> $thalf.eff.iv.all$formalsmap$mrt
#> [1] "mrt.iv.all"
#> 
#> 
#> $thalf.eff.iv.all$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.all$depends
#> [1] "mrt.iv.all"
#> 
#> $thalf.eff.iv.all$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.all$pptestcd_cdisc
#> [1] "EFFIVAHL"
#> 
#> $thalf.eff.iv.all$pptest_cdisc
#> [1] "Effective HL (IV, AUCall)"
#> 
#> $thalf.eff.iv.all$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{all}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{all}}$"
#> 
#> $thalf.eff.iv.all$formula_note
#> NULL
#> 
#> $thalf.eff.iv.all$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.all$selection
#> list()
#> 
#> $thalf.eff.iv.all$by_route
#> list()
#> 
#> 
#> $aucpext.inf.obs
#> $aucpext.inf.obs$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucpext.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucpext.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucpext.inf.obs$unit_type
#> [1] "%"
#> 
#> $aucpext.inf.obs$pretty_name
#> [1] "AUCpext (based on AUCinf,obs)"
#> 
#> $aucpext.inf.obs$desc
#> [1] "% AUCinf extrap after Tlast, obs"
#> 
#> $aucpext.inf.obs$formalsmap
#> $aucpext.inf.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $aucpext.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aucpext.inf.obs$depends
#> [1] "auclast"    "aucinf.obs"
#> 
#> $aucpext.inf.obs$datatype
#> [1] "interval"
#> 
#> $aucpext.inf.obs$pptestcd_cdisc
#> [1] "AUCPEO"
#> 
#> $aucpext.inf.obs$pptest_cdisc
#> [1] "AUC %Extrapolation Obs"
#> 
#> $aucpext.inf.obs$formula
#> [1] "$\\%AUC_{\\text{ext,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{obs}}}\\right)$"
#> 
#> $aucpext.inf.obs$formula_note
#> NULL
#> 
#> $aucpext.inf.obs$tier
#> [1] "common"
#> 
#> $aucpext.inf.obs$selection
#> list()
#> 
#> $aucpext.inf.obs$by_route
#> list()
#> 
#> $aucpext.inf.obs$historical_names
#> [1] "aucpext.obs"
#> 
#> 
#> $aucpext.inf.pred
#> $aucpext.inf.pred$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucpext.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucpext.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucpext.inf.pred$unit_type
#> [1] "%"
#> 
#> $aucpext.inf.pred$pretty_name
#> [1] "AUCpext (based on AUCinf,pred)"
#> 
#> $aucpext.inf.pred$desc
#> [1] "% AUCinf extrap after Tlast, pred"
#> 
#> $aucpext.inf.pred$formalsmap
#> $aucpext.inf.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $aucpext.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aucpext.inf.pred$depends
#> [1] "auclast"     "aucinf.pred"
#> 
#> $aucpext.inf.pred$datatype
#> [1] "interval"
#> 
#> $aucpext.inf.pred$pptestcd_cdisc
#> [1] "AUCPEP"
#> 
#> $aucpext.inf.pred$pptest_cdisc
#> [1] "AUC %Extrapolation Pred"
#> 
#> $aucpext.inf.pred$formula
#> [1] "$\\%AUC_{\\text{ext,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{pred}}}\\right)$"
#> 
#> $aucpext.inf.pred$formula_note
#> NULL
#> 
#> $aucpext.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aucpext.inf.pred$selection
#> list()
#> 
#> $aucpext.inf.pred$by_route
#> list()
#> 
#> $aucpext.inf.pred$historical_names
#> [1] "aucpext.pred"
#> 
#> 
#> $aucivpext.inf.obs
#> $aucivpext.inf.obs$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucivpext.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucivpext.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucivpext.inf.obs$unit_type
#> [1] "%"
#> 
#> $aucivpext.inf.obs$pretty_name
#> [1] "AUCpext (for IV dosing, based on AUCinf,obs)"
#> 
#> $aucivpext.inf.obs$desc
#> [1] "% AUCinf extrap after Tlast, IV, obs"
#> 
#> $aucivpext.inf.obs$formalsmap
#> $aucivpext.inf.obs$formalsmap$auclast
#> [1] "aucivlast"
#> 
#> $aucivpext.inf.obs$formalsmap$aucinf
#> [1] "aucivinf.obs"
#> 
#> 
#> $aucivpext.inf.obs$formalsmap_sparse
#> list()
#> 
#> $aucivpext.inf.obs$depends
#> [1] "aucivlast"    "aucivinf.obs"
#> 
#> $aucivpext.inf.obs$datatype
#> [1] "interval"
#> 
#> $aucivpext.inf.obs$pptestcd_cdisc
#> [1] "AUCPEO"
#> 
#> $aucivpext.inf.obs$pptest_cdisc
#> [1] "AUC %Extrapolation Obs"
#> 
#> $aucivpext.inf.obs$formula
#> [1] "$\\%AUC_{\\text{iv,ext,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{iv,last}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}\\right)$"
#> 
#> $aucivpext.inf.obs$formula_note
#> NULL
#> 
#> $aucivpext.inf.obs$tier
#> [1] "common"
#> 
#> $aucivpext.inf.obs$selection
#> list()
#> 
#> $aucivpext.inf.obs$by_route
#> list()
#> 
#> 
#> $aucivpext.inf.pred
#> $aucivpext.inf.pred$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucivpext.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucivpext.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucivpext.inf.pred$unit_type
#> [1] "%"
#> 
#> $aucivpext.inf.pred$pretty_name
#> [1] "AUCpext (for IV dosing, based on AUCinf,pred)"
#> 
#> $aucivpext.inf.pred$desc
#> [1] "% AUCinf extrap after Tlast, IV, pred"
#> 
#> $aucivpext.inf.pred$formalsmap
#> $aucivpext.inf.pred$formalsmap$auclast
#> [1] "aucivlast"
#> 
#> $aucivpext.inf.pred$formalsmap$aucinf
#> [1] "aucivinf.pred"
#> 
#> 
#> $aucivpext.inf.pred$formalsmap_sparse
#> list()
#> 
#> $aucivpext.inf.pred$depends
#> [1] "aucivlast"     "aucivinf.pred"
#> 
#> $aucivpext.inf.pred$datatype
#> [1] "interval"
#> 
#> $aucivpext.inf.pred$pptestcd_cdisc
#> [1] "AUCPEP"
#> 
#> $aucivpext.inf.pred$pptest_cdisc
#> [1] "AUC %Extrapolation Pred"
#> 
#> $aucivpext.inf.pred$formula
#> [1] "$\\%AUC_{\\text{iv,ext,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{iv,last}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}\\right)$"
#> 
#> $aucivpext.inf.pred$formula_note
#> NULL
#> 
#> $aucivpext.inf.pred$tier
#> [1] "uncommon"
#> 
#> $aucivpext.inf.pred$selection
#> list()
#> 
#> $aucivpext.inf.pred$by_route
#> list()
#> 
#> 
#> $kel.iv.last
#> $kel.iv.last$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.last$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.last$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.last$pretty_name
#> [1] "Kel (for IV dosing, based on AUClast)"
#> 
#> $kel.iv.last$desc
#> [1] "Kel (IV, AUClast)"
#> 
#> $kel.iv.last$formalsmap
#> $kel.iv.last$formalsmap$mrt
#> [1] "mrt.iv.last"
#> 
#> 
#> $kel.iv.last$formalsmap_sparse
#> list()
#> 
#> $kel.iv.last$depends
#> [1] "mrt.iv.last"
#> 
#> $kel.iv.last$datatype
#> [1] "interval"
#> 
#> $kel.iv.last$pptestcd_cdisc
#> [1] "KELIVLT"
#> 
#> $kel.iv.last$pptest_cdisc
#> [1] "Kel (IV, AUClast)"
#> 
#> $kel.iv.last$formula
#> [1] "$k_{el,\\text{iv},\\text{last}} = \\frac{1}{MRT_{\\text{iv},\\text{last}}}$"
#> 
#> $kel.iv.last$formula_note
#> NULL
#> 
#> $kel.iv.last$tier
#> [1] "uncommon"
#> 
#> $kel.iv.last$selection
#> list()
#> 
#> $kel.iv.last$by_route
#> list()
#> 
#> 
#> $kel.iv.all
#> $kel.iv.all$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.all$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.all$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.all$pretty_name
#> [1] "Kel (for IV dosing, based on AUCall)"
#> 
#> $kel.iv.all$desc
#> [1] "Kel (IV, AUCall)"
#> 
#> $kel.iv.all$formalsmap
#> $kel.iv.all$formalsmap$mrt
#> [1] "mrt.iv.all"
#> 
#> 
#> $kel.iv.all$formalsmap_sparse
#> list()
#> 
#> $kel.iv.all$depends
#> [1] "mrt.iv.all"
#> 
#> $kel.iv.all$datatype
#> [1] "interval"
#> 
#> $kel.iv.all$pptestcd_cdisc
#> [1] "KELVA"
#> 
#> $kel.iv.all$pptest_cdisc
#> [1] "Kel (IV, AUCall)"
#> 
#> $kel.iv.all$formula
#> [1] "$k_{el,\\text{iv},\\text{all}} = \\frac{1}{MRT_{\\text{iv},\\text{all}}}$"
#> 
#> $kel.iv.all$formula_note
#> NULL
#> 
#> $kel.iv.all$tier
#> [1] "uncommon"
#> 
#> $kel.iv.all$selection
#> list()
#> 
#> $kel.iv.all$by_route
#> list()
#> 
#> 
#> $kel.sparse.last
#> $kel.sparse.last$FUN
#> [1] NA
#> 
#> $kel.sparse.last$FUN_sparse
#> [1] "pk.calc.kel"
#> 
#> $kel.sparse.last$values
#> [1] FALSE  TRUE
#> 
#> $kel.sparse.last$unit_type
#> [1] "inverse_time"
#> 
#> $kel.sparse.last$pretty_name
#> [1] "Kel (for sparse data, based on AUClast)"
#> 
#> $kel.sparse.last$desc
#> [1] "Kel (sparse, AUClast)"
#> 
#> $kel.sparse.last$formalsmap
#> list()
#> 
#> $kel.sparse.last$formalsmap_sparse
#> $kel.sparse.last$formalsmap_sparse$mrt
#> [1] "mrt.sparse.last"
#> 
#> 
#> $kel.sparse.last$depends
#> [1] "mrt.sparse.last"
#> 
#> $kel.sparse.last$datatype
#> [1] "interval"
#> 
#> $kel.sparse.last$pptestcd_cdisc
#> [1] "KELSL"
#> 
#> $kel.sparse.last$pptest_cdisc
#> [1] "Kel (sparse, AUClast)"
#> 
#> $kel.sparse.last$formula
#> [1] "$k_{el,\\text{sparse},\\text{last}} = \\frac{1}{MRT_{\\text{sparse},\\text{last}}}$"
#> 
#> $kel.sparse.last$formula_note
#> NULL
#> 
#> $kel.sparse.last$tier
#> [1] "uncommon"
#> 
#> $kel.sparse.last$selection
#> list()
#> 
#> $kel.sparse.last$by_route
#> list()
#> 
#> 
#> $cl.inf.obs
#> $cl.inf.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.inf.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.inf.obs$pretty_name
#> [1] "CL (based on AUCinf,obs)"
#> 
#> $cl.inf.obs$desc
#> [1] "CL (AUCinf,obs)"
#> 
#> $cl.inf.obs$formalsmap
#> $cl.inf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> 
#> $cl.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cl.inf.obs$depends
#> [1] "aucinf.obs"
#> 
#> $cl.inf.obs$datatype
#> [1] "interval"
#> 
#> $cl.inf.obs$pptestcd_cdisc
#> $cl.inf.obs$pptestcd_cdisc$route
#> $cl.inf.obs$pptestcd_cdisc$route$extravascular
#> [1] "CLFO"
#> 
#> $cl.inf.obs$pptestcd_cdisc$route$intravascular
#> [1] "CLO"
#> 
#> 
#> 
#> $cl.inf.obs$pptest_cdisc
#> $cl.inf.obs$pptest_cdisc$route
#> $cl.inf.obs$pptest_cdisc$route$extravascular
#> [1] "Total CL Obs by F"
#> 
#> $cl.inf.obs$pptest_cdisc$route$intravascular
#> [1] "Total CL Obs"
#> 
#> 
#> 
#> $cl.inf.obs$formula
#> [1] "$CL_{\\infty,\\text{obs}} = \\frac{Dose}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $cl.inf.obs$formula_note
#> NULL
#> 
#> $cl.inf.obs$tier
#> [1] "common"
#> 
#> $cl.inf.obs$selection
#> list()
#> 
#> $cl.inf.obs$by_route
#> list()
#> 
#> $cl.inf.obs$historical_names
#> [1] "cl.obs"
#> 
#> 
#> $cl.inf.pred
#> $cl.inf.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.inf.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.inf.pred$pretty_name
#> [1] "CL (based on AUCinf,pred)"
#> 
#> $cl.inf.pred$desc
#> [1] "CL (AUCinf,pred)"
#> 
#> $cl.inf.pred$formalsmap
#> $cl.inf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> 
#> $cl.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cl.inf.pred$depends
#> [1] "aucinf.pred"
#> 
#> $cl.inf.pred$datatype
#> [1] "interval"
#> 
#> $cl.inf.pred$pptestcd_cdisc
#> $cl.inf.pred$pptestcd_cdisc$route
#> $cl.inf.pred$pptestcd_cdisc$route$extravascular
#> [1] "CLFP"
#> 
#> $cl.inf.pred$pptestcd_cdisc$route$intravascular
#> [1] "CLP"
#> 
#> 
#> 
#> $cl.inf.pred$pptest_cdisc
#> $cl.inf.pred$pptest_cdisc$route
#> $cl.inf.pred$pptest_cdisc$route$extravascular
#> [1] "Total CL Pred by F"
#> 
#> $cl.inf.pred$pptest_cdisc$route$intravascular
#> [1] "Total CL Pred"
#> 
#> 
#> 
#> $cl.inf.pred$formula
#> [1] "$CL_{\\infty,\\text{pred}} = \\frac{Dose}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $cl.inf.pred$formula_note
#> NULL
#> 
#> $cl.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cl.inf.pred$selection
#> list()
#> 
#> $cl.inf.pred$by_route
#> list()
#> 
#> $cl.inf.pred$historical_names
#> [1] "cl.pred"
#> 
#> 
#> $cl.int.inf.obs
#> $cl.int.inf.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.int.inf.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.int.inf.obs$pretty_name
#> [1] "CL (based on AUCint,inf,obs)"
#> 
#> $cl.int.inf.obs$desc
#> [1] "CL (AUCint,inf,obs)"
#> 
#> $cl.int.inf.obs$formalsmap
#> $cl.int.inf.obs$formalsmap$auc
#> [1] "aucint.inf.obs"
#> 
#> 
#> $cl.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cl.int.inf.obs$depends
#> [1] "aucint.inf.obs"
#> 
#> $cl.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $cl.int.inf.obs$pptestcd_cdisc
#> [1] "CLIO"
#> 
#> $cl.int.inf.obs$pptest_cdisc
#> [1] "CL (AUCint,inf,obs)"
#> 
#> $cl.int.inf.obs$formula
#> [1] "$CL_{\\text{int},\\infty,\\text{obs}} = \\frac{Dose}{AUC_{\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $cl.int.inf.obs$formula_note
#> NULL
#> 
#> $cl.int.inf.obs$tier
#> [1] "common"
#> 
#> $cl.int.inf.obs$selection
#> $cl.int.inf.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.int.inf.obs$by_route
#> list()
#> 
#> 
#> $cl.int.inf.pred
#> $cl.int.inf.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.int.inf.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.int.inf.pred$pretty_name
#> [1] "CL (based on AUCint,inf,pred)"
#> 
#> $cl.int.inf.pred$desc
#> [1] "CL (AUCint,inf,pred)"
#> 
#> $cl.int.inf.pred$formalsmap
#> $cl.int.inf.pred$formalsmap$auc
#> [1] "aucint.inf.pred"
#> 
#> 
#> $cl.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cl.int.inf.pred$depends
#> [1] "aucint.inf.pred"
#> 
#> $cl.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $cl.int.inf.pred$pptestcd_cdisc
#> [1] "CLIP"
#> 
#> $cl.int.inf.pred$pptest_cdisc
#> [1] "CL (AUCint,inf,pred)"
#> 
#> $cl.int.inf.pred$formula
#> [1] "$CL_{\\text{int},\\infty,\\text{pred}} = \\frac{Dose}{AUC_{\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $cl.int.inf.pred$formula_note
#> NULL
#> 
#> $cl.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cl.int.inf.pred$selection
#> $cl.int.inf.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.int.inf.pred$by_route
#> list()
#> 
#> 
#> $cl.iv.inf.obs
#> $cl.iv.inf.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.inf.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.inf.obs$pretty_name
#> [1] "CL (for IV dosing, based on AUCinf,obs)"
#> 
#> $cl.iv.inf.obs$desc
#> [1] "CL (IV, AUCinf,obs)"
#> 
#> $cl.iv.inf.obs$formalsmap
#> $cl.iv.inf.obs$formalsmap$auc
#> [1] "aucivinf.obs"
#> 
#> 
#> $cl.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cl.iv.inf.obs$depends
#> [1] "aucivinf.obs"
#> 
#> $cl.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $cl.iv.inf.obs$pptestcd_cdisc
#> [1] "CLO"
#> 
#> $cl.iv.inf.obs$pptest_cdisc
#> [1] "Total CL Obs"
#> 
#> $cl.iv.inf.obs$formula
#> [1] "$CL_{\\text{iv},\\infty,\\text{obs}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\infty,\\text{obs}}}$"
#> 
#> $cl.iv.inf.obs$formula_note
#> NULL
#> 
#> $cl.iv.inf.obs$tier
#> [1] "common"
#> 
#> $cl.iv.inf.obs$selection
#> list()
#> 
#> $cl.iv.inf.obs$by_route
#> list()
#> 
#> $cl.iv.inf.obs$historical_names
#> [1] "cl.iv.obs"
#> 
#> 
#> $cl.iv.inf.pred
#> $cl.iv.inf.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.inf.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.inf.pred$pretty_name
#> [1] "CL (for IV dosing, based on AUCinf,pred)"
#> 
#> $cl.iv.inf.pred$desc
#> [1] "CL (IV, AUCinf,pred)"
#> 
#> $cl.iv.inf.pred$formalsmap
#> $cl.iv.inf.pred$formalsmap$auc
#> [1] "aucivinf.pred"
#> 
#> 
#> $cl.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cl.iv.inf.pred$depends
#> [1] "aucivinf.pred"
#> 
#> $cl.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $cl.iv.inf.pred$pptestcd_cdisc
#> [1] "CLP"
#> 
#> $cl.iv.inf.pred$pptest_cdisc
#> [1] "Total CL Pred"
#> 
#> $cl.iv.inf.pred$formula
#> [1] "$CL_{\\text{iv},\\infty,\\text{pred}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\infty,\\text{pred}}}$"
#> 
#> $cl.iv.inf.pred$formula_note
#> NULL
#> 
#> $cl.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cl.iv.inf.pred$selection
#> list()
#> 
#> $cl.iv.inf.pred$by_route
#> list()
#> 
#> $cl.iv.inf.pred$historical_names
#> [1] "cl.iv.pred"
#> 
#> 
#> $cl.ivint.inf.obs
#> $cl.ivint.inf.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.ivint.inf.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.ivint.inf.obs$pretty_name
#> [1] "CL (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $cl.ivint.inf.obs$desc
#> [1] "CL (IV, AUCint,inf,obs)"
#> 
#> $cl.ivint.inf.obs$formalsmap
#> $cl.ivint.inf.obs$formalsmap$auc
#> [1] "aucivint.inf.obs"
#> 
#> 
#> $cl.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cl.ivint.inf.obs$depends
#> [1] "aucivint.inf.obs"
#> 
#> $cl.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $cl.ivint.inf.obs$pptestcd_cdisc
#> [1] "CLWO"
#> 
#> $cl.ivint.inf.obs$pptest_cdisc
#> [1] "CL (IV, AUCint,inf,obs)"
#> 
#> $cl.ivint.inf.obs$formula
#> [1] "$CL_{\\text{iv},\\text{int},\\infty,\\text{obs}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $cl.ivint.inf.obs$formula_note
#> NULL
#> 
#> $cl.ivint.inf.obs$tier
#> [1] "common"
#> 
#> $cl.ivint.inf.obs$selection
#> $cl.ivint.inf.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $cl.ivint.inf.pred
#> $cl.ivint.inf.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.ivint.inf.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.ivint.inf.pred$pretty_name
#> [1] "CL (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $cl.ivint.inf.pred$desc
#> [1] "CL (IV, AUCint,inf,pred)"
#> 
#> $cl.ivint.inf.pred$formalsmap
#> $cl.ivint.inf.pred$formalsmap$auc
#> [1] "aucivint.inf.pred"
#> 
#> 
#> $cl.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cl.ivint.inf.pred$depends
#> [1] "aucivint.inf.pred"
#> 
#> $cl.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $cl.ivint.inf.pred$pptestcd_cdisc
#> [1] "CLWP"
#> 
#> $cl.ivint.inf.pred$pptest_cdisc
#> [1] "CL (IV, AUCint,inf,pred)"
#> 
#> $cl.ivint.inf.pred$formula
#> [1] "$CL_{\\text{iv},\\text{int},\\infty,\\text{pred}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $cl.ivint.inf.pred$formula_note
#> NULL
#> 
#> $cl.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cl.ivint.inf.pred$selection
#> $cl.ivint.inf.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $cl.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $f.inf.obs
#> $f.inf.obs$FUN
#> [1] "pk.calc.f"
#> 
#> $f.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $f.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $f.inf.obs$unit_type
#> [1] "fraction"
#> 
#> $f.inf.obs$pretty_name
#> [1] "Bioavailability (based on AUCinf,obs)"
#> 
#> $f.inf.obs$desc
#> [1] "Bioavailability (AUCinf,obs)"
#> 
#> $f.inf.obs$formalsmap
#> $f.inf.obs$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.inf.obs$formalsmap$auc1
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.inf.obs$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.inf.obs$formalsmap$auc2
#> [1] "aucinf.obs"
#> 
#> 
#> $f.inf.obs$formalsmap_sparse
#> list()
#> 
#> $f.inf.obs$depends
#> [1] "totdose"    "aucinf.obs"
#> 
#> $f.inf.obs$datatype
#> [1] "interval"
#> 
#> $f.inf.obs$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.inf.obs$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.inf.obs$formula
#> [1] "$F_{\\infty,\\text{obs}} = \\frac{AUC_{\\infty,\\text{obs},2} / Dose_2}{AUC_{\\infty,\\text{obs},1} / Dose_1}$"
#> 
#> $f.inf.obs$formula_note
#> NULL
#> 
#> $f.inf.obs$tier
#> [1] "uncommon"
#> 
#> $f.inf.obs$selection
#> $f.inf.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.inf.obs$by_route
#> list()
#> 
#> $f.inf.obs$historical_names
#> [1] "f.obs"
#> 
#> 
#> $f.inf.pred
#> $f.inf.pred$FUN
#> [1] "pk.calc.f"
#> 
#> $f.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $f.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $f.inf.pred$unit_type
#> [1] "fraction"
#> 
#> $f.inf.pred$pretty_name
#> [1] "Bioavailability (based on AUCinf,pred)"
#> 
#> $f.inf.pred$desc
#> [1] "Bioavailability (AUCinf,pred)"
#> 
#> $f.inf.pred$formalsmap
#> $f.inf.pred$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.inf.pred$formalsmap$auc1
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.inf.pred$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.inf.pred$formalsmap$auc2
#> [1] "aucinf.pred"
#> 
#> 
#> $f.inf.pred$formalsmap_sparse
#> list()
#> 
#> $f.inf.pred$depends
#> [1] "totdose"     "aucinf.pred"
#> 
#> $f.inf.pred$datatype
#> [1] "interval"
#> 
#> $f.inf.pred$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.inf.pred$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.inf.pred$formula
#> [1] "$F_{\\infty,\\text{pred}} = \\frac{AUC_{\\infty,\\text{pred},2} / Dose_2}{AUC_{\\infty,\\text{pred},1} / Dose_1}$"
#> 
#> $f.inf.pred$formula_note
#> NULL
#> 
#> $f.inf.pred$tier
#> [1] "uncommon"
#> 
#> $f.inf.pred$selection
#> $f.inf.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.inf.pred$by_route
#> list()
#> 
#> $f.inf.pred$historical_names
#> [1] "f.pred"
#> 
#> 
#> $f.int.inf.obs
#> $f.int.inf.obs$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $f.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $f.int.inf.obs$unit_type
#> [1] "fraction"
#> 
#> $f.int.inf.obs$pretty_name
#> [1] "Bioavailability (based on AUCint,inf,obs)"
#> 
#> $f.int.inf.obs$desc
#> [1] "Bioavailability (AUCint,inf,obs)"
#> 
#> $f.int.inf.obs$formalsmap
#> $f.int.inf.obs$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.inf.obs$formalsmap$auc1
#> $param
#> [1] "aucint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.inf.obs$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.inf.obs$formalsmap$auc2
#> [1] "aucint.inf.obs"
#> 
#> 
#> $f.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $f.int.inf.obs$depends
#> [1] "totdose"        "aucint.inf.obs"
#> 
#> $f.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $f.int.inf.obs$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.inf.obs$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.inf.obs$formula
#> [1] "$F_{\\text{int},\\infty,\\text{obs}} = \\frac{AUC_{\\text{int},\\infty,\\text{obs},2} / Dose_2}{AUC_{\\text{int},\\infty,\\text{obs},1} / Dose_1}$"
#> 
#> $f.int.inf.obs$formula_note
#> NULL
#> 
#> $f.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $f.int.inf.obs$selection
#> $f.int.inf.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.inf.obs$by_route
#> list()
#> 
#> $f.int.inf.obs$historical_names
#> [1] "f.int.obs"
#> 
#> 
#> $f.int.inf.pred
#> $f.int.inf.pred$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $f.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $f.int.inf.pred$unit_type
#> [1] "fraction"
#> 
#> $f.int.inf.pred$pretty_name
#> [1] "Bioavailability (based on AUCint,inf,pred)"
#> 
#> $f.int.inf.pred$desc
#> [1] "Bioavailability (AUCint,inf,pred)"
#> 
#> $f.int.inf.pred$formalsmap
#> $f.int.inf.pred$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.inf.pred$formalsmap$auc1
#> $param
#> [1] "aucint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.inf.pred$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.inf.pred$formalsmap$auc2
#> [1] "aucint.inf.pred"
#> 
#> 
#> $f.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $f.int.inf.pred$depends
#> [1] "totdose"         "aucint.inf.pred"
#> 
#> $f.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $f.int.inf.pred$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.inf.pred$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.inf.pred$formula
#> [1] "$F_{\\text{int},\\infty,\\text{pred}} = \\frac{AUC_{\\text{int},\\infty,\\text{pred},2} / Dose_2}{AUC_{\\text{int},\\infty,\\text{pred},1} / Dose_1}$"
#> 
#> $f.int.inf.pred$formula_note
#> NULL
#> 
#> $f.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $f.int.inf.pred$selection
#> $f.int.inf.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.inf.pred$by_route
#> list()
#> 
#> $f.int.inf.pred$historical_names
#> [1] "f.int.pred"
#> 
#> 
#> $mrt.inf.obs
#> $mrt.inf.obs$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.inf.obs$pretty_name
#> [1] "MRT (based on AUCinf,obs)"
#> 
#> $mrt.inf.obs$desc
#> [1] "MRT (AUCinf,obs)"
#> 
#> $mrt.inf.obs$formalsmap
#> $mrt.inf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $mrt.inf.obs$formalsmap$aumc
#> [1] "aumcinf.obs"
#> 
#> 
#> $mrt.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.inf.obs$depends
#> [1] "aucinf.obs"  "aumcinf.obs"
#> 
#> $mrt.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.inf.obs$pptestcd_cdisc
#> $mrt.inf.obs$pptestcd_cdisc$route
#> $mrt.inf.obs$pptestcd_cdisc$route$extravascular
#> [1] "MRTEVFO"
#> 
#> $mrt.inf.obs$pptestcd_cdisc$route$intravascular
#> [1] "MRTICFO"
#> 
#> 
#> 
#> $mrt.inf.obs$pptest_cdisc
#> $mrt.inf.obs$pptest_cdisc$route
#> $mrt.inf.obs$pptest_cdisc$route$extravascular
#> [1] "MRT Extravasc Infinity Obs"
#> 
#> $mrt.inf.obs$pptest_cdisc$route$intravascular
#> [1] "MRT IV Cont Inf Infinity Obs"
#> 
#> 
#> 
#> $mrt.inf.obs$formula
#> [1] "$MRT_{\\infty,\\text{obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $mrt.inf.obs$formula_note
#> NULL
#> 
#> $mrt.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.inf.obs$selection
#> list()
#> 
#> $mrt.inf.obs$by_route
#> list()
#> 
#> $mrt.inf.obs$historical_names
#> [1] "mrt.obs"
#> 
#> 
#> $mrt.inf.pred
#> $mrt.inf.pred$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.inf.pred$pretty_name
#> [1] "MRT (based on AUCinf,pred)"
#> 
#> $mrt.inf.pred$desc
#> [1] "MRT (AUCinf,pred)"
#> 
#> $mrt.inf.pred$formalsmap
#> $mrt.inf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $mrt.inf.pred$formalsmap$aumc
#> [1] "aumcinf.pred"
#> 
#> 
#> $mrt.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.inf.pred$depends
#> [1] "aucinf.pred"  "aumcinf.pred"
#> 
#> $mrt.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.inf.pred$pptestcd_cdisc
#> $mrt.inf.pred$pptestcd_cdisc$route
#> $mrt.inf.pred$pptestcd_cdisc$route$extravascular
#> [1] "MRTEVFP"
#> 
#> $mrt.inf.pred$pptestcd_cdisc$route$intravascular
#> [1] "MRTICFP"
#> 
#> 
#> 
#> $mrt.inf.pred$pptest_cdisc
#> $mrt.inf.pred$pptest_cdisc$route
#> $mrt.inf.pred$pptest_cdisc$route$extravascular
#> [1] "MRT Extravasc Infinity Pred"
#> 
#> $mrt.inf.pred$pptest_cdisc$route$intravascular
#> [1] "MRT IV Cont Inf Infinity Pred"
#> 
#> 
#> 
#> $mrt.inf.pred$formula
#> [1] "$MRT_{\\infty,\\text{pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $mrt.inf.pred$formula_note
#> NULL
#> 
#> $mrt.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.inf.pred$selection
#> list()
#> 
#> $mrt.inf.pred$by_route
#> list()
#> 
#> $mrt.inf.pred$historical_names
#> [1] "mrt.pred"
#> 
#> 
#> $mrt.int.inf.obs
#> $mrt.int.inf.obs$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.int.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.int.inf.obs$pretty_name
#> [1] "MRT (based on AUCint,inf,obs)"
#> 
#> $mrt.int.inf.obs$desc
#> [1] "MRT (AUCint,inf,obs)"
#> 
#> $mrt.int.inf.obs$formalsmap
#> $mrt.int.inf.obs$formalsmap$auc
#> [1] "aucint.inf.obs"
#> 
#> $mrt.int.inf.obs$formalsmap$aumc
#> [1] "aumcint.inf.obs"
#> 
#> 
#> $mrt.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.int.inf.obs$depends
#> [1] "aucint.inf.obs"  "aumcint.inf.obs"
#> 
#> $mrt.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.int.inf.obs$pptestcd_cdisc
#> [1] "MRTIO"
#> 
#> $mrt.int.inf.obs$pptest_cdisc
#> [1] "MRT (AUCint,inf,obs)"
#> 
#> $mrt.int.inf.obs$formula
#> [1] "$MRT_{\\text{int},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $mrt.int.inf.obs$formula_note
#> NULL
#> 
#> $mrt.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.int.inf.obs$selection
#> list()
#> 
#> $mrt.int.inf.obs$by_route
#> list()
#> 
#> 
#> $mrt.int.inf.pred
#> $mrt.int.inf.pred$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.int.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.int.inf.pred$pretty_name
#> [1] "MRT (based on AUCint,inf,pred)"
#> 
#> $mrt.int.inf.pred$desc
#> [1] "MRT (AUCint,inf,pred)"
#> 
#> $mrt.int.inf.pred$formalsmap
#> $mrt.int.inf.pred$formalsmap$auc
#> [1] "aucint.inf.pred"
#> 
#> $mrt.int.inf.pred$formalsmap$aumc
#> [1] "aumcint.inf.pred"
#> 
#> 
#> $mrt.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.int.inf.pred$depends
#> [1] "aucint.inf.pred"  "aumcint.inf.pred"
#> 
#> $mrt.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.int.inf.pred$pptestcd_cdisc
#> [1] "MRTIP"
#> 
#> $mrt.int.inf.pred$pptest_cdisc
#> [1] "MRT (AUCint,inf,pred)"
#> 
#> $mrt.int.inf.pred$formula
#> [1] "$MRT_{\\text{int},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $mrt.int.inf.pred$formula_note
#> NULL
#> 
#> $mrt.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.int.inf.pred$selection
#> list()
#> 
#> $mrt.int.inf.pred$by_route
#> list()
#> 
#> 
#> $mrt.iv.inf.obs
#> $mrt.iv.inf.obs$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.iv.inf.obs$pretty_name
#> [1] "MRT (for IV dosing, based on AUCinf,obs)"
#> 
#> $mrt.iv.inf.obs$desc
#> [1] "MRT (IV, AUCinf,obs)"
#> 
#> $mrt.iv.inf.obs$formalsmap
#> $mrt.iv.inf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $mrt.iv.inf.obs$formalsmap$aumc
#> [1] "aumcinf.obs"
#> 
#> 
#> $mrt.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.inf.obs$depends
#> [1] "aucinf.obs"  "aumcinf.obs"
#> 
#> $mrt.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.iv.inf.obs$pptestcd_cdisc
#> [1] "MRTIBIFO"
#> 
#> $mrt.iv.inf.obs$pptest_cdisc
#> [1] "MRT Intravasc Infinity Obs"
#> 
#> $mrt.iv.inf.obs$formula
#> [1] "$MRT_{\\text{iv},\\infty,\\text{obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}} - \\text{MIT}$"
#> 
#> $mrt.iv.inf.obs$formula_note
#> NULL
#> 
#> $mrt.iv.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.inf.obs$selection
#> list()
#> 
#> $mrt.iv.inf.obs$by_route
#> $mrt.iv.inf.obs$by_route$iv_bolus
#> $mrt.iv.inf.obs$by_route$iv_bolus$formalsmap
#> $mrt.iv.inf.obs$by_route$iv_bolus$formalsmap$auc
#> [1] "aucivinf.obs"
#> 
#> $mrt.iv.inf.obs$by_route$iv_bolus$formalsmap$aumc
#> [1] "aumcivinf.obs"
#> 
#> 
#> $mrt.iv.inf.obs$by_route$iv_bolus$depends
#> [1] "aucivinf.obs"  "aumcivinf.obs"
#> 
#> 
#> 
#> $mrt.iv.inf.obs$historical_names
#> [1] "mrt.iv.obs"
#> 
#> 
#> $mrt.iv.inf.pred
#> $mrt.iv.inf.pred$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.iv.inf.pred$pretty_name
#> [1] "MRT (for IV dosing, based on AUCinf,pred)"
#> 
#> $mrt.iv.inf.pred$desc
#> [1] "MRT (IV, AUCinf,pred)"
#> 
#> $mrt.iv.inf.pred$formalsmap
#> $mrt.iv.inf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $mrt.iv.inf.pred$formalsmap$aumc
#> [1] "aumcinf.pred"
#> 
#> 
#> $mrt.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.inf.pred$depends
#> [1] "aucinf.pred"  "aumcinf.pred"
#> 
#> $mrt.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.iv.inf.pred$pptestcd_cdisc
#> [1] "MRTIBIFP"
#> 
#> $mrt.iv.inf.pred$pptest_cdisc
#> [1] "MRT Intravasc Infinity Pred"
#> 
#> $mrt.iv.inf.pred$formula
#> [1] "$MRT_{\\text{iv},\\infty,\\text{pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}} - \\text{MIT}$"
#> 
#> $mrt.iv.inf.pred$formula_note
#> NULL
#> 
#> $mrt.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.inf.pred$selection
#> list()
#> 
#> $mrt.iv.inf.pred$by_route
#> $mrt.iv.inf.pred$by_route$iv_bolus
#> $mrt.iv.inf.pred$by_route$iv_bolus$formalsmap
#> $mrt.iv.inf.pred$by_route$iv_bolus$formalsmap$auc
#> [1] "aucivinf.pred"
#> 
#> $mrt.iv.inf.pred$by_route$iv_bolus$formalsmap$aumc
#> [1] "aumcivinf.pred"
#> 
#> 
#> $mrt.iv.inf.pred$by_route$iv_bolus$depends
#> [1] "aucivinf.pred"  "aumcivinf.pred"
#> 
#> 
#> 
#> $mrt.iv.inf.pred$historical_names
#> [1] "mrt.iv.pred"
#> 
#> 
#> $mrt.ivint.inf.obs
#> $mrt.ivint.inf.obs$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivint.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.ivint.inf.obs$pretty_name
#> [1] "MRT (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $mrt.ivint.inf.obs$desc
#> [1] "MRT (IV, AUCint,inf,obs)"
#> 
#> $mrt.ivint.inf.obs$formalsmap
#> $mrt.ivint.inf.obs$formalsmap$auc
#> [1] "aucivint.inf.obs"
#> 
#> $mrt.ivint.inf.obs$formalsmap$aumc
#> [1] "aumcivint.inf.obs"
#> 
#> 
#> $mrt.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.ivint.inf.obs$depends
#> [1] "aucivint.inf.obs"  "aumcivint.inf.obs"
#> 
#> $mrt.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.ivint.inf.obs$pptestcd_cdisc
#> [1] "MRTWO"
#> 
#> $mrt.ivint.inf.obs$pptest_cdisc
#> [1] "MRT (IV, AUCint,inf,obs)"
#> 
#> $mrt.ivint.inf.obs$formula
#> [1] "$MRT_{\\text{iv},\\text{int},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{iv},\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{iv},\\text{int},\\infty,\\text{obs}}} - \\text{MIT}$"
#> 
#> $mrt.ivint.inf.obs$formula_note
#> NULL
#> 
#> $mrt.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.ivint.inf.obs$selection
#> list()
#> 
#> $mrt.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $mrt.ivint.inf.pred
#> $mrt.ivint.inf.pred$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivint.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.ivint.inf.pred$pretty_name
#> [1] "MRT (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $mrt.ivint.inf.pred$desc
#> [1] "MRT (IV, AUCint,inf,pred)"
#> 
#> $mrt.ivint.inf.pred$formalsmap
#> $mrt.ivint.inf.pred$formalsmap$auc
#> [1] "aucivint.inf.pred"
#> 
#> $mrt.ivint.inf.pred$formalsmap$aumc
#> [1] "aumcivint.inf.pred"
#> 
#> 
#> $mrt.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.ivint.inf.pred$depends
#> [1] "aucivint.inf.pred"  "aumcivint.inf.pred"
#> 
#> $mrt.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.ivint.inf.pred$pptestcd_cdisc
#> [1] "MRTWP"
#> 
#> $mrt.ivint.inf.pred$pptest_cdisc
#> [1] "MRT (IV, AUCint,inf,pred)"
#> 
#> $mrt.ivint.inf.pred$formula
#> [1] "$MRT_{\\text{iv},\\text{int},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{iv},\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{iv},\\text{int},\\infty,\\text{pred}}} - \\text{MIT}$"
#> 
#> $mrt.ivint.inf.pred$formula_note
#> NULL
#> 
#> $mrt.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.ivint.inf.pred$selection
#> list()
#> 
#> $mrt.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $mrt.md.inf.obs
#> $mrt.md.inf.obs$FUN
#> [1] "pk.calc.mrt.md"
#> 
#> $mrt.md.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.md.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.md.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.md.inf.obs$pretty_name
#> [1] "MRT (for multiple dosing, based on AUCinf,obs)"
#> 
#> $mrt.md.inf.obs$desc
#> [1] "MRT (multi-dose, AUCinf,obs)"
#> 
#> $mrt.md.inf.obs$formalsmap
#> $mrt.md.inf.obs$formalsmap$auctau
#> [1] "aucint.inf.obs"
#> 
#> $mrt.md.inf.obs$formalsmap$aumctau
#> [1] "aumcint.inf.obs"
#> 
#> $mrt.md.inf.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $mrt.md.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.md.inf.obs$depends
#> [1] "aucint.inf.obs"  "aumcint.inf.obs" "aucinf.obs"     
#> 
#> $mrt.md.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.md.inf.obs$pptestcd_cdisc
#> [1] "MRTMDO"
#> 
#> $mrt.md.inf.obs$pptest_cdisc
#> [1] "MRT (multi-dose, AUCinf,obs)"
#> 
#> $mrt.md.inf.obs$formula
#> [1] "$MRT_{\\text{md},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - AUC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $mrt.md.inf.obs$formula_note
#> NULL
#> 
#> $mrt.md.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.md.inf.obs$selection
#> $mrt.md.inf.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.md.inf.obs$by_route
#> list()
#> 
#> $mrt.md.inf.obs$historical_names
#> [1] "mrt.md.obs"
#> 
#> 
#> $mrt.md.inf.pred
#> $mrt.md.inf.pred$FUN
#> [1] "pk.calc.mrt.md"
#> 
#> $mrt.md.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.md.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.md.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.md.inf.pred$pretty_name
#> [1] "MRT (for multiple dosing, based on AUCinf,pred)"
#> 
#> $mrt.md.inf.pred$desc
#> [1] "MRT (multi-dose, AUCinf,pred)"
#> 
#> $mrt.md.inf.pred$formalsmap
#> $mrt.md.inf.pred$formalsmap$auctau
#> [1] "aucint.inf.pred"
#> 
#> $mrt.md.inf.pred$formalsmap$aumctau
#> [1] "aumcint.inf.pred"
#> 
#> $mrt.md.inf.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $mrt.md.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.md.inf.pred$depends
#> [1] "aucint.inf.pred"  "aumcint.inf.pred" "aucinf.pred"     
#> 
#> $mrt.md.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.md.inf.pred$pptestcd_cdisc
#> [1] "MRTMDP"
#> 
#> $mrt.md.inf.pred$pptest_cdisc
#> [1] "MRT (multi-dose, AUCinf,pred)"
#> 
#> $mrt.md.inf.pred$formula
#> [1] "$MRT_{\\text{md},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - AUC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $mrt.md.inf.pred$formula_note
#> NULL
#> 
#> $mrt.md.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.md.inf.pred$selection
#> $mrt.md.inf.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.md.inf.pred$by_route
#> list()
#> 
#> $mrt.md.inf.pred$historical_names
#> [1] "mrt.md.pred"
#> 
#> 
#> $mrt.ivmd.inf.obs
#> $mrt.ivmd.inf.obs$FUN
#> [1] "pk.calc.mrt.md.iv"
#> 
#> $mrt.ivmd.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivmd.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivmd.inf.obs$unit_type
#> [1] "time"
#> 
#> $mrt.ivmd.inf.obs$pretty_name
#> [1] "MRT (for multiple dosing of an IV infusion, based on AUCinf,obs)"
#> 
#> $mrt.ivmd.inf.obs$desc
#> [1] "MRT (IV, multi-dose, AUCinf,obs)"
#> 
#> $mrt.ivmd.inf.obs$formalsmap
#> $mrt.ivmd.inf.obs$formalsmap$auctau
#> [1] "aucint.inf.obs"
#> 
#> $mrt.ivmd.inf.obs$formalsmap$aumctau
#> [1] "aumcint.inf.obs"
#> 
#> $mrt.ivmd.inf.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $mrt.ivmd.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.ivmd.inf.obs$depends
#> [1] "aucint.inf.obs"  "aumcint.inf.obs" "aucinf.obs"     
#> 
#> $mrt.ivmd.inf.obs$datatype
#> [1] "interval"
#> 
#> $mrt.ivmd.inf.obs$pptestcd_cdisc
#> [1] "MRTMO"
#> 
#> $mrt.ivmd.inf.obs$pptest_cdisc
#> [1] "MRT (IV, multi-dose, AUCinf,obs)"
#> 
#> $mrt.ivmd.inf.obs$formula
#> [1] "$MRT_{\\text{iv},\\text{md},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - AUC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} - \\text{MIT}$"
#> 
#> $mrt.ivmd.inf.obs$formula_note
#> NULL
#> 
#> $mrt.ivmd.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.ivmd.inf.obs$selection
#> $mrt.ivmd.inf.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.ivmd.inf.obs$by_route
#> $mrt.ivmd.inf.obs$by_route$iv_bolus
#> $mrt.ivmd.inf.obs$by_route$iv_bolus$formalsmap
#> $mrt.ivmd.inf.obs$by_route$iv_bolus$formalsmap$auctau
#> [1] "aucivint.inf.obs"
#> 
#> $mrt.ivmd.inf.obs$by_route$iv_bolus$formalsmap$aumctau
#> [1] "aumcivint.inf.obs"
#> 
#> $mrt.ivmd.inf.obs$by_route$iv_bolus$formalsmap$aucinf
#> [1] "aucivinf.obs"
#> 
#> 
#> $mrt.ivmd.inf.obs$by_route$iv_bolus$depends
#> [1] "aucivint.inf.obs"  "aumcivint.inf.obs" "aucivinf.obs"     
#> 
#> 
#> 
#> $mrt.ivmd.inf.obs$historical_names
#> [1] "mrt.ivmd.obs"
#> 
#> 
#> $mrt.ivmd.inf.pred
#> $mrt.ivmd.inf.pred$FUN
#> [1] "pk.calc.mrt.md.iv"
#> 
#> $mrt.ivmd.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivmd.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivmd.inf.pred$unit_type
#> [1] "time"
#> 
#> $mrt.ivmd.inf.pred$pretty_name
#> [1] "MRT (for multiple dosing of an IV infusion, based on AUCinf,pred)"
#> 
#> $mrt.ivmd.inf.pred$desc
#> [1] "MRT (IV, multi-dose, AUCinf,pred)"
#> 
#> $mrt.ivmd.inf.pred$formalsmap
#> $mrt.ivmd.inf.pred$formalsmap$auctau
#> [1] "aucint.inf.pred"
#> 
#> $mrt.ivmd.inf.pred$formalsmap$aumctau
#> [1] "aumcint.inf.pred"
#> 
#> $mrt.ivmd.inf.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $mrt.ivmd.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.ivmd.inf.pred$depends
#> [1] "aucint.inf.pred"  "aumcint.inf.pred" "aucinf.pred"     
#> 
#> $mrt.ivmd.inf.pred$datatype
#> [1] "interval"
#> 
#> $mrt.ivmd.inf.pred$pptestcd_cdisc
#> [1] "MRTMP"
#> 
#> $mrt.ivmd.inf.pred$pptest_cdisc
#> [1] "MRT (IV, multi-dose, AUCinf,pred)"
#> 
#> $mrt.ivmd.inf.pred$formula
#> [1] "$MRT_{\\text{iv},\\text{md},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - AUC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} - \\text{MIT}$"
#> 
#> $mrt.ivmd.inf.pred$formula_note
#> NULL
#> 
#> $mrt.ivmd.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.ivmd.inf.pred$selection
#> $mrt.ivmd.inf.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.ivmd.inf.pred$by_route
#> $mrt.ivmd.inf.pred$by_route$iv_bolus
#> $mrt.ivmd.inf.pred$by_route$iv_bolus$formalsmap
#> $mrt.ivmd.inf.pred$by_route$iv_bolus$formalsmap$auctau
#> [1] "aucivint.inf.pred"
#> 
#> $mrt.ivmd.inf.pred$by_route$iv_bolus$formalsmap$aumctau
#> [1] "aumcivint.inf.pred"
#> 
#> $mrt.ivmd.inf.pred$by_route$iv_bolus$formalsmap$aucinf
#> [1] "aucivinf.pred"
#> 
#> 
#> $mrt.ivmd.inf.pred$by_route$iv_bolus$depends
#> [1] "aucivint.inf.pred"  "aumcivint.inf.pred" "aucivinf.pred"     
#> 
#> 
#> 
#> $mrt.ivmd.inf.pred$historical_names
#> [1] "mrt.ivmd.pred"
#> 
#> 
#> $vz.inf.obs
#> $vz.inf.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vz.inf.obs$pretty_name
#> [1] "Vz (based on AUCinf,obs)"
#> 
#> $vz.inf.obs$desc
#> [1] "Vz (AUCinf,obs)"
#> 
#> $vz.inf.obs$formalsmap
#> $vz.inf.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> 
#> $vz.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vz.inf.obs$depends
#> [1] "cl.inf.obs" "lambda.z"  
#> 
#> $vz.inf.obs$datatype
#> [1] "interval"
#> 
#> $vz.inf.obs$pptestcd_cdisc
#> $vz.inf.obs$pptestcd_cdisc$route
#> $vz.inf.obs$pptestcd_cdisc$route$extravascular
#> [1] "VZFO"
#> 
#> $vz.inf.obs$pptestcd_cdisc$route$intravascular
#> [1] "VZO"
#> 
#> 
#> 
#> $vz.inf.obs$pptest_cdisc
#> $vz.inf.obs$pptest_cdisc$route
#> $vz.inf.obs$pptest_cdisc$route$extravascular
#> [1] "Vz by F Obs"
#> 
#> $vz.inf.obs$pptest_cdisc$route$intravascular
#> [1] "Vz Obs"
#> 
#> 
#> 
#> $vz.inf.obs$formula
#> [1] "$V_{z,\\infty,\\text{obs}} = \\frac{CL_{\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.inf.obs$formula_note
#> NULL
#> 
#> $vz.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vz.inf.obs$selection
#> list()
#> 
#> $vz.inf.obs$by_route
#> list()
#> 
#> $vz.inf.obs$historical_names
#> [1] "vz.obs"
#> 
#> 
#> $vz.inf.pred
#> $vz.inf.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vz.inf.pred$pretty_name
#> [1] "Vz (based on AUCinf,pred)"
#> 
#> $vz.inf.pred$desc
#> [1] "Vz (AUCinf,pred)"
#> 
#> $vz.inf.pred$formalsmap
#> $vz.inf.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> 
#> $vz.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vz.inf.pred$depends
#> [1] "cl.inf.pred" "lambda.z"   
#> 
#> $vz.inf.pred$datatype
#> [1] "interval"
#> 
#> $vz.inf.pred$pptestcd_cdisc
#> $vz.inf.pred$pptestcd_cdisc$route
#> $vz.inf.pred$pptestcd_cdisc$route$extravascular
#> [1] "VZFP"
#> 
#> $vz.inf.pred$pptestcd_cdisc$route$intravascular
#> [1] "VZP"
#> 
#> 
#> 
#> $vz.inf.pred$pptest_cdisc
#> $vz.inf.pred$pptest_cdisc$route
#> $vz.inf.pred$pptest_cdisc$route$extravascular
#> [1] "Vz by F Pred"
#> 
#> $vz.inf.pred$pptest_cdisc$route$intravascular
#> [1] "Vz Pred"
#> 
#> 
#> 
#> $vz.inf.pred$formula
#> [1] "$V_{z,\\infty,\\text{pred}} = \\frac{CL_{\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.inf.pred$formula_note
#> NULL
#> 
#> $vz.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vz.inf.pred$selection
#> list()
#> 
#> $vz.inf.pred$by_route
#> list()
#> 
#> $vz.inf.pred$historical_names
#> [1] "vz.pred"
#> 
#> 
#> $vz.int.inf.obs
#> $vz.int.inf.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.int.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vz.int.inf.obs$pretty_name
#> [1] "Vz (based on AUCint,inf,obs)"
#> 
#> $vz.int.inf.obs$desc
#> [1] "Vz (AUCint,inf,obs)"
#> 
#> $vz.int.inf.obs$formalsmap
#> $vz.int.inf.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> 
#> $vz.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vz.int.inf.obs$depends
#> [1] "cl.int.inf.obs" "lambda.z"      
#> 
#> $vz.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $vz.int.inf.obs$pptestcd_cdisc
#> [1] "VZIO"
#> 
#> $vz.int.inf.obs$pptest_cdisc
#> [1] "Vz (AUCint,inf,obs)"
#> 
#> $vz.int.inf.obs$formula
#> [1] "$V_{z,\\text{int},\\infty,\\text{obs}} = \\frac{CL_{\\text{int},\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.int.inf.obs$formula_note
#> NULL
#> 
#> $vz.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vz.int.inf.obs$selection
#> list()
#> 
#> $vz.int.inf.obs$by_route
#> list()
#> 
#> 
#> $vz.int.inf.pred
#> $vz.int.inf.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.int.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vz.int.inf.pred$pretty_name
#> [1] "Vz (based on AUCint,inf,pred)"
#> 
#> $vz.int.inf.pred$desc
#> [1] "Vz (AUCint,inf,pred)"
#> 
#> $vz.int.inf.pred$formalsmap
#> $vz.int.inf.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> 
#> $vz.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vz.int.inf.pred$depends
#> [1] "cl.int.inf.pred" "lambda.z"       
#> 
#> $vz.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $vz.int.inf.pred$pptestcd_cdisc
#> [1] "VZIP"
#> 
#> $vz.int.inf.pred$pptest_cdisc
#> [1] "Vz (AUCint,inf,pred)"
#> 
#> $vz.int.inf.pred$formula
#> [1] "$V_{z,\\text{int},\\infty,\\text{pred}} = \\frac{CL_{\\text{int},\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.int.inf.pred$formula_note
#> NULL
#> 
#> $vz.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vz.int.inf.pred$selection
#> list()
#> 
#> $vz.int.inf.pred$by_route
#> list()
#> 
#> 
#> $vz.iv.inf.obs
#> $vz.iv.inf.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vz.iv.inf.obs$pretty_name
#> [1] "Vz (for IV dosing, based on AUCinf,obs)"
#> 
#> $vz.iv.inf.obs$desc
#> [1] "Vz (IV, AUCinf,obs)"
#> 
#> $vz.iv.inf.obs$formalsmap
#> $vz.iv.inf.obs$formalsmap$cl
#> [1] "cl.iv.inf.obs"
#> 
#> 
#> $vz.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vz.iv.inf.obs$depends
#> [1] "cl.iv.inf.obs" "lambda.z"     
#> 
#> $vz.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $vz.iv.inf.obs$pptestcd_cdisc
#> [1] "VZO"
#> 
#> $vz.iv.inf.obs$pptest_cdisc
#> [1] "Vz Obs"
#> 
#> $vz.iv.inf.obs$formula
#> [1] "$V_{z,\\text{iv},\\infty,\\text{obs}} = \\frac{CL_{\\text{iv},\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.iv.inf.obs$formula_note
#> NULL
#> 
#> $vz.iv.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vz.iv.inf.obs$selection
#> list()
#> 
#> $vz.iv.inf.obs$by_route
#> list()
#> 
#> $vz.iv.inf.obs$historical_names
#> [1] "vz.iv.obs"
#> 
#> 
#> $vz.iv.inf.pred
#> $vz.iv.inf.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vz.iv.inf.pred$pretty_name
#> [1] "Vz (for IV dosing, based on AUCinf,pred)"
#> 
#> $vz.iv.inf.pred$desc
#> [1] "Vz (IV, AUCinf,pred)"
#> 
#> $vz.iv.inf.pred$formalsmap
#> $vz.iv.inf.pred$formalsmap$cl
#> [1] "cl.iv.inf.pred"
#> 
#> 
#> $vz.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vz.iv.inf.pred$depends
#> [1] "cl.iv.inf.pred" "lambda.z"      
#> 
#> $vz.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $vz.iv.inf.pred$pptestcd_cdisc
#> [1] "VZP"
#> 
#> $vz.iv.inf.pred$pptest_cdisc
#> [1] "Vz Pred"
#> 
#> $vz.iv.inf.pred$formula
#> [1] "$V_{z,\\text{iv},\\infty,\\text{pred}} = \\frac{CL_{\\text{iv},\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.iv.inf.pred$formula_note
#> NULL
#> 
#> $vz.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vz.iv.inf.pred$selection
#> list()
#> 
#> $vz.iv.inf.pred$by_route
#> list()
#> 
#> $vz.iv.inf.pred$historical_names
#> [1] "vz.iv.pred"
#> 
#> 
#> $vz.ivint.inf.obs
#> $vz.ivint.inf.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.ivint.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vz.ivint.inf.obs$pretty_name
#> [1] "Vz (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $vz.ivint.inf.obs$desc
#> [1] "Vz (IV, AUCint,inf,obs)"
#> 
#> $vz.ivint.inf.obs$formalsmap
#> $vz.ivint.inf.obs$formalsmap$cl
#> [1] "cl.ivint.inf.obs"
#> 
#> 
#> $vz.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vz.ivint.inf.obs$depends
#> [1] "cl.ivint.inf.obs" "lambda.z"        
#> 
#> $vz.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $vz.ivint.inf.obs$pptestcd_cdisc
#> [1] "VZWO"
#> 
#> $vz.ivint.inf.obs$pptest_cdisc
#> [1] "Vz (IV, AUCint,inf,obs)"
#> 
#> $vz.ivint.inf.obs$formula
#> [1] "$V_{z,\\text{iv},\\text{int},\\infty,\\text{obs}} = \\frac{CL_{\\text{iv},\\text{int},\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.ivint.inf.obs$formula_note
#> NULL
#> 
#> $vz.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vz.ivint.inf.obs$selection
#> list()
#> 
#> $vz.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $vz.ivint.inf.pred
#> $vz.ivint.inf.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.ivint.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vz.ivint.inf.pred$pretty_name
#> [1] "Vz (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $vz.ivint.inf.pred$desc
#> [1] "Vz (IV, AUCint,inf,pred)"
#> 
#> $vz.ivint.inf.pred$formalsmap
#> $vz.ivint.inf.pred$formalsmap$cl
#> [1] "cl.ivint.inf.pred"
#> 
#> 
#> $vz.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vz.ivint.inf.pred$depends
#> [1] "cl.ivint.inf.pred" "lambda.z"         
#> 
#> $vz.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $vz.ivint.inf.pred$pptestcd_cdisc
#> [1] "VZWP"
#> 
#> $vz.ivint.inf.pred$pptest_cdisc
#> [1] "Vz (IV, AUCint,inf,pred)"
#> 
#> $vz.ivint.inf.pred$formula
#> [1] "$V_{z,\\text{iv},\\text{int},\\infty,\\text{pred}} = \\frac{CL_{\\text{iv},\\text{int},\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.ivint.inf.pred$formula_note
#> NULL
#> 
#> $vz.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vz.ivint.inf.pred$selection
#> list()
#> 
#> $vz.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $vss.inf.obs
#> $vss.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.inf.obs$pretty_name
#> [1] "Vss (based on AUCinf,obs)"
#> 
#> $vss.inf.obs$desc
#> [1] "Vss (AUCinf,obs)"
#> 
#> $vss.inf.obs$formalsmap
#> $vss.inf.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> $vss.inf.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $vss.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.inf.obs$depends
#> [1] "cl.inf.obs"  "mrt.inf.obs"
#> 
#> $vss.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.inf.obs$pptestcd_cdisc
#> $vss.inf.obs$pptestcd_cdisc$route
#> $vss.inf.obs$pptestcd_cdisc$route$extravascular
#> [1] "VSSFO"
#> 
#> $vss.inf.obs$pptestcd_cdisc$route$intravascular
#> [1] "VSSO"
#> 
#> 
#> 
#> $vss.inf.obs$pptest_cdisc
#> $vss.inf.obs$pptest_cdisc$route
#> $vss.inf.obs$pptest_cdisc$route$extravascular
#> [1] "Vss by F Obs"
#> 
#> $vss.inf.obs$pptest_cdisc$route$intravascular
#> [1] "Vol Dist Steady State Obs"
#> 
#> 
#> 
#> $vss.inf.obs$formula
#> [1] "$V_{ss,\\infty,\\text{obs}} = CL_{\\infty,\\text{obs}} \\cdot MRT_{\\infty,\\text{obs}}$"
#> 
#> $vss.inf.obs$formula_note
#> NULL
#> 
#> $vss.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.inf.obs$selection
#> list()
#> 
#> $vss.inf.obs$by_route
#> list()
#> 
#> $vss.inf.obs$historical_names
#> [1] "vss.obs"
#> 
#> 
#> $vss.inf.pred
#> $vss.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.inf.pred$pretty_name
#> [1] "Vss (based on AUCinf,pred)"
#> 
#> $vss.inf.pred$desc
#> [1] "Vss (AUCinf,pred)"
#> 
#> $vss.inf.pred$formalsmap
#> $vss.inf.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> $vss.inf.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $vss.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.inf.pred$depends
#> [1] "cl.inf.pred"  "mrt.inf.pred"
#> 
#> $vss.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.inf.pred$pptestcd_cdisc
#> $vss.inf.pred$pptestcd_cdisc$route
#> $vss.inf.pred$pptestcd_cdisc$route$extravascular
#> [1] "VSSFP"
#> 
#> $vss.inf.pred$pptestcd_cdisc$route$intravascular
#> [1] "VSSP"
#> 
#> 
#> 
#> $vss.inf.pred$pptest_cdisc
#> $vss.inf.pred$pptest_cdisc$route
#> $vss.inf.pred$pptest_cdisc$route$extravascular
#> [1] "Vss by F Pred"
#> 
#> $vss.inf.pred$pptest_cdisc$route$intravascular
#> [1] "Vol Dist Steady State Pred"
#> 
#> 
#> 
#> $vss.inf.pred$formula
#> [1] "$V_{ss,\\infty,\\text{pred}} = CL_{\\infty,\\text{pred}} \\cdot MRT_{\\infty,\\text{pred}}$"
#> 
#> $vss.inf.pred$formula_note
#> NULL
#> 
#> $vss.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.inf.pred$selection
#> list()
#> 
#> $vss.inf.pred$by_route
#> list()
#> 
#> $vss.inf.pred$historical_names
#> [1] "vss.pred"
#> 
#> 
#> $vss.int.inf.obs
#> $vss.int.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.int.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.int.inf.obs$pretty_name
#> [1] "Vss (based on AUCint,inf,obs)"
#> 
#> $vss.int.inf.obs$desc
#> [1] "Vss (AUCint,inf,obs)"
#> 
#> $vss.int.inf.obs$formalsmap
#> $vss.int.inf.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> $vss.int.inf.obs$formalsmap$mrt
#> [1] "mrt.int.inf.obs"
#> 
#> 
#> $vss.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.int.inf.obs$depends
#> [1] "cl.int.inf.obs"  "mrt.int.inf.obs"
#> 
#> $vss.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.int.inf.obs$pptestcd_cdisc
#> [1] "VSSIO"
#> 
#> $vss.int.inf.obs$pptest_cdisc
#> [1] "Vss (AUCint,inf,obs)"
#> 
#> $vss.int.inf.obs$formula
#> [1] "$V_{ss,\\text{int},\\infty,\\text{obs}} = CL_{\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{int},\\infty,\\text{obs}}$"
#> 
#> $vss.int.inf.obs$formula_note
#> NULL
#> 
#> $vss.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.int.inf.obs$selection
#> list()
#> 
#> $vss.int.inf.obs$by_route
#> list()
#> 
#> 
#> $vss.int.inf.pred
#> $vss.int.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.int.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.int.inf.pred$pretty_name
#> [1] "Vss (based on AUCint,inf,pred)"
#> 
#> $vss.int.inf.pred$desc
#> [1] "Vss (AUCint,inf,pred)"
#> 
#> $vss.int.inf.pred$formalsmap
#> $vss.int.inf.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> $vss.int.inf.pred$formalsmap$mrt
#> [1] "mrt.int.inf.pred"
#> 
#> 
#> $vss.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.int.inf.pred$depends
#> [1] "cl.int.inf.pred"  "mrt.int.inf.pred"
#> 
#> $vss.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.int.inf.pred$pptestcd_cdisc
#> [1] "VSSIP"
#> 
#> $vss.int.inf.pred$pptest_cdisc
#> [1] "Vss (AUCint,inf,pred)"
#> 
#> $vss.int.inf.pred$formula
#> [1] "$V_{ss,\\text{int},\\infty,\\text{pred}} = CL_{\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{int},\\infty,\\text{pred}}$"
#> 
#> $vss.int.inf.pred$formula_note
#> NULL
#> 
#> $vss.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.int.inf.pred$selection
#> list()
#> 
#> $vss.int.inf.pred$by_route
#> list()
#> 
#> 
#> $vss.iv.inf.obs
#> $vss.iv.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.iv.inf.obs$pretty_name
#> [1] "Vss (for IV dosing, based on AUCinf,obs)"
#> 
#> $vss.iv.inf.obs$desc
#> [1] "Vss (IV, AUCinf,obs)"
#> 
#> $vss.iv.inf.obs$formalsmap
#> $vss.iv.inf.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> $vss.iv.inf.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $vss.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.iv.inf.obs$depends
#> [1] "cl.inf.obs"     "mrt.iv.inf.obs"
#> 
#> $vss.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.iv.inf.obs$pptestcd_cdisc
#> [1] "VSSIVO"
#> 
#> $vss.iv.inf.obs$pptest_cdisc
#> [1] "Vss (IV, AUCinf,obs)"
#> 
#> $vss.iv.inf.obs$formula
#> [1] "$V_{ss,\\text{iv},\\infty,\\text{obs}} = CL_{\\infty,\\text{obs}} \\cdot MRT_{\\text{iv},\\infty,\\text{obs}}$"
#> 
#> $vss.iv.inf.obs$formula_note
#> NULL
#> 
#> $vss.iv.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.iv.inf.obs$selection
#> list()
#> 
#> $vss.iv.inf.obs$by_route
#> $vss.iv.inf.obs$by_route$iv_bolus
#> $vss.iv.inf.obs$by_route$iv_bolus$formalsmap
#> $vss.iv.inf.obs$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.iv.inf.obs"
#> 
#> $vss.iv.inf.obs$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $vss.iv.inf.obs$by_route$iv_bolus$depends
#> [1] "cl.iv.inf.obs"  "mrt.iv.inf.obs"
#> 
#> 
#> 
#> $vss.iv.inf.obs$historical_names
#> [1] "vss.iv.obs"
#> 
#> 
#> $vss.iv.inf.pred
#> $vss.iv.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.iv.inf.pred$pretty_name
#> [1] "Vss (for IV dosing, based on AUCinf,pred)"
#> 
#> $vss.iv.inf.pred$desc
#> [1] "Vss (IV, AUCinf,pred)"
#> 
#> $vss.iv.inf.pred$formalsmap
#> $vss.iv.inf.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> $vss.iv.inf.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $vss.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.iv.inf.pred$depends
#> [1] "cl.inf.pred"     "mrt.iv.inf.pred"
#> 
#> $vss.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.iv.inf.pred$pptestcd_cdisc
#> [1] "VSSIVP"
#> 
#> $vss.iv.inf.pred$pptest_cdisc
#> [1] "Vss (IV, AUCinf,pred)"
#> 
#> $vss.iv.inf.pred$formula
#> [1] "$V_{ss,\\text{iv},\\infty,\\text{pred}} = CL_{\\infty,\\text{pred}} \\cdot MRT_{\\text{iv},\\infty,\\text{pred}}$"
#> 
#> $vss.iv.inf.pred$formula_note
#> NULL
#> 
#> $vss.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.iv.inf.pred$selection
#> list()
#> 
#> $vss.iv.inf.pred$by_route
#> $vss.iv.inf.pred$by_route$iv_bolus
#> $vss.iv.inf.pred$by_route$iv_bolus$formalsmap
#> $vss.iv.inf.pred$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.iv.inf.pred"
#> 
#> $vss.iv.inf.pred$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $vss.iv.inf.pred$by_route$iv_bolus$depends
#> [1] "cl.iv.inf.pred"  "mrt.iv.inf.pred"
#> 
#> 
#> 
#> $vss.iv.inf.pred$historical_names
#> [1] "vss.iv.pred"
#> 
#> 
#> $vss.ivint.inf.obs
#> $vss.ivint.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivint.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.ivint.inf.obs$pretty_name
#> [1] "Vss (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $vss.ivint.inf.obs$desc
#> [1] "Vss (IV, AUCint,inf,obs)"
#> 
#> $vss.ivint.inf.obs$formalsmap
#> $vss.ivint.inf.obs$formalsmap$cl
#> [1] "cl.ivint.inf.obs"
#> 
#> $vss.ivint.inf.obs$formalsmap$mrt
#> [1] "mrt.ivint.inf.obs"
#> 
#> 
#> $vss.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.ivint.inf.obs$depends
#> [1] "cl.ivint.inf.obs"  "mrt.ivint.inf.obs"
#> 
#> $vss.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.ivint.inf.obs$pptestcd_cdisc
#> [1] "VSSWO"
#> 
#> $vss.ivint.inf.obs$pptest_cdisc
#> [1] "Vss (IV, AUCint,inf,obs)"
#> 
#> $vss.ivint.inf.obs$formula
#> [1] "$V_{ss,\\text{iv},\\text{int},\\infty,\\text{obs}} = CL_{\\text{iv},\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{iv},\\text{int},\\infty,\\text{obs}}$"
#> 
#> $vss.ivint.inf.obs$formula_note
#> NULL
#> 
#> $vss.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.ivint.inf.obs$selection
#> list()
#> 
#> $vss.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $vss.ivint.inf.pred
#> $vss.ivint.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivint.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.ivint.inf.pred$pretty_name
#> [1] "Vss (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $vss.ivint.inf.pred$desc
#> [1] "Vss (IV, AUCint,inf,pred)"
#> 
#> $vss.ivint.inf.pred$formalsmap
#> $vss.ivint.inf.pred$formalsmap$cl
#> [1] "cl.ivint.inf.pred"
#> 
#> $vss.ivint.inf.pred$formalsmap$mrt
#> [1] "mrt.ivint.inf.pred"
#> 
#> 
#> $vss.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.ivint.inf.pred$depends
#> [1] "cl.ivint.inf.pred"  "mrt.ivint.inf.pred"
#> 
#> $vss.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.ivint.inf.pred$pptestcd_cdisc
#> [1] "VSSWP"
#> 
#> $vss.ivint.inf.pred$pptest_cdisc
#> [1] "Vss (IV, AUCint,inf,pred)"
#> 
#> $vss.ivint.inf.pred$formula
#> [1] "$V_{ss,\\text{iv},\\text{int},\\infty,\\text{pred}} = CL_{\\text{iv},\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{iv},\\text{int},\\infty,\\text{pred}}$"
#> 
#> $vss.ivint.inf.pred$formula_note
#> NULL
#> 
#> $vss.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.ivint.inf.pred$selection
#> list()
#> 
#> $vss.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $vss.md.inf.obs
#> $vss.md.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.md.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.md.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.md.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.md.inf.obs$pretty_name
#> [1] "Vss (for multiple dosing, based on Clast,obs)"
#> 
#> $vss.md.inf.obs$desc
#> [1] "Vss (multi-dose, AUCinf,obs)"
#> 
#> $vss.md.inf.obs$formalsmap
#> $vss.md.inf.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> $vss.md.inf.obs$formalsmap$mrt
#> [1] "mrt.md.inf.obs"
#> 
#> 
#> $vss.md.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.md.inf.obs$depends
#> [1] "cl.int.inf.obs" "mrt.md.inf.obs"
#> 
#> $vss.md.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.md.inf.obs$pptestcd_cdisc
#> [1] "VSSMDO"
#> 
#> $vss.md.inf.obs$pptest_cdisc
#> [1] "Vss (multi-dose, AUCinf,obs)"
#> 
#> $vss.md.inf.obs$formula
#> [1] "$V_{ss,\\text{md},\\infty,\\text{obs}} = CL_{\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{md},\\infty,\\text{obs}}$"
#> 
#> $vss.md.inf.obs$formula_note
#> NULL
#> 
#> $vss.md.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.md.inf.obs$selection
#> list()
#> 
#> $vss.md.inf.obs$by_route
#> list()
#> 
#> $vss.md.inf.obs$historical_names
#> [1] "vss.md.obs"
#> 
#> 
#> $vss.md.inf.pred
#> $vss.md.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.md.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.md.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.md.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.md.inf.pred$pretty_name
#> [1] "Vss (for multiple dosing, based on Clast,pred)"
#> 
#> $vss.md.inf.pred$desc
#> [1] "Vss (multi-dose, AUCinf,pred)"
#> 
#> $vss.md.inf.pred$formalsmap
#> $vss.md.inf.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> $vss.md.inf.pred$formalsmap$mrt
#> [1] "mrt.md.inf.pred"
#> 
#> 
#> $vss.md.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.md.inf.pred$depends
#> [1] "cl.int.inf.pred" "mrt.md.inf.pred"
#> 
#> $vss.md.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.md.inf.pred$pptestcd_cdisc
#> [1] "VSSMDP"
#> 
#> $vss.md.inf.pred$pptest_cdisc
#> [1] "Vss (multi-dose, AUCinf,pred)"
#> 
#> $vss.md.inf.pred$formula
#> [1] "$V_{ss,\\text{md},\\infty,\\text{pred}} = CL_{\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{md},\\infty,\\text{pred}}$"
#> 
#> $vss.md.inf.pred$formula_note
#> NULL
#> 
#> $vss.md.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.md.inf.pred$selection
#> list()
#> 
#> $vss.md.inf.pred$by_route
#> list()
#> 
#> $vss.md.inf.pred$historical_names
#> [1] "vss.md.pred"
#> 
#> 
#> $vss.ivmd.inf.obs
#> $vss.ivmd.inf.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivmd.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.ivmd.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivmd.inf.obs$unit_type
#> [1] "volume"
#> 
#> $vss.ivmd.inf.obs$pretty_name
#> [1] "Vss (for multiple dosing of an IV infusion, based on Clast,obs)"
#> 
#> $vss.ivmd.inf.obs$desc
#> [1] "Vss (IV, multi-dose, AUCinf,obs)"
#> 
#> $vss.ivmd.inf.obs$formalsmap
#> $vss.ivmd.inf.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> $vss.ivmd.inf.obs$formalsmap$mrt
#> [1] "mrt.ivmd.inf.obs"
#> 
#> 
#> $vss.ivmd.inf.obs$formalsmap_sparse
#> list()
#> 
#> $vss.ivmd.inf.obs$depends
#> [1] "cl.int.inf.obs"   "mrt.ivmd.inf.obs"
#> 
#> $vss.ivmd.inf.obs$datatype
#> [1] "interval"
#> 
#> $vss.ivmd.inf.obs$pptestcd_cdisc
#> [1] "VSSMO"
#> 
#> $vss.ivmd.inf.obs$pptest_cdisc
#> [1] "Vss (IV, multi-dose, AUCinf,obs)"
#> 
#> $vss.ivmd.inf.obs$formula
#> [1] "$V_{ss,\\text{iv},\\text{md},\\infty,\\text{obs}} = CL_{\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{iv},\\text{md},\\infty,\\text{obs}}$"
#> 
#> $vss.ivmd.inf.obs$formula_note
#> NULL
#> 
#> $vss.ivmd.inf.obs$tier
#> [1] "uncommon"
#> 
#> $vss.ivmd.inf.obs$selection
#> list()
#> 
#> $vss.ivmd.inf.obs$by_route
#> $vss.ivmd.inf.obs$by_route$iv_bolus
#> $vss.ivmd.inf.obs$by_route$iv_bolus$formalsmap
#> $vss.ivmd.inf.obs$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.ivint.inf.obs"
#> 
#> $vss.ivmd.inf.obs$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.ivmd.inf.obs"
#> 
#> 
#> $vss.ivmd.inf.obs$by_route$iv_bolus$depends
#> [1] "cl.ivint.inf.obs" "mrt.ivmd.inf.obs"
#> 
#> 
#> 
#> $vss.ivmd.inf.obs$historical_names
#> [1] "vss.ivmd.obs"
#> 
#> 
#> $vss.ivmd.inf.pred
#> $vss.ivmd.inf.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivmd.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.ivmd.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivmd.inf.pred$unit_type
#> [1] "volume"
#> 
#> $vss.ivmd.inf.pred$pretty_name
#> [1] "Vss (for multiple dosing of an IV infusion, based on Clast,pred)"
#> 
#> $vss.ivmd.inf.pred$desc
#> [1] "Vss (IV, multi-dose, AUCinf,pred)"
#> 
#> $vss.ivmd.inf.pred$formalsmap
#> $vss.ivmd.inf.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> $vss.ivmd.inf.pred$formalsmap$mrt
#> [1] "mrt.ivmd.inf.pred"
#> 
#> 
#> $vss.ivmd.inf.pred$formalsmap_sparse
#> list()
#> 
#> $vss.ivmd.inf.pred$depends
#> [1] "cl.int.inf.pred"   "mrt.ivmd.inf.pred"
#> 
#> $vss.ivmd.inf.pred$datatype
#> [1] "interval"
#> 
#> $vss.ivmd.inf.pred$pptestcd_cdisc
#> [1] "VSSMP"
#> 
#> $vss.ivmd.inf.pred$pptest_cdisc
#> [1] "Vss (IV, multi-dose, AUCinf,pred)"
#> 
#> $vss.ivmd.inf.pred$formula
#> [1] "$V_{ss,\\text{iv},\\text{md},\\infty,\\text{pred}} = CL_{\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{iv},\\text{md},\\infty,\\text{pred}}$"
#> 
#> $vss.ivmd.inf.pred$formula_note
#> NULL
#> 
#> $vss.ivmd.inf.pred$tier
#> [1] "uncommon"
#> 
#> $vss.ivmd.inf.pred$selection
#> list()
#> 
#> $vss.ivmd.inf.pred$by_route
#> $vss.ivmd.inf.pred$by_route$iv_bolus
#> $vss.ivmd.inf.pred$by_route$iv_bolus$formalsmap
#> $vss.ivmd.inf.pred$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.ivint.inf.pred"
#> 
#> $vss.ivmd.inf.pred$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.ivmd.inf.pred"
#> 
#> 
#> $vss.ivmd.inf.pred$by_route$iv_bolus$depends
#> [1] "cl.ivint.inf.pred" "mrt.ivmd.inf.pred"
#> 
#> 
#> 
#> $vss.ivmd.inf.pred$historical_names
#> [1] "vss.ivmd.pred"
#> 
#> 
#> $cav.int.inf.obs
#> $cav.int.inf.obs$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cav.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cav.int.inf.obs$unit_type
#> [1] "conc"
#> 
#> $cav.int.inf.obs$pretty_name
#> [1] "Cav (based on AUCint,inf,obs)"
#> 
#> $cav.int.inf.obs$desc
#> [1] "Cav (AUCint,inf,obs)"
#> 
#> $cav.int.inf.obs$formalsmap
#> $cav.int.inf.obs$formalsmap$auc
#> [1] "aucint.inf.obs"
#> 
#> 
#> $cav.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cav.int.inf.obs$depends
#> [1] "aucint.inf.obs"
#> 
#> $cav.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $cav.int.inf.obs$pptestcd_cdisc
#> [1] "CAVGINO"
#> 
#> $cav.int.inf.obs$pptest_cdisc
#> [1] "Cav (AUCint,inf,obs)"
#> 
#> $cav.int.inf.obs$formula
#> [1] "$C_{av,\\text{int},\\infty,\\text{obs}} = \\frac{AUC_{\\text{int},\\infty,\\text{obs}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.int.inf.obs$formula_note
#> NULL
#> 
#> $cav.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $cav.int.inf.obs$selection
#> list()
#> 
#> $cav.int.inf.obs$by_route
#> list()
#> 
#> 
#> $cav.int.inf.pred
#> $cav.int.inf.pred$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cav.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cav.int.inf.pred$unit_type
#> [1] "conc"
#> 
#> $cav.int.inf.pred$pretty_name
#> [1] "Cav (based on AUCint,inf,pred)"
#> 
#> $cav.int.inf.pred$desc
#> [1] "Cav (AUCint,inf,pred)"
#> 
#> $cav.int.inf.pred$formalsmap
#> $cav.int.inf.pred$formalsmap$auc
#> [1] "aucint.inf.pred"
#> 
#> 
#> $cav.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cav.int.inf.pred$depends
#> [1] "aucint.inf.pred"
#> 
#> $cav.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $cav.int.inf.pred$pptestcd_cdisc
#> [1] "CAVGINP"
#> 
#> $cav.int.inf.pred$pptest_cdisc
#> [1] "Cav (AUCint,inf,pred)"
#> 
#> $cav.int.inf.pred$formula
#> [1] "$C_{av,\\text{int},\\infty,\\text{pred}} = \\frac{AUC_{\\text{int},\\infty,\\text{pred}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.int.inf.pred$formula_note
#> NULL
#> 
#> $cav.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cav.int.inf.pred$selection
#> list()
#> 
#> $cav.int.inf.pred$by_route
#> list()
#> 
#> 
#> $cav.ivint.inf.obs
#> $cav.ivint.inf.obs$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $cav.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $cav.ivint.inf.obs$unit_type
#> [1] "conc"
#> 
#> $cav.ivint.inf.obs$pretty_name
#> [1] "Cav (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $cav.ivint.inf.obs$desc
#> [1] "Cav (IV, AUCint,inf,obs)"
#> 
#> $cav.ivint.inf.obs$formalsmap
#> $cav.ivint.inf.obs$formalsmap$auc
#> [1] "aucivint.inf.obs"
#> 
#> 
#> $cav.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $cav.ivint.inf.obs$depends
#> [1] "aucivint.inf.obs"
#> 
#> $cav.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $cav.ivint.inf.obs$pptestcd_cdisc
#> [1] "CAVGIVIO"
#> 
#> $cav.ivint.inf.obs$pptest_cdisc
#> [1] "Cav (IV, AUCint,inf,obs)"
#> 
#> $cav.ivint.inf.obs$formula
#> [1] "$C_{av,\\text{iv},\\text{int},\\infty,\\text{obs}} = \\frac{AUC_{\\text{iv},\\text{int},\\infty,\\text{obs}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.ivint.inf.obs$formula_note
#> NULL
#> 
#> $cav.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $cav.ivint.inf.obs$selection
#> list()
#> 
#> $cav.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $cav.ivint.inf.pred
#> $cav.ivint.inf.pred$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $cav.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $cav.ivint.inf.pred$unit_type
#> [1] "conc"
#> 
#> $cav.ivint.inf.pred$pretty_name
#> [1] "Cav (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $cav.ivint.inf.pred$desc
#> [1] "Cav (IV, AUCint,inf,pred)"
#> 
#> $cav.ivint.inf.pred$formalsmap
#> $cav.ivint.inf.pred$formalsmap$auc
#> [1] "aucivint.inf.pred"
#> 
#> 
#> $cav.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $cav.ivint.inf.pred$depends
#> [1] "aucivint.inf.pred"
#> 
#> $cav.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $cav.ivint.inf.pred$pptestcd_cdisc
#> [1] "CAVGIVIP"
#> 
#> $cav.ivint.inf.pred$pptest_cdisc
#> [1] "Cav (IV, AUCint,inf,pred)"
#> 
#> $cav.ivint.inf.pred$formula
#> [1] "$C_{av,\\text{iv},\\text{int},\\infty,\\text{pred}} = \\frac{AUC_{\\text{iv},\\text{int},\\infty,\\text{pred}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav.ivint.inf.pred$formula_note
#> NULL
#> 
#> $cav.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $cav.ivint.inf.pred$selection
#> list()
#> 
#> $cav.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $ratio.aucinf.obs
#> $ratio.aucinf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucinf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucinf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucinf.obs$pretty_name
#> [1] "Ratio of AUCinf,obs to reference"
#> 
#> $ratio.aucinf.obs$desc
#> [1] "Ratio of AUCinf,obs to reference"
#> 
#> $ratio.aucinf.obs$formalsmap
#> $ratio.aucinf.obs$formalsmap$test
#> [1] "aucinf.obs"
#> 
#> $ratio.aucinf.obs$formalsmap$reference
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucinf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.aucinf.obs$depends
#> [1] "aucinf.obs"
#> 
#> $ratio.aucinf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.aucinf.obs$pptestcd_cdisc
#> [1] "RAUCIFO"
#> 
#> $ratio.aucinf.obs$pptest_cdisc
#> [1] "Ratio of AUCinf,obs to Reference"
#> 
#> $ratio.aucinf.obs$formula
#> NULL
#> 
#> $ratio.aucinf.obs$formula_note
#> NULL
#> 
#> $ratio.aucinf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.aucinf.obs$selection
#> $ratio.aucinf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucinf.obs$by_route
#> list()
#> 
#> 
#> $ratio.aucinf.pred
#> $ratio.aucinf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucinf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucinf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucinf.pred$pretty_name
#> [1] "Ratio of AUCinf,pred to reference"
#> 
#> $ratio.aucinf.pred$desc
#> [1] "Ratio of AUCinf,pred to reference"
#> 
#> $ratio.aucinf.pred$formalsmap
#> $ratio.aucinf.pred$formalsmap$test
#> [1] "aucinf.pred"
#> 
#> $ratio.aucinf.pred$formalsmap$reference
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucinf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.aucinf.pred$depends
#> [1] "aucinf.pred"
#> 
#> $ratio.aucinf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.aucinf.pred$pptestcd_cdisc
#> [1] "RAUCIFP"
#> 
#> $ratio.aucinf.pred$pptest_cdisc
#> [1] "Ratio of AUCinf,pred to Reference"
#> 
#> $ratio.aucinf.pred$formula
#> NULL
#> 
#> $ratio.aucinf.pred$formula_note
#> NULL
#> 
#> $ratio.aucinf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.aucinf.pred$selection
#> $ratio.aucinf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucinf.pred$by_route
#> list()
#> 
#> 
#> $thalf.eff.inf.obs
#> $thalf.eff.inf.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.inf.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.inf.obs$pretty_name
#> [1] "Effective half-life (based on MRT,obs)"
#> 
#> $thalf.eff.inf.obs$desc
#> [1] "Effective HL (AUCinf,obs)"
#> 
#> $thalf.eff.inf.obs$formalsmap
#> $thalf.eff.inf.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $thalf.eff.inf.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.inf.obs$depends
#> [1] "mrt.inf.obs"
#> 
#> $thalf.eff.inf.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.inf.obs$pptestcd_cdisc
#> [1] "EFFOHL"
#> 
#> $thalf.eff.inf.obs$pptest_cdisc
#> [1] "Effective HL (AUCinf,obs)"
#> 
#> $thalf.eff.inf.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.inf.obs$formula_note
#> NULL
#> 
#> $thalf.eff.inf.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.inf.obs$selection
#> list()
#> 
#> $thalf.eff.inf.obs$by_route
#> list()
#> 
#> $thalf.eff.inf.obs$historical_names
#> [1] "thalf.eff.obs"
#> 
#> 
#> $thalf.eff.inf.pred
#> $thalf.eff.inf.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.inf.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.inf.pred$pretty_name
#> [1] "Effective half-life (based on MRT,pred)"
#> 
#> $thalf.eff.inf.pred$desc
#> [1] "Effective HL (AUCinf,pred)"
#> 
#> $thalf.eff.inf.pred$formalsmap
#> $thalf.eff.inf.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $thalf.eff.inf.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.inf.pred$depends
#> [1] "mrt.inf.pred"
#> 
#> $thalf.eff.inf.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.inf.pred$pptestcd_cdisc
#> [1] "EFFPHL"
#> 
#> $thalf.eff.inf.pred$pptest_cdisc
#> [1] "Effective HL (AUCinf,pred)"
#> 
#> $thalf.eff.inf.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.inf.pred$formula_note
#> NULL
#> 
#> $thalf.eff.inf.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.inf.pred$selection
#> list()
#> 
#> $thalf.eff.inf.pred$by_route
#> list()
#> 
#> $thalf.eff.inf.pred$historical_names
#> [1] "thalf.eff.pred"
#> 
#> 
#> $thalf.eff.int.inf.obs
#> $thalf.eff.int.inf.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.int.inf.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.int.inf.obs$pretty_name
#> [1] "Effective half-life (based on MRTint,inf,obs)"
#> 
#> $thalf.eff.int.inf.obs$desc
#> [1] "Effective HL (AUCint,inf,obs)"
#> 
#> $thalf.eff.int.inf.obs$formalsmap
#> $thalf.eff.int.inf.obs$formalsmap$mrt
#> [1] "mrt.int.inf.obs"
#> 
#> 
#> $thalf.eff.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.int.inf.obs$depends
#> [1] "mrt.int.inf.obs"
#> 
#> $thalf.eff.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.int.inf.obs$pptestcd_cdisc
#> [1] "EFFIOHL"
#> 
#> $thalf.eff.int.inf.obs$pptest_cdisc
#> [1] "Effective HL (AUCint,inf,obs)"
#> 
#> $thalf.eff.int.inf.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\text{int},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\text{int},\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.int.inf.obs$formula_note
#> NULL
#> 
#> $thalf.eff.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.int.inf.obs$selection
#> list()
#> 
#> $thalf.eff.int.inf.obs$by_route
#> list()
#> 
#> 
#> $thalf.eff.int.inf.pred
#> $thalf.eff.int.inf.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.int.inf.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.int.inf.pred$pretty_name
#> [1] "Effective half-life (based on MRTint,inf,pred)"
#> 
#> $thalf.eff.int.inf.pred$desc
#> [1] "Effective HL (AUCint,inf,pred)"
#> 
#> $thalf.eff.int.inf.pred$formalsmap
#> $thalf.eff.int.inf.pred$formalsmap$mrt
#> [1] "mrt.int.inf.pred"
#> 
#> 
#> $thalf.eff.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.int.inf.pred$depends
#> [1] "mrt.int.inf.pred"
#> 
#> $thalf.eff.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.int.inf.pred$pptestcd_cdisc
#> [1] "EFFIPHL"
#> 
#> $thalf.eff.int.inf.pred$pptest_cdisc
#> [1] "Effective HL (AUCint,inf,pred)"
#> 
#> $thalf.eff.int.inf.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\text{int},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\text{int},\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.int.inf.pred$formula_note
#> NULL
#> 
#> $thalf.eff.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.int.inf.pred$selection
#> list()
#> 
#> $thalf.eff.int.inf.pred$by_route
#> list()
#> 
#> 
#> $thalf.eff.iv.inf.obs
#> $thalf.eff.iv.inf.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.inf.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.inf.obs$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRT,obs)"
#> 
#> $thalf.eff.iv.inf.obs$desc
#> [1] "Effective HL (IV, AUCinf,obs)"
#> 
#> $thalf.eff.iv.inf.obs$formalsmap
#> $thalf.eff.iv.inf.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $thalf.eff.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.inf.obs$depends
#> [1] "mrt.iv.inf.obs"
#> 
#> $thalf.eff.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.inf.obs$pptestcd_cdisc
#> [1] "EFFIVOHL"
#> 
#> $thalf.eff.iv.inf.obs$pptest_cdisc
#> [1] "Effective HL (IV, AUCinf,obs)"
#> 
#> $thalf.eff.iv.inf.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\text{iv},\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.iv.inf.obs$formula_note
#> NULL
#> 
#> $thalf.eff.iv.inf.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.inf.obs$selection
#> list()
#> 
#> $thalf.eff.iv.inf.obs$by_route
#> list()
#> 
#> $thalf.eff.iv.inf.obs$historical_names
#> [1] "thalf.eff.iv.obs"
#> 
#> 
#> $thalf.eff.iv.inf.pred
#> $thalf.eff.iv.inf.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.inf.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.inf.pred$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRT,pred)"
#> 
#> $thalf.eff.iv.inf.pred$desc
#> [1] "Effective HL (IV, AUCinf,pred)"
#> 
#> $thalf.eff.iv.inf.pred$formalsmap
#> $thalf.eff.iv.inf.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $thalf.eff.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.inf.pred$depends
#> [1] "mrt.iv.inf.pred"
#> 
#> $thalf.eff.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.inf.pred$pptestcd_cdisc
#> [1] "EFFIVPHL"
#> 
#> $thalf.eff.iv.inf.pred$pptest_cdisc
#> [1] "Effective HL (IV, AUCinf,pred)"
#> 
#> $thalf.eff.iv.inf.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\text{iv},\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.iv.inf.pred$formula_note
#> NULL
#> 
#> $thalf.eff.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.inf.pred$selection
#> list()
#> 
#> $thalf.eff.iv.inf.pred$by_route
#> list()
#> 
#> $thalf.eff.iv.inf.pred$historical_names
#> [1] "thalf.eff.iv.pred"
#> 
#> 
#> $thalf.eff.ivint.inf.obs
#> $thalf.eff.ivint.inf.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.ivint.inf.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.ivint.inf.obs$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTint,inf,obs)"
#> 
#> $thalf.eff.ivint.inf.obs$desc
#> [1] "Effective HL (IV, AUCint,inf,obs)"
#> 
#> $thalf.eff.ivint.inf.obs$formalsmap
#> $thalf.eff.ivint.inf.obs$formalsmap$mrt
#> [1] "mrt.ivint.inf.obs"
#> 
#> 
#> $thalf.eff.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.ivint.inf.obs$depends
#> [1] "mrt.ivint.inf.obs"
#> 
#> $thalf.eff.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.ivint.inf.obs$pptestcd_cdisc
#> [1] "EFFWOHL"
#> 
#> $thalf.eff.ivint.inf.obs$pptest_cdisc
#> [1] "Effective HL (IV, AUCint,inf,obs)"
#> 
#> $thalf.eff.ivint.inf.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{int},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{int},\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.ivint.inf.obs$formula_note
#> NULL
#> 
#> $thalf.eff.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.ivint.inf.obs$selection
#> list()
#> 
#> $thalf.eff.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $thalf.eff.ivint.inf.pred
#> $thalf.eff.ivint.inf.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.ivint.inf.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.ivint.inf.pred$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRTint,inf,pred)"
#> 
#> $thalf.eff.ivint.inf.pred$desc
#> [1] "Effective HL (IV, AUCint,inf,pred)"
#> 
#> $thalf.eff.ivint.inf.pred$formalsmap
#> $thalf.eff.ivint.inf.pred$formalsmap$mrt
#> [1] "mrt.ivint.inf.pred"
#> 
#> 
#> $thalf.eff.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.ivint.inf.pred$depends
#> [1] "mrt.ivint.inf.pred"
#> 
#> $thalf.eff.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.ivint.inf.pred$pptestcd_cdisc
#> [1] "EFFWPHL"
#> 
#> $thalf.eff.ivint.inf.pred$pptest_cdisc
#> [1] "Effective HL (IV, AUCint,inf,pred)"
#> 
#> $thalf.eff.ivint.inf.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\text{int},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\text{iv},\\text{int},\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.ivint.inf.pred$formula_note
#> NULL
#> 
#> $thalf.eff.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.ivint.inf.pred$selection
#> list()
#> 
#> $thalf.eff.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $kel.inf.obs
#> $kel.inf.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.inf.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.inf.obs$pretty_name
#> [1] "Kel (based on AUCinf,obs)"
#> 
#> $kel.inf.obs$desc
#> [1] "Kel (AUCinf,obs)"
#> 
#> $kel.inf.obs$formalsmap
#> $kel.inf.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $kel.inf.obs$formalsmap_sparse
#> list()
#> 
#> $kel.inf.obs$depends
#> [1] "mrt.inf.obs"
#> 
#> $kel.inf.obs$datatype
#> [1] "interval"
#> 
#> $kel.inf.obs$pptestcd_cdisc
#> [1] "KELOS"
#> 
#> $kel.inf.obs$pptest_cdisc
#> [1] "Kel (AUCinf,obs)"
#> 
#> $kel.inf.obs$formula
#> [1] "$k_{el,\\infty,\\text{obs}} = \\frac{1}{MRT_{\\infty,\\text{obs}}}$"
#> 
#> $kel.inf.obs$formula_note
#> NULL
#> 
#> $kel.inf.obs$tier
#> [1] "uncommon"
#> 
#> $kel.inf.obs$selection
#> list()
#> 
#> $kel.inf.obs$by_route
#> list()
#> 
#> $kel.inf.obs$historical_names
#> [1] "kel.obs"
#> 
#> 
#> $kel.inf.pred
#> $kel.inf.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.inf.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.inf.pred$pretty_name
#> [1] "Kel (based on AUCinf,pred)"
#> 
#> $kel.inf.pred$desc
#> [1] "Kel (AUCinf,pred)"
#> 
#> $kel.inf.pred$formalsmap
#> $kel.inf.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $kel.inf.pred$formalsmap_sparse
#> list()
#> 
#> $kel.inf.pred$depends
#> [1] "mrt.inf.pred"
#> 
#> $kel.inf.pred$datatype
#> [1] "interval"
#> 
#> $kel.inf.pred$pptestcd_cdisc
#> [1] "KELP"
#> 
#> $kel.inf.pred$pptest_cdisc
#> [1] "Kel (AUCinf,pred)"
#> 
#> $kel.inf.pred$formula
#> [1] "$k_{el,\\infty,\\text{pred}} = \\frac{1}{MRT_{\\infty,\\text{pred}}}$"
#> 
#> $kel.inf.pred$formula_note
#> NULL
#> 
#> $kel.inf.pred$tier
#> [1] "uncommon"
#> 
#> $kel.inf.pred$selection
#> list()
#> 
#> $kel.inf.pred$by_route
#> list()
#> 
#> $kel.inf.pred$historical_names
#> [1] "kel.pred"
#> 
#> 
#> $kel.int.inf.obs
#> $kel.int.inf.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.int.inf.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.int.inf.obs$pretty_name
#> [1] "Kel (based on AUCint,inf,obs)"
#> 
#> $kel.int.inf.obs$desc
#> [1] "Kel (AUCint,inf,obs)"
#> 
#> $kel.int.inf.obs$formalsmap
#> $kel.int.inf.obs$formalsmap$mrt
#> [1] "mrt.int.inf.obs"
#> 
#> 
#> $kel.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $kel.int.inf.obs$depends
#> [1] "mrt.int.inf.obs"
#> 
#> $kel.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $kel.int.inf.obs$pptestcd_cdisc
#> [1] "KELIO"
#> 
#> $kel.int.inf.obs$pptest_cdisc
#> [1] "Kel (AUCint,inf,obs)"
#> 
#> $kel.int.inf.obs$formula
#> [1] "$k_{el,\\text{int},\\infty,\\text{obs}} = \\frac{1}{MRT_{\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $kel.int.inf.obs$formula_note
#> NULL
#> 
#> $kel.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $kel.int.inf.obs$selection
#> list()
#> 
#> $kel.int.inf.obs$by_route
#> list()
#> 
#> 
#> $kel.int.inf.pred
#> $kel.int.inf.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.int.inf.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.int.inf.pred$pretty_name
#> [1] "Kel (based on AUCint,inf,pred)"
#> 
#> $kel.int.inf.pred$desc
#> [1] "Kel (AUCint,inf,pred)"
#> 
#> $kel.int.inf.pred$formalsmap
#> $kel.int.inf.pred$formalsmap$mrt
#> [1] "mrt.int.inf.pred"
#> 
#> 
#> $kel.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $kel.int.inf.pred$depends
#> [1] "mrt.int.inf.pred"
#> 
#> $kel.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $kel.int.inf.pred$pptestcd_cdisc
#> [1] "KELIP"
#> 
#> $kel.int.inf.pred$pptest_cdisc
#> [1] "Kel (AUCint,inf,pred)"
#> 
#> $kel.int.inf.pred$formula
#> [1] "$k_{el,\\text{int},\\infty,\\text{pred}} = \\frac{1}{MRT_{\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $kel.int.inf.pred$formula_note
#> NULL
#> 
#> $kel.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $kel.int.inf.pred$selection
#> list()
#> 
#> $kel.int.inf.pred$by_route
#> list()
#> 
#> 
#> $kel.iv.inf.obs
#> $kel.iv.inf.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.inf.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.inf.obs$pretty_name
#> [1] "Kel (for IV dosing, based on AUCinf,obs)"
#> 
#> $kel.iv.inf.obs$desc
#> [1] "Kel (IV, AUCinf,obs)"
#> 
#> $kel.iv.inf.obs$formalsmap
#> $kel.iv.inf.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $kel.iv.inf.obs$formalsmap_sparse
#> list()
#> 
#> $kel.iv.inf.obs$depends
#> [1] "mrt.iv.inf.obs"
#> 
#> $kel.iv.inf.obs$datatype
#> [1] "interval"
#> 
#> $kel.iv.inf.obs$pptestcd_cdisc
#> [1] "KELIVOS"
#> 
#> $kel.iv.inf.obs$pptest_cdisc
#> [1] "Kel (IV, AUCinf,obs)"
#> 
#> $kel.iv.inf.obs$formula
#> [1] "$k_{el,\\text{iv},\\infty,\\text{obs}} = \\frac{1}{MRT_{\\text{iv},\\infty,\\text{obs}}}$"
#> 
#> $kel.iv.inf.obs$formula_note
#> NULL
#> 
#> $kel.iv.inf.obs$tier
#> [1] "uncommon"
#> 
#> $kel.iv.inf.obs$selection
#> list()
#> 
#> $kel.iv.inf.obs$by_route
#> list()
#> 
#> $kel.iv.inf.obs$historical_names
#> [1] "kel.iv.obs"
#> 
#> 
#> $kel.iv.inf.pred
#> $kel.iv.inf.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.inf.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.inf.pred$pretty_name
#> [1] "Kel (for IV dosing, based on AUCinf,pred)"
#> 
#> $kel.iv.inf.pred$desc
#> [1] "Kel (IV, AUCinf,pred)"
#> 
#> $kel.iv.inf.pred$formalsmap
#> $kel.iv.inf.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $kel.iv.inf.pred$formalsmap_sparse
#> list()
#> 
#> $kel.iv.inf.pred$depends
#> [1] "mrt.iv.inf.pred"
#> 
#> $kel.iv.inf.pred$datatype
#> [1] "interval"
#> 
#> $kel.iv.inf.pred$pptestcd_cdisc
#> [1] "KELIVP"
#> 
#> $kel.iv.inf.pred$pptest_cdisc
#> [1] "Kel (IV, AUCinf,pred)"
#> 
#> $kel.iv.inf.pred$formula
#> [1] "$k_{el,\\text{iv},\\infty,\\text{pred}} = \\frac{1}{MRT_{\\text{iv},\\infty,\\text{pred}}}$"
#> 
#> $kel.iv.inf.pred$formula_note
#> NULL
#> 
#> $kel.iv.inf.pred$tier
#> [1] "uncommon"
#> 
#> $kel.iv.inf.pred$selection
#> list()
#> 
#> $kel.iv.inf.pred$by_route
#> list()
#> 
#> $kel.iv.inf.pred$historical_names
#> [1] "kel.iv.pred"
#> 
#> 
#> $kel.ivint.inf.obs
#> $kel.ivint.inf.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.ivint.inf.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.ivint.inf.obs$pretty_name
#> [1] "Kel (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $kel.ivint.inf.obs$desc
#> [1] "Kel (IV, AUCint,inf,obs)"
#> 
#> $kel.ivint.inf.obs$formalsmap
#> $kel.ivint.inf.obs$formalsmap$mrt
#> [1] "mrt.ivint.inf.obs"
#> 
#> 
#> $kel.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $kel.ivint.inf.obs$depends
#> [1] "mrt.ivint.inf.obs"
#> 
#> $kel.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $kel.ivint.inf.obs$pptestcd_cdisc
#> [1] "KELWO"
#> 
#> $kel.ivint.inf.obs$pptest_cdisc
#> [1] "Kel (IV, AUCint,inf,obs)"
#> 
#> $kel.ivint.inf.obs$formula
#> [1] "$k_{el,\\text{iv},\\text{int},\\infty,\\text{obs}} = \\frac{1}{MRT_{\\text{iv},\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $kel.ivint.inf.obs$formula_note
#> NULL
#> 
#> $kel.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $kel.ivint.inf.obs$selection
#> list()
#> 
#> $kel.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $kel.ivint.inf.pred
#> $kel.ivint.inf.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.ivint.inf.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.ivint.inf.pred$pretty_name
#> [1] "Kel (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $kel.ivint.inf.pred$desc
#> [1] "Kel (IV, AUCint,inf,pred)"
#> 
#> $kel.ivint.inf.pred$formalsmap
#> $kel.ivint.inf.pred$formalsmap$mrt
#> [1] "mrt.ivint.inf.pred"
#> 
#> 
#> $kel.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $kel.ivint.inf.pred$depends
#> [1] "mrt.ivint.inf.pred"
#> 
#> $kel.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $kel.ivint.inf.pred$pptestcd_cdisc
#> [1] "KELWP"
#> 
#> $kel.ivint.inf.pred$pptest_cdisc
#> [1] "Kel (IV, AUCint,inf,pred)"
#> 
#> $kel.ivint.inf.pred$formula
#> [1] "$k_{el,\\text{iv},\\text{int},\\infty,\\text{pred}} = \\frac{1}{MRT_{\\text{iv},\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $kel.ivint.inf.pred$formula_note
#> NULL
#> 
#> $kel.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $kel.ivint.inf.pred$selection
#> list()
#> 
#> $kel.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $auclast.dn
#> $auclast.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $auclast.dn$FUN_sparse
#> [1] NA
#> 
#> $auclast.dn$values
#> [1] FALSE  TRUE
#> 
#> $auclast.dn$unit_type
#> [1] "auc_dosenorm"
#> 
#> $auclast.dn$pretty_name
#> [1] "AUClast (dose-normalized)"
#> 
#> $auclast.dn$desc
#> [1] "Dose-normalized auclast"
#> 
#> $auclast.dn$formalsmap
#> $auclast.dn$formalsmap$parameter
#> [1] "auclast"
#> 
#> $auclast.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $auclast.dn$formalsmap_sparse
#> list()
#> 
#> $auclast.dn$depends
#> [1] "auclast" "totdose"
#> 
#> $auclast.dn$datatype
#> [1] "interval"
#> 
#> $auclast.dn$pptestcd_cdisc
#> [1] "AUCLSTD"
#> 
#> $auclast.dn$pptest_cdisc
#> [1] "AUC to Last Nonzero Conc by Dose"
#> 
#> $auclast.dn$formula
#> [1] "$AUC_{\\text{last},dn} = \\frac{AUC_{\\text{last}}}{Dose}$"
#> 
#> $auclast.dn$formula_note
#> NULL
#> 
#> $auclast.dn$tier
#> [1] "uncommon"
#> 
#> $auclast.dn$selection
#> list()
#> 
#> $auclast.dn$by_route
#> list()
#> 
#> 
#> $aucall.dn
#> $aucall.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aucall.dn$FUN_sparse
#> [1] NA
#> 
#> $aucall.dn$values
#> [1] FALSE  TRUE
#> 
#> $aucall.dn$unit_type
#> [1] "auc_dosenorm"
#> 
#> $aucall.dn$pretty_name
#> [1] "AUCall (dose-normalized)"
#> 
#> $aucall.dn$desc
#> [1] "Dose-normalized aucall"
#> 
#> $aucall.dn$formalsmap
#> $aucall.dn$formalsmap$parameter
#> [1] "aucall"
#> 
#> $aucall.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aucall.dn$formalsmap_sparse
#> list()
#> 
#> $aucall.dn$depends
#> [1] "aucall"  "totdose"
#> 
#> $aucall.dn$datatype
#> [1] "interval"
#> 
#> $aucall.dn$pptestcd_cdisc
#> [1] "AUCALLD"
#> 
#> $aucall.dn$pptest_cdisc
#> [1] "AUC All by Dose"
#> 
#> $aucall.dn$formula
#> [1] "$AUC_{\\text{all},dn} = \\frac{AUC_{\\text{all}}}{Dose}$"
#> 
#> $aucall.dn$formula_note
#> NULL
#> 
#> $aucall.dn$tier
#> [1] "uncommon"
#> 
#> $aucall.dn$selection
#> list()
#> 
#> $aucall.dn$by_route
#> list()
#> 
#> 
#> $aucinf.obs.dn
#> $aucinf.obs.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aucinf.obs.dn$FUN_sparse
#> [1] NA
#> 
#> $aucinf.obs.dn$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.obs.dn$unit_type
#> [1] "auc_dosenorm"
#> 
#> $aucinf.obs.dn$pretty_name
#> [1] "AUCinf,obs (dose-normalized)"
#> 
#> $aucinf.obs.dn$desc
#> [1] "Dose-normalized aucinf.obs"
#> 
#> $aucinf.obs.dn$formalsmap
#> $aucinf.obs.dn$formalsmap$parameter
#> [1] "aucinf.obs"
#> 
#> $aucinf.obs.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aucinf.obs.dn$formalsmap_sparse
#> list()
#> 
#> $aucinf.obs.dn$depends
#> [1] "aucinf.obs" "totdose"   
#> 
#> $aucinf.obs.dn$datatype
#> [1] "interval"
#> 
#> $aucinf.obs.dn$pptestcd_cdisc
#> [1] "AUCIFOD"
#> 
#> $aucinf.obs.dn$pptest_cdisc
#> [1] "AUC Infinity Obs by Dose"
#> 
#> $aucinf.obs.dn$formula
#> [1] "$AUC_{\\infty,\\text{obs},dn} = \\frac{AUC_{\\infty,\\text{obs}}}{Dose}$"
#> 
#> $aucinf.obs.dn$formula_note
#> NULL
#> 
#> $aucinf.obs.dn$tier
#> [1] "uncommon"
#> 
#> $aucinf.obs.dn$selection
#> list()
#> 
#> $aucinf.obs.dn$by_route
#> list()
#> 
#> 
#> $aucinf.pred.dn
#> $aucinf.pred.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aucinf.pred.dn$FUN_sparse
#> [1] NA
#> 
#> $aucinf.pred.dn$values
#> [1] FALSE  TRUE
#> 
#> $aucinf.pred.dn$unit_type
#> [1] "auc_dosenorm"
#> 
#> $aucinf.pred.dn$pretty_name
#> [1] "AUCinf,pred (dose-normalized)"
#> 
#> $aucinf.pred.dn$desc
#> [1] "Dose-normalized aucinf.pred"
#> 
#> $aucinf.pred.dn$formalsmap
#> $aucinf.pred.dn$formalsmap$parameter
#> [1] "aucinf.pred"
#> 
#> $aucinf.pred.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aucinf.pred.dn$formalsmap_sparse
#> list()
#> 
#> $aucinf.pred.dn$depends
#> [1] "aucinf.pred" "totdose"    
#> 
#> $aucinf.pred.dn$datatype
#> [1] "interval"
#> 
#> $aucinf.pred.dn$pptestcd_cdisc
#> [1] "AUCIFPD"
#> 
#> $aucinf.pred.dn$pptest_cdisc
#> [1] "AUC Infinity Pred by Dose"
#> 
#> $aucinf.pred.dn$formula
#> [1] "$AUC_{\\infty,\\text{pred},dn} = \\frac{AUC_{\\infty,\\text{pred}}}{Dose}$"
#> 
#> $aucinf.pred.dn$formula_note
#> NULL
#> 
#> $aucinf.pred.dn$tier
#> [1] "uncommon"
#> 
#> $aucinf.pred.dn$selection
#> list()
#> 
#> $aucinf.pred.dn$by_route
#> list()
#> 
#> 
#> $aumclast.dn
#> $aumclast.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aumclast.dn$FUN_sparse
#> [1] NA
#> 
#> $aumclast.dn$values
#> [1] FALSE  TRUE
#> 
#> $aumclast.dn$unit_type
#> [1] "aumc_dosenorm"
#> 
#> $aumclast.dn$pretty_name
#> [1] "AUMClast (dose-normalized)"
#> 
#> $aumclast.dn$desc
#> [1] "Dose-normalized aumclast"
#> 
#> $aumclast.dn$formalsmap
#> $aumclast.dn$formalsmap$parameter
#> [1] "aumclast"
#> 
#> $aumclast.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aumclast.dn$formalsmap_sparse
#> list()
#> 
#> $aumclast.dn$depends
#> [1] "aumclast" "totdose" 
#> 
#> $aumclast.dn$datatype
#> [1] "interval"
#> 
#> $aumclast.dn$pptestcd_cdisc
#> [1] "AUMCLSTD"
#> 
#> $aumclast.dn$pptest_cdisc
#> $aumclast.dn$pptest_cdisc$dense
#> [1] "AUMC to Last Nonzero Conc by Dose"
#> 
#> $aumclast.dn$pptest_cdisc$sparse
#> [1] "Sparse AUMClast by Dose"
#> 
#> 
#> $aumclast.dn$formula
#> [1] "$AUMC_{\\text{last},dn} = \\frac{AUMC_{\\text{last}}}{Dose}$"
#> 
#> $aumclast.dn$formula_note
#> NULL
#> 
#> $aumclast.dn$tier
#> [1] "uncommon"
#> 
#> $aumclast.dn$selection
#> list()
#> 
#> $aumclast.dn$by_route
#> list()
#> 
#> 
#> $aumcall.dn
#> $aumcall.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aumcall.dn$FUN_sparse
#> [1] NA
#> 
#> $aumcall.dn$values
#> [1] FALSE  TRUE
#> 
#> $aumcall.dn$unit_type
#> [1] "aumc_dosenorm"
#> 
#> $aumcall.dn$pretty_name
#> [1] "AUMCall (dose-normalized)"
#> 
#> $aumcall.dn$desc
#> [1] "Dose-normalized aumcall"
#> 
#> $aumcall.dn$formalsmap
#> $aumcall.dn$formalsmap$parameter
#> [1] "aumcall"
#> 
#> $aumcall.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aumcall.dn$formalsmap_sparse
#> list()
#> 
#> $aumcall.dn$depends
#> [1] "aumcall" "totdose"
#> 
#> $aumcall.dn$datatype
#> [1] "interval"
#> 
#> $aumcall.dn$pptestcd_cdisc
#> [1] "AUMCALLD"
#> 
#> $aumcall.dn$pptest_cdisc
#> [1] "AUMC All by Dose"
#> 
#> $aumcall.dn$formula
#> [1] "$AUMC_{\\text{all},dn} = \\frac{AUMC_{\\text{all}}}{Dose}$"
#> 
#> $aumcall.dn$formula_note
#> NULL
#> 
#> $aumcall.dn$tier
#> [1] "uncommon"
#> 
#> $aumcall.dn$selection
#> list()
#> 
#> $aumcall.dn$by_route
#> list()
#> 
#> 
#> $aumcinf.obs.dn
#> $aumcinf.obs.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aumcinf.obs.dn$FUN_sparse
#> [1] NA
#> 
#> $aumcinf.obs.dn$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.obs.dn$unit_type
#> [1] "aumc_dosenorm"
#> 
#> $aumcinf.obs.dn$pretty_name
#> [1] "AUMCinf,obs (dose-normalized)"
#> 
#> $aumcinf.obs.dn$desc
#> [1] "Dose-normalized aumcinf.obs"
#> 
#> $aumcinf.obs.dn$formalsmap
#> $aumcinf.obs.dn$formalsmap$parameter
#> [1] "aumcinf.obs"
#> 
#> $aumcinf.obs.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aumcinf.obs.dn$formalsmap_sparse
#> list()
#> 
#> $aumcinf.obs.dn$depends
#> [1] "aumcinf.obs" "totdose"    
#> 
#> $aumcinf.obs.dn$datatype
#> [1] "interval"
#> 
#> $aumcinf.obs.dn$pptestcd_cdisc
#> [1] "AUMCIFOD"
#> 
#> $aumcinf.obs.dn$pptest_cdisc
#> [1] "AUMC Infinity Obs by Dose"
#> 
#> $aumcinf.obs.dn$formula
#> [1] "$AUMC_{\\infty,\\text{obs},dn} = \\frac{AUMC_{\\infty,\\text{obs}}}{Dose}$"
#> 
#> $aumcinf.obs.dn$formula_note
#> NULL
#> 
#> $aumcinf.obs.dn$tier
#> [1] "uncommon"
#> 
#> $aumcinf.obs.dn$selection
#> list()
#> 
#> $aumcinf.obs.dn$by_route
#> list()
#> 
#> 
#> $aumcinf.pred.dn
#> $aumcinf.pred.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $aumcinf.pred.dn$FUN_sparse
#> [1] NA
#> 
#> $aumcinf.pred.dn$values
#> [1] FALSE  TRUE
#> 
#> $aumcinf.pred.dn$unit_type
#> [1] "aumc_dosenorm"
#> 
#> $aumcinf.pred.dn$pretty_name
#> [1] "AUMCinf,pred (dose-normalized)"
#> 
#> $aumcinf.pred.dn$desc
#> [1] "Dose-normalized aumcinf.pred"
#> 
#> $aumcinf.pred.dn$formalsmap
#> $aumcinf.pred.dn$formalsmap$parameter
#> [1] "aumcinf.pred"
#> 
#> $aumcinf.pred.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $aumcinf.pred.dn$formalsmap_sparse
#> list()
#> 
#> $aumcinf.pred.dn$depends
#> [1] "aumcinf.pred" "totdose"     
#> 
#> $aumcinf.pred.dn$datatype
#> [1] "interval"
#> 
#> $aumcinf.pred.dn$pptestcd_cdisc
#> [1] "AUMCIFPD"
#> 
#> $aumcinf.pred.dn$pptest_cdisc
#> [1] "AUMC Infinity Pred by Dose"
#> 
#> $aumcinf.pred.dn$formula
#> [1] "$AUMC_{\\infty,\\text{pred},dn} = \\frac{AUMC_{\\infty,\\text{pred}}}{Dose}$"
#> 
#> $aumcinf.pred.dn$formula_note
#> NULL
#> 
#> $aumcinf.pred.dn$tier
#> [1] "uncommon"
#> 
#> $aumcinf.pred.dn$selection
#> list()
#> 
#> $aumcinf.pred.dn$by_route
#> list()
#> 
#> 
#> $cmax.dn
#> $cmax.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $cmax.dn$FUN_sparse
#> [1] NA
#> 
#> $cmax.dn$values
#> [1] FALSE  TRUE
#> 
#> $cmax.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $cmax.dn$pretty_name
#> [1] "Cmax (dose-normalized)"
#> 
#> $cmax.dn$desc
#> [1] "Dose-normalized cmax"
#> 
#> $cmax.dn$formalsmap
#> $cmax.dn$formalsmap$parameter
#> [1] "cmax"
#> 
#> $cmax.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $cmax.dn$formalsmap_sparse
#> list()
#> 
#> $cmax.dn$depends
#> [1] "cmax"    "totdose"
#> 
#> $cmax.dn$datatype
#> [1] "interval"
#> 
#> $cmax.dn$pptestcd_cdisc
#> [1] "CMAXD"
#> 
#> $cmax.dn$pptest_cdisc
#> [1] "Max Conc by Dose"
#> 
#> $cmax.dn$formula
#> [1] "$C_{\\max,dn} = \\frac{C_{\\max}}{Dose}$"
#> 
#> $cmax.dn$formula_note
#> NULL
#> 
#> $cmax.dn$tier
#> [1] "uncommon"
#> 
#> $cmax.dn$selection
#> list()
#> 
#> $cmax.dn$by_route
#> list()
#> 
#> 
#> $cmin.dn
#> $cmin.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $cmin.dn$FUN_sparse
#> [1] NA
#> 
#> $cmin.dn$values
#> [1] FALSE  TRUE
#> 
#> $cmin.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $cmin.dn$pretty_name
#> [1] "Cmin (dose-normalized)"
#> 
#> $cmin.dn$desc
#> [1] "Dose-normalized cmin"
#> 
#> $cmin.dn$formalsmap
#> $cmin.dn$formalsmap$parameter
#> [1] "cmin"
#> 
#> $cmin.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $cmin.dn$formalsmap_sparse
#> list()
#> 
#> $cmin.dn$depends
#> [1] "cmin"    "totdose"
#> 
#> $cmin.dn$datatype
#> [1] "interval"
#> 
#> $cmin.dn$pptestcd_cdisc
#> [1] "CMIND"
#> 
#> $cmin.dn$pptest_cdisc
#> [1] "Min Conc by Dose"
#> 
#> $cmin.dn$formula
#> [1] "$C_{\\min,dn} = \\frac{C_{\\min}}{Dose}$"
#> 
#> $cmin.dn$formula_note
#> NULL
#> 
#> $cmin.dn$tier
#> [1] "uncommon"
#> 
#> $cmin.dn$selection
#> list()
#> 
#> $cmin.dn$by_route
#> list()
#> 
#> 
#> $clast.obs.dn
#> $clast.obs.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $clast.obs.dn$FUN_sparse
#> [1] NA
#> 
#> $clast.obs.dn$values
#> [1] FALSE  TRUE
#> 
#> $clast.obs.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $clast.obs.dn$pretty_name
#> [1] "Clast (dose-normalized)"
#> 
#> $clast.obs.dn$desc
#> [1] "Dose-normalized clast.obs"
#> 
#> $clast.obs.dn$formalsmap
#> $clast.obs.dn$formalsmap$parameter
#> [1] "clast.obs"
#> 
#> $clast.obs.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $clast.obs.dn$formalsmap_sparse
#> list()
#> 
#> $clast.obs.dn$depends
#> [1] "clast.obs" "totdose"  
#> 
#> $clast.obs.dn$datatype
#> [1] "interval"
#> 
#> $clast.obs.dn$pptestcd_cdisc
#> [1] "CLSTD"
#> 
#> $clast.obs.dn$pptest_cdisc
#> [1] "Last Nonzero Conc by Dose"
#> 
#> $clast.obs.dn$formula
#> [1] "$C_{\\text{last,obs},dn} = \\frac{C_{\\text{last,obs}}}{Dose}$"
#> 
#> $clast.obs.dn$formula_note
#> NULL
#> 
#> $clast.obs.dn$tier
#> [1] "uncommon"
#> 
#> $clast.obs.dn$selection
#> list()
#> 
#> $clast.obs.dn$by_route
#> list()
#> 
#> 
#> $clast.pred.dn
#> $clast.pred.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $clast.pred.dn$FUN_sparse
#> [1] NA
#> 
#> $clast.pred.dn$values
#> [1] FALSE  TRUE
#> 
#> $clast.pred.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $clast.pred.dn$pretty_name
#> [1] "Clast,pred (dose-normalized)"
#> 
#> $clast.pred.dn$desc
#> [1] "Dose-normalized clast.pred"
#> 
#> $clast.pred.dn$formalsmap
#> $clast.pred.dn$formalsmap$parameter
#> [1] "clast.pred"
#> 
#> $clast.pred.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $clast.pred.dn$formalsmap_sparse
#> list()
#> 
#> $clast.pred.dn$depends
#> [1] "clast.pred" "totdose"   
#> 
#> $clast.pred.dn$datatype
#> [1] "interval"
#> 
#> $clast.pred.dn$pptestcd_cdisc
#> [1] "CLSTPD"
#> 
#> $clast.pred.dn$pptest_cdisc
#> [1] "Clast pred by Dose"
#> 
#> $clast.pred.dn$formula
#> [1] "$C_{\\text{last,pred},dn} = \\frac{C_{\\text{last,pred}}}{Dose}$"
#> 
#> $clast.pred.dn$formula_note
#> NULL
#> 
#> $clast.pred.dn$tier
#> [1] "uncommon"
#> 
#> $clast.pred.dn$selection
#> list()
#> 
#> $clast.pred.dn$by_route
#> list()
#> 
#> 
#> $cav.last.dn
#> $cav.last.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $cav.last.dn$FUN_sparse
#> [1] NA
#> 
#> $cav.last.dn$values
#> [1] FALSE  TRUE
#> 
#> $cav.last.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $cav.last.dn$pretty_name
#> [1] "Cav (based on AUClast) (dose-normalized)"
#> 
#> $cav.last.dn$desc
#> [1] "Dose-normalized cav.last"
#> 
#> $cav.last.dn$formalsmap
#> $cav.last.dn$formalsmap$parameter
#> [1] "cav.last"
#> 
#> $cav.last.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $cav.last.dn$formalsmap_sparse
#> list()
#> 
#> $cav.last.dn$depends
#> [1] "cav.last" "totdose" 
#> 
#> $cav.last.dn$datatype
#> [1] "interval"
#> 
#> $cav.last.dn$pptestcd_cdisc
#> [1] "CAVGD"
#> 
#> $cav.last.dn$pptest_cdisc
#> [1] "Average Conc by Dose"
#> 
#> $cav.last.dn$formula
#> [1] "$C_{av,\\text{last},dn} = \\frac{C_{av,\\text{last}}}{Dose}$"
#> 
#> $cav.last.dn$formula_note
#> NULL
#> 
#> $cav.last.dn$tier
#> [1] "uncommon"
#> 
#> $cav.last.dn$selection
#> list()
#> 
#> $cav.last.dn$by_route
#> list()
#> 
#> $cav.last.dn$historical_names
#> [1] "cav.dn"
#> 
#> 
#> $ctrough.dn
#> $ctrough.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $ctrough.dn$FUN_sparse
#> [1] NA
#> 
#> $ctrough.dn$values
#> [1] FALSE  TRUE
#> 
#> $ctrough.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $ctrough.dn$pretty_name
#> [1] "Ctrough (dose-normalized)"
#> 
#> $ctrough.dn$desc
#> [1] "Dose-normalized ctrough"
#> 
#> $ctrough.dn$formalsmap
#> $ctrough.dn$formalsmap$parameter
#> [1] "ctrough"
#> 
#> $ctrough.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $ctrough.dn$formalsmap_sparse
#> list()
#> 
#> $ctrough.dn$depends
#> [1] "ctrough" "totdose"
#> 
#> $ctrough.dn$datatype
#> [1] "interval"
#> 
#> $ctrough.dn$pptestcd_cdisc
#> [1] "CTROUGHD"
#> 
#> $ctrough.dn$pptest_cdisc
#> [1] "Conc Trough by Dose"
#> 
#> $ctrough.dn$formula
#> [1] "$C_{\\text{trough},dn} = \\frac{C_{\\text{trough}}}{Dose}$"
#> 
#> $ctrough.dn$formula_note
#> NULL
#> 
#> $ctrough.dn$tier
#> [1] "uncommon"
#> 
#> $ctrough.dn$selection
#> list()
#> 
#> $ctrough.dn$by_route
#> list()
#> 
#> 
#> $ratio.aucall
#> $ratio.aucall$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucall$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucall$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucall$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucall$pretty_name
#> [1] "Ratio of AUCall to reference"
#> 
#> $ratio.aucall$desc
#> [1] "Ratio of AUCall to reference"
#> 
#> $ratio.aucall$formalsmap
#> $ratio.aucall$formalsmap$test
#> [1] "aucall"
#> 
#> $ratio.aucall$formalsmap$reference
#> $param
#> [1] "aucall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucall$formalsmap_sparse
#> list()
#> 
#> $ratio.aucall$depends
#> [1] "aucall"
#> 
#> $ratio.aucall$datatype
#> [1] "interval"
#> 
#> $ratio.aucall$pptestcd_cdisc
#> [1] "ratio.aucall"
#> 
#> $ratio.aucall$pptest_cdisc
#> [1] "Ratio of AUCall to Reference"
#> 
#> $ratio.aucall$formula
#> NULL
#> 
#> $ratio.aucall$formula_note
#> NULL
#> 
#> $ratio.aucall$tier
#> [1] "uncommon"
#> 
#> $ratio.aucall$selection
#> $ratio.aucall$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucall$by_route
#> list()
#> 
#> 
#> $ratio.aucivint.last
#> $ratio.aucivint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivint.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivint.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivint.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivint.last$pretty_name
#> [1] "Ratio of AUCint,last (IV dosing) to reference"
#> 
#> $ratio.aucivint.last$desc
#> [1] "Ratio of aucivint.last to reference"
#> 
#> $ratio.aucivint.last$formalsmap
#> $ratio.aucivint.last$formalsmap$test
#> [1] "aucivint.last"
#> 
#> $ratio.aucivint.last$formalsmap$reference
#> $param
#> [1] "aucivint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivint.last$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivint.last$depends
#> [1] "aucivint.last"
#> 
#> $ratio.aucivint.last$datatype
#> [1] "interval"
#> 
#> $ratio.aucivint.last$pptestcd_cdisc
#> [1] "ratio.aucivint.last"
#> 
#> $ratio.aucivint.last$pptest_cdisc
#> [1] "Ratio of aucivint.last to Reference"
#> 
#> $ratio.aucivint.last$formula
#> NULL
#> 
#> $ratio.aucivint.last$formula_note
#> NULL
#> 
#> $ratio.aucivint.last$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivint.last$selection
#> $ratio.aucivint.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.aucivint.last$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $ratio.aucivint.last$by_route
#> list()
#> 
#> 
#> $ratio.aucivint.all
#> $ratio.aucivint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivint.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivint.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivint.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivint.all$pretty_name
#> [1] "Ratio of AUCint,all (IV dosing) to reference"
#> 
#> $ratio.aucivint.all$desc
#> [1] "Ratio of aucivint.all to reference"
#> 
#> $ratio.aucivint.all$formalsmap
#> $ratio.aucivint.all$formalsmap$test
#> [1] "aucivint.all"
#> 
#> $ratio.aucivint.all$formalsmap$reference
#> $param
#> [1] "aucivint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivint.all$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivint.all$depends
#> [1] "aucivint.all"
#> 
#> $ratio.aucivint.all$datatype
#> [1] "interval"
#> 
#> $ratio.aucivint.all$pptestcd_cdisc
#> [1] "ratio.aucivint.all"
#> 
#> $ratio.aucivint.all$pptest_cdisc
#> [1] "Ratio of aucivint.all to Reference"
#> 
#> $ratio.aucivint.all$formula
#> NULL
#> 
#> $ratio.aucivint.all$formula_note
#> NULL
#> 
#> $ratio.aucivint.all$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivint.all$selection
#> $ratio.aucivint.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.aucivint.all$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $ratio.aucivint.all$by_route
#> list()
#> 
#> 
#> $ratio.c0
#> $ratio.c0$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.c0$FUN_sparse
#> [1] NA
#> 
#> $ratio.c0$values
#> [1] FALSE  TRUE
#> 
#> $ratio.c0$unit_type
#> [1] "unitless"
#> 
#> $ratio.c0$pretty_name
#> [1] "Ratio of C0 to reference"
#> 
#> $ratio.c0$desc
#> [1] "Ratio of C0 to reference"
#> 
#> $ratio.c0$formalsmap
#> $ratio.c0$formalsmap$test
#> [1] "c0"
#> 
#> $ratio.c0$formalsmap$reference
#> $param
#> [1] "c0"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.c0$formalsmap_sparse
#> list()
#> 
#> $ratio.c0$depends
#> [1] "c0"
#> 
#> $ratio.c0$datatype
#> [1] "interval"
#> 
#> $ratio.c0$pptestcd_cdisc
#> [1] "ratio.c0"
#> 
#> $ratio.c0$pptest_cdisc
#> [1] "Ratio of C0 to Reference"
#> 
#> $ratio.c0$formula
#> NULL
#> 
#> $ratio.c0$formula_note
#> NULL
#> 
#> $ratio.c0$tier
#> [1] "uncommon"
#> 
#> $ratio.c0$selection
#> $ratio.c0$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.c0$by_route
#> list()
#> 
#> 
#> $ratio.cmin
#> $ratio.cmin$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cmin$FUN_sparse
#> [1] NA
#> 
#> $ratio.cmin$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cmin$unit_type
#> [1] "unitless"
#> 
#> $ratio.cmin$pretty_name
#> [1] "Ratio of Cmin to reference"
#> 
#> $ratio.cmin$desc
#> [1] "Ratio of Cmin to reference"
#> 
#> $ratio.cmin$formalsmap
#> $ratio.cmin$formalsmap$test
#> [1] "cmin"
#> 
#> $ratio.cmin$formalsmap$reference
#> $param
#> [1] "cmin"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cmin$formalsmap_sparse
#> list()
#> 
#> $ratio.cmin$depends
#> [1] "cmin"
#> 
#> $ratio.cmin$datatype
#> [1] "interval"
#> 
#> $ratio.cmin$pptestcd_cdisc
#> [1] "ratio.cmin"
#> 
#> $ratio.cmin$pptest_cdisc
#> [1] "Ratio of Cmin to Reference"
#> 
#> $ratio.cmin$formula
#> NULL
#> 
#> $ratio.cmin$formula_note
#> NULL
#> 
#> $ratio.cmin$tier
#> [1] "uncommon"
#> 
#> $ratio.cmin$selection
#> $ratio.cmin$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cmin$by_route
#> list()
#> 
#> 
#> $ratio.clast.obs
#> $ratio.clast.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.clast.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.clast.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.clast.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.clast.obs$pretty_name
#> [1] "Ratio of Clast to reference"
#> 
#> $ratio.clast.obs$desc
#> [1] "Ratio of Clast to reference"
#> 
#> $ratio.clast.obs$formalsmap
#> $ratio.clast.obs$formalsmap$test
#> [1] "clast.obs"
#> 
#> $ratio.clast.obs$formalsmap$reference
#> $param
#> [1] "clast.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.clast.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.clast.obs$depends
#> [1] "clast.obs"
#> 
#> $ratio.clast.obs$datatype
#> [1] "interval"
#> 
#> $ratio.clast.obs$pptestcd_cdisc
#> [1] "ratio.clast.obs"
#> 
#> $ratio.clast.obs$pptest_cdisc
#> [1] "Ratio of Clast to Reference"
#> 
#> $ratio.clast.obs$formula
#> NULL
#> 
#> $ratio.clast.obs$formula_note
#> NULL
#> 
#> $ratio.clast.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.clast.obs$selection
#> $ratio.clast.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.clast.obs$by_route
#> list()
#> 
#> 
#> $ratio.cav.last
#> $ratio.cav.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.last$pretty_name
#> [1] "Ratio of Cav (based on AUClast) to reference"
#> 
#> $ratio.cav.last$desc
#> [1] "Ratio of cav.last to reference"
#> 
#> $ratio.cav.last$formalsmap
#> $ratio.cav.last$formalsmap$test
#> [1] "cav.last"
#> 
#> $ratio.cav.last$formalsmap$reference
#> $param
#> [1] "cav.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.last$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.last$depends
#> [1] "cav.last"
#> 
#> $ratio.cav.last$datatype
#> [1] "interval"
#> 
#> $ratio.cav.last$pptestcd_cdisc
#> [1] "ratio.cav.last"
#> 
#> $ratio.cav.last$pptest_cdisc
#> [1] "Ratio of cav.last to Reference"
#> 
#> $ratio.cav.last$formula
#> NULL
#> 
#> $ratio.cav.last$formula_note
#> NULL
#> 
#> $ratio.cav.last$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.last$selection
#> $ratio.cav.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.last$by_route
#> list()
#> 
#> 
#> $ratio.cav.all
#> $ratio.cav.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.all$pretty_name
#> [1] "Ratio of Cav (based on AUCall) to reference"
#> 
#> $ratio.cav.all$desc
#> [1] "Ratio of cav.all to reference"
#> 
#> $ratio.cav.all$formalsmap
#> $ratio.cav.all$formalsmap$test
#> [1] "cav.all"
#> 
#> $ratio.cav.all$formalsmap$reference
#> $param
#> [1] "cav.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.all$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.all$depends
#> [1] "cav.all"
#> 
#> $ratio.cav.all$datatype
#> [1] "interval"
#> 
#> $ratio.cav.all$pptestcd_cdisc
#> [1] "ratio.cav.all"
#> 
#> $ratio.cav.all$pptest_cdisc
#> [1] "Ratio of cav.all to Reference"
#> 
#> $ratio.cav.all$formula
#> NULL
#> 
#> $ratio.cav.all$formula_note
#> NULL
#> 
#> $ratio.cav.all$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.all$selection
#> $ratio.cav.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.all$by_route
#> list()
#> 
#> 
#> $ratio.cav.int.last
#> $ratio.cav.int.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.int.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.int.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.int.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.int.last$pretty_name
#> [1] "Ratio of Cav (based on AUCint,last) to reference"
#> 
#> $ratio.cav.int.last$desc
#> [1] "Ratio of cav.int.last to reference"
#> 
#> $ratio.cav.int.last$formalsmap
#> $ratio.cav.int.last$formalsmap$test
#> [1] "cav.int.last"
#> 
#> $ratio.cav.int.last$formalsmap$reference
#> $param
#> [1] "cav.int.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.int.last$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.int.last$depends
#> [1] "cav.int.last"
#> 
#> $ratio.cav.int.last$datatype
#> [1] "interval"
#> 
#> $ratio.cav.int.last$pptestcd_cdisc
#> [1] "ratio.cav.int.last"
#> 
#> $ratio.cav.int.last$pptest_cdisc
#> [1] "Ratio of cav.int.last to Reference"
#> 
#> $ratio.cav.int.last$formula
#> NULL
#> 
#> $ratio.cav.int.last$formula_note
#> NULL
#> 
#> $ratio.cav.int.last$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.int.last$selection
#> $ratio.cav.int.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.int.last$by_route
#> list()
#> 
#> 
#> $ratio.cav.int.all
#> $ratio.cav.int.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.int.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.int.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.int.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.int.all$pretty_name
#> [1] "Ratio of Cav (based on AUCint,all) to reference"
#> 
#> $ratio.cav.int.all$desc
#> [1] "Ratio of cav.int.all to reference"
#> 
#> $ratio.cav.int.all$formalsmap
#> $ratio.cav.int.all$formalsmap$test
#> [1] "cav.int.all"
#> 
#> $ratio.cav.int.all$formalsmap$reference
#> $param
#> [1] "cav.int.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.int.all$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.int.all$depends
#> [1] "cav.int.all"
#> 
#> $ratio.cav.int.all$datatype
#> [1] "interval"
#> 
#> $ratio.cav.int.all$pptestcd_cdisc
#> [1] "ratio.cav.int.all"
#> 
#> $ratio.cav.int.all$pptest_cdisc
#> [1] "Ratio of cav.int.all to Reference"
#> 
#> $ratio.cav.int.all$formula
#> NULL
#> 
#> $ratio.cav.int.all$formula_note
#> NULL
#> 
#> $ratio.cav.int.all$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.int.all$selection
#> $ratio.cav.int.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.int.all$by_route
#> list()
#> 
#> 
#> $ratio.cav.ivint.last
#> $ratio.cav.ivint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.ivint.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.ivint.last$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUCint,last) to reference"
#> 
#> $ratio.cav.ivint.last$desc
#> [1] "Ratio of cav.ivint.last to reference"
#> 
#> $ratio.cav.ivint.last$formalsmap
#> $ratio.cav.ivint.last$formalsmap$test
#> [1] "cav.ivint.last"
#> 
#> $ratio.cav.ivint.last$formalsmap$reference
#> $param
#> [1] "cav.ivint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.ivint.last$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.ivint.last$depends
#> [1] "cav.ivint.last"
#> 
#> $ratio.cav.ivint.last$datatype
#> [1] "interval"
#> 
#> $ratio.cav.ivint.last$pptestcd_cdisc
#> [1] "ratio.cav.ivint.last"
#> 
#> $ratio.cav.ivint.last$pptest_cdisc
#> [1] "Ratio of cav.ivint.last to Reference"
#> 
#> $ratio.cav.ivint.last$formula
#> NULL
#> 
#> $ratio.cav.ivint.last$formula_note
#> NULL
#> 
#> $ratio.cav.ivint.last$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.ivint.last$selection
#> $ratio.cav.ivint.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.ivint.last$by_route
#> list()
#> 
#> 
#> $ratio.cav.ivint.all
#> $ratio.cav.ivint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.ivint.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.ivint.all$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUCint,all) to reference"
#> 
#> $ratio.cav.ivint.all$desc
#> [1] "Ratio of cav.ivint.all to reference"
#> 
#> $ratio.cav.ivint.all$formalsmap
#> $ratio.cav.ivint.all$formalsmap$test
#> [1] "cav.ivint.all"
#> 
#> $ratio.cav.ivint.all$formalsmap$reference
#> $param
#> [1] "cav.ivint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.ivint.all$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.ivint.all$depends
#> [1] "cav.ivint.all"
#> 
#> $ratio.cav.ivint.all$datatype
#> [1] "interval"
#> 
#> $ratio.cav.ivint.all$pptestcd_cdisc
#> [1] "ratio.cav.ivint.all"
#> 
#> $ratio.cav.ivint.all$pptest_cdisc
#> [1] "Ratio of cav.ivint.all to Reference"
#> 
#> $ratio.cav.ivint.all$formula
#> NULL
#> 
#> $ratio.cav.ivint.all$formula_note
#> NULL
#> 
#> $ratio.cav.ivint.all$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.ivint.all$selection
#> $ratio.cav.ivint.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.ivint.all$by_route
#> list()
#> 
#> 
#> $ratio.ctrough
#> $ratio.ctrough$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.ctrough$FUN_sparse
#> [1] NA
#> 
#> $ratio.ctrough$values
#> [1] FALSE  TRUE
#> 
#> $ratio.ctrough$unit_type
#> [1] "unitless"
#> 
#> $ratio.ctrough$pretty_name
#> [1] "Ratio of Ctrough to reference"
#> 
#> $ratio.ctrough$desc
#> [1] "Ratio of Ctrough to reference"
#> 
#> $ratio.ctrough$formalsmap
#> $ratio.ctrough$formalsmap$test
#> [1] "ctrough"
#> 
#> $ratio.ctrough$formalsmap$reference
#> $param
#> [1] "ctrough"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.ctrough$formalsmap_sparse
#> list()
#> 
#> $ratio.ctrough$depends
#> [1] "ctrough"
#> 
#> $ratio.ctrough$datatype
#> [1] "interval"
#> 
#> $ratio.ctrough$pptestcd_cdisc
#> [1] "ratio.ctrough"
#> 
#> $ratio.ctrough$pptest_cdisc
#> [1] "Ratio of Ctrough to Reference"
#> 
#> $ratio.ctrough$formula
#> NULL
#> 
#> $ratio.ctrough$formula_note
#> NULL
#> 
#> $ratio.ctrough$tier
#> [1] "uncommon"
#> 
#> $ratio.ctrough$selection
#> $ratio.ctrough$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.ctrough$selection$dosing
#> [1] "multiple"     "steady_state"
#> 
#> 
#> $ratio.ctrough$by_route
#> list()
#> 
#> 
#> $ratio.cstart
#> $ratio.cstart$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cstart$FUN_sparse
#> [1] NA
#> 
#> $ratio.cstart$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cstart$unit_type
#> [1] "unitless"
#> 
#> $ratio.cstart$pretty_name
#> [1] "Ratio of Cstart to reference"
#> 
#> $ratio.cstart$desc
#> [1] "Ratio of Cstart to reference"
#> 
#> $ratio.cstart$formalsmap
#> $ratio.cstart$formalsmap$test
#> [1] "cstart"
#> 
#> $ratio.cstart$formalsmap$reference
#> $param
#> [1] "cstart"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cstart$formalsmap_sparse
#> list()
#> 
#> $ratio.cstart$depends
#> [1] "cstart"
#> 
#> $ratio.cstart$datatype
#> [1] "interval"
#> 
#> $ratio.cstart$pptestcd_cdisc
#> [1] "ratio.cstart"
#> 
#> $ratio.cstart$pptest_cdisc
#> [1] "Ratio of Cstart to Reference"
#> 
#> $ratio.cstart$formula
#> NULL
#> 
#> $ratio.cstart$formula_note
#> NULL
#> 
#> $ratio.cstart$tier
#> [1] "uncommon"
#> 
#> $ratio.cstart$selection
#> $ratio.cstart$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cstart$by_route
#> list()
#> 
#> 
#> $ratio.ceoi
#> $ratio.ceoi$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.ceoi$FUN_sparse
#> [1] NA
#> 
#> $ratio.ceoi$values
#> [1] FALSE  TRUE
#> 
#> $ratio.ceoi$unit_type
#> [1] "unitless"
#> 
#> $ratio.ceoi$pretty_name
#> [1] "Ratio of Ceoi to reference"
#> 
#> $ratio.ceoi$desc
#> [1] "Ratio of Ceoi to reference"
#> 
#> $ratio.ceoi$formalsmap
#> $ratio.ceoi$formalsmap$test
#> [1] "ceoi"
#> 
#> $ratio.ceoi$formalsmap$reference
#> $param
#> [1] "ceoi"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.ceoi$formalsmap_sparse
#> list()
#> 
#> $ratio.ceoi$depends
#> [1] "ceoi"
#> 
#> $ratio.ceoi$datatype
#> [1] "interval"
#> 
#> $ratio.ceoi$pptestcd_cdisc
#> [1] "ratio.ceoi"
#> 
#> $ratio.ceoi$pptest_cdisc
#> [1] "Ratio of Ceoi to Reference"
#> 
#> $ratio.ceoi$formula
#> NULL
#> 
#> $ratio.ceoi$formula_note
#> NULL
#> 
#> $ratio.ceoi$tier
#> [1] "uncommon"
#> 
#> $ratio.ceoi$selection
#> $ratio.ceoi$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.ceoi$selection$route
#> [1] "iv_infusion"
#> 
#> 
#> $ratio.ceoi$by_route
#> list()
#> 
#> 
#> $ratio.aucabove.predose.all
#> $ratio.aucabove.predose.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucabove.predose.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucabove.predose.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucabove.predose.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucabove.predose.all$pretty_name
#> [1] "Ratio of AUC above predose to reference"
#> 
#> $ratio.aucabove.predose.all$desc
#> [1] "Ratio of AUC above predose to reference"
#> 
#> $ratio.aucabove.predose.all$formalsmap
#> $ratio.aucabove.predose.all$formalsmap$test
#> [1] "aucabove.predose.all"
#> 
#> $ratio.aucabove.predose.all$formalsmap$reference
#> $param
#> [1] "aucabove.predose.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucabove.predose.all$formalsmap_sparse
#> list()
#> 
#> $ratio.aucabove.predose.all$depends
#> [1] "aucabove.predose.all"
#> 
#> $ratio.aucabove.predose.all$datatype
#> [1] "interval"
#> 
#> $ratio.aucabove.predose.all$pptestcd_cdisc
#> [1] "ratio.aucabove.predose.all"
#> 
#> $ratio.aucabove.predose.all$pptest_cdisc
#> [1] "Ratio of AUC above predose to Reference"
#> 
#> $ratio.aucabove.predose.all$formula
#> NULL
#> 
#> $ratio.aucabove.predose.all$formula_note
#> NULL
#> 
#> $ratio.aucabove.predose.all$tier
#> [1] "uncommon"
#> 
#> $ratio.aucabove.predose.all$selection
#> $ratio.aucabove.predose.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucabove.predose.all$by_route
#> list()
#> 
#> 
#> $ratio.aucabove.trough.all
#> $ratio.aucabove.trough.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucabove.trough.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucabove.trough.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucabove.trough.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucabove.trough.all$pretty_name
#> [1] "Ratio of AUC above trough to reference"
#> 
#> $ratio.aucabove.trough.all$desc
#> [1] "Ratio of AUC above trough to reference"
#> 
#> $ratio.aucabove.trough.all$formalsmap
#> $ratio.aucabove.trough.all$formalsmap$test
#> [1] "aucabove.trough.all"
#> 
#> $ratio.aucabove.trough.all$formalsmap$reference
#> $param
#> [1] "aucabove.trough.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucabove.trough.all$formalsmap_sparse
#> list()
#> 
#> $ratio.aucabove.trough.all$depends
#> [1] "aucabove.trough.all"
#> 
#> $ratio.aucabove.trough.all$datatype
#> [1] "interval"
#> 
#> $ratio.aucabove.trough.all$pptestcd_cdisc
#> [1] "ratio.aucabove.trough.all"
#> 
#> $ratio.aucabove.trough.all$pptest_cdisc
#> [1] "Ratio of AUC above trough to Reference"
#> 
#> $ratio.aucabove.trough.all$formula
#> NULL
#> 
#> $ratio.aucabove.trough.all$formula_note
#> NULL
#> 
#> $ratio.aucabove.trough.all$tier
#> [1] "uncommon"
#> 
#> $ratio.aucabove.trough.all$selection
#> $ratio.aucabove.trough.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucabove.trough.all$by_route
#> list()
#> 
#> 
#> $ratio.ae
#> $ratio.ae$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.ae$FUN_sparse
#> [1] NA
#> 
#> $ratio.ae$values
#> [1] FALSE  TRUE
#> 
#> $ratio.ae$unit_type
#> [1] "unitless"
#> 
#> $ratio.ae$pretty_name
#> [1] "Ratio of Amount excreted to reference"
#> 
#> $ratio.ae$desc
#> [1] "Ratio of Amount excreted to reference"
#> 
#> $ratio.ae$formalsmap
#> $ratio.ae$formalsmap$test
#> [1] "ae"
#> 
#> $ratio.ae$formalsmap$reference
#> $param
#> [1] "ae"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.ae$formalsmap_sparse
#> list()
#> 
#> $ratio.ae$depends
#> [1] "ae"
#> 
#> $ratio.ae$datatype
#> [1] "interval"
#> 
#> $ratio.ae$pptestcd_cdisc
#> [1] "ratio.ae"
#> 
#> $ratio.ae$pptest_cdisc
#> [1] "Ratio of Amount excreted to Reference"
#> 
#> $ratio.ae$formula
#> NULL
#> 
#> $ratio.ae$formula_note
#> NULL
#> 
#> $ratio.ae$tier
#> [1] "uncommon"
#> 
#> $ratio.ae$selection
#> $ratio.ae$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.ae$by_route
#> list()
#> 
#> 
#> $ratio.aucivlast
#> $ratio.aucivlast$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivlast$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivlast$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivlast$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivlast$pretty_name
#> [1] "Ratio of AUClast (IV dosing) to reference"
#> 
#> $ratio.aucivlast$desc
#> [1] "Ratio of aucivlast to reference"
#> 
#> $ratio.aucivlast$formalsmap
#> $ratio.aucivlast$formalsmap$test
#> [1] "aucivlast"
#> 
#> $ratio.aucivlast$formalsmap$reference
#> $param
#> [1] "aucivlast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivlast$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivlast$depends
#> [1] "aucivlast"
#> 
#> $ratio.aucivlast$datatype
#> [1] "interval"
#> 
#> $ratio.aucivlast$pptestcd_cdisc
#> [1] "ratio.aucivlast"
#> 
#> $ratio.aucivlast$pptest_cdisc
#> [1] "Ratio of aucivlast to Reference"
#> 
#> $ratio.aucivlast$formula
#> NULL
#> 
#> $ratio.aucivlast$formula_note
#> NULL
#> 
#> $ratio.aucivlast$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivlast$selection
#> $ratio.aucivlast$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucivlast$by_route
#> list()
#> 
#> 
#> $ratio.aucivall
#> $ratio.aucivall$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivall$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivall$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivall$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivall$pretty_name
#> [1] "Ratio of AUCall (IV dosing) to reference"
#> 
#> $ratio.aucivall$desc
#> [1] "Ratio of AUCall (IV dosing) to reference"
#> 
#> $ratio.aucivall$formalsmap
#> $ratio.aucivall$formalsmap$test
#> [1] "aucivall"
#> 
#> $ratio.aucivall$formalsmap$reference
#> $param
#> [1] "aucivall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivall$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivall$depends
#> [1] "aucivall"
#> 
#> $ratio.aucivall$datatype
#> [1] "interval"
#> 
#> $ratio.aucivall$pptestcd_cdisc
#> [1] "ratio.aucivall"
#> 
#> $ratio.aucivall$pptest_cdisc
#> [1] "Ratio of AUCall (IV dosing) to Reference"
#> 
#> $ratio.aucivall$formula
#> NULL
#> 
#> $ratio.aucivall$formula_note
#> NULL
#> 
#> $ratio.aucivall$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivall$selection
#> $ratio.aucivall$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucivall$by_route
#> list()
#> 
#> 
#> $ratio.cav.iv.last
#> $ratio.cav.iv.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.iv.last$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.iv.last$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.iv.last$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUClast) to reference"
#> 
#> $ratio.cav.iv.last$desc
#> [1] "Ratio of cav.iv.last to reference"
#> 
#> $ratio.cav.iv.last$formalsmap
#> $ratio.cav.iv.last$formalsmap$test
#> [1] "cav.iv.last"
#> 
#> $ratio.cav.iv.last$formalsmap$reference
#> $param
#> [1] "cav.iv.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.iv.last$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.iv.last$depends
#> [1] "cav.iv.last"
#> 
#> $ratio.cav.iv.last$datatype
#> [1] "interval"
#> 
#> $ratio.cav.iv.last$pptestcd_cdisc
#> [1] "ratio.cav.iv.last"
#> 
#> $ratio.cav.iv.last$pptest_cdisc
#> [1] "Ratio of cav.iv.last to Reference"
#> 
#> $ratio.cav.iv.last$formula
#> NULL
#> 
#> $ratio.cav.iv.last$formula_note
#> NULL
#> 
#> $ratio.cav.iv.last$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.iv.last$selection
#> $ratio.cav.iv.last$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.iv.last$by_route
#> list()
#> 
#> 
#> $ratio.cav.iv.all
#> $ratio.cav.iv.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.iv.all$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.iv.all$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.iv.all$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUCall) to reference"
#> 
#> $ratio.cav.iv.all$desc
#> [1] "Ratio of cav.iv.all to reference"
#> 
#> $ratio.cav.iv.all$formalsmap
#> $ratio.cav.iv.all$formalsmap$test
#> [1] "cav.iv.all"
#> 
#> $ratio.cav.iv.all$formalsmap$reference
#> $param
#> [1] "cav.iv.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.iv.all$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.iv.all$depends
#> [1] "cav.iv.all"
#> 
#> $ratio.cav.iv.all$datatype
#> [1] "interval"
#> 
#> $ratio.cav.iv.all$pptestcd_cdisc
#> [1] "ratio.cav.iv.all"
#> 
#> $ratio.cav.iv.all$pptest_cdisc
#> [1] "Ratio of cav.iv.all to Reference"
#> 
#> $ratio.cav.iv.all$formula
#> NULL
#> 
#> $ratio.cav.iv.all$formula_note
#> NULL
#> 
#> $ratio.cav.iv.all$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.iv.all$selection
#> $ratio.cav.iv.all$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.iv.all$by_route
#> list()
#> 
#> 
#> $ratio.aucint.inf.obs
#> $ratio.aucint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucint.inf.obs$pretty_name
#> [1] "Ratio of AUCint (based on AUCinf,obs extrapolation) to reference"
#> 
#> $ratio.aucint.inf.obs$desc
#> [1] "Ratio of aucint.inf.obs to reference"
#> 
#> $ratio.aucint.inf.obs$formalsmap
#> $ratio.aucint.inf.obs$formalsmap$test
#> [1] "aucint.inf.obs"
#> 
#> $ratio.aucint.inf.obs$formalsmap$reference
#> $param
#> [1] "aucint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.aucint.inf.obs$depends
#> [1] "aucint.inf.obs"
#> 
#> $ratio.aucint.inf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.aucint.inf.obs$pptestcd_cdisc
#> [1] "ratio.aucint.inf.obs"
#> 
#> $ratio.aucint.inf.obs$pptest_cdisc
#> [1] "Ratio of aucint.inf.obs to Reference"
#> 
#> $ratio.aucint.inf.obs$formula
#> NULL
#> 
#> $ratio.aucint.inf.obs$formula_note
#> NULL
#> 
#> $ratio.aucint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.aucint.inf.obs$selection
#> $ratio.aucint.inf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucint.inf.obs$by_route
#> list()
#> 
#> 
#> $ratio.aucint.inf.pred
#> $ratio.aucint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucint.inf.pred$pretty_name
#> [1] "Ratio of AUCint (based on AUCinf,pred extrapolation) to reference"
#> 
#> $ratio.aucint.inf.pred$desc
#> [1] "Ratio of aucint.inf.pred to reference"
#> 
#> $ratio.aucint.inf.pred$formalsmap
#> $ratio.aucint.inf.pred$formalsmap$test
#> [1] "aucint.inf.pred"
#> 
#> $ratio.aucint.inf.pred$formalsmap$reference
#> $param
#> [1] "aucint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.aucint.inf.pred$depends
#> [1] "aucint.inf.pred"
#> 
#> $ratio.aucint.inf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.aucint.inf.pred$pptestcd_cdisc
#> [1] "ratio.aucint.inf.pred"
#> 
#> $ratio.aucint.inf.pred$pptest_cdisc
#> [1] "Ratio of aucint.inf.pred to Reference"
#> 
#> $ratio.aucint.inf.pred$formula
#> NULL
#> 
#> $ratio.aucint.inf.pred$formula_note
#> NULL
#> 
#> $ratio.aucint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.aucint.inf.pred$selection
#> $ratio.aucint.inf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucint.inf.pred$by_route
#> list()
#> 
#> 
#> $ratio.aucivint.inf.obs
#> $ratio.aucivint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivint.inf.obs$pretty_name
#> [1] "Ratio of AUCint,inf,obs (IV dosing) to reference"
#> 
#> $ratio.aucivint.inf.obs$desc
#> [1] "Ratio of aucivint.inf.obs to reference"
#> 
#> $ratio.aucivint.inf.obs$formalsmap
#> $ratio.aucivint.inf.obs$formalsmap$test
#> [1] "aucivint.inf.obs"
#> 
#> $ratio.aucivint.inf.obs$formalsmap$reference
#> $param
#> [1] "aucivint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivint.inf.obs$depends
#> [1] "aucivint.inf.obs"
#> 
#> $ratio.aucivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.aucivint.inf.obs$pptestcd_cdisc
#> [1] "ratio.aucivint.inf.obs"
#> 
#> $ratio.aucivint.inf.obs$pptest_cdisc
#> [1] "Ratio of aucivint.inf.obs to Reference"
#> 
#> $ratio.aucivint.inf.obs$formula
#> NULL
#> 
#> $ratio.aucivint.inf.obs$formula_note
#> NULL
#> 
#> $ratio.aucivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivint.inf.obs$selection
#> $ratio.aucivint.inf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.aucivint.inf.obs$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $ratio.aucivint.inf.obs$by_route
#> list()
#> 
#> 
#> $ratio.aucivint.inf.pred
#> $ratio.aucivint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivint.inf.pred$pretty_name
#> [1] "Ratio of AUCint,inf,pred (IV dosing) to reference"
#> 
#> $ratio.aucivint.inf.pred$desc
#> [1] "Ratio of aucivint.inf.pred to reference"
#> 
#> $ratio.aucivint.inf.pred$formalsmap
#> $ratio.aucivint.inf.pred$formalsmap$test
#> [1] "aucivint.inf.pred"
#> 
#> $ratio.aucivint.inf.pred$formalsmap$reference
#> $param
#> [1] "aucivint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivint.inf.pred$depends
#> [1] "aucivint.inf.pred"
#> 
#> $ratio.aucivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.aucivint.inf.pred$pptestcd_cdisc
#> [1] "ratio.aucivint.inf.pred"
#> 
#> $ratio.aucivint.inf.pred$pptest_cdisc
#> [1] "Ratio of aucivint.inf.pred to Reference"
#> 
#> $ratio.aucivint.inf.pred$formula
#> NULL
#> 
#> $ratio.aucivint.inf.pred$formula_note
#> NULL
#> 
#> $ratio.aucivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivint.inf.pred$selection
#> $ratio.aucivint.inf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> $ratio.aucivint.inf.pred$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $ratio.aucivint.inf.pred$by_route
#> list()
#> 
#> 
#> $ratio.aucivinf.obs
#> $ratio.aucivinf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivinf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivinf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivinf.obs$pretty_name
#> [1] "Ratio of AUCinf,obs (IV dosing) to reference"
#> 
#> $ratio.aucivinf.obs$desc
#> [1] "Ratio of aucivinf.obs to reference"
#> 
#> $ratio.aucivinf.obs$formalsmap
#> $ratio.aucivinf.obs$formalsmap$test
#> [1] "aucivinf.obs"
#> 
#> $ratio.aucivinf.obs$formalsmap$reference
#> $param
#> [1] "aucivinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivinf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivinf.obs$depends
#> [1] "aucivinf.obs"
#> 
#> $ratio.aucivinf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.aucivinf.obs$pptestcd_cdisc
#> [1] "ratio.aucivinf.obs"
#> 
#> $ratio.aucivinf.obs$pptest_cdisc
#> [1] "Ratio of aucivinf.obs to Reference"
#> 
#> $ratio.aucivinf.obs$formula
#> NULL
#> 
#> $ratio.aucivinf.obs$formula_note
#> NULL
#> 
#> $ratio.aucivinf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivinf.obs$selection
#> $ratio.aucivinf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucivinf.obs$by_route
#> list()
#> 
#> 
#> $ratio.aucivinf.pred
#> $ratio.aucivinf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.aucivinf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.aucivinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.aucivinf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.aucivinf.pred$pretty_name
#> [1] "Ratio of AUCinf,pred (IV dosing) to reference"
#> 
#> $ratio.aucivinf.pred$desc
#> [1] "Ratio of aucivinf.pred to reference"
#> 
#> $ratio.aucivinf.pred$formalsmap
#> $ratio.aucivinf.pred$formalsmap$test
#> [1] "aucivinf.pred"
#> 
#> $ratio.aucivinf.pred$formalsmap$reference
#> $param
#> [1] "aucivinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.aucivinf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.aucivinf.pred$depends
#> [1] "aucivinf.pred"
#> 
#> $ratio.aucivinf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.aucivinf.pred$pptestcd_cdisc
#> [1] "ratio.aucivinf.pred"
#> 
#> $ratio.aucivinf.pred$pptest_cdisc
#> [1] "Ratio of aucivinf.pred to Reference"
#> 
#> $ratio.aucivinf.pred$formula
#> NULL
#> 
#> $ratio.aucivinf.pred$formula_note
#> NULL
#> 
#> $ratio.aucivinf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.aucivinf.pred$selection
#> $ratio.aucivinf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.aucivinf.pred$by_route
#> list()
#> 
#> 
#> $ratio.cav.int.inf.obs
#> $ratio.cav.int.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.int.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.int.inf.obs$pretty_name
#> [1] "Ratio of Cav (based on AUCint,inf,obs) to reference"
#> 
#> $ratio.cav.int.inf.obs$desc
#> [1] "Ratio of cav.int.inf.obs to reference"
#> 
#> $ratio.cav.int.inf.obs$formalsmap
#> $ratio.cav.int.inf.obs$formalsmap$test
#> [1] "cav.int.inf.obs"
#> 
#> $ratio.cav.int.inf.obs$formalsmap$reference
#> $param
#> [1] "cav.int.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.int.inf.obs$depends
#> [1] "cav.int.inf.obs"
#> 
#> $ratio.cav.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.cav.int.inf.obs$pptestcd_cdisc
#> [1] "ratio.cav.int.inf.obs"
#> 
#> $ratio.cav.int.inf.obs$pptest_cdisc
#> [1] "Ratio of cav.int.inf.obs to Reference"
#> 
#> $ratio.cav.int.inf.obs$formula
#> NULL
#> 
#> $ratio.cav.int.inf.obs$formula_note
#> NULL
#> 
#> $ratio.cav.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.int.inf.obs$selection
#> $ratio.cav.int.inf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.int.inf.obs$by_route
#> list()
#> 
#> 
#> $ratio.cav.int.inf.pred
#> $ratio.cav.int.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.int.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.int.inf.pred$pretty_name
#> [1] "Ratio of Cav (based on AUCint,inf,pred) to reference"
#> 
#> $ratio.cav.int.inf.pred$desc
#> [1] "Ratio of cav.int.inf.pred to reference"
#> 
#> $ratio.cav.int.inf.pred$formalsmap
#> $ratio.cav.int.inf.pred$formalsmap$test
#> [1] "cav.int.inf.pred"
#> 
#> $ratio.cav.int.inf.pred$formalsmap$reference
#> $param
#> [1] "cav.int.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.int.inf.pred$depends
#> [1] "cav.int.inf.pred"
#> 
#> $ratio.cav.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.cav.int.inf.pred$pptestcd_cdisc
#> [1] "ratio.cav.int.inf.pred"
#> 
#> $ratio.cav.int.inf.pred$pptest_cdisc
#> [1] "Ratio of cav.int.inf.pred to Reference"
#> 
#> $ratio.cav.int.inf.pred$formula
#> NULL
#> 
#> $ratio.cav.int.inf.pred$formula_note
#> NULL
#> 
#> $ratio.cav.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.int.inf.pred$selection
#> $ratio.cav.int.inf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.int.inf.pred$by_route
#> list()
#> 
#> 
#> $ratio.cav.ivint.inf.obs
#> $ratio.cav.ivint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.ivint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.ivint.inf.obs$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUCint,inf,obs) to reference"
#> 
#> $ratio.cav.ivint.inf.obs$desc
#> [1] "Ratio of cav.ivint.inf.obs to reference"
#> 
#> $ratio.cav.ivint.inf.obs$formalsmap
#> $ratio.cav.ivint.inf.obs$formalsmap$test
#> [1] "cav.ivint.inf.obs"
#> 
#> $ratio.cav.ivint.inf.obs$formalsmap$reference
#> $param
#> [1] "cav.ivint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.ivint.inf.obs$depends
#> [1] "cav.ivint.inf.obs"
#> 
#> $ratio.cav.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $ratio.cav.ivint.inf.obs$pptestcd_cdisc
#> [1] "ratio.cav.ivint.inf.obs"
#> 
#> $ratio.cav.ivint.inf.obs$pptest_cdisc
#> [1] "Ratio of cav.ivint.inf.obs to Reference"
#> 
#> $ratio.cav.ivint.inf.obs$formula
#> NULL
#> 
#> $ratio.cav.ivint.inf.obs$formula_note
#> NULL
#> 
#> $ratio.cav.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.ivint.inf.obs$selection
#> $ratio.cav.ivint.inf.obs$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $ratio.cav.ivint.inf.pred
#> $ratio.cav.ivint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $ratio.cav.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $ratio.cav.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $ratio.cav.ivint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $ratio.cav.ivint.inf.pred$pretty_name
#> [1] "Ratio of Cav (for IV dosing, based on AUCint,inf,pred) to reference"
#> 
#> $ratio.cav.ivint.inf.pred$desc
#> [1] "Ratio of cav.ivint.inf.pred to reference"
#> 
#> $ratio.cav.ivint.inf.pred$formalsmap
#> $ratio.cav.ivint.inf.pred$formalsmap$test
#> [1] "cav.ivint.inf.pred"
#> 
#> $ratio.cav.ivint.inf.pred$formalsmap$reference
#> $param
#> [1] "cav.ivint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $ratio.cav.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $ratio.cav.ivint.inf.pred$depends
#> [1] "cav.ivint.inf.pred"
#> 
#> $ratio.cav.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $ratio.cav.ivint.inf.pred$pptestcd_cdisc
#> [1] "ratio.cav.ivint.inf.pred"
#> 
#> $ratio.cav.ivint.inf.pred$pptest_cdisc
#> [1] "Ratio of cav.ivint.inf.pred to Reference"
#> 
#> $ratio.cav.ivint.inf.pred$formula
#> NULL
#> 
#> $ratio.cav.ivint.inf.pred$formula_note
#> NULL
#> 
#> $ratio.cav.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $ratio.cav.ivint.inf.pred$selection
#> $ratio.cav.ivint.inf.pred$selection$concept
#> [1] "parameter_ratio"
#> 
#> 
#> $ratio.cav.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $mr.auclast
#> $mr.auclast$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.auclast$FUN_sparse
#> [1] NA
#> 
#> $mr.auclast$values
#> [1] FALSE  TRUE
#> 
#> $mr.auclast$unit_type
#> [1] "unitless"
#> 
#> $mr.auclast$pretty_name
#> [1] "Metabolite to parent ratio of AUClast"
#> 
#> $mr.auclast$desc
#> [1] "Metabolite to parent ratio of AUClast"
#> 
#> $mr.auclast$formalsmap
#> $mr.auclast$formalsmap$test
#> [1] "auclast"
#> 
#> $mr.auclast$formalsmap$reference
#> $param
#> [1] "auclast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.auclast$formalsmap_sparse
#> list()
#> 
#> $mr.auclast$depends
#> [1] "auclast"
#> 
#> $mr.auclast$datatype
#> [1] "interval"
#> 
#> $mr.auclast$pptestcd_cdisc
#> [1] "mr.auclast"
#> 
#> $mr.auclast$pptest_cdisc
#> [1] "Metabolite to parent ratio of AUClast"
#> 
#> $mr.auclast$formula
#> NULL
#> 
#> $mr.auclast$formula_note
#> NULL
#> 
#> $mr.auclast$tier
#> [1] "uncommon"
#> 
#> $mr.auclast$selection
#> $mr.auclast$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.auclast$by_route
#> list()
#> 
#> 
#> $mr.aucall
#> $mr.aucall$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucall$FUN_sparse
#> [1] NA
#> 
#> $mr.aucall$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucall$unit_type
#> [1] "unitless"
#> 
#> $mr.aucall$pretty_name
#> [1] "Metabolite to parent ratio of AUCall"
#> 
#> $mr.aucall$desc
#> [1] "Metabolite to parent ratio of AUCall"
#> 
#> $mr.aucall$formalsmap
#> $mr.aucall$formalsmap$test
#> [1] "aucall"
#> 
#> $mr.aucall$formalsmap$reference
#> $param
#> [1] "aucall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucall$formalsmap_sparse
#> list()
#> 
#> $mr.aucall$depends
#> [1] "aucall"
#> 
#> $mr.aucall$datatype
#> [1] "interval"
#> 
#> $mr.aucall$pptestcd_cdisc
#> [1] "mr.aucall"
#> 
#> $mr.aucall$pptest_cdisc
#> [1] "Metabolite to parent ratio of AUCall"
#> 
#> $mr.aucall$formula
#> NULL
#> 
#> $mr.aucall$formula_note
#> NULL
#> 
#> $mr.aucall$tier
#> [1] "uncommon"
#> 
#> $mr.aucall$selection
#> $mr.aucall$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucall$by_route
#> list()
#> 
#> 
#> $mr.aucint.last
#> $mr.aucint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucint.last$FUN_sparse
#> [1] NA
#> 
#> $mr.aucint.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucint.last$unit_type
#> [1] "unitless"
#> 
#> $mr.aucint.last$pretty_name
#> [1] "Metabolite to parent ratio of AUCint (based on AUClast extrapolation)"
#> 
#> $mr.aucint.last$desc
#> [1] "Met/parent ratio of aucint.last"
#> 
#> $mr.aucint.last$formalsmap
#> $mr.aucint.last$formalsmap$test
#> [1] "aucint.last"
#> 
#> $mr.aucint.last$formalsmap$reference
#> $param
#> [1] "aucint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucint.last$formalsmap_sparse
#> list()
#> 
#> $mr.aucint.last$depends
#> [1] "aucint.last"
#> 
#> $mr.aucint.last$datatype
#> [1] "interval"
#> 
#> $mr.aucint.last$pptestcd_cdisc
#> [1] "mr.aucint.last"
#> 
#> $mr.aucint.last$pptest_cdisc
#> [1] "Met/parent ratio of aucint.last"
#> 
#> $mr.aucint.last$formula
#> NULL
#> 
#> $mr.aucint.last$formula_note
#> NULL
#> 
#> $mr.aucint.last$tier
#> [1] "uncommon"
#> 
#> $mr.aucint.last$selection
#> $mr.aucint.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucint.last$by_route
#> list()
#> 
#> 
#> $mr.aucint.all
#> $mr.aucint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucint.all$FUN_sparse
#> [1] NA
#> 
#> $mr.aucint.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucint.all$unit_type
#> [1] "unitless"
#> 
#> $mr.aucint.all$pretty_name
#> [1] "Metabolite to parent ratio of AUCint (based on AUCall extrapolation)"
#> 
#> $mr.aucint.all$desc
#> [1] "Metabolite to parent ratio of aucint.all"
#> 
#> $mr.aucint.all$formalsmap
#> $mr.aucint.all$formalsmap$test
#> [1] "aucint.all"
#> 
#> $mr.aucint.all$formalsmap$reference
#> $param
#> [1] "aucint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucint.all$formalsmap_sparse
#> list()
#> 
#> $mr.aucint.all$depends
#> [1] "aucint.all"
#> 
#> $mr.aucint.all$datatype
#> [1] "interval"
#> 
#> $mr.aucint.all$pptestcd_cdisc
#> [1] "mr.aucint.all"
#> 
#> $mr.aucint.all$pptest_cdisc
#> [1] "Metabolite to parent ratio of aucint.all"
#> 
#> $mr.aucint.all$formula
#> NULL
#> 
#> $mr.aucint.all$formula_note
#> NULL
#> 
#> $mr.aucint.all$tier
#> [1] "uncommon"
#> 
#> $mr.aucint.all$selection
#> $mr.aucint.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucint.all$by_route
#> list()
#> 
#> 
#> $mr.aucivint.last
#> $mr.aucivint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivint.last$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivint.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivint.last$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivint.last$pretty_name
#> [1] "Metabolite to parent ratio of AUCint,last (IV dosing)"
#> 
#> $mr.aucivint.last$desc
#> [1] "Met/parent ratio of aucivint.last"
#> 
#> $mr.aucivint.last$formalsmap
#> $mr.aucivint.last$formalsmap$test
#> [1] "aucivint.last"
#> 
#> $mr.aucivint.last$formalsmap$reference
#> $param
#> [1] "aucivint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivint.last$formalsmap_sparse
#> list()
#> 
#> $mr.aucivint.last$depends
#> [1] "aucivint.last"
#> 
#> $mr.aucivint.last$datatype
#> [1] "interval"
#> 
#> $mr.aucivint.last$pptestcd_cdisc
#> [1] "mr.aucivint.last"
#> 
#> $mr.aucivint.last$pptest_cdisc
#> [1] "Met/parent ratio of aucivint.last"
#> 
#> $mr.aucivint.last$formula
#> NULL
#> 
#> $mr.aucivint.last$formula_note
#> NULL
#> 
#> $mr.aucivint.last$tier
#> [1] "uncommon"
#> 
#> $mr.aucivint.last$selection
#> $mr.aucivint.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.aucivint.last$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $mr.aucivint.last$by_route
#> list()
#> 
#> 
#> $mr.aucivint.all
#> $mr.aucivint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivint.all$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivint.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivint.all$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivint.all$pretty_name
#> [1] "Metabolite to parent ratio of AUCint,all (IV dosing)"
#> 
#> $mr.aucivint.all$desc
#> [1] "Met/parent ratio of aucivint.all"
#> 
#> $mr.aucivint.all$formalsmap
#> $mr.aucivint.all$formalsmap$test
#> [1] "aucivint.all"
#> 
#> $mr.aucivint.all$formalsmap$reference
#> $param
#> [1] "aucivint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivint.all$formalsmap_sparse
#> list()
#> 
#> $mr.aucivint.all$depends
#> [1] "aucivint.all"
#> 
#> $mr.aucivint.all$datatype
#> [1] "interval"
#> 
#> $mr.aucivint.all$pptestcd_cdisc
#> [1] "mr.aucivint.all"
#> 
#> $mr.aucivint.all$pptest_cdisc
#> [1] "Met/parent ratio of aucivint.all"
#> 
#> $mr.aucivint.all$formula
#> NULL
#> 
#> $mr.aucivint.all$formula_note
#> NULL
#> 
#> $mr.aucivint.all$tier
#> [1] "uncommon"
#> 
#> $mr.aucivint.all$selection
#> $mr.aucivint.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.aucivint.all$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $mr.aucivint.all$by_route
#> list()
#> 
#> 
#> $mr.c0
#> $mr.c0$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.c0$FUN_sparse
#> [1] NA
#> 
#> $mr.c0$values
#> [1] FALSE  TRUE
#> 
#> $mr.c0$unit_type
#> [1] "unitless"
#> 
#> $mr.c0$pretty_name
#> [1] "Metabolite to parent ratio of C0"
#> 
#> $mr.c0$desc
#> [1] "Metabolite to parent ratio of C0"
#> 
#> $mr.c0$formalsmap
#> $mr.c0$formalsmap$test
#> [1] "c0"
#> 
#> $mr.c0$formalsmap$reference
#> $param
#> [1] "c0"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.c0$formalsmap_sparse
#> list()
#> 
#> $mr.c0$depends
#> [1] "c0"
#> 
#> $mr.c0$datatype
#> [1] "interval"
#> 
#> $mr.c0$pptestcd_cdisc
#> [1] "mr.c0"
#> 
#> $mr.c0$pptest_cdisc
#> [1] "Metabolite to parent ratio of C0"
#> 
#> $mr.c0$formula
#> NULL
#> 
#> $mr.c0$formula_note
#> NULL
#> 
#> $mr.c0$tier
#> [1] "uncommon"
#> 
#> $mr.c0$selection
#> $mr.c0$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.c0$by_route
#> list()
#> 
#> 
#> $mr.cmax
#> $mr.cmax$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cmax$FUN_sparse
#> [1] NA
#> 
#> $mr.cmax$values
#> [1] FALSE  TRUE
#> 
#> $mr.cmax$unit_type
#> [1] "unitless"
#> 
#> $mr.cmax$pretty_name
#> [1] "Metabolite to parent ratio of Cmax"
#> 
#> $mr.cmax$desc
#> [1] "Metabolite to parent ratio of Cmax"
#> 
#> $mr.cmax$formalsmap
#> $mr.cmax$formalsmap$test
#> [1] "cmax"
#> 
#> $mr.cmax$formalsmap$reference
#> $param
#> [1] "cmax"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cmax$formalsmap_sparse
#> list()
#> 
#> $mr.cmax$depends
#> [1] "cmax"
#> 
#> $mr.cmax$datatype
#> [1] "interval"
#> 
#> $mr.cmax$pptestcd_cdisc
#> [1] "mr.cmax"
#> 
#> $mr.cmax$pptest_cdisc
#> [1] "Metabolite to parent ratio of Cmax"
#> 
#> $mr.cmax$formula
#> NULL
#> 
#> $mr.cmax$formula_note
#> NULL
#> 
#> $mr.cmax$tier
#> [1] "uncommon"
#> 
#> $mr.cmax$selection
#> $mr.cmax$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cmax$by_route
#> list()
#> 
#> 
#> $mr.cmin
#> $mr.cmin$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cmin$FUN_sparse
#> [1] NA
#> 
#> $mr.cmin$values
#> [1] FALSE  TRUE
#> 
#> $mr.cmin$unit_type
#> [1] "unitless"
#> 
#> $mr.cmin$pretty_name
#> [1] "Metabolite to parent ratio of Cmin"
#> 
#> $mr.cmin$desc
#> [1] "Metabolite to parent ratio of Cmin"
#> 
#> $mr.cmin$formalsmap
#> $mr.cmin$formalsmap$test
#> [1] "cmin"
#> 
#> $mr.cmin$formalsmap$reference
#> $param
#> [1] "cmin"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cmin$formalsmap_sparse
#> list()
#> 
#> $mr.cmin$depends
#> [1] "cmin"
#> 
#> $mr.cmin$datatype
#> [1] "interval"
#> 
#> $mr.cmin$pptestcd_cdisc
#> [1] "mr.cmin"
#> 
#> $mr.cmin$pptest_cdisc
#> [1] "Metabolite to parent ratio of Cmin"
#> 
#> $mr.cmin$formula
#> NULL
#> 
#> $mr.cmin$formula_note
#> NULL
#> 
#> $mr.cmin$tier
#> [1] "uncommon"
#> 
#> $mr.cmin$selection
#> $mr.cmin$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cmin$by_route
#> list()
#> 
#> 
#> $mr.clast.obs
#> $mr.clast.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.clast.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.clast.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.clast.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.clast.obs$pretty_name
#> [1] "Metabolite to parent ratio of Clast"
#> 
#> $mr.clast.obs$desc
#> [1] "Metabolite to parent ratio of Clast"
#> 
#> $mr.clast.obs$formalsmap
#> $mr.clast.obs$formalsmap$test
#> [1] "clast.obs"
#> 
#> $mr.clast.obs$formalsmap$reference
#> $param
#> [1] "clast.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.clast.obs$formalsmap_sparse
#> list()
#> 
#> $mr.clast.obs$depends
#> [1] "clast.obs"
#> 
#> $mr.clast.obs$datatype
#> [1] "interval"
#> 
#> $mr.clast.obs$pptestcd_cdisc
#> [1] "mr.clast.obs"
#> 
#> $mr.clast.obs$pptest_cdisc
#> [1] "Metabolite to parent ratio of Clast"
#> 
#> $mr.clast.obs$formula
#> NULL
#> 
#> $mr.clast.obs$formula_note
#> NULL
#> 
#> $mr.clast.obs$tier
#> [1] "uncommon"
#> 
#> $mr.clast.obs$selection
#> $mr.clast.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.clast.obs$by_route
#> list()
#> 
#> 
#> $mr.cav.last
#> $mr.cav.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.last$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.last$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.last$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUClast)"
#> 
#> $mr.cav.last$desc
#> [1] "Metabolite to parent ratio of cav.last"
#> 
#> $mr.cav.last$formalsmap
#> $mr.cav.last$formalsmap$test
#> [1] "cav.last"
#> 
#> $mr.cav.last$formalsmap$reference
#> $param
#> [1] "cav.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.last$formalsmap_sparse
#> list()
#> 
#> $mr.cav.last$depends
#> [1] "cav.last"
#> 
#> $mr.cav.last$datatype
#> [1] "interval"
#> 
#> $mr.cav.last$pptestcd_cdisc
#> [1] "mr.cav.last"
#> 
#> $mr.cav.last$pptest_cdisc
#> [1] "Metabolite to parent ratio of cav.last"
#> 
#> $mr.cav.last$formula
#> NULL
#> 
#> $mr.cav.last$formula_note
#> NULL
#> 
#> $mr.cav.last$tier
#> [1] "uncommon"
#> 
#> $mr.cav.last$selection
#> $mr.cav.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.last$by_route
#> list()
#> 
#> 
#> $mr.cav.all
#> $mr.cav.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.all$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.all$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.all$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUCall)"
#> 
#> $mr.cav.all$desc
#> [1] "Metabolite to parent ratio of cav.all"
#> 
#> $mr.cav.all$formalsmap
#> $mr.cav.all$formalsmap$test
#> [1] "cav.all"
#> 
#> $mr.cav.all$formalsmap$reference
#> $param
#> [1] "cav.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.all$formalsmap_sparse
#> list()
#> 
#> $mr.cav.all$depends
#> [1] "cav.all"
#> 
#> $mr.cav.all$datatype
#> [1] "interval"
#> 
#> $mr.cav.all$pptestcd_cdisc
#> [1] "mr.cav.all"
#> 
#> $mr.cav.all$pptest_cdisc
#> [1] "Metabolite to parent ratio of cav.all"
#> 
#> $mr.cav.all$formula
#> NULL
#> 
#> $mr.cav.all$formula_note
#> NULL
#> 
#> $mr.cav.all$tier
#> [1] "uncommon"
#> 
#> $mr.cav.all$selection
#> $mr.cav.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.all$by_route
#> list()
#> 
#> 
#> $mr.cav.int.last
#> $mr.cav.int.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.int.last$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.int.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.int.last$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.int.last$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUCint,last)"
#> 
#> $mr.cav.int.last$desc
#> [1] "Met/parent ratio of cav.int.last"
#> 
#> $mr.cav.int.last$formalsmap
#> $mr.cav.int.last$formalsmap$test
#> [1] "cav.int.last"
#> 
#> $mr.cav.int.last$formalsmap$reference
#> $param
#> [1] "cav.int.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.int.last$formalsmap_sparse
#> list()
#> 
#> $mr.cav.int.last$depends
#> [1] "cav.int.last"
#> 
#> $mr.cav.int.last$datatype
#> [1] "interval"
#> 
#> $mr.cav.int.last$pptestcd_cdisc
#> [1] "mr.cav.int.last"
#> 
#> $mr.cav.int.last$pptest_cdisc
#> [1] "Met/parent ratio of cav.int.last"
#> 
#> $mr.cav.int.last$formula
#> NULL
#> 
#> $mr.cav.int.last$formula_note
#> NULL
#> 
#> $mr.cav.int.last$tier
#> [1] "uncommon"
#> 
#> $mr.cav.int.last$selection
#> $mr.cav.int.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.int.last$by_route
#> list()
#> 
#> 
#> $mr.cav.int.all
#> $mr.cav.int.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.int.all$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.int.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.int.all$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.int.all$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUCint,all)"
#> 
#> $mr.cav.int.all$desc
#> [1] "Met/parent ratio of cav.int.all"
#> 
#> $mr.cav.int.all$formalsmap
#> $mr.cav.int.all$formalsmap$test
#> [1] "cav.int.all"
#> 
#> $mr.cav.int.all$formalsmap$reference
#> $param
#> [1] "cav.int.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.int.all$formalsmap_sparse
#> list()
#> 
#> $mr.cav.int.all$depends
#> [1] "cav.int.all"
#> 
#> $mr.cav.int.all$datatype
#> [1] "interval"
#> 
#> $mr.cav.int.all$pptestcd_cdisc
#> [1] "mr.cav.int.all"
#> 
#> $mr.cav.int.all$pptest_cdisc
#> [1] "Met/parent ratio of cav.int.all"
#> 
#> $mr.cav.int.all$formula
#> NULL
#> 
#> $mr.cav.int.all$formula_note
#> NULL
#> 
#> $mr.cav.int.all$tier
#> [1] "uncommon"
#> 
#> $mr.cav.int.all$selection
#> $mr.cav.int.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.int.all$by_route
#> list()
#> 
#> 
#> $mr.cav.ivint.last
#> $mr.cav.ivint.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.ivint.last$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.ivint.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.ivint.last$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.ivint.last$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUCint,last)"
#> 
#> $mr.cav.ivint.last$desc
#> [1] "Met/parent ratio of cav.ivint.last"
#> 
#> $mr.cav.ivint.last$formalsmap
#> $mr.cav.ivint.last$formalsmap$test
#> [1] "cav.ivint.last"
#> 
#> $mr.cav.ivint.last$formalsmap$reference
#> $param
#> [1] "cav.ivint.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.ivint.last$formalsmap_sparse
#> list()
#> 
#> $mr.cav.ivint.last$depends
#> [1] "cav.ivint.last"
#> 
#> $mr.cav.ivint.last$datatype
#> [1] "interval"
#> 
#> $mr.cav.ivint.last$pptestcd_cdisc
#> [1] "mr.cav.ivint.last"
#> 
#> $mr.cav.ivint.last$pptest_cdisc
#> [1] "Met/parent ratio of cav.ivint.last"
#> 
#> $mr.cav.ivint.last$formula
#> NULL
#> 
#> $mr.cav.ivint.last$formula_note
#> NULL
#> 
#> $mr.cav.ivint.last$tier
#> [1] "uncommon"
#> 
#> $mr.cav.ivint.last$selection
#> $mr.cav.ivint.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.ivint.last$by_route
#> list()
#> 
#> 
#> $mr.cav.ivint.all
#> $mr.cav.ivint.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.ivint.all$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.ivint.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.ivint.all$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.ivint.all$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUCint,all)"
#> 
#> $mr.cav.ivint.all$desc
#> [1] "Met/parent ratio of cav.ivint.all"
#> 
#> $mr.cav.ivint.all$formalsmap
#> $mr.cav.ivint.all$formalsmap$test
#> [1] "cav.ivint.all"
#> 
#> $mr.cav.ivint.all$formalsmap$reference
#> $param
#> [1] "cav.ivint.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.ivint.all$formalsmap_sparse
#> list()
#> 
#> $mr.cav.ivint.all$depends
#> [1] "cav.ivint.all"
#> 
#> $mr.cav.ivint.all$datatype
#> [1] "interval"
#> 
#> $mr.cav.ivint.all$pptestcd_cdisc
#> [1] "mr.cav.ivint.all"
#> 
#> $mr.cav.ivint.all$pptest_cdisc
#> [1] "Met/parent ratio of cav.ivint.all"
#> 
#> $mr.cav.ivint.all$formula
#> NULL
#> 
#> $mr.cav.ivint.all$formula_note
#> NULL
#> 
#> $mr.cav.ivint.all$tier
#> [1] "uncommon"
#> 
#> $mr.cav.ivint.all$selection
#> $mr.cav.ivint.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.ivint.all$by_route
#> list()
#> 
#> 
#> $mr.ctrough
#> $mr.ctrough$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.ctrough$FUN_sparse
#> [1] NA
#> 
#> $mr.ctrough$values
#> [1] FALSE  TRUE
#> 
#> $mr.ctrough$unit_type
#> [1] "unitless"
#> 
#> $mr.ctrough$pretty_name
#> [1] "Metabolite to parent ratio of Ctrough"
#> 
#> $mr.ctrough$desc
#> [1] "Metabolite to parent ratio of Ctrough"
#> 
#> $mr.ctrough$formalsmap
#> $mr.ctrough$formalsmap$test
#> [1] "ctrough"
#> 
#> $mr.ctrough$formalsmap$reference
#> $param
#> [1] "ctrough"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.ctrough$formalsmap_sparse
#> list()
#> 
#> $mr.ctrough$depends
#> [1] "ctrough"
#> 
#> $mr.ctrough$datatype
#> [1] "interval"
#> 
#> $mr.ctrough$pptestcd_cdisc
#> [1] "mr.ctrough"
#> 
#> $mr.ctrough$pptest_cdisc
#> [1] "Metabolite to parent ratio of Ctrough"
#> 
#> $mr.ctrough$formula
#> NULL
#> 
#> $mr.ctrough$formula_note
#> NULL
#> 
#> $mr.ctrough$tier
#> [1] "uncommon"
#> 
#> $mr.ctrough$selection
#> $mr.ctrough$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.ctrough$selection$dosing
#> [1] "multiple"     "steady_state"
#> 
#> 
#> $mr.ctrough$by_route
#> list()
#> 
#> 
#> $mr.cstart
#> $mr.cstart$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cstart$FUN_sparse
#> [1] NA
#> 
#> $mr.cstart$values
#> [1] FALSE  TRUE
#> 
#> $mr.cstart$unit_type
#> [1] "unitless"
#> 
#> $mr.cstart$pretty_name
#> [1] "Metabolite to parent ratio of Cstart"
#> 
#> $mr.cstart$desc
#> [1] "Metabolite to parent ratio of Cstart"
#> 
#> $mr.cstart$formalsmap
#> $mr.cstart$formalsmap$test
#> [1] "cstart"
#> 
#> $mr.cstart$formalsmap$reference
#> $param
#> [1] "cstart"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cstart$formalsmap_sparse
#> list()
#> 
#> $mr.cstart$depends
#> [1] "cstart"
#> 
#> $mr.cstart$datatype
#> [1] "interval"
#> 
#> $mr.cstart$pptestcd_cdisc
#> [1] "mr.cstart"
#> 
#> $mr.cstart$pptest_cdisc
#> [1] "Metabolite to parent ratio of Cstart"
#> 
#> $mr.cstart$formula
#> NULL
#> 
#> $mr.cstart$formula_note
#> NULL
#> 
#> $mr.cstart$tier
#> [1] "uncommon"
#> 
#> $mr.cstart$selection
#> $mr.cstart$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cstart$by_route
#> list()
#> 
#> 
#> $mr.ceoi
#> $mr.ceoi$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.ceoi$FUN_sparse
#> [1] NA
#> 
#> $mr.ceoi$values
#> [1] FALSE  TRUE
#> 
#> $mr.ceoi$unit_type
#> [1] "unitless"
#> 
#> $mr.ceoi$pretty_name
#> [1] "Metabolite to parent ratio of Ceoi"
#> 
#> $mr.ceoi$desc
#> [1] "Metabolite to parent ratio of Ceoi"
#> 
#> $mr.ceoi$formalsmap
#> $mr.ceoi$formalsmap$test
#> [1] "ceoi"
#> 
#> $mr.ceoi$formalsmap$reference
#> $param
#> [1] "ceoi"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.ceoi$formalsmap_sparse
#> list()
#> 
#> $mr.ceoi$depends
#> [1] "ceoi"
#> 
#> $mr.ceoi$datatype
#> [1] "interval"
#> 
#> $mr.ceoi$pptestcd_cdisc
#> [1] "mr.ceoi"
#> 
#> $mr.ceoi$pptest_cdisc
#> [1] "Metabolite to parent ratio of Ceoi"
#> 
#> $mr.ceoi$formula
#> NULL
#> 
#> $mr.ceoi$formula_note
#> NULL
#> 
#> $mr.ceoi$tier
#> [1] "uncommon"
#> 
#> $mr.ceoi$selection
#> $mr.ceoi$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.ceoi$selection$route
#> [1] "iv_infusion"
#> 
#> 
#> $mr.ceoi$by_route
#> list()
#> 
#> 
#> $mr.aucabove.predose.all
#> $mr.aucabove.predose.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucabove.predose.all$FUN_sparse
#> [1] NA
#> 
#> $mr.aucabove.predose.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucabove.predose.all$unit_type
#> [1] "unitless"
#> 
#> $mr.aucabove.predose.all$pretty_name
#> [1] "Metabolite to parent ratio of AUC above predose"
#> 
#> $mr.aucabove.predose.all$desc
#> [1] "Met/parent ratio of aucabove.predose.all"
#> 
#> $mr.aucabove.predose.all$formalsmap
#> $mr.aucabove.predose.all$formalsmap$test
#> [1] "aucabove.predose.all"
#> 
#> $mr.aucabove.predose.all$formalsmap$reference
#> $param
#> [1] "aucabove.predose.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucabove.predose.all$formalsmap_sparse
#> list()
#> 
#> $mr.aucabove.predose.all$depends
#> [1] "aucabove.predose.all"
#> 
#> $mr.aucabove.predose.all$datatype
#> [1] "interval"
#> 
#> $mr.aucabove.predose.all$pptestcd_cdisc
#> [1] "mr.aucabove.predose.all"
#> 
#> $mr.aucabove.predose.all$pptest_cdisc
#> [1] "Met/parent ratio of aucabove.predose.all"
#> 
#> $mr.aucabove.predose.all$formula
#> NULL
#> 
#> $mr.aucabove.predose.all$formula_note
#> NULL
#> 
#> $mr.aucabove.predose.all$tier
#> [1] "uncommon"
#> 
#> $mr.aucabove.predose.all$selection
#> $mr.aucabove.predose.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucabove.predose.all$by_route
#> list()
#> 
#> 
#> $mr.aucabove.trough.all
#> $mr.aucabove.trough.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucabove.trough.all$FUN_sparse
#> [1] NA
#> 
#> $mr.aucabove.trough.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucabove.trough.all$unit_type
#> [1] "unitless"
#> 
#> $mr.aucabove.trough.all$pretty_name
#> [1] "Metabolite to parent ratio of AUC above trough"
#> 
#> $mr.aucabove.trough.all$desc
#> [1] "Met/parent ratio of aucabove.trough.all"
#> 
#> $mr.aucabove.trough.all$formalsmap
#> $mr.aucabove.trough.all$formalsmap$test
#> [1] "aucabove.trough.all"
#> 
#> $mr.aucabove.trough.all$formalsmap$reference
#> $param
#> [1] "aucabove.trough.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucabove.trough.all$formalsmap_sparse
#> list()
#> 
#> $mr.aucabove.trough.all$depends
#> [1] "aucabove.trough.all"
#> 
#> $mr.aucabove.trough.all$datatype
#> [1] "interval"
#> 
#> $mr.aucabove.trough.all$pptestcd_cdisc
#> [1] "mr.aucabove.trough.all"
#> 
#> $mr.aucabove.trough.all$pptest_cdisc
#> [1] "Met/parent ratio of aucabove.trough.all"
#> 
#> $mr.aucabove.trough.all$formula
#> NULL
#> 
#> $mr.aucabove.trough.all$formula_note
#> NULL
#> 
#> $mr.aucabove.trough.all$tier
#> [1] "uncommon"
#> 
#> $mr.aucabove.trough.all$selection
#> $mr.aucabove.trough.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucabove.trough.all$by_route
#> list()
#> 
#> 
#> $mr.ae
#> $mr.ae$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.ae$FUN_sparse
#> [1] NA
#> 
#> $mr.ae$values
#> [1] FALSE  TRUE
#> 
#> $mr.ae$unit_type
#> [1] "unitless"
#> 
#> $mr.ae$pretty_name
#> [1] "Metabolite to parent ratio of Amount excreted"
#> 
#> $mr.ae$desc
#> [1] "Metabolite to parent ratio of ae"
#> 
#> $mr.ae$formalsmap
#> $mr.ae$formalsmap$test
#> [1] "ae"
#> 
#> $mr.ae$formalsmap$reference
#> $param
#> [1] "ae"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.ae$formalsmap_sparse
#> list()
#> 
#> $mr.ae$depends
#> [1] "ae"
#> 
#> $mr.ae$datatype
#> [1] "interval"
#> 
#> $mr.ae$pptestcd_cdisc
#> [1] "mr.ae"
#> 
#> $mr.ae$pptest_cdisc
#> [1] "Metabolite to parent ratio of ae"
#> 
#> $mr.ae$formula
#> NULL
#> 
#> $mr.ae$formula_note
#> NULL
#> 
#> $mr.ae$tier
#> [1] "uncommon"
#> 
#> $mr.ae$selection
#> $mr.ae$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.ae$by_route
#> list()
#> 
#> 
#> $mr.aucivlast
#> $mr.aucivlast$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivlast$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivlast$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivlast$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivlast$pretty_name
#> [1] "Metabolite to parent ratio of AUClast (IV dosing)"
#> 
#> $mr.aucivlast$desc
#> [1] "Metabolite to parent ratio of aucivlast"
#> 
#> $mr.aucivlast$formalsmap
#> $mr.aucivlast$formalsmap$test
#> [1] "aucivlast"
#> 
#> $mr.aucivlast$formalsmap$reference
#> $param
#> [1] "aucivlast"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivlast$formalsmap_sparse
#> list()
#> 
#> $mr.aucivlast$depends
#> [1] "aucivlast"
#> 
#> $mr.aucivlast$datatype
#> [1] "interval"
#> 
#> $mr.aucivlast$pptestcd_cdisc
#> [1] "mr.aucivlast"
#> 
#> $mr.aucivlast$pptest_cdisc
#> [1] "Metabolite to parent ratio of aucivlast"
#> 
#> $mr.aucivlast$formula
#> NULL
#> 
#> $mr.aucivlast$formula_note
#> NULL
#> 
#> $mr.aucivlast$tier
#> [1] "uncommon"
#> 
#> $mr.aucivlast$selection
#> $mr.aucivlast$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucivlast$by_route
#> list()
#> 
#> 
#> $mr.aucivall
#> $mr.aucivall$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivall$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivall$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivall$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivall$pretty_name
#> [1] "Metabolite to parent ratio of AUCall (IV dosing)"
#> 
#> $mr.aucivall$desc
#> [1] "Metabolite to parent ratio of aucivall"
#> 
#> $mr.aucivall$formalsmap
#> $mr.aucivall$formalsmap$test
#> [1] "aucivall"
#> 
#> $mr.aucivall$formalsmap$reference
#> $param
#> [1] "aucivall"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivall$formalsmap_sparse
#> list()
#> 
#> $mr.aucivall$depends
#> [1] "aucivall"
#> 
#> $mr.aucivall$datatype
#> [1] "interval"
#> 
#> $mr.aucivall$pptestcd_cdisc
#> [1] "mr.aucivall"
#> 
#> $mr.aucivall$pptest_cdisc
#> [1] "Metabolite to parent ratio of aucivall"
#> 
#> $mr.aucivall$formula
#> NULL
#> 
#> $mr.aucivall$formula_note
#> NULL
#> 
#> $mr.aucivall$tier
#> [1] "uncommon"
#> 
#> $mr.aucivall$selection
#> $mr.aucivall$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucivall$by_route
#> list()
#> 
#> 
#> $mr.cav.iv.last
#> $mr.cav.iv.last$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.iv.last$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.iv.last$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.iv.last$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.iv.last$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUClast)"
#> 
#> $mr.cav.iv.last$desc
#> [1] "Met/parent ratio of cav.iv.last"
#> 
#> $mr.cav.iv.last$formalsmap
#> $mr.cav.iv.last$formalsmap$test
#> [1] "cav.iv.last"
#> 
#> $mr.cav.iv.last$formalsmap$reference
#> $param
#> [1] "cav.iv.last"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.iv.last$formalsmap_sparse
#> list()
#> 
#> $mr.cav.iv.last$depends
#> [1] "cav.iv.last"
#> 
#> $mr.cav.iv.last$datatype
#> [1] "interval"
#> 
#> $mr.cav.iv.last$pptestcd_cdisc
#> [1] "mr.cav.iv.last"
#> 
#> $mr.cav.iv.last$pptest_cdisc
#> [1] "Met/parent ratio of cav.iv.last"
#> 
#> $mr.cav.iv.last$formula
#> NULL
#> 
#> $mr.cav.iv.last$formula_note
#> NULL
#> 
#> $mr.cav.iv.last$tier
#> [1] "uncommon"
#> 
#> $mr.cav.iv.last$selection
#> $mr.cav.iv.last$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.iv.last$by_route
#> list()
#> 
#> 
#> $mr.cav.iv.all
#> $mr.cav.iv.all$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.iv.all$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.iv.all$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.iv.all$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.iv.all$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUCall)"
#> 
#> $mr.cav.iv.all$desc
#> [1] "Metabolite to parent ratio of cav.iv.all"
#> 
#> $mr.cav.iv.all$formalsmap
#> $mr.cav.iv.all$formalsmap$test
#> [1] "cav.iv.all"
#> 
#> $mr.cav.iv.all$formalsmap$reference
#> $param
#> [1] "cav.iv.all"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.iv.all$formalsmap_sparse
#> list()
#> 
#> $mr.cav.iv.all$depends
#> [1] "cav.iv.all"
#> 
#> $mr.cav.iv.all$datatype
#> [1] "interval"
#> 
#> $mr.cav.iv.all$pptestcd_cdisc
#> [1] "mr.cav.iv.all"
#> 
#> $mr.cav.iv.all$pptest_cdisc
#> [1] "Metabolite to parent ratio of cav.iv.all"
#> 
#> $mr.cav.iv.all$formula
#> NULL
#> 
#> $mr.cav.iv.all$formula_note
#> NULL
#> 
#> $mr.cav.iv.all$tier
#> [1] "uncommon"
#> 
#> $mr.cav.iv.all$selection
#> $mr.cav.iv.all$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.iv.all$by_route
#> list()
#> 
#> 
#> $mr.aucinf.obs
#> $mr.aucinf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucinf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.aucinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucinf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.aucinf.obs$pretty_name
#> [1] "Metabolite to parent ratio of AUCinf,obs"
#> 
#> $mr.aucinf.obs$desc
#> [1] "Metabolite to parent ratio of AUCinf,obs"
#> 
#> $mr.aucinf.obs$formalsmap
#> $mr.aucinf.obs$formalsmap$test
#> [1] "aucinf.obs"
#> 
#> $mr.aucinf.obs$formalsmap$reference
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucinf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.aucinf.obs$depends
#> [1] "aucinf.obs"
#> 
#> $mr.aucinf.obs$datatype
#> [1] "interval"
#> 
#> $mr.aucinf.obs$pptestcd_cdisc
#> [1] "mr.aucinf.obs"
#> 
#> $mr.aucinf.obs$pptest_cdisc
#> [1] "Metabolite to parent ratio of AUCinf,obs"
#> 
#> $mr.aucinf.obs$formula
#> NULL
#> 
#> $mr.aucinf.obs$formula_note
#> NULL
#> 
#> $mr.aucinf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.aucinf.obs$selection
#> $mr.aucinf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucinf.obs$by_route
#> list()
#> 
#> 
#> $mr.aucinf.pred
#> $mr.aucinf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucinf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.aucinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucinf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.aucinf.pred$pretty_name
#> [1] "Metabolite to parent ratio of AUCinf,pred"
#> 
#> $mr.aucinf.pred$desc
#> [1] "Met/parent ratio of aucinf.pred"
#> 
#> $mr.aucinf.pred$formalsmap
#> $mr.aucinf.pred$formalsmap$test
#> [1] "aucinf.pred"
#> 
#> $mr.aucinf.pred$formalsmap$reference
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucinf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.aucinf.pred$depends
#> [1] "aucinf.pred"
#> 
#> $mr.aucinf.pred$datatype
#> [1] "interval"
#> 
#> $mr.aucinf.pred$pptestcd_cdisc
#> [1] "mr.aucinf.pred"
#> 
#> $mr.aucinf.pred$pptest_cdisc
#> [1] "Met/parent ratio of aucinf.pred"
#> 
#> $mr.aucinf.pred$formula
#> NULL
#> 
#> $mr.aucinf.pred$formula_note
#> NULL
#> 
#> $mr.aucinf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.aucinf.pred$selection
#> $mr.aucinf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucinf.pred$by_route
#> list()
#> 
#> 
#> $mr.aucint.inf.obs
#> $mr.aucint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.aucint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.aucint.inf.obs$pretty_name
#> [1] "Metabolite to parent ratio of AUCint (based on AUCinf,obs extrapolation)"
#> 
#> $mr.aucint.inf.obs$desc
#> [1] "Met/parent ratio of aucint.inf.obs"
#> 
#> $mr.aucint.inf.obs$formalsmap
#> $mr.aucint.inf.obs$formalsmap$test
#> [1] "aucint.inf.obs"
#> 
#> $mr.aucint.inf.obs$formalsmap$reference
#> $param
#> [1] "aucint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.aucint.inf.obs$depends
#> [1] "aucint.inf.obs"
#> 
#> $mr.aucint.inf.obs$datatype
#> [1] "interval"
#> 
#> $mr.aucint.inf.obs$pptestcd_cdisc
#> [1] "mr.aucint.inf.obs"
#> 
#> $mr.aucint.inf.obs$pptest_cdisc
#> [1] "Met/parent ratio of aucint.inf.obs"
#> 
#> $mr.aucint.inf.obs$formula
#> NULL
#> 
#> $mr.aucint.inf.obs$formula_note
#> NULL
#> 
#> $mr.aucint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.aucint.inf.obs$selection
#> $mr.aucint.inf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucint.inf.obs$by_route
#> list()
#> 
#> 
#> $mr.aucint.inf.pred
#> $mr.aucint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.aucint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.aucint.inf.pred$pretty_name
#> [1] "Metabolite to parent ratio of AUCint (based on AUCinf,pred extrapolation)"
#> 
#> $mr.aucint.inf.pred$desc
#> [1] "Met/parent ratio of aucint.inf.pred"
#> 
#> $mr.aucint.inf.pred$formalsmap
#> $mr.aucint.inf.pred$formalsmap$test
#> [1] "aucint.inf.pred"
#> 
#> $mr.aucint.inf.pred$formalsmap$reference
#> $param
#> [1] "aucint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.aucint.inf.pred$depends
#> [1] "aucint.inf.pred"
#> 
#> $mr.aucint.inf.pred$datatype
#> [1] "interval"
#> 
#> $mr.aucint.inf.pred$pptestcd_cdisc
#> [1] "mr.aucint.inf.pred"
#> 
#> $mr.aucint.inf.pred$pptest_cdisc
#> [1] "Met/parent ratio of aucint.inf.pred"
#> 
#> $mr.aucint.inf.pred$formula
#> NULL
#> 
#> $mr.aucint.inf.pred$formula_note
#> NULL
#> 
#> $mr.aucint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.aucint.inf.pred$selection
#> $mr.aucint.inf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucint.inf.pred$by_route
#> list()
#> 
#> 
#> $mr.aucivint.inf.obs
#> $mr.aucivint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivint.inf.obs$pretty_name
#> [1] "Metabolite to parent ratio of AUCint,inf,obs (IV dosing)"
#> 
#> $mr.aucivint.inf.obs$desc
#> [1] "Met/parent ratio of aucivint.inf.obs"
#> 
#> $mr.aucivint.inf.obs$formalsmap
#> $mr.aucivint.inf.obs$formalsmap$test
#> [1] "aucivint.inf.obs"
#> 
#> $mr.aucivint.inf.obs$formalsmap$reference
#> $param
#> [1] "aucivint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.aucivint.inf.obs$depends
#> [1] "aucivint.inf.obs"
#> 
#> $mr.aucivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $mr.aucivint.inf.obs$pptestcd_cdisc
#> [1] "mr.aucivint.inf.obs"
#> 
#> $mr.aucivint.inf.obs$pptest_cdisc
#> [1] "Met/parent ratio of aucivint.inf.obs"
#> 
#> $mr.aucivint.inf.obs$formula
#> NULL
#> 
#> $mr.aucivint.inf.obs$formula_note
#> NULL
#> 
#> $mr.aucivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.aucivint.inf.obs$selection
#> $mr.aucivint.inf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.aucivint.inf.obs$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $mr.aucivint.inf.obs$by_route
#> list()
#> 
#> 
#> $mr.aucivint.inf.pred
#> $mr.aucivint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivint.inf.pred$pretty_name
#> [1] "Metabolite to parent ratio of AUCint,inf,pred (IV dosing)"
#> 
#> $mr.aucivint.inf.pred$desc
#> [1] "Met/parent ratio of aucivint.inf.pred"
#> 
#> $mr.aucivint.inf.pred$formalsmap
#> $mr.aucivint.inf.pred$formalsmap$test
#> [1] "aucivint.inf.pred"
#> 
#> $mr.aucivint.inf.pred$formalsmap$reference
#> $param
#> [1] "aucivint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.aucivint.inf.pred$depends
#> [1] "aucivint.inf.pred"
#> 
#> $mr.aucivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $mr.aucivint.inf.pred$pptestcd_cdisc
#> [1] "mr.aucivint.inf.pred"
#> 
#> $mr.aucivint.inf.pred$pptest_cdisc
#> [1] "Met/parent ratio of aucivint.inf.pred"
#> 
#> $mr.aucivint.inf.pred$formula
#> NULL
#> 
#> $mr.aucivint.inf.pred$formula_note
#> NULL
#> 
#> $mr.aucivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.aucivint.inf.pred$selection
#> $mr.aucivint.inf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> $mr.aucivint.inf.pred$selection$route
#> [1] "iv_bolus"
#> 
#> 
#> $mr.aucivint.inf.pred$by_route
#> list()
#> 
#> 
#> $mr.aucivinf.obs
#> $mr.aucivinf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivinf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivinf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivinf.obs$pretty_name
#> [1] "Metabolite to parent ratio of AUCinf,obs (IV dosing)"
#> 
#> $mr.aucivinf.obs$desc
#> [1] "Met/parent ratio of aucivinf.obs"
#> 
#> $mr.aucivinf.obs$formalsmap
#> $mr.aucivinf.obs$formalsmap$test
#> [1] "aucivinf.obs"
#> 
#> $mr.aucivinf.obs$formalsmap$reference
#> $param
#> [1] "aucivinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivinf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.aucivinf.obs$depends
#> [1] "aucivinf.obs"
#> 
#> $mr.aucivinf.obs$datatype
#> [1] "interval"
#> 
#> $mr.aucivinf.obs$pptestcd_cdisc
#> [1] "mr.aucivinf.obs"
#> 
#> $mr.aucivinf.obs$pptest_cdisc
#> [1] "Met/parent ratio of aucivinf.obs"
#> 
#> $mr.aucivinf.obs$formula
#> NULL
#> 
#> $mr.aucivinf.obs$formula_note
#> NULL
#> 
#> $mr.aucivinf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.aucivinf.obs$selection
#> $mr.aucivinf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucivinf.obs$by_route
#> list()
#> 
#> 
#> $mr.aucivinf.pred
#> $mr.aucivinf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.aucivinf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.aucivinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.aucivinf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.aucivinf.pred$pretty_name
#> [1] "Metabolite to parent ratio of AUCinf,pred (IV dosing)"
#> 
#> $mr.aucivinf.pred$desc
#> [1] "Met/parent ratio of aucivinf.pred"
#> 
#> $mr.aucivinf.pred$formalsmap
#> $mr.aucivinf.pred$formalsmap$test
#> [1] "aucivinf.pred"
#> 
#> $mr.aucivinf.pred$formalsmap$reference
#> $param
#> [1] "aucivinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.aucivinf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.aucivinf.pred$depends
#> [1] "aucivinf.pred"
#> 
#> $mr.aucivinf.pred$datatype
#> [1] "interval"
#> 
#> $mr.aucivinf.pred$pptestcd_cdisc
#> [1] "mr.aucivinf.pred"
#> 
#> $mr.aucivinf.pred$pptest_cdisc
#> [1] "Met/parent ratio of aucivinf.pred"
#> 
#> $mr.aucivinf.pred$formula
#> NULL
#> 
#> $mr.aucivinf.pred$formula_note
#> NULL
#> 
#> $mr.aucivinf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.aucivinf.pred$selection
#> $mr.aucivinf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.aucivinf.pred$by_route
#> list()
#> 
#> 
#> $mr.cav.int.inf.obs
#> $mr.cav.int.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.int.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.int.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.int.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.int.inf.obs$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUCint,inf,obs)"
#> 
#> $mr.cav.int.inf.obs$desc
#> [1] "Met/parent ratio of cav.int.inf.obs"
#> 
#> $mr.cav.int.inf.obs$formalsmap
#> $mr.cav.int.inf.obs$formalsmap$test
#> [1] "cav.int.inf.obs"
#> 
#> $mr.cav.int.inf.obs$formalsmap$reference
#> $param
#> [1] "cav.int.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.int.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.cav.int.inf.obs$depends
#> [1] "cav.int.inf.obs"
#> 
#> $mr.cav.int.inf.obs$datatype
#> [1] "interval"
#> 
#> $mr.cav.int.inf.obs$pptestcd_cdisc
#> [1] "mr.cav.int.inf.obs"
#> 
#> $mr.cav.int.inf.obs$pptest_cdisc
#> [1] "Met/parent ratio of cav.int.inf.obs"
#> 
#> $mr.cav.int.inf.obs$formula
#> NULL
#> 
#> $mr.cav.int.inf.obs$formula_note
#> NULL
#> 
#> $mr.cav.int.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.cav.int.inf.obs$selection
#> $mr.cav.int.inf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.int.inf.obs$by_route
#> list()
#> 
#> 
#> $mr.cav.int.inf.pred
#> $mr.cav.int.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.int.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.int.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.int.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.int.inf.pred$pretty_name
#> [1] "Metabolite to parent ratio of Cav (based on AUCint,inf,pred)"
#> 
#> $mr.cav.int.inf.pred$desc
#> [1] "Met/parent ratio of cav.int.inf.pred"
#> 
#> $mr.cav.int.inf.pred$formalsmap
#> $mr.cav.int.inf.pred$formalsmap$test
#> [1] "cav.int.inf.pred"
#> 
#> $mr.cav.int.inf.pred$formalsmap$reference
#> $param
#> [1] "cav.int.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.int.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.cav.int.inf.pred$depends
#> [1] "cav.int.inf.pred"
#> 
#> $mr.cav.int.inf.pred$datatype
#> [1] "interval"
#> 
#> $mr.cav.int.inf.pred$pptestcd_cdisc
#> [1] "mr.cav.int.inf.pred"
#> 
#> $mr.cav.int.inf.pred$pptest_cdisc
#> [1] "Met/parent ratio of cav.int.inf.pred"
#> 
#> $mr.cav.int.inf.pred$formula
#> NULL
#> 
#> $mr.cav.int.inf.pred$formula_note
#> NULL
#> 
#> $mr.cav.int.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.cav.int.inf.pred$selection
#> $mr.cav.int.inf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.int.inf.pred$by_route
#> list()
#> 
#> 
#> $mr.cav.ivint.inf.obs
#> $mr.cav.ivint.inf.obs$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.ivint.inf.obs$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.ivint.inf.obs$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.ivint.inf.obs$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.ivint.inf.obs$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUCint,inf,obs)"
#> 
#> $mr.cav.ivint.inf.obs$desc
#> [1] "Met/parent ratio of cav.ivint.inf.obs"
#> 
#> $mr.cav.ivint.inf.obs$formalsmap
#> $mr.cav.ivint.inf.obs$formalsmap$test
#> [1] "cav.ivint.inf.obs"
#> 
#> $mr.cav.ivint.inf.obs$formalsmap$reference
#> $param
#> [1] "cav.ivint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.ivint.inf.obs$formalsmap_sparse
#> list()
#> 
#> $mr.cav.ivint.inf.obs$depends
#> [1] "cav.ivint.inf.obs"
#> 
#> $mr.cav.ivint.inf.obs$datatype
#> [1] "interval"
#> 
#> $mr.cav.ivint.inf.obs$pptestcd_cdisc
#> [1] "mr.cav.ivint.inf.obs"
#> 
#> $mr.cav.ivint.inf.obs$pptest_cdisc
#> [1] "Met/parent ratio of cav.ivint.inf.obs"
#> 
#> $mr.cav.ivint.inf.obs$formula
#> NULL
#> 
#> $mr.cav.ivint.inf.obs$formula_note
#> NULL
#> 
#> $mr.cav.ivint.inf.obs$tier
#> [1] "uncommon"
#> 
#> $mr.cav.ivint.inf.obs$selection
#> $mr.cav.ivint.inf.obs$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.ivint.inf.obs$by_route
#> list()
#> 
#> 
#> $mr.cav.ivint.inf.pred
#> $mr.cav.ivint.inf.pred$FUN
#> [1] "pk.calc.ratio"
#> 
#> $mr.cav.ivint.inf.pred$FUN_sparse
#> [1] NA
#> 
#> $mr.cav.ivint.inf.pred$values
#> [1] FALSE  TRUE
#> 
#> $mr.cav.ivint.inf.pred$unit_type
#> [1] "unitless"
#> 
#> $mr.cav.ivint.inf.pred$pretty_name
#> [1] "Metabolite to parent ratio of Cav (for IV dosing, based on AUCint,inf,pred)"
#> 
#> $mr.cav.ivint.inf.pred$desc
#> [1] "Met/parent ratio of cav.ivint.inf.pred"
#> 
#> $mr.cav.ivint.inf.pred$formalsmap
#> $mr.cav.ivint.inf.pred$formalsmap$test
#> [1] "cav.ivint.inf.pred"
#> 
#> $mr.cav.ivint.inf.pred$formalsmap$reference
#> $param
#> [1] "cav.ivint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $mr.cav.ivint.inf.pred$formalsmap_sparse
#> list()
#> 
#> $mr.cav.ivint.inf.pred$depends
#> [1] "cav.ivint.inf.pred"
#> 
#> $mr.cav.ivint.inf.pred$datatype
#> [1] "interval"
#> 
#> $mr.cav.ivint.inf.pred$pptestcd_cdisc
#> [1] "mr.cav.ivint.inf.pred"
#> 
#> $mr.cav.ivint.inf.pred$pptest_cdisc
#> [1] "Met/parent ratio of cav.ivint.inf.pred"
#> 
#> $mr.cav.ivint.inf.pred$formula
#> NULL
#> 
#> $mr.cav.ivint.inf.pred$formula_note
#> NULL
#> 
#> $mr.cav.ivint.inf.pred$tier
#> [1] "uncommon"
#> 
#> $mr.cav.ivint.inf.pred$selection
#> $mr.cav.ivint.inf.pred$selection$concept
#> [1] "metabolite_ratio"
#> 
#> 
#> $mr.cav.ivint.inf.pred$by_route
#> list()
#> 
#> 
#> $adj_tobit_residual
#> $adj_tobit_residual$FUN
#> [1] NA
#> 
#> $adj_tobit_residual$FUN_sparse
#> [1] NA
#> 
#> $adj_tobit_residual$values
#> [1] FALSE  TRUE
#> 
#> $adj_tobit_residual$unit_type
#> [1] "unitless"
#> 
#> $adj_tobit_residual$pretty_name
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj_tobit_residual$desc
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj_tobit_residual$formalsmap
#> list()
#> 
#> $adj_tobit_residual$formalsmap_sparse
#> list()
#> 
#> $adj_tobit_residual$depends
#> [1] "half.life"
#> 
#> $adj_tobit_residual$datatype
#> [1] "interval"
#> 
#> $adj_tobit_residual$pptestcd_cdisc
#> [1] "ATOBITRD"
#> 
#> $adj_tobit_residual$pptest_cdisc
#> [1] "Adjusted Tobit residual SD"
#> 
#> $adj_tobit_residual$formula
#> [1] "$\\hat{\\sigma}_{\\text{Tobit,adj}} = \\hat{\\sigma}_{\\text{Tobit}} \\sqrt{\\frac{n-1}{n-2}}$"
#> 
#> $adj_tobit_residual$formula_note
#> [1] "Square root of the adjusted $r^2$ degrees-of-freedom factor $(n-1)/(n-2)$ applied to the residual SD, where $n$ is the number of window points at or before $t_{\\text{last}}$ (all points when $t_{\\text{last}}$ is NA); NA when $n \\le 2$"
#> 
#> $adj_tobit_residual$tier
#> [1] "uncommon"
#> 
#> $adj_tobit_residual$selection
#> list()
#> 
#> $adj_tobit_residual$by_route
#> list()
#> 
#> $adj_tobit_residual$historical_of
#> [1] "adj.tobit.residual"
#> 
#> 
#> $aucint.all.dose
#> $aucint.all.dose$FUN
#> [1] "pk.calc.aucint.all"
#> 
#> $aucint.all.dose$FUN_sparse
#> [1] NA
#> 
#> $aucint.all.dose$values
#> [1] FALSE  TRUE
#> 
#> $aucint.all.dose$unit_type
#> [1] "auc"
#> 
#> $aucint.all.dose$pretty_name
#> [1] "AUCint (based on AUCall extrapolation)"
#> 
#> $aucint.all.dose$desc
#> [1] "AUC from T1 to T2 (AUCall extrap)"
#> 
#> $aucint.all.dose$formalsmap
#> $aucint.all.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.all.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.all.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.all.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.all.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.all.dose$formalsmap_sparse
#> list()
#> 
#> $aucint.all.dose$depends
#> NULL
#> 
#> $aucint.all.dose$datatype
#> [1] "interval"
#> 
#> $aucint.all.dose$pptestcd_cdisc
#> [1] "AUCINTA"
#> 
#> $aucint.all.dose$pptest_cdisc
#> [1] "AUCint (based on AUCall extrapolation)"
#> 
#> $aucint.all.dose$formula
#> [1] "$AUC_{\\text{int,all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.all.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.all.dose$tier
#> [1] "uncommon"
#> 
#> $aucint.all.dose$selection
#> list()
#> 
#> $aucint.all.dose$by_route
#> list()
#> 
#> $aucint.all.dose$historical_of
#> [1] "aucint.all"
#> 
#> 
#> $aucint.inf.obs.dose
#> $aucint.inf.obs.dose$FUN
#> [1] "pk.calc.aucint.inf.obs"
#> 
#> $aucint.inf.obs.dose$FUN_sparse
#> [1] NA
#> 
#> $aucint.inf.obs.dose$values
#> [1] FALSE  TRUE
#> 
#> $aucint.inf.obs.dose$unit_type
#> [1] "auc"
#> 
#> $aucint.inf.obs.dose$pretty_name
#> [1] "AUCint (based on AUCinf,obs extrapolation)"
#> 
#> $aucint.inf.obs.dose$desc
#> [1] "AUC from T1 to T2 (AUCinf,obs extrap)"
#> 
#> $aucint.inf.obs.dose$formalsmap
#> $aucint.inf.obs.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.inf.obs.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.inf.obs.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.inf.obs.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.inf.obs.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.inf.obs.dose$formalsmap_sparse
#> list()
#> 
#> $aucint.inf.obs.dose$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aucint.inf.obs.dose$datatype
#> [1] "interval"
#> 
#> $aucint.inf.obs.dose$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucint.inf.obs.dose$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucint.inf.obs.dose$formula
#> [1] "$AUC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.inf.obs.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.inf.obs.dose$tier
#> [1] "uncommon"
#> 
#> $aucint.inf.obs.dose$selection
#> list()
#> 
#> $aucint.inf.obs.dose$by_route
#> list()
#> 
#> $aucint.inf.obs.dose$historical_of
#> [1] "aucint.inf.obs"
#> 
#> 
#> $aucint.inf.pred.dose
#> $aucint.inf.pred.dose$FUN
#> [1] "pk.calc.aucint.inf.pred"
#> 
#> $aucint.inf.pred.dose$FUN_sparse
#> [1] NA
#> 
#> $aucint.inf.pred.dose$values
#> [1] FALSE  TRUE
#> 
#> $aucint.inf.pred.dose$unit_type
#> [1] "auc"
#> 
#> $aucint.inf.pred.dose$pretty_name
#> [1] "AUCint (based on AUCinf,pred extrapolation)"
#> 
#> $aucint.inf.pred.dose$desc
#> [1] "AUC from T1 to T2 (AUCinf,pred extrap)"
#> 
#> $aucint.inf.pred.dose$formalsmap
#> $aucint.inf.pred.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.inf.pred.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.inf.pred.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.inf.pred.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.inf.pred.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.inf.pred.dose$formalsmap_sparse
#> list()
#> 
#> $aucint.inf.pred.dose$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aucint.inf.pred.dose$datatype
#> [1] "interval"
#> 
#> $aucint.inf.pred.dose$pptestcd_cdisc
#> [1] "AUCINTIP"
#> 
#> $aucint.inf.pred.dose$pptest_cdisc
#> [1] "AUCint (AUCinf,pred extrapolation)"
#> 
#> $aucint.inf.pred.dose$formula
#> [1] "$AUC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.inf.pred.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.inf.pred.dose$tier
#> [1] "uncommon"
#> 
#> $aucint.inf.pred.dose$selection
#> list()
#> 
#> $aucint.inf.pred.dose$by_route
#> list()
#> 
#> $aucint.inf.pred.dose$historical_of
#> [1] "aucint.inf.pred"
#> 
#> 
#> $aucint.last.dose
#> $aucint.last.dose$FUN
#> [1] "pk.calc.aucint.last"
#> 
#> $aucint.last.dose$FUN_sparse
#> [1] NA
#> 
#> $aucint.last.dose$values
#> [1] FALSE  TRUE
#> 
#> $aucint.last.dose$unit_type
#> [1] "auc"
#> 
#> $aucint.last.dose$pretty_name
#> [1] "AUCint (based on AUClast extrapolation)"
#> 
#> $aucint.last.dose$desc
#> [1] "AUC from T1 to T2 (zero extrap)"
#> 
#> $aucint.last.dose$formalsmap
#> $aucint.last.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aucint.last.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aucint.last.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aucint.last.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aucint.last.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aucint.last.dose$formalsmap_sparse
#> list()
#> 
#> $aucint.last.dose$depends
#> NULL
#> 
#> $aucint.last.dose$datatype
#> [1] "interval"
#> 
#> $aucint.last.dose$pptestcd_cdisc
#> [1] "AUCINT"
#> 
#> $aucint.last.dose$pptest_cdisc
#> [1] "AUC from T1 to T2"
#> 
#> $aucint.last.dose$formula
#> [1] "$AUC_{\\text{int,last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aucint.last.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aucint.last.dose$tier
#> [1] "uncommon"
#> 
#> $aucint.last.dose$selection
#> list()
#> 
#> $aucint.last.dose$by_route
#> list()
#> 
#> $aucint.last.dose$historical_of
#> [1] "aucint.last"
#> 
#> 
#> $aucivpbextall
#> $aucivpbextall$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextall$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextall$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextall$unit_type
#> [1] "%"
#> 
#> $aucivpbextall$pretty_name
#> [1] "AUCbext (based on AUCall)"
#> 
#> $aucivpbextall$desc
#> [1] "Back-extrap %, IV, AUCall"
#> 
#> $aucivpbextall$formalsmap
#> $aucivpbextall$formalsmap$auc
#> [1] "aucall"
#> 
#> $aucivpbextall$formalsmap$auciv
#> [1] "aucivall"
#> 
#> 
#> $aucivpbextall$formalsmap_sparse
#> list()
#> 
#> $aucivpbextall$depends
#> [1] "aucall"   "aucivall"
#> 
#> $aucivpbextall$datatype
#> [1] "interval"
#> 
#> $aucivpbextall$pptestcd_cdisc
#> [1] "AUCIVPEA"
#> 
#> $aucivpbextall$pptest_cdisc
#> [1] "AUCbext (based on AUCall)"
#> 
#> $aucivpbextall$formula
#> [1] "$\\%AUC_{\\text{bext,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{all}}}{AUC_{\\text{iv,all}}}\\right)$"
#> 
#> $aucivpbextall$formula_note
#> NULL
#> 
#> $aucivpbextall$tier
#> [1] "uncommon"
#> 
#> $aucivpbextall$selection
#> list()
#> 
#> $aucivpbextall$by_route
#> list()
#> 
#> $aucivpbextall$historical_of
#> [1] "aucivpbext.all"
#> 
#> 
#> $aucivpbextinf.obs
#> $aucivpbextinf.obs$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextinf.obs$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextinf.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextinf.obs$unit_type
#> [1] "%"
#> 
#> $aucivpbextinf.obs$pretty_name
#> [1] "AUCbext (based on AUCinf,obs)"
#> 
#> $aucivpbextinf.obs$desc
#> [1] "Back-extrap %, IV, AUCinf,obs"
#> 
#> $aucivpbextinf.obs$formalsmap
#> $aucivpbextinf.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $aucivpbextinf.obs$formalsmap$auciv
#> [1] "aucivinf.obs"
#> 
#> 
#> $aucivpbextinf.obs$formalsmap_sparse
#> list()
#> 
#> $aucivpbextinf.obs$depends
#> [1] "aucinf.obs"   "aucivinf.obs"
#> 
#> $aucivpbextinf.obs$datatype
#> [1] "interval"
#> 
#> $aucivpbextinf.obs$pptestcd_cdisc
#> [1] "AUCPBEO"
#> 
#> $aucivpbextinf.obs$pptest_cdisc
#> [1] "AUC %Back Extrapolation Obs"
#> 
#> $aucivpbextinf.obs$formula
#> [1] "$\\%AUC_{\\text{bext,}\\infty\\text{,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{obs}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}\\right)$"
#> 
#> $aucivpbextinf.obs$formula_note
#> NULL
#> 
#> $aucivpbextinf.obs$tier
#> [1] "uncommon"
#> 
#> $aucivpbextinf.obs$selection
#> list()
#> 
#> $aucivpbextinf.obs$by_route
#> list()
#> 
#> $aucivpbextinf.obs$historical_of
#> [1] "aucivpbext.inf.obs"
#> 
#> 
#> $aucivpbextinf.pred
#> $aucivpbextinf.pred$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextinf.pred$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextinf.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextinf.pred$unit_type
#> [1] "%"
#> 
#> $aucivpbextinf.pred$pretty_name
#> [1] "AUCbext (based on AUCinf,pred)"
#> 
#> $aucivpbextinf.pred$desc
#> [1] "Back-extrap %, IV, AUCinf,pred"
#> 
#> $aucivpbextinf.pred$formalsmap
#> $aucivpbextinf.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $aucivpbextinf.pred$formalsmap$auciv
#> [1] "aucivinf.pred"
#> 
#> 
#> $aucivpbextinf.pred$formalsmap_sparse
#> list()
#> 
#> $aucivpbextinf.pred$depends
#> [1] "aucinf.pred"   "aucivinf.pred"
#> 
#> $aucivpbextinf.pred$datatype
#> [1] "interval"
#> 
#> $aucivpbextinf.pred$pptestcd_cdisc
#> [1] "AUCPBEP"
#> 
#> $aucivpbextinf.pred$pptest_cdisc
#> [1] "AUC %Back Extrapolation Pred"
#> 
#> $aucivpbextinf.pred$formula
#> [1] "$\\%AUC_{\\text{bext,}\\infty\\text{,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{pred}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}\\right)$"
#> 
#> $aucivpbextinf.pred$formula_note
#> NULL
#> 
#> $aucivpbextinf.pred$tier
#> [1] "uncommon"
#> 
#> $aucivpbextinf.pred$selection
#> list()
#> 
#> $aucivpbextinf.pred$by_route
#> list()
#> 
#> $aucivpbextinf.pred$historical_of
#> [1] "aucivpbext.inf.pred"
#> 
#> 
#> $aucivpbextint.all
#> $aucivpbextint.all$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextint.all$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextint.all$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextint.all$unit_type
#> [1] "%"
#> 
#> $aucivpbextint.all$pretty_name
#> [1] "AUCbext (based on AUCint,all)"
#> 
#> $aucivpbextint.all$desc
#> [1] "Back-extrap %, IV, AUCint,all"
#> 
#> $aucivpbextint.all$formalsmap
#> $aucivpbextint.all$formalsmap$auc
#> [1] "aucint.all"
#> 
#> $aucivpbextint.all$formalsmap$auciv
#> [1] "aucivint.all"
#> 
#> 
#> $aucivpbextint.all$formalsmap_sparse
#> list()
#> 
#> $aucivpbextint.all$depends
#> [1] "aucint.all"   "aucivint.all"
#> 
#> $aucivpbextint.all$datatype
#> [1] "interval"
#> 
#> $aucivpbextint.all$pptestcd_cdisc
#> [1] "AUCIVPIA"
#> 
#> $aucivpbextint.all$pptest_cdisc
#> [1] "AUCbext (based on AUCint,all)"
#> 
#> $aucivpbextint.all$formula
#> [1] "$\\%AUC_{\\text{bext,int,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,all}}}{AUC_{\\text{iv,int,all}}}\\right)$"
#> 
#> $aucivpbextint.all$formula_note
#> NULL
#> 
#> $aucivpbextint.all$tier
#> [1] "uncommon"
#> 
#> $aucivpbextint.all$selection
#> list()
#> 
#> $aucivpbextint.all$by_route
#> list()
#> 
#> $aucivpbextint.all$historical_of
#> [1] "aucivpbext.int.all"
#> 
#> 
#> $aucivpbextint.last
#> $aucivpbextint.last$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextint.last$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextint.last$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextint.last$unit_type
#> [1] "%"
#> 
#> $aucivpbextint.last$pretty_name
#> [1] "AUCbext (based on AUCint,last)"
#> 
#> $aucivpbextint.last$desc
#> [1] "Back-extrap %, IV, AUCint,last"
#> 
#> $aucivpbextint.last$formalsmap
#> $aucivpbextint.last$formalsmap$auc
#> [1] "aucint.last"
#> 
#> $aucivpbextint.last$formalsmap$auciv
#> [1] "aucivint.last"
#> 
#> 
#> $aucivpbextint.last$formalsmap_sparse
#> list()
#> 
#> $aucivpbextint.last$depends
#> [1] "aucint.last"   "aucivint.last"
#> 
#> $aucivpbextint.last$datatype
#> [1] "interval"
#> 
#> $aucivpbextint.last$pptestcd_cdisc
#> [1] "AUCIVPIL"
#> 
#> $aucivpbextint.last$pptest_cdisc
#> [1] "AUCbext (based on AUCint,last)"
#> 
#> $aucivpbextint.last$formula
#> [1] "$\\%AUC_{\\text{bext,int,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,last}}}{AUC_{\\text{iv,int,last}}}\\right)$"
#> 
#> $aucivpbextint.last$formula_note
#> NULL
#> 
#> $aucivpbextint.last$tier
#> [1] "uncommon"
#> 
#> $aucivpbextint.last$selection
#> list()
#> 
#> $aucivpbextint.last$by_route
#> list()
#> 
#> $aucivpbextint.last$historical_of
#> [1] "aucivpbext.int.last"
#> 
#> 
#> $aucivpbextlast
#> $aucivpbextlast$FUN
#> [1] "pk.calc.auciv_pbext"
#> 
#> $aucivpbextlast$FUN_sparse
#> [1] NA
#> 
#> $aucivpbextlast$values
#> [1] FALSE  TRUE
#> 
#> $aucivpbextlast$unit_type
#> [1] "%"
#> 
#> $aucivpbextlast$pretty_name
#> [1] "AUCbext (based on AUClast)"
#> 
#> $aucivpbextlast$desc
#> [1] "Back-extrap %, IV, AUClast"
#> 
#> $aucivpbextlast$formalsmap
#> $aucivpbextlast$formalsmap$auc
#> [1] "auclast"
#> 
#> $aucivpbextlast$formalsmap$auciv
#> [1] "aucivlast"
#> 
#> 
#> $aucivpbextlast$formalsmap_sparse
#> list()
#> 
#> $aucivpbextlast$depends
#> [1] "auclast"   "aucivlast"
#> 
#> $aucivpbextlast$datatype
#> [1] "interval"
#> 
#> $aucivpbextlast$pptestcd_cdisc
#> [1] "AUCIVPLT"
#> 
#> $aucivpbextlast$pptest_cdisc
#> [1] "AUCbext (based on AUClast)"
#> 
#> $aucivpbextlast$formula
#> [1] "$\\%AUC_{\\text{bext,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\text{iv,last}}}\\right)$"
#> 
#> $aucivpbextlast$formula_note
#> NULL
#> 
#> $aucivpbextlast$tier
#> [1] "uncommon"
#> 
#> $aucivpbextlast$selection
#> list()
#> 
#> $aucivpbextlast$by_route
#> list()
#> 
#> $aucivpbextlast$historical_of
#> [1] "aucivpbext.last"
#> 
#> 
#> $aucpext.obs
#> $aucpext.obs$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucpext.obs$FUN_sparse
#> [1] NA
#> 
#> $aucpext.obs$values
#> [1] FALSE  TRUE
#> 
#> $aucpext.obs$unit_type
#> [1] "%"
#> 
#> $aucpext.obs$pretty_name
#> [1] "AUCpext (based on AUCinf,obs)"
#> 
#> $aucpext.obs$desc
#> [1] "% AUCinf extrap after Tlast, obs"
#> 
#> $aucpext.obs$formalsmap
#> $aucpext.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $aucpext.obs$formalsmap_sparse
#> list()
#> 
#> $aucpext.obs$depends
#> [1] "auclast"    "aucinf.obs"
#> 
#> $aucpext.obs$datatype
#> [1] "interval"
#> 
#> $aucpext.obs$pptestcd_cdisc
#> [1] "AUCPEO"
#> 
#> $aucpext.obs$pptest_cdisc
#> [1] "AUC %Extrapolation Obs"
#> 
#> $aucpext.obs$formula
#> [1] "$\\%AUC_{\\text{ext,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{obs}}}\\right)$"
#> 
#> $aucpext.obs$formula_note
#> NULL
#> 
#> $aucpext.obs$tier
#> [1] "uncommon"
#> 
#> $aucpext.obs$selection
#> list()
#> 
#> $aucpext.obs$by_route
#> list()
#> 
#> $aucpext.obs$historical_of
#> [1] "aucpext.inf.obs"
#> 
#> 
#> $aucpext.pred
#> $aucpext.pred$FUN
#> [1] "pk.calc.aucpext"
#> 
#> $aucpext.pred$FUN_sparse
#> [1] NA
#> 
#> $aucpext.pred$values
#> [1] FALSE  TRUE
#> 
#> $aucpext.pred$unit_type
#> [1] "%"
#> 
#> $aucpext.pred$pretty_name
#> [1] "AUCpext (based on AUCinf,pred)"
#> 
#> $aucpext.pred$desc
#> [1] "% AUCinf extrap after Tlast, pred"
#> 
#> $aucpext.pred$formalsmap
#> $aucpext.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $aucpext.pred$formalsmap_sparse
#> list()
#> 
#> $aucpext.pred$depends
#> [1] "auclast"     "aucinf.pred"
#> 
#> $aucpext.pred$datatype
#> [1] "interval"
#> 
#> $aucpext.pred$pptestcd_cdisc
#> [1] "AUCPEP"
#> 
#> $aucpext.pred$pptest_cdisc
#> [1] "AUC %Extrapolation Pred"
#> 
#> $aucpext.pred$formula
#> [1] "$\\%AUC_{\\text{ext,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{pred}}}\\right)$"
#> 
#> $aucpext.pred$formula_note
#> NULL
#> 
#> $aucpext.pred$tier
#> [1] "uncommon"
#> 
#> $aucpext.pred$selection
#> list()
#> 
#> $aucpext.pred$by_route
#> list()
#> 
#> $aucpext.pred$historical_of
#> [1] "aucpext.inf.pred"
#> 
#> 
#> $aumcint.all.dose
#> $aumcint.all.dose$FUN
#> [1] "pk.calc.aumcint.all"
#> 
#> $aumcint.all.dose$FUN_sparse
#> [1] NA
#> 
#> $aumcint.all.dose$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.all.dose$unit_type
#> [1] "aumc"
#> 
#> $aumcint.all.dose$pretty_name
#> [1] "AUMCint (based on AUMCall extrapolation)"
#> 
#> $aumcint.all.dose$desc
#> [1] "AUMC from T1 to T2 (AUMCall extrap)"
#> 
#> $aumcint.all.dose$formalsmap
#> $aumcint.all.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.all.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.all.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.all.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.all.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.all.dose$formalsmap_sparse
#> list()
#> 
#> $aumcint.all.dose$depends
#> NULL
#> 
#> $aumcint.all.dose$datatype
#> [1] "interval"
#> 
#> $aumcint.all.dose$pptestcd_cdisc
#> [1] "AUMCINTA"
#> 
#> $aumcint.all.dose$pptest_cdisc
#> [1] "AUMCint (AUMCall extrapolation)"
#> 
#> $aumcint.all.dose$formula
#> [1] "$AUMC_{\\text{int,all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.all.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.all.dose$tier
#> [1] "uncommon"
#> 
#> $aumcint.all.dose$selection
#> list()
#> 
#> $aumcint.all.dose$by_route
#> list()
#> 
#> $aumcint.all.dose$historical_of
#> [1] "aumcint.all"
#> 
#> 
#> $aumcint.inf.obs.dose
#> $aumcint.inf.obs.dose$FUN
#> [1] "pk.calc.aumcint.inf.obs"
#> 
#> $aumcint.inf.obs.dose$FUN_sparse
#> [1] NA
#> 
#> $aumcint.inf.obs.dose$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.inf.obs.dose$unit_type
#> [1] "aumc"
#> 
#> $aumcint.inf.obs.dose$pretty_name
#> [1] "AUMCint (based on AUMCinf,obs extrapolation)"
#> 
#> $aumcint.inf.obs.dose$desc
#> [1] "AUMC from T1 to T2 (AUMCinf,obs extrap)"
#> 
#> $aumcint.inf.obs.dose$formalsmap
#> $aumcint.inf.obs.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.inf.obs.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.inf.obs.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.inf.obs.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.inf.obs.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.inf.obs.dose$formalsmap_sparse
#> list()
#> 
#> $aumcint.inf.obs.dose$depends
#> [1] "lambda.z"  "clast.obs"
#> 
#> $aumcint.inf.obs.dose$datatype
#> [1] "interval"
#> 
#> $aumcint.inf.obs.dose$pptestcd_cdisc
#> [1] "AUMCINTS"
#> 
#> $aumcint.inf.obs.dose$pptest_cdisc
#> [1] "AUMCint (AUMCinf,obs extrapolation)"
#> 
#> $aumcint.inf.obs.dose$formula
#> [1] "$AUMC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.inf.obs.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.inf.obs.dose$tier
#> [1] "uncommon"
#> 
#> $aumcint.inf.obs.dose$selection
#> list()
#> 
#> $aumcint.inf.obs.dose$by_route
#> list()
#> 
#> $aumcint.inf.obs.dose$historical_of
#> [1] "aumcint.inf.obs"
#> 
#> 
#> $aumcint.inf.pred.dose
#> $aumcint.inf.pred.dose$FUN
#> [1] "pk.calc.aumcint.inf.pred"
#> 
#> $aumcint.inf.pred.dose$FUN_sparse
#> [1] NA
#> 
#> $aumcint.inf.pred.dose$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.inf.pred.dose$unit_type
#> [1] "aumc"
#> 
#> $aumcint.inf.pred.dose$pretty_name
#> [1] "AUMCint (based on AUMCinf,pred extrapolation)"
#> 
#> $aumcint.inf.pred.dose$desc
#> [1] "AUMC from T1 to T2 (AUMCinf,pred extrap)"
#> 
#> $aumcint.inf.pred.dose$formalsmap
#> $aumcint.inf.pred.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.inf.pred.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.inf.pred.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.inf.pred.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.inf.pred.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.inf.pred.dose$formalsmap_sparse
#> list()
#> 
#> $aumcint.inf.pred.dose$depends
#> [1] "lambda.z"   "clast.pred"
#> 
#> $aumcint.inf.pred.dose$datatype
#> [1] "interval"
#> 
#> $aumcint.inf.pred.dose$pptestcd_cdisc
#> [1] "AUMCINTP"
#> 
#> $aumcint.inf.pred.dose$pptest_cdisc
#> [1] "AUMCint (AUMCinf,pred extrapolation)"
#> 
#> $aumcint.inf.pred.dose$formula
#> [1] "$AUMC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.inf.pred.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.inf.pred.dose$tier
#> [1] "uncommon"
#> 
#> $aumcint.inf.pred.dose$selection
#> list()
#> 
#> $aumcint.inf.pred.dose$by_route
#> list()
#> 
#> $aumcint.inf.pred.dose$historical_of
#> [1] "aumcint.inf.pred"
#> 
#> 
#> $aumcint.last.dose
#> $aumcint.last.dose$FUN
#> [1] "pk.calc.aumcint.last"
#> 
#> $aumcint.last.dose$FUN_sparse
#> [1] NA
#> 
#> $aumcint.last.dose$values
#> [1] FALSE  TRUE
#> 
#> $aumcint.last.dose$unit_type
#> [1] "aumc"
#> 
#> $aumcint.last.dose$pretty_name
#> [1] "AUMCint (based on AUMClast extrapolation)"
#> 
#> $aumcint.last.dose$desc
#> [1] "AUMC from T1 to T2 (zero extrap)"
#> 
#> $aumcint.last.dose$formalsmap
#> $aumcint.last.dose$formalsmap$conc
#> [1] "conc.group"
#> 
#> $aumcint.last.dose$formalsmap$time
#> [1] "time.group"
#> 
#> $aumcint.last.dose$formalsmap$time.dose
#> [1] "time.dose.group"
#> 
#> $aumcint.last.dose$formalsmap$route
#> [1] "route.group"
#> 
#> $aumcint.last.dose$formalsmap$duration.dose
#> [1] "duration.dose.group"
#> 
#> 
#> $aumcint.last.dose$formalsmap_sparse
#> list()
#> 
#> $aumcint.last.dose$depends
#> NULL
#> 
#> $aumcint.last.dose$datatype
#> [1] "interval"
#> 
#> $aumcint.last.dose$pptestcd_cdisc
#> [1] "AUMCINTL"
#> 
#> $aumcint.last.dose$pptest_cdisc
#> [1] "AUMCint (AUMClast extrapolation)"
#> 
#> $aumcint.last.dose$formula
#> [1] "$AUMC_{\\text{int,last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$"
#> 
#> $aumcint.last.dose$formula_note
#> [1] "Trapezoidal rule with interpolation at interval boundaries"
#> 
#> $aumcint.last.dose$tier
#> [1] "uncommon"
#> 
#> $aumcint.last.dose$selection
#> list()
#> 
#> $aumcint.last.dose$by_route
#> list()
#> 
#> $aumcint.last.dose$historical_of
#> [1] "aumcint.last"
#> 
#> 
#> $cav
#> $cav$FUN
#> [1] "pk.calc.cav"
#> 
#> $cav$FUN_sparse
#> [1] NA
#> 
#> $cav$values
#> [1] FALSE  TRUE
#> 
#> $cav$unit_type
#> [1] "conc"
#> 
#> $cav$pretty_name
#> [1] "Cav (based on AUClast)"
#> 
#> $cav$desc
#> [1] "Cav (AUClast)"
#> 
#> $cav$formalsmap
#> $cav$formalsmap$auc
#> [1] "auclast"
#> 
#> 
#> $cav$formalsmap_sparse
#> list()
#> 
#> $cav$depends
#> [1] "auclast"
#> 
#> $cav$datatype
#> [1] "interval"
#> 
#> $cav$pptestcd_cdisc
#> [1] "CAVG"
#> 
#> $cav$pptest_cdisc
#> [1] "Average Conc"
#> 
#> $cav$formula
#> [1] "$C_{av,\\text{last}} = \\frac{AUC_{\\text{last}}}{t_{\\text{end}} - t_{\\text{start}}}$"
#> 
#> $cav$formula_note
#> NULL
#> 
#> $cav$tier
#> [1] "uncommon"
#> 
#> $cav$selection
#> list()
#> 
#> $cav$by_route
#> list()
#> 
#> $cav$historical_of
#> [1] "cav.last"
#> 
#> 
#> $cav.dn
#> $cav.dn$FUN
#> [1] "pk.calc.dn"
#> 
#> $cav.dn$FUN_sparse
#> [1] NA
#> 
#> $cav.dn$values
#> [1] FALSE  TRUE
#> 
#> $cav.dn$unit_type
#> [1] "conc_dosenorm"
#> 
#> $cav.dn$pretty_name
#> [1] "Cav (based on AUClast) (dose-normalized)"
#> 
#> $cav.dn$desc
#> [1] "Dose-normalized cav.last"
#> 
#> $cav.dn$formalsmap
#> $cav.dn$formalsmap$parameter
#> [1] "cav.last"
#> 
#> $cav.dn$formalsmap$dose
#> [1] "totdose"
#> 
#> 
#> $cav.dn$formalsmap_sparse
#> list()
#> 
#> $cav.dn$depends
#> [1] "cav.last" "totdose" 
#> 
#> $cav.dn$datatype
#> [1] "interval"
#> 
#> $cav.dn$pptestcd_cdisc
#> [1] "CAVGD"
#> 
#> $cav.dn$pptest_cdisc
#> [1] "Average Conc by Dose"
#> 
#> $cav.dn$formula
#> [1] "$C_{av,\\text{last},dn} = \\frac{C_{av,\\text{last}}}{Dose}$"
#> 
#> $cav.dn$formula_note
#> NULL
#> 
#> $cav.dn$tier
#> [1] "uncommon"
#> 
#> $cav.dn$selection
#> list()
#> 
#> $cav.dn$by_route
#> list()
#> 
#> $cav.dn$historical_of
#> [1] "cav.last.dn"
#> 
#> 
#> $cl.iv.obs
#> $cl.iv.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.obs$pretty_name
#> [1] "CL (for IV dosing, based on AUCinf,obs)"
#> 
#> $cl.iv.obs$desc
#> [1] "CL (IV, AUCinf,obs)"
#> 
#> $cl.iv.obs$formalsmap
#> $cl.iv.obs$formalsmap$auc
#> [1] "aucivinf.obs"
#> 
#> 
#> $cl.iv.obs$formalsmap_sparse
#> list()
#> 
#> $cl.iv.obs$depends
#> [1] "aucivinf.obs"
#> 
#> $cl.iv.obs$datatype
#> [1] "interval"
#> 
#> $cl.iv.obs$pptestcd_cdisc
#> [1] "CLO"
#> 
#> $cl.iv.obs$pptest_cdisc
#> [1] "Total CL Obs"
#> 
#> $cl.iv.obs$formula
#> [1] "$CL_{\\text{iv},\\infty,\\text{obs}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\infty,\\text{obs}}}$"
#> 
#> $cl.iv.obs$formula_note
#> NULL
#> 
#> $cl.iv.obs$tier
#> [1] "uncommon"
#> 
#> $cl.iv.obs$selection
#> list()
#> 
#> $cl.iv.obs$by_route
#> list()
#> 
#> $cl.iv.obs$historical_of
#> [1] "cl.iv.inf.obs"
#> 
#> 
#> $cl.iv.pred
#> $cl.iv.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.iv.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.iv.pred$pretty_name
#> [1] "CL (for IV dosing, based on AUCinf,pred)"
#> 
#> $cl.iv.pred$desc
#> [1] "CL (IV, AUCinf,pred)"
#> 
#> $cl.iv.pred$formalsmap
#> $cl.iv.pred$formalsmap$auc
#> [1] "aucivinf.pred"
#> 
#> 
#> $cl.iv.pred$formalsmap_sparse
#> list()
#> 
#> $cl.iv.pred$depends
#> [1] "aucivinf.pred"
#> 
#> $cl.iv.pred$datatype
#> [1] "interval"
#> 
#> $cl.iv.pred$pptestcd_cdisc
#> [1] "CLP"
#> 
#> $cl.iv.pred$pptest_cdisc
#> [1] "Total CL Pred"
#> 
#> $cl.iv.pred$formula
#> [1] "$CL_{\\text{iv},\\infty,\\text{pred}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv},\\infty,\\text{pred}}}$"
#> 
#> $cl.iv.pred$formula_note
#> NULL
#> 
#> $cl.iv.pred$tier
#> [1] "uncommon"
#> 
#> $cl.iv.pred$selection
#> list()
#> 
#> $cl.iv.pred$by_route
#> list()
#> 
#> $cl.iv.pred$historical_of
#> [1] "cl.iv.inf.pred"
#> 
#> 
#> $cl.obs
#> $cl.obs$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.obs$FUN_sparse
#> [1] NA
#> 
#> $cl.obs$values
#> [1] FALSE  TRUE
#> 
#> $cl.obs$unit_type
#> [1] "clearance"
#> 
#> $cl.obs$pretty_name
#> [1] "CL (based on AUCinf,obs)"
#> 
#> $cl.obs$desc
#> [1] "CL (AUCinf,obs)"
#> 
#> $cl.obs$formalsmap
#> $cl.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> 
#> $cl.obs$formalsmap_sparse
#> list()
#> 
#> $cl.obs$depends
#> [1] "aucinf.obs"
#> 
#> $cl.obs$datatype
#> [1] "interval"
#> 
#> $cl.obs$pptestcd_cdisc
#> $cl.obs$pptestcd_cdisc$route
#> $cl.obs$pptestcd_cdisc$route$extravascular
#> [1] "CLFO"
#> 
#> $cl.obs$pptestcd_cdisc$route$intravascular
#> [1] "CLO"
#> 
#> 
#> 
#> $cl.obs$pptest_cdisc
#> $cl.obs$pptest_cdisc$route
#> $cl.obs$pptest_cdisc$route$extravascular
#> [1] "Total CL Obs by F"
#> 
#> $cl.obs$pptest_cdisc$route$intravascular
#> [1] "Total CL Obs"
#> 
#> 
#> 
#> $cl.obs$formula
#> [1] "$CL_{\\infty,\\text{obs}} = \\frac{Dose}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $cl.obs$formula_note
#> NULL
#> 
#> $cl.obs$tier
#> [1] "uncommon"
#> 
#> $cl.obs$selection
#> list()
#> 
#> $cl.obs$by_route
#> list()
#> 
#> $cl.obs$historical_of
#> [1] "cl.inf.obs"
#> 
#> 
#> $cl.pred
#> $cl.pred$FUN
#> [1] "pk.calc.cl"
#> 
#> $cl.pred$FUN_sparse
#> [1] NA
#> 
#> $cl.pred$values
#> [1] FALSE  TRUE
#> 
#> $cl.pred$unit_type
#> [1] "clearance"
#> 
#> $cl.pred$pretty_name
#> [1] "CL (based on AUCinf,pred)"
#> 
#> $cl.pred$desc
#> [1] "CL (AUCinf,pred)"
#> 
#> $cl.pred$formalsmap
#> $cl.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> 
#> $cl.pred$formalsmap_sparse
#> list()
#> 
#> $cl.pred$depends
#> [1] "aucinf.pred"
#> 
#> $cl.pred$datatype
#> [1] "interval"
#> 
#> $cl.pred$pptestcd_cdisc
#> $cl.pred$pptestcd_cdisc$route
#> $cl.pred$pptestcd_cdisc$route$extravascular
#> [1] "CLFP"
#> 
#> $cl.pred$pptestcd_cdisc$route$intravascular
#> [1] "CLP"
#> 
#> 
#> 
#> $cl.pred$pptest_cdisc
#> $cl.pred$pptest_cdisc$route
#> $cl.pred$pptest_cdisc$route$extravascular
#> [1] "Total CL Pred by F"
#> 
#> $cl.pred$pptest_cdisc$route$intravascular
#> [1] "Total CL Pred"
#> 
#> 
#> 
#> $cl.pred$formula
#> [1] "$CL_{\\infty,\\text{pred}} = \\frac{Dose}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $cl.pred$formula_note
#> NULL
#> 
#> $cl.pred$tier
#> [1] "uncommon"
#> 
#> $cl.pred$selection
#> list()
#> 
#> $cl.pred$by_route
#> list()
#> 
#> $cl.pred$historical_of
#> [1] "cl.inf.pred"
#> 
#> 
#> $clr.obs
#> $clr.obs$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.obs$FUN_sparse
#> [1] NA
#> 
#> $clr.obs$values
#> [1] FALSE  TRUE
#> 
#> $clr.obs$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.obs$pretty_name
#> [1] "Renal clearance (based on AUCinf,obs)"
#> 
#> $clr.obs$desc
#> [1] "Renal clearance, AUCinf,obs"
#> 
#> $clr.obs$formalsmap
#> $clr.obs$formalsmap$auc
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.obs$formalsmap_sparse
#> list()
#> 
#> $clr.obs$depends
#> [1] "ae"
#> 
#> $clr.obs$datatype
#> [1] "interval"
#> 
#> $clr.obs$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.obs$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.obs$formula
#> [1] "$CL_{R,\\text{obs}} = \\frac{AE}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $clr.obs$formula_note
#> NULL
#> 
#> $clr.obs$tier
#> [1] "uncommon"
#> 
#> $clr.obs$selection
#> $clr.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.obs$by_route
#> list()
#> 
#> $clr.obs$historical_of
#> [1] "clr.inf.obs"
#> 
#> 
#> $clr.pred
#> $clr.pred$FUN
#> [1] "pk.calc.clr"
#> 
#> $clr.pred$FUN_sparse
#> [1] NA
#> 
#> $clr.pred$values
#> [1] FALSE  TRUE
#> 
#> $clr.pred$unit_type
#> [1] "renal_clearance"
#> 
#> $clr.pred$pretty_name
#> [1] "Renal clearance (based on AUCinf,pred)"
#> 
#> $clr.pred$desc
#> [1] "Renal clearance, AUCinf,pred"
#> 
#> $clr.pred$formalsmap
#> $clr.pred$formalsmap$auc
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> 
#> $clr.pred$formalsmap_sparse
#> list()
#> 
#> $clr.pred$depends
#> [1] "ae"
#> 
#> $clr.pred$datatype
#> [1] "interval"
#> 
#> $clr.pred$pptestcd_cdisc
#> [1] "RENALCL"
#> 
#> $clr.pred$pptest_cdisc
#> [1] "Renal CL"
#> 
#> $clr.pred$formula
#> [1] "$CL_{R,\\text{pred}} = \\frac{AE}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $clr.pred$formula_note
#> NULL
#> 
#> $clr.pred$tier
#> [1] "uncommon"
#> 
#> $clr.pred$selection
#> $clr.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $clr.pred$by_route
#> list()
#> 
#> $clr.pred$historical_of
#> [1] "clr.inf.pred"
#> 
#> 
#> $count_conc
#> $count_conc$FUN
#> [1] "pk.calc.count_conc"
#> 
#> $count_conc$FUN_sparse
#> [1] NA
#> 
#> $count_conc$values
#> [1] FALSE  TRUE
#> 
#> $count_conc$unit_type
#> [1] "count"
#> 
#> $count_conc$pretty_name
#> [1] "Concentration count"
#> 
#> $count_conc$desc
#> [1] "Count of non-missing conc"
#> 
#> $count_conc$formalsmap
#> list()
#> 
#> $count_conc$formalsmap_sparse
#> list()
#> 
#> $count_conc$depends
#> NULL
#> 
#> $count_conc$datatype
#> [1] "interval"
#> 
#> $count_conc$pptestcd_cdisc
#> [1] "CNTCONC"
#> 
#> $count_conc$pptest_cdisc
#> [1] "Concentration count"
#> 
#> $count_conc$formula
#> [1] "$n_{\\text{conc}} = \\sum_{i} \\mathbf{1}(C_i \\neq NA)$"
#> 
#> $count_conc$formula_note
#> NULL
#> 
#> $count_conc$tier
#> [1] "uncommon"
#> 
#> $count_conc$selection
#> list()
#> 
#> $count_conc$by_route
#> list()
#> 
#> $count_conc$historical_of
#> [1] "count.conc"
#> 
#> 
#> $count_conc_measured
#> $count_conc_measured$FUN
#> [1] "pk.calc.count_conc_measured"
#> 
#> $count_conc_measured$FUN_sparse
#> [1] NA
#> 
#> $count_conc_measured$values
#> [1] FALSE  TRUE
#> 
#> $count_conc_measured$unit_type
#> [1] "count"
#> 
#> $count_conc_measured$pretty_name
#> [1] "Measured concentration count"
#> 
#> $count_conc_measured$desc
#> [1] "Count of measured, non-BLQ conc"
#> 
#> $count_conc_measured$formalsmap
#> list()
#> 
#> $count_conc_measured$formalsmap_sparse
#> list()
#> 
#> $count_conc_measured$depends
#> NULL
#> 
#> $count_conc_measured$datatype
#> [1] "interval"
#> 
#> $count_conc_measured$pptestcd_cdisc
#> [1] "count.conc.measured"
#> 
#> $count_conc_measured$pptest_cdisc
#> [1] "Count of measured, non-BLQ conc"
#> 
#> $count_conc_measured$formula
#> [1] "$n_{\\text{measured}} = \\sum_{i} \\mathbf{1}(C_i > 0)$"
#> 
#> $count_conc_measured$formula_note
#> NULL
#> 
#> $count_conc_measured$tier
#> [1] "uncommon"
#> 
#> $count_conc_measured$selection
#> list()
#> 
#> $count_conc_measured$by_route
#> list()
#> 
#> $count_conc_measured$historical_of
#> [1] "count.conc.measured"
#> 
#> 
#> $f.int.obs
#> $f.int.obs$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.obs$FUN_sparse
#> [1] NA
#> 
#> $f.int.obs$values
#> [1] FALSE  TRUE
#> 
#> $f.int.obs$unit_type
#> [1] "fraction"
#> 
#> $f.int.obs$pretty_name
#> [1] "Bioavailability (based on AUCint,inf,obs)"
#> 
#> $f.int.obs$desc
#> [1] "Bioavailability (AUCint,inf,obs)"
#> 
#> $f.int.obs$formalsmap
#> $f.int.obs$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.obs$formalsmap$auc1
#> $param
#> [1] "aucint.inf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.obs$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.obs$formalsmap$auc2
#> [1] "aucint.inf.obs"
#> 
#> 
#> $f.int.obs$formalsmap_sparse
#> list()
#> 
#> $f.int.obs$depends
#> [1] "totdose"        "aucint.inf.obs"
#> 
#> $f.int.obs$datatype
#> [1] "interval"
#> 
#> $f.int.obs$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.obs$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.obs$formula
#> [1] "$F_{\\text{int},\\infty,\\text{obs}} = \\frac{AUC_{\\text{int},\\infty,\\text{obs},2} / Dose_2}{AUC_{\\text{int},\\infty,\\text{obs},1} / Dose_1}$"
#> 
#> $f.int.obs$formula_note
#> NULL
#> 
#> $f.int.obs$tier
#> [1] "uncommon"
#> 
#> $f.int.obs$selection
#> $f.int.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.obs$by_route
#> list()
#> 
#> $f.int.obs$historical_of
#> [1] "f.int.inf.obs"
#> 
#> 
#> $f.int.pred
#> $f.int.pred$FUN
#> [1] "pk.calc.f"
#> 
#> $f.int.pred$FUN_sparse
#> [1] NA
#> 
#> $f.int.pred$values
#> [1] FALSE  TRUE
#> 
#> $f.int.pred$unit_type
#> [1] "fraction"
#> 
#> $f.int.pred$pretty_name
#> [1] "Bioavailability (based on AUCint,inf,pred)"
#> 
#> $f.int.pred$desc
#> [1] "Bioavailability (AUCint,inf,pred)"
#> 
#> $f.int.pred$formalsmap
#> $f.int.pred$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.pred$formalsmap$auc1
#> $param
#> [1] "aucint.inf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.int.pred$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.int.pred$formalsmap$auc2
#> [1] "aucint.inf.pred"
#> 
#> 
#> $f.int.pred$formalsmap_sparse
#> list()
#> 
#> $f.int.pred$depends
#> [1] "totdose"         "aucint.inf.pred"
#> 
#> $f.int.pred$datatype
#> [1] "interval"
#> 
#> $f.int.pred$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.int.pred$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.int.pred$formula
#> [1] "$F_{\\text{int},\\infty,\\text{pred}} = \\frac{AUC_{\\text{int},\\infty,\\text{pred},2} / Dose_2}{AUC_{\\text{int},\\infty,\\text{pred},1} / Dose_1}$"
#> 
#> $f.int.pred$formula_note
#> NULL
#> 
#> $f.int.pred$tier
#> [1] "uncommon"
#> 
#> $f.int.pred$selection
#> $f.int.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.int.pred$by_route
#> list()
#> 
#> $f.int.pred$historical_of
#> [1] "f.int.inf.pred"
#> 
#> 
#> $f.obs
#> $f.obs$FUN
#> [1] "pk.calc.f"
#> 
#> $f.obs$FUN_sparse
#> [1] NA
#> 
#> $f.obs$values
#> [1] FALSE  TRUE
#> 
#> $f.obs$unit_type
#> [1] "fraction"
#> 
#> $f.obs$pretty_name
#> [1] "Bioavailability (based on AUCinf,obs)"
#> 
#> $f.obs$desc
#> [1] "Bioavailability (AUCinf,obs)"
#> 
#> $f.obs$formalsmap
#> $f.obs$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.obs$formalsmap$auc1
#> $param
#> [1] "aucinf.obs"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.obs$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.obs$formalsmap$auc2
#> [1] "aucinf.obs"
#> 
#> 
#> $f.obs$formalsmap_sparse
#> list()
#> 
#> $f.obs$depends
#> [1] "totdose"    "aucinf.obs"
#> 
#> $f.obs$datatype
#> [1] "interval"
#> 
#> $f.obs$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.obs$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.obs$formula
#> [1] "$F_{\\infty,\\text{obs}} = \\frac{AUC_{\\infty,\\text{obs},2} / Dose_2}{AUC_{\\infty,\\text{obs},1} / Dose_1}$"
#> 
#> $f.obs$formula_note
#> NULL
#> 
#> $f.obs$tier
#> [1] "uncommon"
#> 
#> $f.obs$selection
#> $f.obs$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.obs$by_route
#> list()
#> 
#> $f.obs$historical_of
#> [1] "f.inf.obs"
#> 
#> 
#> $f.pred
#> $f.pred$FUN
#> [1] "pk.calc.f"
#> 
#> $f.pred$FUN_sparse
#> [1] NA
#> 
#> $f.pred$values
#> [1] FALSE  TRUE
#> 
#> $f.pred$unit_type
#> [1] "fraction"
#> 
#> $f.pred$pretty_name
#> [1] "Bioavailability (based on AUCinf,pred)"
#> 
#> $f.pred$desc
#> [1] "Bioavailability (AUCinf,pred)"
#> 
#> $f.pred$formalsmap
#> $f.pred$formalsmap$dose1
#> $param
#> [1] "totdose"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.pred$formalsmap$auc1
#> $param
#> [1] "aucinf.pred"
#> 
#> attr(,"class")
#> [1] "pknca_ref"
#> 
#> $f.pred$formalsmap$dose2
#> [1] "totdose"
#> 
#> $f.pred$formalsmap$auc2
#> [1] "aucinf.pred"
#> 
#> 
#> $f.pred$formalsmap_sparse
#> list()
#> 
#> $f.pred$depends
#> [1] "totdose"     "aucinf.pred"
#> 
#> $f.pred$datatype
#> [1] "interval"
#> 
#> $f.pred$pptestcd_cdisc
#> [1] "FAB"
#> 
#> $f.pred$pptest_cdisc
#> [1] "Absolute Bioavailability"
#> 
#> $f.pred$formula
#> [1] "$F_{\\infty,\\text{pred}} = \\frac{AUC_{\\infty,\\text{pred},2} / Dose_2}{AUC_{\\infty,\\text{pred},1} / Dose_1}$"
#> 
#> $f.pred$formula_note
#> NULL
#> 
#> $f.pred$tier
#> [1] "uncommon"
#> 
#> $f.pred$selection
#> $f.pred$selection$secondary
#> [1] TRUE
#> 
#> 
#> $f.pred$by_route
#> list()
#> 
#> $f.pred$historical_of
#> [1] "f.inf.pred"
#> 
#> 
#> $kel.iv.obs
#> $kel.iv.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.obs$pretty_name
#> [1] "Kel (for IV dosing, based on AUCinf,obs)"
#> 
#> $kel.iv.obs$desc
#> [1] "Kel (IV, AUCinf,obs)"
#> 
#> $kel.iv.obs$formalsmap
#> $kel.iv.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $kel.iv.obs$formalsmap_sparse
#> list()
#> 
#> $kel.iv.obs$depends
#> [1] "mrt.iv.inf.obs"
#> 
#> $kel.iv.obs$datatype
#> [1] "interval"
#> 
#> $kel.iv.obs$pptestcd_cdisc
#> [1] "KELIVOS"
#> 
#> $kel.iv.obs$pptest_cdisc
#> [1] "Kel (IV, AUCinf,obs)"
#> 
#> $kel.iv.obs$formula
#> [1] "$k_{el,\\text{iv},\\infty,\\text{obs}} = \\frac{1}{MRT_{\\text{iv},\\infty,\\text{obs}}}$"
#> 
#> $kel.iv.obs$formula_note
#> NULL
#> 
#> $kel.iv.obs$tier
#> [1] "uncommon"
#> 
#> $kel.iv.obs$selection
#> list()
#> 
#> $kel.iv.obs$by_route
#> list()
#> 
#> $kel.iv.obs$historical_of
#> [1] "kel.iv.inf.obs"
#> 
#> 
#> $kel.iv.pred
#> $kel.iv.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.iv.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.iv.pred$pretty_name
#> [1] "Kel (for IV dosing, based on AUCinf,pred)"
#> 
#> $kel.iv.pred$desc
#> [1] "Kel (IV, AUCinf,pred)"
#> 
#> $kel.iv.pred$formalsmap
#> $kel.iv.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $kel.iv.pred$formalsmap_sparse
#> list()
#> 
#> $kel.iv.pred$depends
#> [1] "mrt.iv.inf.pred"
#> 
#> $kel.iv.pred$datatype
#> [1] "interval"
#> 
#> $kel.iv.pred$pptestcd_cdisc
#> [1] "KELIVP"
#> 
#> $kel.iv.pred$pptest_cdisc
#> [1] "Kel (IV, AUCinf,pred)"
#> 
#> $kel.iv.pred$formula
#> [1] "$k_{el,\\text{iv},\\infty,\\text{pred}} = \\frac{1}{MRT_{\\text{iv},\\infty,\\text{pred}}}$"
#> 
#> $kel.iv.pred$formula_note
#> NULL
#> 
#> $kel.iv.pred$tier
#> [1] "uncommon"
#> 
#> $kel.iv.pred$selection
#> list()
#> 
#> $kel.iv.pred$by_route
#> list()
#> 
#> $kel.iv.pred$historical_of
#> [1] "kel.iv.inf.pred"
#> 
#> 
#> $kel.obs
#> $kel.obs$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.obs$FUN_sparse
#> [1] NA
#> 
#> $kel.obs$values
#> [1] FALSE  TRUE
#> 
#> $kel.obs$unit_type
#> [1] "inverse_time"
#> 
#> $kel.obs$pretty_name
#> [1] "Kel (based on AUCinf,obs)"
#> 
#> $kel.obs$desc
#> [1] "Kel (AUCinf,obs)"
#> 
#> $kel.obs$formalsmap
#> $kel.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $kel.obs$formalsmap_sparse
#> list()
#> 
#> $kel.obs$depends
#> [1] "mrt.inf.obs"
#> 
#> $kel.obs$datatype
#> [1] "interval"
#> 
#> $kel.obs$pptestcd_cdisc
#> [1] "KELOS"
#> 
#> $kel.obs$pptest_cdisc
#> [1] "Kel (AUCinf,obs)"
#> 
#> $kel.obs$formula
#> [1] "$k_{el,\\infty,\\text{obs}} = \\frac{1}{MRT_{\\infty,\\text{obs}}}$"
#> 
#> $kel.obs$formula_note
#> NULL
#> 
#> $kel.obs$tier
#> [1] "uncommon"
#> 
#> $kel.obs$selection
#> list()
#> 
#> $kel.obs$by_route
#> list()
#> 
#> $kel.obs$historical_of
#> [1] "kel.inf.obs"
#> 
#> 
#> $kel.pred
#> $kel.pred$FUN
#> [1] "pk.calc.kel"
#> 
#> $kel.pred$FUN_sparse
#> [1] NA
#> 
#> $kel.pred$values
#> [1] FALSE  TRUE
#> 
#> $kel.pred$unit_type
#> [1] "inverse_time"
#> 
#> $kel.pred$pretty_name
#> [1] "Kel (based on AUCinf,pred)"
#> 
#> $kel.pred$desc
#> [1] "Kel (AUCinf,pred)"
#> 
#> $kel.pred$formalsmap
#> $kel.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $kel.pred$formalsmap_sparse
#> list()
#> 
#> $kel.pred$depends
#> [1] "mrt.inf.pred"
#> 
#> $kel.pred$datatype
#> [1] "interval"
#> 
#> $kel.pred$pptestcd_cdisc
#> [1] "KELP"
#> 
#> $kel.pred$pptest_cdisc
#> [1] "Kel (AUCinf,pred)"
#> 
#> $kel.pred$formula
#> [1] "$k_{el,\\infty,\\text{pred}} = \\frac{1}{MRT_{\\infty,\\text{pred}}}$"
#> 
#> $kel.pred$formula_note
#> NULL
#> 
#> $kel.pred$tier
#> [1] "uncommon"
#> 
#> $kel.pred$selection
#> list()
#> 
#> $kel.pred$by_route
#> list()
#> 
#> $kel.pred$historical_of
#> [1] "kel.inf.pred"
#> 
#> 
#> $lambda.z.n.points_blq
#> $lambda.z.n.points_blq$FUN
#> [1] NA
#> 
#> $lambda.z.n.points_blq$FUN_sparse
#> [1] NA
#> 
#> $lambda.z.n.points_blq$values
#> [1] FALSE  TRUE
#> 
#> $lambda.z.n.points_blq$unit_type
#> [1] "count"
#> 
#> $lambda.z.n.points_blq$pretty_name
#> [1] "Number of BLQ points for $\\lambda_z$ (Tobit)"
#> 
#> $lambda.z.n.points_blq$desc
#> [1] "BLQ points in Tobit lambda.z"
#> 
#> $lambda.z.n.points_blq$formalsmap
#> list()
#> 
#> $lambda.z.n.points_blq$formalsmap_sparse
#> list()
#> 
#> $lambda.z.n.points_blq$depends
#> [1] "half.life"
#> 
#> $lambda.z.n.points_blq$datatype
#> [1] "interval"
#> 
#> $lambda.z.n.points_blq$pptestcd_cdisc
#> [1] "LAMZNBLQ"
#> 
#> $lambda.z.n.points_blq$pptest_cdisc
#> [1] "Number of BLQ Points for Lambda z"
#> 
#> $lambda.z.n.points_blq$formula
#> [1] "$n_{\\lambda_z,\\text{BLQ}} = \\left| \\{i \\in \\lambda_z : C_i < \\text{LLOQ}_i\\} \\right|$"
#> 
#> $lambda.z.n.points_blq$formula_note
#> [1] "Count of left-censored (below-LLOQ) observations included in the Tobit half-life fit"
#> 
#> $lambda.z.n.points_blq$tier
#> [1] "uncommon"
#> 
#> $lambda.z.n.points_blq$selection
#> list()
#> 
#> $lambda.z.n.points_blq$by_route
#> list()
#> 
#> $lambda.z.n.points_blq$historical_of
#> [1] "lambda.z.n.points.blq"
#> 
#> 
#> $mrt.iv.obs
#> $mrt.iv.obs$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.obs$unit_type
#> [1] "time"
#> 
#> $mrt.iv.obs$pretty_name
#> [1] "MRT (for IV dosing, based on AUCinf,obs)"
#> 
#> $mrt.iv.obs$desc
#> [1] "MRT (IV, AUCinf,obs)"
#> 
#> $mrt.iv.obs$formalsmap
#> $mrt.iv.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $mrt.iv.obs$formalsmap$aumc
#> [1] "aumcinf.obs"
#> 
#> 
#> $mrt.iv.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.obs$depends
#> [1] "aucinf.obs"  "aumcinf.obs"
#> 
#> $mrt.iv.obs$datatype
#> [1] "interval"
#> 
#> $mrt.iv.obs$pptestcd_cdisc
#> [1] "MRTIBIFO"
#> 
#> $mrt.iv.obs$pptest_cdisc
#> [1] "MRT Intravasc Infinity Obs"
#> 
#> $mrt.iv.obs$formula
#> [1] "$MRT_{\\text{iv},\\infty,\\text{obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}} - \\text{MIT}$"
#> 
#> $mrt.iv.obs$formula_note
#> NULL
#> 
#> $mrt.iv.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.obs$selection
#> list()
#> 
#> $mrt.iv.obs$by_route
#> $mrt.iv.obs$by_route$iv_bolus
#> $mrt.iv.obs$by_route$iv_bolus$formalsmap
#> $mrt.iv.obs$by_route$iv_bolus$formalsmap$auc
#> [1] "aucivinf.obs"
#> 
#> $mrt.iv.obs$by_route$iv_bolus$formalsmap$aumc
#> [1] "aumcivinf.obs"
#> 
#> 
#> $mrt.iv.obs$by_route$iv_bolus$depends
#> [1] "aucivinf.obs"  "aumcivinf.obs"
#> 
#> 
#> 
#> $mrt.iv.obs$historical_of
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $mrt.iv.pred
#> $mrt.iv.pred$FUN
#> [1] "pk.calc.mrt.iv"
#> 
#> $mrt.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.iv.pred$unit_type
#> [1] "time"
#> 
#> $mrt.iv.pred$pretty_name
#> [1] "MRT (for IV dosing, based on AUCinf,pred)"
#> 
#> $mrt.iv.pred$desc
#> [1] "MRT (IV, AUCinf,pred)"
#> 
#> $mrt.iv.pred$formalsmap
#> $mrt.iv.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $mrt.iv.pred$formalsmap$aumc
#> [1] "aumcinf.pred"
#> 
#> 
#> $mrt.iv.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.iv.pred$depends
#> [1] "aucinf.pred"  "aumcinf.pred"
#> 
#> $mrt.iv.pred$datatype
#> [1] "interval"
#> 
#> $mrt.iv.pred$pptestcd_cdisc
#> [1] "MRTIBIFP"
#> 
#> $mrt.iv.pred$pptest_cdisc
#> [1] "MRT Intravasc Infinity Pred"
#> 
#> $mrt.iv.pred$formula
#> [1] "$MRT_{\\text{iv},\\infty,\\text{pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}} - \\text{MIT}$"
#> 
#> $mrt.iv.pred$formula_note
#> NULL
#> 
#> $mrt.iv.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.iv.pred$selection
#> list()
#> 
#> $mrt.iv.pred$by_route
#> $mrt.iv.pred$by_route$iv_bolus
#> $mrt.iv.pred$by_route$iv_bolus$formalsmap
#> $mrt.iv.pred$by_route$iv_bolus$formalsmap$auc
#> [1] "aucivinf.pred"
#> 
#> $mrt.iv.pred$by_route$iv_bolus$formalsmap$aumc
#> [1] "aumcivinf.pred"
#> 
#> 
#> $mrt.iv.pred$by_route$iv_bolus$depends
#> [1] "aucivinf.pred"  "aumcivinf.pred"
#> 
#> 
#> 
#> $mrt.iv.pred$historical_of
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $mrt.ivmd.obs
#> $mrt.ivmd.obs$FUN
#> [1] "pk.calc.mrt.md.iv"
#> 
#> $mrt.ivmd.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivmd.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivmd.obs$unit_type
#> [1] "time"
#> 
#> $mrt.ivmd.obs$pretty_name
#> [1] "MRT (for multiple dosing of an IV infusion, based on AUCinf,obs)"
#> 
#> $mrt.ivmd.obs$desc
#> [1] "MRT (IV, multi-dose, AUCinf,obs)"
#> 
#> $mrt.ivmd.obs$formalsmap
#> $mrt.ivmd.obs$formalsmap$auctau
#> [1] "aucint.inf.obs"
#> 
#> $mrt.ivmd.obs$formalsmap$aumctau
#> [1] "aumcint.inf.obs"
#> 
#> $mrt.ivmd.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $mrt.ivmd.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.ivmd.obs$depends
#> [1] "aucint.inf.obs"  "aumcint.inf.obs" "aucinf.obs"     
#> 
#> $mrt.ivmd.obs$datatype
#> [1] "interval"
#> 
#> $mrt.ivmd.obs$pptestcd_cdisc
#> [1] "MRTMO"
#> 
#> $mrt.ivmd.obs$pptest_cdisc
#> [1] "MRT (IV, multi-dose, AUCinf,obs)"
#> 
#> $mrt.ivmd.obs$formula
#> [1] "$MRT_{\\text{iv},\\text{md},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - AUC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} - \\text{MIT}$"
#> 
#> $mrt.ivmd.obs$formula_note
#> NULL
#> 
#> $mrt.ivmd.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.ivmd.obs$selection
#> $mrt.ivmd.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.ivmd.obs$by_route
#> $mrt.ivmd.obs$by_route$iv_bolus
#> $mrt.ivmd.obs$by_route$iv_bolus$formalsmap
#> $mrt.ivmd.obs$by_route$iv_bolus$formalsmap$auctau
#> [1] "aucivint.inf.obs"
#> 
#> $mrt.ivmd.obs$by_route$iv_bolus$formalsmap$aumctau
#> [1] "aumcivint.inf.obs"
#> 
#> $mrt.ivmd.obs$by_route$iv_bolus$formalsmap$aucinf
#> [1] "aucivinf.obs"
#> 
#> 
#> $mrt.ivmd.obs$by_route$iv_bolus$depends
#> [1] "aucivint.inf.obs"  "aumcivint.inf.obs" "aucivinf.obs"     
#> 
#> 
#> 
#> $mrt.ivmd.obs$historical_of
#> [1] "mrt.ivmd.inf.obs"
#> 
#> 
#> $mrt.ivmd.pred
#> $mrt.ivmd.pred$FUN
#> [1] "pk.calc.mrt.md.iv"
#> 
#> $mrt.ivmd.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.ivmd.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.ivmd.pred$unit_type
#> [1] "time"
#> 
#> $mrt.ivmd.pred$pretty_name
#> [1] "MRT (for multiple dosing of an IV infusion, based on AUCinf,pred)"
#> 
#> $mrt.ivmd.pred$desc
#> [1] "MRT (IV, multi-dose, AUCinf,pred)"
#> 
#> $mrt.ivmd.pred$formalsmap
#> $mrt.ivmd.pred$formalsmap$auctau
#> [1] "aucint.inf.pred"
#> 
#> $mrt.ivmd.pred$formalsmap$aumctau
#> [1] "aumcint.inf.pred"
#> 
#> $mrt.ivmd.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $mrt.ivmd.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.ivmd.pred$depends
#> [1] "aucint.inf.pred"  "aumcint.inf.pred" "aucinf.pred"     
#> 
#> $mrt.ivmd.pred$datatype
#> [1] "interval"
#> 
#> $mrt.ivmd.pred$pptestcd_cdisc
#> [1] "MRTMP"
#> 
#> $mrt.ivmd.pred$pptest_cdisc
#> [1] "MRT (IV, multi-dose, AUCinf,pred)"
#> 
#> $mrt.ivmd.pred$formula
#> [1] "$MRT_{\\text{iv},\\text{md},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - AUC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} - \\text{MIT}$"
#> 
#> $mrt.ivmd.pred$formula_note
#> NULL
#> 
#> $mrt.ivmd.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.ivmd.pred$selection
#> $mrt.ivmd.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.ivmd.pred$by_route
#> $mrt.ivmd.pred$by_route$iv_bolus
#> $mrt.ivmd.pred$by_route$iv_bolus$formalsmap
#> $mrt.ivmd.pred$by_route$iv_bolus$formalsmap$auctau
#> [1] "aucivint.inf.pred"
#> 
#> $mrt.ivmd.pred$by_route$iv_bolus$formalsmap$aumctau
#> [1] "aumcivint.inf.pred"
#> 
#> $mrt.ivmd.pred$by_route$iv_bolus$formalsmap$aucinf
#> [1] "aucivinf.pred"
#> 
#> 
#> $mrt.ivmd.pred$by_route$iv_bolus$depends
#> [1] "aucivint.inf.pred"  "aumcivint.inf.pred" "aucivinf.pred"     
#> 
#> 
#> 
#> $mrt.ivmd.pred$historical_of
#> [1] "mrt.ivmd.inf.pred"
#> 
#> 
#> $mrt.md.obs
#> $mrt.md.obs$FUN
#> [1] "pk.calc.mrt.md"
#> 
#> $mrt.md.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.md.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.md.obs$unit_type
#> [1] "time"
#> 
#> $mrt.md.obs$pretty_name
#> [1] "MRT (for multiple dosing, based on AUCinf,obs)"
#> 
#> $mrt.md.obs$desc
#> [1] "MRT (multi-dose, AUCinf,obs)"
#> 
#> $mrt.md.obs$formalsmap
#> $mrt.md.obs$formalsmap$auctau
#> [1] "aucint.inf.obs"
#> 
#> $mrt.md.obs$formalsmap$aumctau
#> [1] "aumcint.inf.obs"
#> 
#> $mrt.md.obs$formalsmap$aucinf
#> [1] "aucinf.obs"
#> 
#> 
#> $mrt.md.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.md.obs$depends
#> [1] "aucint.inf.obs"  "aumcint.inf.obs" "aucinf.obs"     
#> 
#> $mrt.md.obs$datatype
#> [1] "interval"
#> 
#> $mrt.md.obs$pptestcd_cdisc
#> [1] "MRTMDO"
#> 
#> $mrt.md.obs$pptest_cdisc
#> [1] "MRT (multi-dose, AUCinf,obs)"
#> 
#> $mrt.md.obs$formula
#> [1] "$MRT_{\\text{md},\\infty,\\text{obs}} = \\frac{AUMC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - AUC_{\\text{int},\\infty,\\text{obs}}}{AUC_{\\text{int},\\infty,\\text{obs}}}$"
#> 
#> $mrt.md.obs$formula_note
#> NULL
#> 
#> $mrt.md.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.md.obs$selection
#> $mrt.md.obs$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.md.obs$by_route
#> list()
#> 
#> $mrt.md.obs$historical_of
#> [1] "mrt.md.inf.obs"
#> 
#> 
#> $mrt.md.pred
#> $mrt.md.pred$FUN
#> [1] "pk.calc.mrt.md"
#> 
#> $mrt.md.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.md.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.md.pred$unit_type
#> [1] "time"
#> 
#> $mrt.md.pred$pretty_name
#> [1] "MRT (for multiple dosing, based on AUCinf,pred)"
#> 
#> $mrt.md.pred$desc
#> [1] "MRT (multi-dose, AUCinf,pred)"
#> 
#> $mrt.md.pred$formalsmap
#> $mrt.md.pred$formalsmap$auctau
#> [1] "aucint.inf.pred"
#> 
#> $mrt.md.pred$formalsmap$aumctau
#> [1] "aumcint.inf.pred"
#> 
#> $mrt.md.pred$formalsmap$aucinf
#> [1] "aucinf.pred"
#> 
#> 
#> $mrt.md.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.md.pred$depends
#> [1] "aucint.inf.pred"  "aumcint.inf.pred" "aucinf.pred"     
#> 
#> $mrt.md.pred$datatype
#> [1] "interval"
#> 
#> $mrt.md.pred$pptestcd_cdisc
#> [1] "MRTMDP"
#> 
#> $mrt.md.pred$pptest_cdisc
#> [1] "MRT (multi-dose, AUCinf,pred)"
#> 
#> $mrt.md.pred$formula
#> [1] "$MRT_{\\text{md},\\infty,\\text{pred}} = \\frac{AUMC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}} + \\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - AUC_{\\text{int},\\infty,\\text{pred}}}{AUC_{\\text{int},\\infty,\\text{pred}}}$"
#> 
#> $mrt.md.pred$formula_note
#> NULL
#> 
#> $mrt.md.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.md.pred$selection
#> $mrt.md.pred$selection$dosing
#> [1] "steady_state"
#> 
#> 
#> $mrt.md.pred$by_route
#> list()
#> 
#> $mrt.md.pred$historical_of
#> [1] "mrt.md.inf.pred"
#> 
#> 
#> $mrt.obs
#> $mrt.obs$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.obs$FUN_sparse
#> [1] NA
#> 
#> $mrt.obs$values
#> [1] FALSE  TRUE
#> 
#> $mrt.obs$unit_type
#> [1] "time"
#> 
#> $mrt.obs$pretty_name
#> [1] "MRT (based on AUCinf,obs)"
#> 
#> $mrt.obs$desc
#> [1] "MRT (AUCinf,obs)"
#> 
#> $mrt.obs$formalsmap
#> $mrt.obs$formalsmap$auc
#> [1] "aucinf.obs"
#> 
#> $mrt.obs$formalsmap$aumc
#> [1] "aumcinf.obs"
#> 
#> 
#> $mrt.obs$formalsmap_sparse
#> list()
#> 
#> $mrt.obs$depends
#> [1] "aucinf.obs"  "aumcinf.obs"
#> 
#> $mrt.obs$datatype
#> [1] "interval"
#> 
#> $mrt.obs$pptestcd_cdisc
#> $mrt.obs$pptestcd_cdisc$route
#> $mrt.obs$pptestcd_cdisc$route$extravascular
#> [1] "MRTEVFO"
#> 
#> $mrt.obs$pptestcd_cdisc$route$intravascular
#> [1] "MRTICFO"
#> 
#> 
#> 
#> $mrt.obs$pptest_cdisc
#> $mrt.obs$pptest_cdisc$route
#> $mrt.obs$pptest_cdisc$route$extravascular
#> [1] "MRT Extravasc Infinity Obs"
#> 
#> $mrt.obs$pptest_cdisc$route$intravascular
#> [1] "MRT IV Cont Inf Infinity Obs"
#> 
#> 
#> 
#> $mrt.obs$formula
#> [1] "$MRT_{\\infty,\\text{obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}}$"
#> 
#> $mrt.obs$formula_note
#> NULL
#> 
#> $mrt.obs$tier
#> [1] "uncommon"
#> 
#> $mrt.obs$selection
#> list()
#> 
#> $mrt.obs$by_route
#> list()
#> 
#> $mrt.obs$historical_of
#> [1] "mrt.inf.obs"
#> 
#> 
#> $mrt.pred
#> $mrt.pred$FUN
#> [1] "pk.calc.mrt"
#> 
#> $mrt.pred$FUN_sparse
#> [1] NA
#> 
#> $mrt.pred$values
#> [1] FALSE  TRUE
#> 
#> $mrt.pred$unit_type
#> [1] "time"
#> 
#> $mrt.pred$pretty_name
#> [1] "MRT (based on AUCinf,pred)"
#> 
#> $mrt.pred$desc
#> [1] "MRT (AUCinf,pred)"
#> 
#> $mrt.pred$formalsmap
#> $mrt.pred$formalsmap$auc
#> [1] "aucinf.pred"
#> 
#> $mrt.pred$formalsmap$aumc
#> [1] "aumcinf.pred"
#> 
#> 
#> $mrt.pred$formalsmap_sparse
#> list()
#> 
#> $mrt.pred$depends
#> [1] "aucinf.pred"  "aumcinf.pred"
#> 
#> $mrt.pred$datatype
#> [1] "interval"
#> 
#> $mrt.pred$pptestcd_cdisc
#> $mrt.pred$pptestcd_cdisc$route
#> $mrt.pred$pptestcd_cdisc$route$extravascular
#> [1] "MRTEVFP"
#> 
#> $mrt.pred$pptestcd_cdisc$route$intravascular
#> [1] "MRTICFP"
#> 
#> 
#> 
#> $mrt.pred$pptest_cdisc
#> $mrt.pred$pptest_cdisc$route
#> $mrt.pred$pptest_cdisc$route$extravascular
#> [1] "MRT Extravasc Infinity Pred"
#> 
#> $mrt.pred$pptest_cdisc$route$intravascular
#> [1] "MRT IV Cont Inf Infinity Pred"
#> 
#> 
#> 
#> $mrt.pred$formula
#> [1] "$MRT_{\\infty,\\text{pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}}$"
#> 
#> $mrt.pred$formula_note
#> NULL
#> 
#> $mrt.pred$tier
#> [1] "uncommon"
#> 
#> $mrt.pred$selection
#> list()
#> 
#> $mrt.pred$by_route
#> list()
#> 
#> $mrt.pred$historical_of
#> [1] "mrt.inf.pred"
#> 
#> 
#> $thalf.eff.iv.obs
#> $thalf.eff.iv.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.obs$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRT,obs)"
#> 
#> $thalf.eff.iv.obs$desc
#> [1] "Effective HL (IV, AUCinf,obs)"
#> 
#> $thalf.eff.iv.obs$formalsmap
#> $thalf.eff.iv.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $thalf.eff.iv.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.obs$depends
#> [1] "mrt.iv.inf.obs"
#> 
#> $thalf.eff.iv.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.obs$pptestcd_cdisc
#> [1] "EFFIVOHL"
#> 
#> $thalf.eff.iv.obs$pptest_cdisc
#> [1] "Effective HL (IV, AUCinf,obs)"
#> 
#> $thalf.eff.iv.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\text{iv},\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.iv.obs$formula_note
#> NULL
#> 
#> $thalf.eff.iv.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.obs$selection
#> list()
#> 
#> $thalf.eff.iv.obs$by_route
#> list()
#> 
#> $thalf.eff.iv.obs$historical_of
#> [1] "thalf.eff.iv.inf.obs"
#> 
#> 
#> $thalf.eff.iv.pred
#> $thalf.eff.iv.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.iv.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.iv.pred$pretty_name
#> [1] "Effective half-life (for IV dosing, based on MRT,pred)"
#> 
#> $thalf.eff.iv.pred$desc
#> [1] "Effective HL (IV, AUCinf,pred)"
#> 
#> $thalf.eff.iv.pred$formalsmap
#> $thalf.eff.iv.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $thalf.eff.iv.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.iv.pred$depends
#> [1] "mrt.iv.inf.pred"
#> 
#> $thalf.eff.iv.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.iv.pred$pptestcd_cdisc
#> [1] "EFFIVPHL"
#> 
#> $thalf.eff.iv.pred$pptest_cdisc
#> [1] "Effective HL (IV, AUCinf,pred)"
#> 
#> $thalf.eff.iv.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\text{iv},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\text{iv},\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.iv.pred$formula_note
#> NULL
#> 
#> $thalf.eff.iv.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.iv.pred$selection
#> list()
#> 
#> $thalf.eff.iv.pred$by_route
#> list()
#> 
#> $thalf.eff.iv.pred$historical_of
#> [1] "thalf.eff.iv.inf.pred"
#> 
#> 
#> $thalf.eff.obs
#> $thalf.eff.obs$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.obs$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.obs$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.obs$unit_type
#> [1] "time"
#> 
#> $thalf.eff.obs$pretty_name
#> [1] "Effective half-life (based on MRT,obs)"
#> 
#> $thalf.eff.obs$desc
#> [1] "Effective HL (AUCinf,obs)"
#> 
#> $thalf.eff.obs$formalsmap
#> $thalf.eff.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $thalf.eff.obs$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.obs$depends
#> [1] "mrt.inf.obs"
#> 
#> $thalf.eff.obs$datatype
#> [1] "interval"
#> 
#> $thalf.eff.obs$pptestcd_cdisc
#> [1] "EFFOHL"
#> 
#> $thalf.eff.obs$pptest_cdisc
#> [1] "Effective HL (AUCinf,obs)"
#> 
#> $thalf.eff.obs$formula
#> [1] "$t_{1/2,\\text{eff},\\infty,\\text{obs}} = \\ln(2) \\cdot MRT_{\\infty,\\text{obs}}$"
#> 
#> $thalf.eff.obs$formula_note
#> NULL
#> 
#> $thalf.eff.obs$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.obs$selection
#> list()
#> 
#> $thalf.eff.obs$by_route
#> list()
#> 
#> $thalf.eff.obs$historical_of
#> [1] "thalf.eff.inf.obs"
#> 
#> 
#> $thalf.eff.pred
#> $thalf.eff.pred$FUN
#> [1] "pk.calc.thalf.eff"
#> 
#> $thalf.eff.pred$FUN_sparse
#> [1] NA
#> 
#> $thalf.eff.pred$values
#> [1] FALSE  TRUE
#> 
#> $thalf.eff.pred$unit_type
#> [1] "time"
#> 
#> $thalf.eff.pred$pretty_name
#> [1] "Effective half-life (based on MRT,pred)"
#> 
#> $thalf.eff.pred$desc
#> [1] "Effective HL (AUCinf,pred)"
#> 
#> $thalf.eff.pred$formalsmap
#> $thalf.eff.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $thalf.eff.pred$formalsmap_sparse
#> list()
#> 
#> $thalf.eff.pred$depends
#> [1] "mrt.inf.pred"
#> 
#> $thalf.eff.pred$datatype
#> [1] "interval"
#> 
#> $thalf.eff.pred$pptestcd_cdisc
#> [1] "EFFPHL"
#> 
#> $thalf.eff.pred$pptest_cdisc
#> [1] "Effective HL (AUCinf,pred)"
#> 
#> $thalf.eff.pred$formula
#> [1] "$t_{1/2,\\text{eff},\\infty,\\text{pred}} = \\ln(2) \\cdot MRT_{\\infty,\\text{pred}}$"
#> 
#> $thalf.eff.pred$formula_note
#> NULL
#> 
#> $thalf.eff.pred$tier
#> [1] "uncommon"
#> 
#> $thalf.eff.pred$selection
#> list()
#> 
#> $thalf.eff.pred$by_route
#> list()
#> 
#> $thalf.eff.pred$historical_of
#> [1] "thalf.eff.inf.pred"
#> 
#> 
#> $time_above
#> $time_above$FUN
#> [1] "pk.calc.time_above"
#> 
#> $time_above$FUN_sparse
#> [1] NA
#> 
#> $time_above$values
#> [1] FALSE  TRUE
#> 
#> $time_above$unit_type
#> [1] "time"
#> 
#> $time_above$pretty_name
#> [1] "Time above concentration"
#> 
#> $time_above$desc
#> [1] "Time above a given concentration"
#> 
#> $time_above$formalsmap
#> list()
#> 
#> $time_above$formalsmap_sparse
#> list()
#> 
#> $time_above$depends
#> NULL
#> 
#> $time_above$datatype
#> [1] "interval"
#> 
#> $time_above$pptestcd_cdisc
#> [1] "TAT"
#> 
#> $time_above$pptest_cdisc
#> [1] "Time Above Threshold"
#> 
#> $time_above$formula
#> [1] "$T_{\\text{above}} = \\sum \\Delta t_{i: C_i \\geq C_{\\text{ref}}}$"
#> 
#> $time_above$formula_note
#> [1] "Crossing times interpolated using the AUC method (linear or log-linear)"
#> 
#> $time_above$tier
#> [1] "uncommon"
#> 
#> $time_above$selection
#> list()
#> 
#> $time_above$by_route
#> list()
#> 
#> $time_above$historical_of
#> [1] "time.above"
#> 
#> 
#> $tobit_residual
#> $tobit_residual$FUN
#> [1] NA
#> 
#> $tobit_residual$FUN_sparse
#> [1] NA
#> 
#> $tobit_residual$values
#> [1] FALSE  TRUE
#> 
#> $tobit_residual$unit_type
#> [1] "unitless"
#> 
#> $tobit_residual$pretty_name
#> [1] "Tobit residual SD"
#> 
#> $tobit_residual$desc
#> [1] "Tobit fit residual SD, log-conc"
#> 
#> $tobit_residual$formalsmap
#> list()
#> 
#> $tobit_residual$formalsmap_sparse
#> list()
#> 
#> $tobit_residual$depends
#> [1] "half.life"
#> 
#> $tobit_residual$datatype
#> [1] "interval"
#> 
#> $tobit_residual$pptestcd_cdisc
#> [1] "TOBITRSD"
#> 
#> $tobit_residual$pptest_cdisc
#> [1] "Tobit residual SD"
#> 
#> $tobit_residual$formula
#> [1] "$\\hat{\\sigma}_{\\text{Tobit}}$"
#> 
#> $tobit_residual$formula_note
#> [1] "Maximum-likelihood residual standard deviation of $\\log C$ vs time from the censored Tobit regression"
#> 
#> $tobit_residual$tier
#> [1] "uncommon"
#> 
#> $tobit_residual$selection
#> list()
#> 
#> $tobit_residual$by_route
#> list()
#> 
#> $tobit_residual$historical_of
#> [1] "tobit.residual"
#> 
#> 
#> $vss.iv.obs
#> $vss.iv.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.obs$unit_type
#> [1] "volume"
#> 
#> $vss.iv.obs$pretty_name
#> [1] "Vss (for IV dosing, based on AUCinf,obs)"
#> 
#> $vss.iv.obs$desc
#> [1] "Vss (IV, AUCinf,obs)"
#> 
#> $vss.iv.obs$formalsmap
#> $vss.iv.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> $vss.iv.obs$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $vss.iv.obs$formalsmap_sparse
#> list()
#> 
#> $vss.iv.obs$depends
#> [1] "cl.inf.obs"     "mrt.iv.inf.obs"
#> 
#> $vss.iv.obs$datatype
#> [1] "interval"
#> 
#> $vss.iv.obs$pptestcd_cdisc
#> [1] "VSSIVO"
#> 
#> $vss.iv.obs$pptest_cdisc
#> [1] "Vss (IV, AUCinf,obs)"
#> 
#> $vss.iv.obs$formula
#> [1] "$V_{ss,\\text{iv},\\infty,\\text{obs}} = CL_{\\infty,\\text{obs}} \\cdot MRT_{\\text{iv},\\infty,\\text{obs}}$"
#> 
#> $vss.iv.obs$formula_note
#> NULL
#> 
#> $vss.iv.obs$tier
#> [1] "uncommon"
#> 
#> $vss.iv.obs$selection
#> list()
#> 
#> $vss.iv.obs$by_route
#> $vss.iv.obs$by_route$iv_bolus
#> $vss.iv.obs$by_route$iv_bolus$formalsmap
#> $vss.iv.obs$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.iv.inf.obs"
#> 
#> $vss.iv.obs$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.iv.inf.obs"
#> 
#> 
#> $vss.iv.obs$by_route$iv_bolus$depends
#> [1] "cl.iv.inf.obs"  "mrt.iv.inf.obs"
#> 
#> 
#> 
#> $vss.iv.obs$historical_of
#> [1] "vss.iv.inf.obs"
#> 
#> 
#> $vss.iv.pred
#> $vss.iv.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.iv.pred$unit_type
#> [1] "volume"
#> 
#> $vss.iv.pred$pretty_name
#> [1] "Vss (for IV dosing, based on AUCinf,pred)"
#> 
#> $vss.iv.pred$desc
#> [1] "Vss (IV, AUCinf,pred)"
#> 
#> $vss.iv.pred$formalsmap
#> $vss.iv.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> $vss.iv.pred$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $vss.iv.pred$formalsmap_sparse
#> list()
#> 
#> $vss.iv.pred$depends
#> [1] "cl.inf.pred"     "mrt.iv.inf.pred"
#> 
#> $vss.iv.pred$datatype
#> [1] "interval"
#> 
#> $vss.iv.pred$pptestcd_cdisc
#> [1] "VSSIVP"
#> 
#> $vss.iv.pred$pptest_cdisc
#> [1] "Vss (IV, AUCinf,pred)"
#> 
#> $vss.iv.pred$formula
#> [1] "$V_{ss,\\text{iv},\\infty,\\text{pred}} = CL_{\\infty,\\text{pred}} \\cdot MRT_{\\text{iv},\\infty,\\text{pred}}$"
#> 
#> $vss.iv.pred$formula_note
#> NULL
#> 
#> $vss.iv.pred$tier
#> [1] "uncommon"
#> 
#> $vss.iv.pred$selection
#> list()
#> 
#> $vss.iv.pred$by_route
#> $vss.iv.pred$by_route$iv_bolus
#> $vss.iv.pred$by_route$iv_bolus$formalsmap
#> $vss.iv.pred$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.iv.inf.pred"
#> 
#> $vss.iv.pred$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.iv.inf.pred"
#> 
#> 
#> $vss.iv.pred$by_route$iv_bolus$depends
#> [1] "cl.iv.inf.pred"  "mrt.iv.inf.pred"
#> 
#> 
#> 
#> $vss.iv.pred$historical_of
#> [1] "vss.iv.inf.pred"
#> 
#> 
#> $vss.ivmd.obs
#> $vss.ivmd.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivmd.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.ivmd.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivmd.obs$unit_type
#> [1] "volume"
#> 
#> $vss.ivmd.obs$pretty_name
#> [1] "Vss (for multiple dosing of an IV infusion, based on Clast,obs)"
#> 
#> $vss.ivmd.obs$desc
#> [1] "Vss (IV, multi-dose, AUCinf,obs)"
#> 
#> $vss.ivmd.obs$formalsmap
#> $vss.ivmd.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> $vss.ivmd.obs$formalsmap$mrt
#> [1] "mrt.ivmd.inf.obs"
#> 
#> 
#> $vss.ivmd.obs$formalsmap_sparse
#> list()
#> 
#> $vss.ivmd.obs$depends
#> [1] "cl.int.inf.obs"   "mrt.ivmd.inf.obs"
#> 
#> $vss.ivmd.obs$datatype
#> [1] "interval"
#> 
#> $vss.ivmd.obs$pptestcd_cdisc
#> [1] "VSSMO"
#> 
#> $vss.ivmd.obs$pptest_cdisc
#> [1] "Vss (IV, multi-dose, AUCinf,obs)"
#> 
#> $vss.ivmd.obs$formula
#> [1] "$V_{ss,\\text{iv},\\text{md},\\infty,\\text{obs}} = CL_{\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{iv},\\text{md},\\infty,\\text{obs}}$"
#> 
#> $vss.ivmd.obs$formula_note
#> NULL
#> 
#> $vss.ivmd.obs$tier
#> [1] "uncommon"
#> 
#> $vss.ivmd.obs$selection
#> list()
#> 
#> $vss.ivmd.obs$by_route
#> $vss.ivmd.obs$by_route$iv_bolus
#> $vss.ivmd.obs$by_route$iv_bolus$formalsmap
#> $vss.ivmd.obs$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.ivint.inf.obs"
#> 
#> $vss.ivmd.obs$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.ivmd.inf.obs"
#> 
#> 
#> $vss.ivmd.obs$by_route$iv_bolus$depends
#> [1] "cl.ivint.inf.obs" "mrt.ivmd.inf.obs"
#> 
#> 
#> 
#> $vss.ivmd.obs$historical_of
#> [1] "vss.ivmd.inf.obs"
#> 
#> 
#> $vss.ivmd.pred
#> $vss.ivmd.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.ivmd.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.ivmd.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.ivmd.pred$unit_type
#> [1] "volume"
#> 
#> $vss.ivmd.pred$pretty_name
#> [1] "Vss (for multiple dosing of an IV infusion, based on Clast,pred)"
#> 
#> $vss.ivmd.pred$desc
#> [1] "Vss (IV, multi-dose, AUCinf,pred)"
#> 
#> $vss.ivmd.pred$formalsmap
#> $vss.ivmd.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> $vss.ivmd.pred$formalsmap$mrt
#> [1] "mrt.ivmd.inf.pred"
#> 
#> 
#> $vss.ivmd.pred$formalsmap_sparse
#> list()
#> 
#> $vss.ivmd.pred$depends
#> [1] "cl.int.inf.pred"   "mrt.ivmd.inf.pred"
#> 
#> $vss.ivmd.pred$datatype
#> [1] "interval"
#> 
#> $vss.ivmd.pred$pptestcd_cdisc
#> [1] "VSSMP"
#> 
#> $vss.ivmd.pred$pptest_cdisc
#> [1] "Vss (IV, multi-dose, AUCinf,pred)"
#> 
#> $vss.ivmd.pred$formula
#> [1] "$V_{ss,\\text{iv},\\text{md},\\infty,\\text{pred}} = CL_{\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{iv},\\text{md},\\infty,\\text{pred}}$"
#> 
#> $vss.ivmd.pred$formula_note
#> NULL
#> 
#> $vss.ivmd.pred$tier
#> [1] "uncommon"
#> 
#> $vss.ivmd.pred$selection
#> list()
#> 
#> $vss.ivmd.pred$by_route
#> $vss.ivmd.pred$by_route$iv_bolus
#> $vss.ivmd.pred$by_route$iv_bolus$formalsmap
#> $vss.ivmd.pred$by_route$iv_bolus$formalsmap$cl
#> [1] "cl.ivint.inf.pred"
#> 
#> $vss.ivmd.pred$by_route$iv_bolus$formalsmap$mrt
#> [1] "mrt.ivmd.inf.pred"
#> 
#> 
#> $vss.ivmd.pred$by_route$iv_bolus$depends
#> [1] "cl.ivint.inf.pred" "mrt.ivmd.inf.pred"
#> 
#> 
#> 
#> $vss.ivmd.pred$historical_of
#> [1] "vss.ivmd.inf.pred"
#> 
#> 
#> $vss.md.obs
#> $vss.md.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.md.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.md.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.md.obs$unit_type
#> [1] "volume"
#> 
#> $vss.md.obs$pretty_name
#> [1] "Vss (for multiple dosing, based on Clast,obs)"
#> 
#> $vss.md.obs$desc
#> [1] "Vss (multi-dose, AUCinf,obs)"
#> 
#> $vss.md.obs$formalsmap
#> $vss.md.obs$formalsmap$cl
#> [1] "cl.int.inf.obs"
#> 
#> $vss.md.obs$formalsmap$mrt
#> [1] "mrt.md.inf.obs"
#> 
#> 
#> $vss.md.obs$formalsmap_sparse
#> list()
#> 
#> $vss.md.obs$depends
#> [1] "cl.int.inf.obs" "mrt.md.inf.obs"
#> 
#> $vss.md.obs$datatype
#> [1] "interval"
#> 
#> $vss.md.obs$pptestcd_cdisc
#> [1] "VSSMDO"
#> 
#> $vss.md.obs$pptest_cdisc
#> [1] "Vss (multi-dose, AUCinf,obs)"
#> 
#> $vss.md.obs$formula
#> [1] "$V_{ss,\\text{md},\\infty,\\text{obs}} = CL_{\\text{int},\\infty,\\text{obs}} \\cdot MRT_{\\text{md},\\infty,\\text{obs}}$"
#> 
#> $vss.md.obs$formula_note
#> NULL
#> 
#> $vss.md.obs$tier
#> [1] "uncommon"
#> 
#> $vss.md.obs$selection
#> list()
#> 
#> $vss.md.obs$by_route
#> list()
#> 
#> $vss.md.obs$historical_of
#> [1] "vss.md.inf.obs"
#> 
#> 
#> $vss.md.pred
#> $vss.md.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.md.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.md.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.md.pred$unit_type
#> [1] "volume"
#> 
#> $vss.md.pred$pretty_name
#> [1] "Vss (for multiple dosing, based on Clast,pred)"
#> 
#> $vss.md.pred$desc
#> [1] "Vss (multi-dose, AUCinf,pred)"
#> 
#> $vss.md.pred$formalsmap
#> $vss.md.pred$formalsmap$cl
#> [1] "cl.int.inf.pred"
#> 
#> $vss.md.pred$formalsmap$mrt
#> [1] "mrt.md.inf.pred"
#> 
#> 
#> $vss.md.pred$formalsmap_sparse
#> list()
#> 
#> $vss.md.pred$depends
#> [1] "cl.int.inf.pred" "mrt.md.inf.pred"
#> 
#> $vss.md.pred$datatype
#> [1] "interval"
#> 
#> $vss.md.pred$pptestcd_cdisc
#> [1] "VSSMDP"
#> 
#> $vss.md.pred$pptest_cdisc
#> [1] "Vss (multi-dose, AUCinf,pred)"
#> 
#> $vss.md.pred$formula
#> [1] "$V_{ss,\\text{md},\\infty,\\text{pred}} = CL_{\\text{int},\\infty,\\text{pred}} \\cdot MRT_{\\text{md},\\infty,\\text{pred}}$"
#> 
#> $vss.md.pred$formula_note
#> NULL
#> 
#> $vss.md.pred$tier
#> [1] "uncommon"
#> 
#> $vss.md.pred$selection
#> list()
#> 
#> $vss.md.pred$by_route
#> list()
#> 
#> $vss.md.pred$historical_of
#> [1] "vss.md.inf.pred"
#> 
#> 
#> $vss.obs
#> $vss.obs$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.obs$FUN_sparse
#> [1] NA
#> 
#> $vss.obs$values
#> [1] FALSE  TRUE
#> 
#> $vss.obs$unit_type
#> [1] "volume"
#> 
#> $vss.obs$pretty_name
#> [1] "Vss (based on AUCinf,obs)"
#> 
#> $vss.obs$desc
#> [1] "Vss (AUCinf,obs)"
#> 
#> $vss.obs$formalsmap
#> $vss.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> $vss.obs$formalsmap$mrt
#> [1] "mrt.inf.obs"
#> 
#> 
#> $vss.obs$formalsmap_sparse
#> list()
#> 
#> $vss.obs$depends
#> [1] "cl.inf.obs"  "mrt.inf.obs"
#> 
#> $vss.obs$datatype
#> [1] "interval"
#> 
#> $vss.obs$pptestcd_cdisc
#> $vss.obs$pptestcd_cdisc$route
#> $vss.obs$pptestcd_cdisc$route$extravascular
#> [1] "VSSFO"
#> 
#> $vss.obs$pptestcd_cdisc$route$intravascular
#> [1] "VSSO"
#> 
#> 
#> 
#> $vss.obs$pptest_cdisc
#> $vss.obs$pptest_cdisc$route
#> $vss.obs$pptest_cdisc$route$extravascular
#> [1] "Vss by F Obs"
#> 
#> $vss.obs$pptest_cdisc$route$intravascular
#> [1] "Vol Dist Steady State Obs"
#> 
#> 
#> 
#> $vss.obs$formula
#> [1] "$V_{ss,\\infty,\\text{obs}} = CL_{\\infty,\\text{obs}} \\cdot MRT_{\\infty,\\text{obs}}$"
#> 
#> $vss.obs$formula_note
#> NULL
#> 
#> $vss.obs$tier
#> [1] "uncommon"
#> 
#> $vss.obs$selection
#> list()
#> 
#> $vss.obs$by_route
#> list()
#> 
#> $vss.obs$historical_of
#> [1] "vss.inf.obs"
#> 
#> 
#> $vss.pred
#> $vss.pred$FUN
#> [1] "pk.calc.vss"
#> 
#> $vss.pred$FUN_sparse
#> [1] NA
#> 
#> $vss.pred$values
#> [1] FALSE  TRUE
#> 
#> $vss.pred$unit_type
#> [1] "volume"
#> 
#> $vss.pred$pretty_name
#> [1] "Vss (based on AUCinf,pred)"
#> 
#> $vss.pred$desc
#> [1] "Vss (AUCinf,pred)"
#> 
#> $vss.pred$formalsmap
#> $vss.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> $vss.pred$formalsmap$mrt
#> [1] "mrt.inf.pred"
#> 
#> 
#> $vss.pred$formalsmap_sparse
#> list()
#> 
#> $vss.pred$depends
#> [1] "cl.inf.pred"  "mrt.inf.pred"
#> 
#> $vss.pred$datatype
#> [1] "interval"
#> 
#> $vss.pred$pptestcd_cdisc
#> $vss.pred$pptestcd_cdisc$route
#> $vss.pred$pptestcd_cdisc$route$extravascular
#> [1] "VSSFP"
#> 
#> $vss.pred$pptestcd_cdisc$route$intravascular
#> [1] "VSSP"
#> 
#> 
#> 
#> $vss.pred$pptest_cdisc
#> $vss.pred$pptest_cdisc$route
#> $vss.pred$pptest_cdisc$route$extravascular
#> [1] "Vss by F Pred"
#> 
#> $vss.pred$pptest_cdisc$route$intravascular
#> [1] "Vol Dist Steady State Pred"
#> 
#> 
#> 
#> $vss.pred$formula
#> [1] "$V_{ss,\\infty,\\text{pred}} = CL_{\\infty,\\text{pred}} \\cdot MRT_{\\infty,\\text{pred}}$"
#> 
#> $vss.pred$formula_note
#> NULL
#> 
#> $vss.pred$tier
#> [1] "uncommon"
#> 
#> $vss.pred$selection
#> list()
#> 
#> $vss.pred$by_route
#> list()
#> 
#> $vss.pred$historical_of
#> [1] "vss.inf.pred"
#> 
#> 
#> $vz.iv.obs
#> $vz.iv.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.obs$unit_type
#> [1] "volume"
#> 
#> $vz.iv.obs$pretty_name
#> [1] "Vz (for IV dosing, based on AUCinf,obs)"
#> 
#> $vz.iv.obs$desc
#> [1] "Vz (IV, AUCinf,obs)"
#> 
#> $vz.iv.obs$formalsmap
#> $vz.iv.obs$formalsmap$cl
#> [1] "cl.iv.inf.obs"
#> 
#> 
#> $vz.iv.obs$formalsmap_sparse
#> list()
#> 
#> $vz.iv.obs$depends
#> [1] "cl.iv.inf.obs" "lambda.z"     
#> 
#> $vz.iv.obs$datatype
#> [1] "interval"
#> 
#> $vz.iv.obs$pptestcd_cdisc
#> [1] "VZO"
#> 
#> $vz.iv.obs$pptest_cdisc
#> [1] "Vz Obs"
#> 
#> $vz.iv.obs$formula
#> [1] "$V_{z,\\text{iv},\\infty,\\text{obs}} = \\frac{CL_{\\text{iv},\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.iv.obs$formula_note
#> NULL
#> 
#> $vz.iv.obs$tier
#> [1] "uncommon"
#> 
#> $vz.iv.obs$selection
#> list()
#> 
#> $vz.iv.obs$by_route
#> list()
#> 
#> $vz.iv.obs$historical_of
#> [1] "vz.iv.inf.obs"
#> 
#> 
#> $vz.iv.pred
#> $vz.iv.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.iv.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.iv.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.iv.pred$unit_type
#> [1] "volume"
#> 
#> $vz.iv.pred$pretty_name
#> [1] "Vz (for IV dosing, based on AUCinf,pred)"
#> 
#> $vz.iv.pred$desc
#> [1] "Vz (IV, AUCinf,pred)"
#> 
#> $vz.iv.pred$formalsmap
#> $vz.iv.pred$formalsmap$cl
#> [1] "cl.iv.inf.pred"
#> 
#> 
#> $vz.iv.pred$formalsmap_sparse
#> list()
#> 
#> $vz.iv.pred$depends
#> [1] "cl.iv.inf.pred" "lambda.z"      
#> 
#> $vz.iv.pred$datatype
#> [1] "interval"
#> 
#> $vz.iv.pred$pptestcd_cdisc
#> [1] "VZP"
#> 
#> $vz.iv.pred$pptest_cdisc
#> [1] "Vz Pred"
#> 
#> $vz.iv.pred$formula
#> [1] "$V_{z,\\text{iv},\\infty,\\text{pred}} = \\frac{CL_{\\text{iv},\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.iv.pred$formula_note
#> NULL
#> 
#> $vz.iv.pred$tier
#> [1] "uncommon"
#> 
#> $vz.iv.pred$selection
#> list()
#> 
#> $vz.iv.pred$by_route
#> list()
#> 
#> $vz.iv.pred$historical_of
#> [1] "vz.iv.inf.pred"
#> 
#> 
#> $vz.obs
#> $vz.obs$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.obs$FUN_sparse
#> [1] NA
#> 
#> $vz.obs$values
#> [1] FALSE  TRUE
#> 
#> $vz.obs$unit_type
#> [1] "volume"
#> 
#> $vz.obs$pretty_name
#> [1] "Vz (based on AUCinf,obs)"
#> 
#> $vz.obs$desc
#> [1] "Vz (AUCinf,obs)"
#> 
#> $vz.obs$formalsmap
#> $vz.obs$formalsmap$cl
#> [1] "cl.inf.obs"
#> 
#> 
#> $vz.obs$formalsmap_sparse
#> list()
#> 
#> $vz.obs$depends
#> [1] "cl.inf.obs" "lambda.z"  
#> 
#> $vz.obs$datatype
#> [1] "interval"
#> 
#> $vz.obs$pptestcd_cdisc
#> $vz.obs$pptestcd_cdisc$route
#> $vz.obs$pptestcd_cdisc$route$extravascular
#> [1] "VZFO"
#> 
#> $vz.obs$pptestcd_cdisc$route$intravascular
#> [1] "VZO"
#> 
#> 
#> 
#> $vz.obs$pptest_cdisc
#> $vz.obs$pptest_cdisc$route
#> $vz.obs$pptest_cdisc$route$extravascular
#> [1] "Vz by F Obs"
#> 
#> $vz.obs$pptest_cdisc$route$intravascular
#> [1] "Vz Obs"
#> 
#> 
#> 
#> $vz.obs$formula
#> [1] "$V_{z,\\infty,\\text{obs}} = \\frac{CL_{\\infty,\\text{obs}}}{\\lambda_z}$"
#> 
#> $vz.obs$formula_note
#> NULL
#> 
#> $vz.obs$tier
#> [1] "uncommon"
#> 
#> $vz.obs$selection
#> list()
#> 
#> $vz.obs$by_route
#> list()
#> 
#> $vz.obs$historical_of
#> [1] "vz.inf.obs"
#> 
#> 
#> $vz.pred
#> $vz.pred$FUN
#> [1] "pk.calc.vz"
#> 
#> $vz.pred$FUN_sparse
#> [1] NA
#> 
#> $vz.pred$values
#> [1] FALSE  TRUE
#> 
#> $vz.pred$unit_type
#> [1] "volume"
#> 
#> $vz.pred$pretty_name
#> [1] "Vz (based on AUCinf,pred)"
#> 
#> $vz.pred$desc
#> [1] "Vz (AUCinf,pred)"
#> 
#> $vz.pred$formalsmap
#> $vz.pred$formalsmap$cl
#> [1] "cl.inf.pred"
#> 
#> 
#> $vz.pred$formalsmap_sparse
#> list()
#> 
#> $vz.pred$depends
#> [1] "cl.inf.pred" "lambda.z"   
#> 
#> $vz.pred$datatype
#> [1] "interval"
#> 
#> $vz.pred$pptestcd_cdisc
#> $vz.pred$pptestcd_cdisc$route
#> $vz.pred$pptestcd_cdisc$route$extravascular
#> [1] "VZFP"
#> 
#> $vz.pred$pptestcd_cdisc$route$intravascular
#> [1] "VZP"
#> 
#> 
#> 
#> $vz.pred$pptest_cdisc
#> $vz.pred$pptest_cdisc$route
#> $vz.pred$pptest_cdisc$route$extravascular
#> [1] "Vz by F Pred"
#> 
#> $vz.pred$pptest_cdisc$route$intravascular
#> [1] "Vz Pred"
#> 
#> 
#> 
#> $vz.pred$formula
#> [1] "$V_{z,\\infty,\\text{pred}} = \\frac{CL_{\\infty,\\text{pred}}}{\\lambda_z}$"
#> 
#> $vz.pred$formula_note
#> NULL
#> 
#> $vz.pred$tier
#> [1] "uncommon"
#> 
#> $vz.pred$selection
#> list()
#> 
#> $vz.pred$by_route
#> list()
#> 
#> $vz.pred$historical_of
#> [1] "vz.inf.pred"
#> 
#> 
```
