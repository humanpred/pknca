# Interpolate concentrations between measurements or extrapolate concentrations after the last measurement.

`interpolate.conc()` and `extrapolate.conc()` returns an interpolated
(or extrapolated) concentration. `interp.extrap.conc()` will choose
whether interpolation or extrapolation is required and will also operate
on many concentrations. These will typically be used to estimate the
concentration between two measured concentrations or after the last
measured concentration. Of note, these functions will not extrapolate
prior to the first point.

## Usage

``` r
interp.extrap.conc(
  conc,
  time,
  time.out,
  lambda.z = NA,
  clast,
  options = list(),
  method = NULL,
  auc.type = "AUCinf",
  interp.method,
  extrap.method,
  ...,
  conc.blq = NULL,
  conc.na = NULL,
  check = TRUE
)

interpolate.conc(
  conc,
  time,
  time.out,
  options = list(),
  method = NULL,
  interp.method,
  conc.blq = NULL,
  conc.na = NULL,
  conc.origin = 0,
  ...,
  check = TRUE
)

extrapolate.conc(
  conc,
  time,
  time.out,
  lambda.z = NA,
  clast,
  auc.type = "AUCinf",
  extrap.method,
  options = list(),
  conc.na = NULL,
  conc.blq = NULL,
  ...,
  check = TRUE
)

interp.extrap.conc.dose(
  conc,
  time,
  time.dose,
  route.dose = "extravascular",
  duration.dose = NA,
  time.out,
  out.after = FALSE,
  options = list(),
  conc.blq = NULL,
  conc.na = NULL,
  ...,
  check = TRUE
)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- time.out:

  Time when interpolation is requested (vector for
  `interp.extrap.conc()`, scalar otherwise)

- lambda.z:

  The elimination rate (in units of inverse time) for extrapolation

- clast:

  The last observed concentration above the limit of quantification. If
  not given, `clast` is calculated from
  [`pk.calc.clast.obs()`](https://humanpred.github.io/pknca/reference/pk.calc.clast.obs.md)
  after `conc.blq` and `conc.na` are applied

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

- method:

  The method for integration (one of 'lin up/log down', 'lin-log', or
  'linear')

- auc.type:

  The type of AUC to compute. Choices are 'AUCinf', 'AUClast', and
  'AUCall'.

- interp.method, extrap.method:

  deprecated in favor of method and auc.type

- ...:

  Additional arguments passed to `interpolate.conc()` or
  `extrapolate.conc()`.

- conc.blq:

  How to handle a BLQ value that is between above LOQ values? See
  details for description.

- conc.na:

  How to handle NA concentrations. (See
  [`clean.conc.na()`](https://humanpred.github.io/pknca/reference/clean.conc.na.md))

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

- conc.origin:

  The concentration before the first measurement. `conc.origin` is
  typically used to set predose values to zero (default), set a predose
  concentration for endogenous compounds, or set predose concentrations
  to `NA` if otherwise unknown.

- time.dose:

  Time of the dose

- route.dose:

  What is the route of administration ("intravascular" or
  "extravascular"). See the details for how this parameter is used.

- duration.dose:

  What is the duration of administration? See the details for how this
  parameter is used.

- out.after:

  Should interpolation occur from the data before (`FALSE`) or after
  (`TRUE`) the interpolated point? See the details for how this
  parameter is used. It only has a meaningful effect at the instant of
  an IV bolus dose.

## Value

The interpolated or extrapolated concentration value as a scalar double
(or vector for `interp.extrap.conc()`).

## Details

An `NA` value for the `lambda.z` parameter will prevent extrapolation.

For `"lin up/log down"` and `"lin-log"`, logarithmic interpolation is
used only when both endpoints of a segment are strictly positive and
distinct; otherwise linear interpolation is used.

- auc.type:

  'AUCinf'

  :   Use lambda.z to extrapolate beyond the last point with the
      half-life.

  'AUCall'

  :   Between the last concentration above the limit of quantification
      (Clast) and the first concentration below it, the concentration is
      interpolated linearly from Clast to 0 (the triangle that AUCall
      adds to AUClast). Everywhere else after Clast, including when no
      concentration below the limit follows it, it is 0, as for
      'AUClast'; `lambda.z` is not used. Missing concentrations are
      handled by `conc.na` first.

  'AUClast'

  :   Extrapolates all points after the last above the limit of
      quantification as 0.

`duration.dose` and `out.after` are ignored if
`route.dose == "extravascular"`. `out.after` is used only for an IV
bolus (`route.dose == "intravascular"` and `duration.dose == 0`), so it
is ignored for an infusion and when `duration.dose` is `NA`.

`route.dose` and `duration.dose` affect how interpolation/extrapolation
of the concentration occurs at the time of dosing. If
`route.dose == "intravascular"` and `duration.dose == 0` then
extrapolation occurs for an IV bolus using
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md)
with the data after dosing. Otherwise (either
`route.dose == "extravascular"` or `duration.dose > 0`), extrapolation
occurs using the concentrations before dosing and estimating the
half-life (or more precisely, estimating `lambda.z`). Finally,
`out.after` can change the direction of interpolation in cases with
`route.dose == "intravascular"` and `duration.dose == 0`. When
`out.after` is `FALSE`, interpolation occurs only with data before the
dose (as is the case for `route.dose == "extravascular"`), and when
`out.after` is `TRUE`, interpolation occurs from the data after dosing.

## Functions

- `interpolate.conc()`: Interpolate concentrations through Tlast
  (inclusive)

- `extrapolate.conc()`: Extrapolate concentrations after Tlast

- `interp.extrap.conc.dose()`: Interpolate and extrapolate
  concentrations without interpolating or extrapolating beyond doses.

## See also

[`pk.calc.clast.obs()`](https://humanpred.github.io/pknca/reference/pk.calc.clast.obs.md),
[`pk.calc.half.life()`](https://humanpred.github.io/pknca/reference/pk.calc.half.life.md),
[`pk.calc.c0()`](https://humanpred.github.io/pknca/reference/pk.calc.c0.md)
