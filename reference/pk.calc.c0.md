# Estimate the concentration at dosing time for an IV bolus dose.

Estimate the concentration at dosing time for an IV bolus dose.

## Usage

``` r
pk.calc.c0(
  conc,
  time,
  time.dose = 0,
  method = c("c0_above_c1", "logslope", "c1", "cmin", "set0"),
  check = TRUE,
  options = list()
)

pk.calc.c0.method.logslope(conc, time, time.dose = 0, check = TRUE)

pk.calc.c0.method.c0(conc, time, time.dose = 0, check = TRUE)

pk.calc.c0.method.c0_above_c1(conc, time, time.dose = 0, check = TRUE)

pk.calc.c0.method.c1(conc, time, time.dose = 0, check = TRUE)

pk.calc.c0.method.set0(conc, time, time.dose = 0, check = TRUE)

pk.calc.c0.method.cmin(conc, time, time.dose = 0, check = TRUE)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- time.dose:

  The time when dosing occurred

- method:

  The order of methods to test (see details)

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

## Value

The estimated concentration at time 0. With more than one `time.dose`
(more than one dose in the interval), `NA` with the reason in its
"exclude" attribute: define one interval per dose.

## Details

Methods available for interpolation are below, and each has its own
specific function.

- `c0_above_c1`:

  If the observed `conc` at `time.dose` is nonzero and above the first
  concentration measured after `time.dose`, return that. One at or below
  it is a trough measured before the dose (as at steady state when the
  predose sample is recorded at the dose time), not the concentration
  after the bolus. This method should usually be used first for IV bolus
  data in case nominal time zero is measured.

- `c0`:

  If the observed `conc` at `time.dose` is nonzero, return that,
  whatever the concentrations after it. It is not in the default order.

- `logslope`:

  Compute the semilog line between the first two measured times, and use
  that line to extrapolate backward to `time.dose`

- `c1`:

  Use the first point after `time.dose`

- `cmin`:

  Set c0 to cmin during the interval. This method should usually be used
  for multiple-dose oral data and IV infusion data.

- `set0`:

  Set c0 to zero (regardless of any other data). This method should
  usually be used first for single-dose oral data.

The methods see the concentrations after the BLQ and missing-value rules
(`conc.blq` and `conc.na` of
[`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md),
applied with
[`clean.conc.blq()`](https://humanpred.github.io/pknca/reference/clean.conc.blq.md)),
as the AUCs do: a BLQ value just after the dose is dropped by the
default rules rather than taken as the concentration after the bolus.

With the default `method` and no measured concentration (every `conc` is
`NA`), the result is `NA`: the other methods need a measurement, and
`set0` is not used to make up a C0. Giving `method` explicitly with
`set0` in it returns 0 in that case.

## Functions

- `pk.calc.c0.method.logslope()`: Semilog regress the first and second
  points after time.dose. This method will return `NA` if the second
  `conc` after `time.dose` is less than or equal to 0 or greater than or
  equal to the first.

- `pk.calc.c0.method.c0()`: Use `C0` = `conc[time %in% time.dose]` if it
  is nonzero.

- `pk.calc.c0.method.c0_above_c1()`: Use `C0` =
  `conc[time %in% time.dose]` if it is nonzero and above the first
  concentration measured after `time.dose`.

- `pk.calc.c0.method.c1()`: Use `C0` = `C1`.

- `pk.calc.c0.method.set0()`: Use `C0` = 0 (typically used for single
  dose oral and IV infusion)

- `pk.calc.c0.method.cmin()`: Use `C0` = Cmin (typically used for
  multiple dose oral and IV infusion but not IV bolus)

## See also

Other NCA parameters for concentrations during the intervals:
[`pk.calc.cav()`](https://humanpred.github.io/pknca/reference/pk.calc.cav.md),
[`pk.calc.ceoi()`](https://humanpred.github.io/pknca/reference/pk.calc.ceoi.md),
[`pk.calc.clast.obs()`](https://humanpred.github.io/pknca/reference/pk.calc.clast.obs.md),
[`pk.calc.cmax()`](https://humanpred.github.io/pknca/reference/pk.calc.cmax.md),
[`pk.calc.count_conc()`](https://humanpred.github.io/pknca/reference/pk.calc.count_conc.md),
[`pk.calc.ctrough()`](https://humanpred.github.io/pknca/reference/pk.calc.ctrough.md)
