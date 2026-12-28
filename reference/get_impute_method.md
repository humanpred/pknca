# Get the imputation methods for the intervals

`get_impute_method()` is the rule
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md) uses
to find the imputation methods for each interval, from the `intervals`
data.frame and the `impute` argument of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md).
For each row of `intervals`, it resolves the imputation in this order:

## Usage

``` r
get_impute_method(intervals, impute)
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

A character vector of imputation specifications with one element per row
of `intervals` (`NA_character_` for rows with no imputation). A column
that is not character is an error, except that a column of only `NA`
(which is logical when made with `NA`) is treated as empty and falls
back to `impute` or `NA_character_`.

## Details

1.  Read the intervals imputation column (see
    [`get_impute_column()`](https://humanpred.github.io/pknca/reference/get_impute_column.md)):
    the column named by `impute` when `impute` is non-empty and matches
    a column name in `intervals`, otherwise the `"impute"` column if
    `intervals` has one. When that column's value for the row is neither
    `NA` nor `""`, use it.

2.  Otherwise, when `impute` is a method string (not a column name in
    `intervals`, and neither `NA` nor `""`), fall back to `impute`.

3.  Otherwise (both the column, if present, and the argument are `NA` or
    `""`), no imputation (`NA_character_`).

`get_impute_method()` only reads the specification. It does not check
that the methods exist;
[`assert_impute_method()`](https://humanpred.github.io/pknca/reference/assert_impute_method.md)
does.
[`get_impute_column()`](https://humanpred.github.io/pknca/reference/get_impute_column.md)
gives the name of the column (if any) read in step 1.

## See also

Other Imputation:
[`PKNCA_impute_fun_list()`](https://humanpred.github.io/pknca/reference/PKNCA_impute_fun_list.md),
[`PKNCA_impute_method`](https://humanpred.github.io/pknca/reference/PKNCA_impute_method.md),
[`assert_impute_method()`](https://humanpred.github.io/pknca/reference/assert_impute_method.md),
[`get_impute_column()`](https://humanpred.github.io/pknca/reference/get_impute_column.md),
[`pknca_impute_methods()`](https://humanpred.github.io/pknca/reference/pknca_impute_methods.md)

## Examples

``` r
intervals <- data.frame(
  start = c(0, 24, 48),
  end = c(24, 48, 72),
  impute = c("start_conc0", NA, "")
)
# Column values win; NA and "" rows fall back to the method argument
get_impute_method(intervals, impute = "start_predose")
#> [1] "start_conc0"   "start_predose" "start_predose"
# NA or "" argument uses the "impute" column (empty rows get no imputation)
get_impute_method(intervals, impute = NA)
#> [1] "start_conc0" NA            NA           
get_impute_method(intervals, impute = "")
#> [1] "start_conc0" NA            NA           
# Naming a column selects that column with no method fallback
intervals$my_impute <- c("start_cmin", NA, "")
get_impute_method(intervals, impute = "my_impute")
#> [1] "start_cmin" NA           NA          
# Without an "impute" column, the method applies to every row (or NA)
get_impute_method(intervals[, c("start", "end")], impute = "start_predose")
#> [1] "start_predose" "start_predose" "start_predose"
get_impute_method(intervals[, c("start", "end")], impute = NA)
#> [1] NA NA NA
```
