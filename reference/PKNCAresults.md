# Generate a PKNCAresults object

This function should not be run directly. The object is created for
summarization.

## Usage

``` r
PKNCAresults(result, data, exclude = NULL, user_options = NULL)
```

## Arguments

- result:

  a data frame with NCA calculation results and groups. Each row is one
  interval and each column is a group name or the name of an NCA
  parameter.

- data:

  The PKNCAdata used to generate the result

- exclude:

  (optional) The name of a column with concentrations to exclude from
  calculations and summarization. If given, the column should have
  values of `NA` or `""` for concentrations to include and non-empty
  text for concentrations to exclude.

- user_options:

  Optional named list of per-analysis options supplied to
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md),
  stored separately from `data$options` so
  [`summary.PKNCAresults()`](https://humanpred.github.io/pknca/reference/summary.PKNCAresults.md)
  can merge them over the current
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md).

## Value

A PKNCAresults object with each of the above within.

## See also

Other PKNCA objects:
[`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md),
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md),
[`PKNCAdose()`](https://humanpred.github.io/pknca/reference/PKNCAdose.md)
