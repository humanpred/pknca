# Calculate the AUC above a given concentration

The area is calculated between the concentration-time curve and
`conc_above` while the curve is above `conc_above`. The times when the
curve crosses `conc_above` are interpolated using the AUC calculation
method.

## Usage

``` r
pk.calc.aucabove(conc, time, conc_above = NA_real_, ..., options = list())
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- conc_above:

  The concentration threshold to calculate AUC above. Must be finite
  (`Inf`/`-Inf` are not allowed); if `NA`, no AUC is calculated.

- ...:

  Passed to
  [`pk.calc.auxc()`](https://humanpred.github.io/pknca/reference/pk.calc.auxc.md),
  such as `interval`, `method`, and `conc.blq`

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

## Value

The AUC of the concentration above the limit

## Details

Logarithmic interpolation is only used between two positive
concentrations that are not equal. Otherwise, linear interpolation is
used. Negative concentrations signal a
`pknca_warning_negative_concentration` warning during input checking (as
in
[`pk.calc.auc()`](https://humanpred.github.io/pknca/reference/pk.calc.auxc.md)),
unless `check = FALSE` is passed in `...`.
