# Half-life calculation decisions

This document records the half-life decisions and the behaviour that follows from them.

## 1. No half-life point at or before the end of the dose

### Decision and reason

No observation at or before the end of the last dose (`max(time.dose + duration.dose)`) enters a half-life fit.  Up to and including that time, drug is still entering the body, so those points do not belong to the terminal elimination phase.  Route enters the half-life calculation only through this boundary:  the dose time for extravascular and IV bolus dosing (`duration.dose = 0`), and the end of the infusion (`time.dose + duration.dose`) for IV infusions.

### Behaviour

- **Automatic selection.**  When `time.dose` is given and at least one `time.dose + duration.dose` value is non-missing, `pk.calc.half.life()` excludes every observation with `time <= max(time.dose + duration.dose)` before selecting the terminal phase, for both `hl_method = "log-linear"` and `hl_method = "tobit"`.  A dose with a missing `duration.dose` ends no earlier than its dose time, so an unknown infusion duration never moves the boundary before that dose.  An observation exactly at the end of an infusion is excluded even when `allow.tmax.in.half.life = TRUE`.
- **Manual selection.**  When `manually.selected.points = TRUE` and `time.dose` is given, supplying any observation at or before `max(time.dose + duration.dose)` that would otherwise enter the fit raises a classed error (`pknca_error_halflife_manual_before_end_of_dose`) naming the offending times and the end-of-dose time.  Only points that would otherwise enter the fit count:  non-missing time and concentration, and for `hl_method = "log-linear"` a concentration greater than zero (so a predose concentration of zero at the dose time is ignored under log-linear regression, whereas it counts under Tobit regression because BLQ observations enter the Tobit likelihood).  Through `pk.nca()`, manual selection via `include_half.life` surfaces the same error in the chained condition (with `pknca_error_halflife_manual_before_end_of_dose` as the underlying cause).
- **Tmax and Tlast.**  When `tmax` or `tlast` is not supplied to `pk.calc.half.life()`, it is computed from the standard (above-LOQ) observations before the end-of-dose filter is applied.  A direct call to `pk.calc.half.life()` therefore agrees with `pk.nca()`, where `tmax` and `tlast` are calculated on the full interval data:  when peak concentration occurs at the end of an infusion, `tmax` is that end-of-infusion time, and with `allow.tmax.in.half.life = FALSE` all post-infusion points remain eligible for the fit instead of dropping the first post-infusion point as a false Tmax.

## 2. The route enters through the earliest time

### Decision and reason

The dosing route enters the half-life calculation only through the earliest time a point may have—the end-of-dose boundary `max(time.dose + duration.dose)` from Section 1.  `pk.calc.half.life()` takes no `route` argument, and `allow.tmax.in.half.life` stays route-independent.

The three dosing routes map onto this boundary through `time.dose` and `duration.dose`, which `PKNCAdose()` always populates and `pk.nca()` passes to `pk.calc.half.life()` for every interval:

- **Extravascular dosing.**  `duration.dose` is `0`, so the boundary is the time of the last dose in the interval (`max(time.dose)`).
- **IV bolus.**  `duration.dose` is `0`, so the boundary is the time of the last dose in the interval (`max(time.dose)`).  An intravascular dose given with neither `duration` nor `rate` is a bolus:  `PKNCAdose()` sets its duration to 0.
- **IV infusion.**  `duration.dose` is the infusion duration (supplied via `duration` or derived from `dose / rate`), so the boundary is the end of the last infusion in the interval (`max(time.dose + duration.dose)`).

`allow.tmax.in.half.life` stays route-independent because the two filters serve separate purposes.  The end-of-dose filter excludes observations taken while drug is still entering the body, which cannot belong to the terminal elimination phase.  `allow.tmax.in.half.life` controls whether the observed peak concentration *after* dosing may enter the terminal regression (for example, after an oral dose where absorption slows near Tmax, or after an IV bolus when the first post-dose sample is the observed Cmax).  Keeping the two rules separate avoids route-specific overrides of `allow.tmax.in.half.life` while guaranteeing that no point at or before the end of dosing enters the fit even when `allow.tmax.in.half.life = TRUE`.

### Behaviour

- **Argument flow through `pk.nca()`.**  `PKNCAdose()` sets `duration = 0` by default for extravascular and IV bolus dosing and computes `duration` from `duration` or `dose / rate` for IV infusions.  `pk.nca.intervals()` selects all doses in `[start, end)` (`include_end = FALSE`), `pk.nca.interval()` shifts `time.dose` relative to `interval$start` and passes both `time.dose` and `duration.dose` to `pk.calc.half.life()`, and `filter_hl_after_dose()` removes all points with `time <= max(time.dose + duration.dose)`.
- **Multiple doses in an interval.**  When an interval contains more than one dose, `max(time.dose + duration.dose)` takes the latest end-of-dose time in that interval, so only observations strictly after the end of the last dose enter the half-life fit.
- **No `route` argument.**  `pk.calc.half.life()` receives `time.dose` and `duration.dose` without a `route` argument; the end-of-dose filter and the Tmax filter (`allow.tmax.in.half.life`) act independently in sequence.

## 3. Half-life summary statistics

### Decision and reason

Terminal half-life (`half.life`) is summarized with the arithmetic mean and standard deviation (`business.mean` and `business.sd`), while the terminal elimination rate constant (`lambda.z`) and effective half-life parameters (`thalf.eff.*`) use the geometric mean and geometric coefficient of variation (`business.geomean` and `business.geocv`).  This choice is deliberate (maintainer decision) and is not changed to match `lambda.z` or `thalf.eff.*`.  Callers who want a different summary for `half.life` can override it in their session with `PKNCA.set.summary()`.

### Behaviour

- **`half.life` default summary.**  `PKNCA.set.summary()` in `R/half.life.R` registers `half.life` with `description = "arithmetic mean and standard deviation"`, `point = business.mean`, and `spread = business.sd`.
- **Related parameters.**  `lambda.z` (in `R/half.life.R`) and all `thalf.eff.*` parameters (in `R/pk.calc.simple.R`) remain registered with `description = "geometric mean and geometric coefficient of variation"`, `point = business.geomean`, and `spread = business.geocv`.
- **Regression guard.**  `tests/testthat/test-half.life.R` pins the `description`, `point`, and `spread` summary settings for `half.life` (and `lambda.z`) so that any accidental change fails the test suite.
