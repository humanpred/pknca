# Check an imputation specification

The specification is resolved the way
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
and [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
resolve it (see
[`get_impute_method()`](https://humanpred.github.io/pknca/reference/get_impute_method.md)):
per interval row, from the imputation column in `intervals` when
non-empty (`NA` and `""` fall back), then from a method-string `impute`
argument. Every method named must exist.

## Usage

``` r
assert_impute_method(impute, intervals = data.frame())
```

## Arguments

- impute:

  The imputation specification (a character scalar or `NA`)

- intervals:

  The intervals data.frame (if the specification may name or fall back
  from one of its columns)

## Value

The resolved imputation strings (one per row of `intervals`, or a scalar
when `intervals` is omitted), invisibly, or an error

## See also

[`PKNCA_impute_fun_list()`](https://humanpred.github.io/pknca/reference/PKNCA_impute_fun_list.md),
[PKNCA_impute_method](https://humanpred.github.io/pknca/reference/PKNCA_impute_method.md)

Other Imputation:
[`PKNCA_impute_fun_list()`](https://humanpred.github.io/pknca/reference/PKNCA_impute_fun_list.md),
[`PKNCA_impute_method`](https://humanpred.github.io/pknca/reference/PKNCA_impute_method.md),
[`get_impute_column()`](https://humanpred.github.io/pknca/reference/get_impute_column.md),
[`get_impute_method()`](https://humanpred.github.io/pknca/reference/get_impute_method.md),
[`pknca_impute_methods()`](https://humanpred.github.io/pknca/reference/pknca_impute_methods.md)

## Examples

``` r
assert_impute_method("start_predose,start_conc0")
assert_impute_method(
  "method",
  intervals = data.frame(start = 0, end = 24, method = "start_conc0")
)
try(assert_impute_method("start_misspelled"))
#> Error in PKNCA_impute_fun_list(c(ret, if (impute_is_method) as.character(impute))) : 
#>   The following imputation functions were not found: PKNCA_impute_method_start_misspelled, PKNCA_impute_method_start_misspelled.  The imputation setting must be an imputation method or a column of the intervals.
```
