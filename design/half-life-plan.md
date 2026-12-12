# Half-life calculation decisions

This document records the half-life decisions and the behaviour that follows from them.

## 1. No half-life point at or before the end of the dose

### Decision and reason

No observation at or before the end of the last dose (`max(time.dose + duration.dose)`) enters a half-life fit.  Up to and including that time, drug is still entering the body, so those points do not belong to the terminal elimination phase.  Route enters the half-life calculation only through this boundary:  the dose time for extravascular and IV bolus dosing (`duration.dose = 0`), and the end of the infusion (`time.dose + duration.dose`) for IV infusions.

### Behaviour

- **Automatic selection.**  When `time.dose` is given and at least one `time.dose + duration.dose` value is non-missing, `pk.calc.half.life()` excludes every observation with `time <= max(time.dose + duration.dose)` before selecting the terminal phase, for both `hl_method = "log-linear"` and `hl_method = "tobit"`.  A dose with a missing `duration.dose` ends no earlier than its dose time, so an unknown infusion duration never moves the boundary before that dose.  An observation exactly at the end of an infusion is excluded even when `allow.tmax.in.half.life = TRUE`.
- **Manual selection.**  When `manually.selected.points = TRUE` and `time.dose` is given, supplying any observation at or before `max(time.dose + duration.dose)` that would otherwise enter the fit raises a classed error (`pknca_error_halflife_manual_before_end_of_dose`) naming the offending times and the end-of-dose time.  Only points that would otherwise enter the fit count:  non-missing time and concentration, and for `hl_method = "log-linear"` a concentration greater than zero (so a predose concentration of zero at the dose time is ignored under log-linear regression, whereas it counts under Tobit regression because BLQ observations enter the Tobit likelihood).  Through `pk.nca()`, manual selection via `include_half.life` surfaces the same error in the chained condition (with `pknca_error_halflife_manual_before_end_of_dose` as the underlying cause).
- **Tmax and Tlast.**  When `tmax` or `tlast` is not supplied to `pk.calc.half.life()`, it is computed from the standard (above-LOQ) observations before the end-of-dose filter is applied.  A direct call to `pk.calc.half.life()` therefore agrees with `pk.nca()`, where `tmax` and `tlast` are calculated on the full interval data:  when peak concentration occurs at the end of an infusion, `tmax` is that end-of-infusion time, and with `allow.tmax.in.half.life = FALSE` all post-infusion points remain eligible for the fit instead of dropping the first post-infusion point as a false Tmax.
