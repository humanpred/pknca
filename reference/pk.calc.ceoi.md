# Determine the concentration at the end of infusion

Determine the concentration at the end of infusion

## Usage

``` r
pk.calc.ceoi(conc, time, duration.dose = NA, check = TRUE)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- duration.dose:

  The duration for the dosing administration (typically from IV
  infusion). Only one dose row is supported within an interval, and the
  duration must be non-negative (zero for a bolus) or `NA`.

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

## Value

The concentration at the end of the infusion, `NA` if `duration.dose` is
`NA`, or `NA` if all `time != duration.dose` or that concentration is
missing; an `NA` has the reason in its "exclude" attribute

## Details

An interval with more than one dose row gives an error (class
`pknca_error_ceoi_multiple_doses`); use a separate interval for each
infusion.

## See also

Other NCA parameters for concentrations during the intervals:
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md),
[`pk.calc.cav()`](https://humanpred.github.io/pknca/reference/pk.calc.cav.md),
[`pk.calc.clast.obs()`](https://humanpred.github.io/pknca/reference/pk.calc.clast.obs.md),
[`pk.calc.cmax()`](https://humanpred.github.io/pknca/reference/pk.calc.cmax.md),
[`pk.calc.count_conc()`](https://humanpred.github.io/pknca/reference/pk.calc.count_conc.md),
[`pk.calc.ctrough()`](https://humanpred.github.io/pknca/reference/pk.calc.ctrough.md)
