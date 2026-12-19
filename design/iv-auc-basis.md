# IV bolus AUC basis and C0 decisions

This document records the decisions on back-extrapolated IV bolus parameters
and the behaviour that follows from them.

## 1. c0 is never imputed

### Decision and reason

`c0` is never calculated from imputed concentrations, regardless of the dosing
pattern, the imputation method, or how the interval specification was built.

For an IV bolus dose, `c0` represents the instantaneous concentration at the
dose time immediately after injection, estimated by back-extrapolating the
post-dose samples (or taking an actual nonzero post-bolus measurement at the
dose time).  An interval's start imputation rule supplies the pre-dose or
baseline concentration needed to integrate an area from the start of the
interval—the carried-forward predose trough (`start_predose`), the interval
minimum (`start_cmin`), or zero (`start_conc0`).  None of those imputed start
points is an observation of the post-bolus concentration `c0`.  Passing an
imputed start point into `pk.calc.c0()` lets its methods that read the
concentration at the dose time (`c0_above_c1`, or `c0` when named) return the
imputed trough or minimum instead of back-extrapolating from the
post-dose samples, corrupting `c0` and every IV bolus parameter that depends
on it (`auciv*`, `aumciv*`, `cl.iv.*`, `vz.iv.*`, `mrt.iv.*`, `vss.iv.*`).

### A concentration measured at the dose time

A nonzero concentration measured at the dose time is `c0` only when it is
above the first concentration after the dose (the `"c0_above_c1"` method of
`pk.calc.c0()`, first in its default order).  At or below it, it is a trough
measured before the dose, as when a steady-state predose sample is recorded at
the dose time, and `c0` is back-extrapolated.  After an IV bolus the
concentration rises above the trough, so a value at the dose time that is not
above the next one cannot be the concentration just after the bolus.  The
interval forms (`aucivint.*`, `aumcivint.*`) calculate their C0 with
`pk.calc.c0()` in the same way, so they agree with `c0`.

### Behaviour

- **Interval builder (`pknca_interval_table()`).**  `impute_exclusions_method()`
  excludes `c0` from every imputation method and every dosing pattern
  (`single`, `first_dose`, `multiple`, `steady_state`), for both dense and
  sparse tables.  Whenever the interval carries any imputation, `c0` is placed
  on its own row with `impute = NA_character_`.
- **Run-time guard (`pk.nca.interval()`).**  Even when an interval row requests
  `c0` (directly, as a dependency of `auciv*`/`aumciv*`, or as a dependency of
  a secondary parameter such as `ratio.c0` or `mr.c0`) alongside an imputation
  supplied by `PKNCAdata(impute = ...)`, `interval_add_impute()`, or a
  hand-written `impute` column, `pk.nca.interval()` evaluates `c0` and any
  parameter that depends on `c0` alone (`c0_only_params()`) from the unimputed
  data sources and omits the `"Imputation: ..."` prefix from their `PPANMETH`.
  Parameters that combine `c0` with an imputed AUC (such as `aucivlast`, which
  depends on both `auclast` and `c0`) receive the unimputed `c0` alongside the
  imputed `auclast` and imputed `conc`/`time`, so `pk.calc.auxciv()` replaces
  the imputed initial segment with the segment starting from the back-extrapolated
  `c0`.
- **Interval AUCs with C0 back-extrapolated (`aucivint.*`, `aumcivint.*`).**
  They calculate C0 themselves, from the group's data, and combine it with the
  imputed interval AUC.  `pk.calc.auxciv.int()` calculates C0 with
  `pk.calc.c0()` from the group's concentrations before imputation (the
  `"conc.group.measured"` and `"time.group.measured"` sources), from the start
  to the end of the interval or the next dose, as `c0` is calculated:  a
  nonzero concentration measured at the start is C0 when it is above the next
  one, and C0 is back-extrapolated otherwise.  The segment
  of the imputed AUC that C0 replaces is still taken from the imputed data, so
  that the two cancel.
- **Unimputed intervals.**  When an interval has no imputation, `c0` is
  calculated directly from the interval's data; a nonzero concentration
  measured at the dose time is returned by `pk.calc.c0()` when it is above the
  next one (see "A concentration measured at the dose time" above).
