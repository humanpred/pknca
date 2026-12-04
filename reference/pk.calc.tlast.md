# Determine time of last observed concentration above the limit of quantification.

`NA` will be returned if all `conc` are `NA` or 0.

## Usage

``` r
pk.calc.tlast(conc, time, check = TRUE, options = list())

pk.calc.tfirst(conc, time, check = TRUE)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?
  For `pk.calc.tlast()` and
  [`pk.calc.clast.obs()`](https://humanpred.github.io/pknca/reference/pk.calc.clast.obs.md)
  (not `pk.calc.tfirst()`), this also applies the `conc.blq` and
  `conc.na` options (see
  [`clean.conc.blq()`](https://humanpred.github.io/pknca/reference/clean.conc.blq.md))
  first; with `check = FALSE`, `conc` must already be cleaned.

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

## Value

The time of the last (`pk.calc.tlast()`) or first (`pk.calc.tfirst()`)
observed concentration measurement, or `NA` with the reason in its
"exclude" attribute when no concentration is above zero

## Details

A concentration that the `conc.blq` or `conc.na` option replaces with a
number counts as a measurement for `pk.calc.tlast()`, as it does for the
AUC and the half-life.

## Functions

- `pk.calc.tfirst()`: Determine the first concentration above the limit
  of quantification.

## See also

Other NCA time parameters:
[`pk.calc.tlag()`](https://humanpred.github.io/pknca/reference/pk.calc.tlag.md),
[`pk.calc.tmax()`](https://humanpred.github.io/pknca/reference/pk.calc.tmax.md),
[`pk.calc.tmin()`](https://humanpred.github.io/pknca/reference/pk.calc.tmin.md)
