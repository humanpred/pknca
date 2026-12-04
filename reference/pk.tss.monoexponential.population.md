# A helper function to estimate population and popind outputs for monoexponential time to steady-state.

This function is not intended to be called directly. Please use
`pk.tss.monoexponential`.

## Usage

``` r
pk.tss.monoexponential.population(
  data,
  output = c("population", "popind"),
  verbose = FALSE,
  level = 0.95
)
```

## Arguments

- data:

  a data frame as prepared by
  [`pk.tss.data.prep()`](https://humanpred.github.io/pknca/reference/pk.tss.data.prep.md).
  It must contain at least columns for `subject`, `time`, `conc`, and
  `tss.constant`.

- output:

  a character vector requesting the output types.

- verbose:

  Show verbose output.

- level:

  The confidence level of the interval of the population Tss

## Value

A data frame with one row per subject (and treatment, when the data have
more than one), with columns `subject`, `treatment` (when the data have
it), and `tss.monoexponential.population` and/or
`tss.monoexponential.popind`. When the selected model has a Tss by
treatment, `tss.monoexponential.population` is the Tss of the row's
treatment.

## Details

If no model converges, then the `tss.monoexponential.population` column
will be set to NA. If the best model does not include a random effect
for subject on Tss then the `tss.monoexponential.popind` column of the
output will be set to NA.
