# Determine the last observed concentration above the limit of quantification (LOQ).

If all concentrations are missing, `NA_real_` is returned. If all
concentrations are zero (below the limit of quantification) or missing,
zero is returned. If Tlast is NA (due to no non-missing above LOQ
measurements), this will return `NA_real_`.

## Usage

``` r
pk.calc.clast.obs(conc, time, check = TRUE, options = list())
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?
  For
  [`pk.calc.tlast()`](https://humanpred.github.io/pknca/reference/pk.calc.tlast.md)
  and `pk.calc.clast.obs()` (not
  [`pk.calc.tfirst()`](https://humanpred.github.io/pknca/reference/pk.calc.tlast.md)),
  this also applies the `conc.blq` and `conc.na` options (see
  [`clean.conc.blq()`](https://humanpred.github.io/pknca/reference/clean.conc.blq.md))
  first; with `check = FALSE`, `conc` must already be cleaned.

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

## Value

The last observed concentration above the LOQ, or `NA` with the reason
in its "exclude" attribute when all concentrations are missing

## Details

A concentration that the `conc.blq` or `conc.na` option replaces with a
number counts as a measurement, as it does for
[`pk.calc.tlast()`](https://humanpred.github.io/pknca/reference/pk.calc.tlast.md),
the AUC, and the half-life.

## See also

Other NCA parameters for concentrations during the intervals:
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md),
[`pk.calc.cav()`](https://humanpred.github.io/pknca/reference/pk.calc.cav.md),
[`pk.calc.ceoi()`](https://humanpred.github.io/pknca/reference/pk.calc.ceoi.md),
[`pk.calc.cmax()`](https://humanpred.github.io/pknca/reference/pk.calc.cmax.md),
[`pk.calc.count_conc()`](https://humanpred.github.io/pknca/reference/pk.calc.count_conc.md),
[`pk.calc.ctrough()`](https://humanpred.github.io/pknca/reference/pk.calc.ctrough.md)
