# Calculate the mean residence time (MRT) for single-dose or multiple-dose data.

Calculate the mean residence time (MRT) for single-dose or multiple-dose
data.

## Usage

``` r
pk.calc.mrt(auc, aumc)

pk.calc.mrt.iv(auc, aumc, duration.dose, dose = NULL, time.dose = NULL)

pk.calc.mrt.md(auctau, aumctau, aucinf, tau, start = NULL, end = NULL)

pk.calc.mrt.md.iv(
  auctau,
  aumctau,
  aucinf,
  tau,
  duration.dose,
  dose = NULL,
  time.dose = NULL,
  start = NULL,
  end = NULL
)
```

## Arguments

- auc:

  the AUC from 0 to infinity or 0 to tau

- aumc:

  the AUMC from 0 to infinity or 0 to tau

- duration.dose:

  The duration of the dose (usually an infusion duration for an IV
  infusion). May be a vector with one value per dose in the interval.

- dose:

  The dose amount(s) in the interval, used to weight the mean input time
  when there is more than one dose. It is required when `duration.dose`
  has more than one value; with a single dose it does not affect the
  result.

- time.dose:

  The time(s) of the dose(s) relative to the start of the interval (the
  same origin as `aumc`). When missing, the dose is assumed to be at the
  interval start (time 0).

- auctau:

  the AUC from time 0 to the end of the dosing interval (tau).

- aumctau:

  the AUMC from time 0 to the end of the dosing interval (tau).

- aucinf:

  the AUC from time 0 to infinity at steady state (i.e. `auctau` plus
  the tail extrapolated after `tau`, not a single-dose AUC).

- tau:

  The dosing interval

- start, end:

  The start and end of the interval, which must be one dosing interval
  apart (`end - start` equal to `tau`). When either is `NULL`, the
  length of the interval is not checked.

## Value

the numeric value of the mean residence time. A result of length one
that is `NA` because of missing or unusable data has the reason in its
"exclude" attribute, which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

The mean residence time. A result of length one that is `NA` because of
missing or unusable data has the reason in its "exclude" attribute,
which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

## Details

mrt is `aumc/auc - MIT` where `MIT` is the mean input time of the dose.
`MIT = 0` for oral administration. For an IV infusion that starts at the
beginning of the interval, `MIT = duration.dose/2`.

When an interval holds more than one dose row (for example, a
variable-rate infusion given as one row per constant-rate segment, or a
bolus plus an infusion), the mean input time is the dose-weighted mean
of the midpoints of the inputs, with times relative to the interval
start (the same origin as the AUMC):
`MIT = sum(dose*(time.dose + duration.dose/2))/sum(dose)`. A bolus
(`duration.dose = 0`) contributes its dose time. The result is a single
value per interval.

`mrt.md` is `aumctau/auctau + tau*(aucinf - auctau)/auctau` and applies
to steady-state multiple dosing with equal intervals (`tau`) under
linear (time-invariant) kinetics. The relation follows from linear
superposition: `aucinf` is the area to infinity at steady state
(`auctau` plus the tail extrapolated after `tau`), not a single-dose
AUC. When PK are linear, this equation recovers the same MRT (and Vss)
from a steady-state dosing interval as from a single-dose profile; it
does not apply when PK are nonlinear. The ratio `aumctau/auctau` on its
own (`mrt.int.last` or `mrt.last` over a dosing interval) leaves out the
drug still in the body at the end of the interval and underestimates MRT
substantially; the `tau*(aucinf - auctau)/auctau` term accounts for it.

Within
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
`tau` is detected from the dose times of the group with
[`find.tau()`](https://humanpred.github.io/pknca/reference/find.tau.md).
When the dosing data hold a single dose (a common steady-state design
where only the profiled dose is recorded), nothing repeats and nothing
can be detected, so give `tau` as a column of the interval specification
instead; a `tau` column always takes precedence over detection. If `tau`
can be neither given nor detected, the parameter is `NA` with a warning.

mrt.ivmd is mrt.md less the mean input time, the same correction that
mrt.iv applies to the single-dose MRT (half of the infusion duration for
a single infusion at the start of the interval). Without it, MRT and
everything derived from it are high by the mean input time.

## Functions

- `pk.calc.mrt.iv()`: MRT for an IV infusion or IV bolus

- `pk.calc.mrt.md()`: MRT for steady-state multiple-dose data with
  linear (time-invariant) kinetics

- `pk.calc.mrt.md.iv()`: MRT for steady-state multiple-dose data with
  linear (time-invariant) kinetics given as an IV infusion or IV bolus
