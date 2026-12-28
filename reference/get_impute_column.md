# Get the name of the intervals column that the imputation methods come from

`get_impute_column()` identifies the column of `intervals` (if any) that
[`get_impute_method()`](https://humanpred.github.io/pknca/reference/get_impute_method.md)
reads first for each row. It does not read the column, so it does not
check that the column is character.

## Usage

``` r
get_impute_column(intervals, impute)
```

## Arguments

- intervals:

  the data.frame of intervals

- impute:

  the imputation definition – either the name of a column in `intervals`
  (character scalar), a fallback imputation method string (comma- or
  space-separated method names), or `NA` / `""` to fall back to the
  `"impute"` column (or no imputation if absent). Must be an atomic
  scalar; a list (even of length 1) is rejected.

## Value

The name of the column of `intervals` read first (character scalar):
`impute` when it is non-empty and names a column of `intervals`, or
`"impute"` when `intervals` has a column named `"impute"`. `NULL` when
neither holds.

## See also

Other Imputation:
[`PKNCA_impute_fun_list()`](https://humanpred.github.io/pknca/reference/PKNCA_impute_fun_list.md),
[`PKNCA_impute_method`](https://humanpred.github.io/pknca/reference/PKNCA_impute_method.md),
[`assert_impute_method()`](https://humanpred.github.io/pknca/reference/assert_impute_method.md),
[`get_impute_method()`](https://humanpred.github.io/pknca/reference/get_impute_method.md),
[`pknca_impute_methods()`](https://humanpred.github.io/pknca/reference/pknca_impute_methods.md)

## Examples

``` r
intervals <- data.frame(
  start = 0, end = 24,
  impute = "start_conc0", my_impute = "start_cmin"
)
get_impute_column(intervals, impute = "my_impute")
#> [1] "my_impute"
get_impute_column(intervals, impute = NA)
#> [1] "impute"
# Even with a method string, an existing "impute" column is read first
get_impute_column(intervals, impute = "start_predose")
#> [1] "impute"
# Without an "impute" column, a method string or NA reads no column
get_impute_column(intervals[, c("start", "end")], impute = "start_predose")
#> NULL
get_impute_column(intervals[, c("start", "end")], impute = NA)
#> NULL
```
