# Determine time at or above a set value

Interpolation is performed aligning with `PKNCA.options("auc.method")`,
and concentrations are cleaned with
[`clean.conc.blq()`](https://humanpred.github.io/pknca/reference/clean.conc.blq.md)
(honoring the `conc.blq` and `conc.na` options). Extrapolation outside
of the measured times is not yet implemented. The `method`, `conc.blq`,
and `conc.na` settings may also be passed directly via `...`.

## Usage

``` r
pk.calc.time_above(conc, time, conc_above, ..., options = list(), check = TRUE)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- conc_above:

  The concentration to be above

- ...:

  Extra arguments. Currently used extra arguments are `method`,
  `conc.blq`, and `conc.na`.

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

## Value

the time above the given concentration

## Details

For `'lin up/log down'` and `'lin-log'`, if `clast` is above
`conc_above` and there are concentrations BLQ after that, linear down is
used to extrapolate to the BLQ concentration (equivalent to AUCall).
Logarithmic crossing interpolation is used only when both endpoints of a
segment are strictly positive; otherwise linear interpolation is used.
