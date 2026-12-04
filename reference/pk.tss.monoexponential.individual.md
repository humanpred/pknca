# A helper function to estimate individual and single outputs for monoexponential time to steady-state.

This function is not intended to be called directly. Please use
`pk.tss.monoexponential`.

## Usage

``` r
pk.tss.monoexponential.individual(
  data,
  output = c("individual", "single"),
  verbose = FALSE,
  level = 0.95,
  subject_given = TRUE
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

  The confidence level of the intervals

- subject_given:

  Was a subject given? (Without a `subject` column in `data`, this says
  whether the data have one subject or an unknown number.)

## Value

A data frame with one row per treatment (or one row, without treatment)
for `single`, and one row per subject (and treatment) for `individual`,
with columns `tss.monoexponential.single` and/or
`tss.monoexponential.individual`.

## Details

If no model converges, then the `tss.monoexponential.single` and/or
`tss.monoexponential.individual` column will be set to NA.
