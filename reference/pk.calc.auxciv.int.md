# Calculate AUXC (AUC or AUMC) over an interval for IV bolus dosing with C0 back-extrapolation

Calculate AUXC (AUC or AUMC) over an interval for IV bolus dosing with
C0 back-extrapolation

## Usage

``` r
pk.calc.auxciv.int(
  conc,
  time,
  start,
  end,
  time.dose,
  route = "extravascular",
  duration.dose = 0,
  conc.measured = conc,
  time.measured = time,
  auxc,
  fun_auxcint_last,
  options = list(),
  auc.type = "AUClast",
  lambda.z = NA,
  clast = NA,
  fun_auxcint = NULL,
  auxc_name = "auxc"
)

pk.calc.auciv.int(
  conc,
  time,
  start,
  end,
  time.dose,
  route = "extravascular",
  duration.dose = 0,
  conc.measured = conc,
  time.measured = time,
  auc,
  options = list(),
  auc.type = "AUClast",
  lambda.z = NA,
  clast = NA
)

pk.calc.aumciv.int(
  conc,
  time,
  start,
  end,
  time.dose,
  route = "extravascular",
  duration.dose = 0,
  conc.measured = conc,
  time.measured = time,
  aumc,
  options = list(),
  auc.type = "AUClast",
  lambda.z = NA,
  clast = NA
)
```

## Arguments

- conc, time:

  All concentrations and their times for the group

- start, end:

  The start and end of the interval

- time.dose, route, duration.dose:

  The dose times, routes, and durations for the group (`route` and
  `duration.dose` default to an extravascular dose, as for
  [`pk.calc.aucint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md),
  so a bolus must be given as `"intravascular"` with a duration of zero)

- conc.measured, time.measured:

  The concentrations and times of the group before imputation (the same
  as `conc` and `time` without it), to tell a measured concentration at
  the dose time from an imputed one

- auxc:

  The AUXC over the interval from the AUCint or AUMCint family

- fun_auxcint_last:

  The AUClast-type AUXCint function
  ([`pk.calc.aucint.last()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md)
  or
  [`pk.calc.aumcint.last()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md))
  used for the segment that is replaced when `auc.type` is not
  `"AUCinf"`

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

- auc.type, lambda.z, clast:

  The AUC type of `auxc` and, for `"AUCinf"`, the half-life inputs it
  was calculated with

- fun_auxcint:

  The AUXCint function
  ([`pk.calc.aucint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md)
  or
  [`pk.calc.aumcint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md))
  used for the segment that is replaced when `auc.type` is `"AUCinf"`,
  so that the segment starts from the concentration that `auxc`
  estimated at the start of the interval (with `lambda.z`)

- auxc_name:

  The name of `auxc` in an error message: the argument as the calling
  function names it (`auc` or `aumc`)

- auc:

  The AUC over the interval from the AUCint family

- aumc:

  The AUMC over the interval from the AUMCint family

## Value

The AUXC over the interval with C0 back-extrapolated

## Details

The interval must start at an IV bolus dose. The AUXC over the interval
from the AUCint or AUMCint family (`auxc`) estimates the concentration
at the start of the interval from the profile before the dose (see
[`pk.calc.auxcint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md)),
which is the trough rather than the concentration just after the bolus.
The segment from the start of the interval to the first concentration
after the dose is replaced by the one starting from \\C_0\\, which is
calculated with the methods of
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md)
from the concentrations from the dose time to the end of the interval or
the next dose (with BLQ and missing concentrations handled as the AUCint
handles them). As for
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md)
and `aucivlast`, a nonzero concentration measured at the dose time is
\\C_0\\ when it is above the first concentration after the dose (the
AUXCint then already starts from it and is returned unchanged); at or
below it, it is the trough measured before the dose. A concentration
that imputation put at the dose time is not a measurement of \\C_0\\:
the concentrations measured before imputation (`conc.measured`) are
used.

An interval that starts at an IV infusion has nothing to
back-extrapolate, so the AUXCint is returned unchanged; an interval that
does not start at an IV dose gives `NA`.

Like the AUMCint, the AUMC is weighted by the time since `start`.

## Functions

- `pk.calc.auciv.int()`: Calculate AUC over an interval for IV bolus
  dosing with C0 back-extrapolation

- `pk.calc.aumciv.int()`: Calculate AUMC over an interval for IV bolus
  dosing with C0 back-extrapolation

## See also

Other AUC calculations:
[`pk.calc.auxc()`](https://humanpred.github.io/pknca/reference/pk.calc.auxc.md),
[`pk.calc.auxcint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md),
[`pk.calc.auxciv()`](https://humanpred.github.io/pknca/reference/pk.calc.auxciv.md)

Other AUMC calculations:
[`pk.calc.auxcint()`](https://humanpred.github.io/pknca/reference/pk.calc.auxcint.md),
[`pk.calc.auxciv()`](https://humanpred.github.io/pknca/reference/pk.calc.auxciv.md)
