# Ctrough as the predose concentration of the dose that starts the interval

Against main 3bd08209.  His rule:  "Predose of the dose that starts the
interval".  Bill answered the four questions of section 8 on 2026-11-30
(section 0).  Sections 1 and 9 to 12 state the rule as it follows from those
answers.  Section 13 lists the points where the answers and the code pull
apart; they are Bill's to decide before any code.  The values in section 4
come from `pk.nca()` on main and from a prototype of the rule in a script,
not from package code.

## 0. Decisions (Bill, 2026-11-30)

1. **How the rule enters PKNCA:**  "C: a new parameter".  `ctrough` and
   `cstart` stay as they are.  The generated multiple-dose and steady-state
   intervals select the new parameter instead of `ctrough`.
2. **No sample at the dose time:**  "Interpolate or extrapolate the
   concentration using the same rules as aucint".  There is no window.
3. **An interval that does not start at a dose:**  `NA` with a reason.
4. **The first dose of a regimen and a single dose:**  the measured predose
   value.

## 1. What the rule says, made exact

For an interval that starts at a dose, the new parameter is the concentration
at the time of that dose, before the dose:

- a sample at the dose time itself is predose (a concentration measured at
  the same time as a dose is taken to be measured before it, as everywhere in
  PKNCA), and it is the value;
- otherwise, the concentration at the dose time is estimated the way
  `pk.calc.aucint()` estimates the concentration at the start of an interval
  that starts at a dose (section 9):  from the measurements before the dose,
  never across it;
- an interval that does not start at a dose gives `NA`, with the reason "the
  interval does not start at a dose";
- the first dose of a regimen and a single dose give the measured predose
  value (section 9.3 and question Q2 for the case with no sample at the dose
  time).

## 2. What PKNCA does today

- **`ctrough`** is `C(t_end)`:  the concentration whose time equals the end of
  the interval exactly, read from the interval's data after imputation
  (`pk.calc.ctrough()`, `formalsmap = list(end = "time.end")`).  No match, or
  a missing value there, is `NA`.  It is registered with `PPTESTCD` `CTROUGH`
  ("Conc Trough"), the description "Trough (end of interval) conc", tier
  `common`, and selection for multiple and steady-state dosing, so every
  generated multiple-dose interval reports it.  `end_conc_drop` imputation
  excludes it in `pknca_interval_table()`, because dropping the end sample
  removes exactly what it reports.
- **`cstart`** is `C(t_start)` on the same terms (`CSTART`, described as "The
  predose concentration").  Because it reads the imputed data, it is the
  shifted predose sample under `start_predose`, the interval's minimum under
  `start_cmin`, and 0 under `start_conc0`.
- **Calculated from `ctrough`:**  `ptr` (`cmax/ctrough`),
  `aucabove.trough.all`, and `ctrough.dn`.  `be_assess()` judges `ctrough`
  like Cmax as Ctau,ss (its documentation cites the EMA modified-release
  guideline, section 6.8.2.2, and Health Canada, section 2.1.1.1).
- Neither gives a `PPANMETH` (the column is empty for both).

## 3. The external definitions

As given in the brief, not re-checked here; they should be confirmed against
the current sources before any code:

- CDISC C102394 (`CTROUGH`):  "Concentration at end of a dosing interval,
  immediately before the next dose is administered".
- EMA:  C-tau, the concentration at the end of the dosing interval.
- FDA:  Cmin,ss.

All three describe the end of the interval, the predose sample of the *next*
dose, which is what `ctrough` is today when a sample sits exactly at the end.
Bill's rule takes the predose sample of the *current* dose.  At steady state
both estimate the same quantity, but for a given interval they are different
samples:  under the rule, the value of 24-48 h is the sample that today is
the `ctrough` of 0-24 h.

## 4. What changes

Doses of 100 at 0, 24 and 48 h; samples at 0, 1, 2, 4, 8, 12, 24, 25, 26, 28,
32, 36, 48, 49, 50, 52, 56, 60 and 72 h, with C(0) = 0, C(24) = 1.2,
C(48) = 1.4 and C(72) = 1.5.  "Today" is `pk.nca()` on main without
imputation; with `start_predose` the `ctrough` column is the same and
`cstart` is as in the last column.  "New parameter" is the rule of sections 1
and 9, before the answers to section 13.

| Interval shape | Interval | `ctrough` today | New parameter | `cstart` today (none / `start_predose`) |
|---|---|---|---|---|
| Samples at both bounds | 24-48 | 1.4 | 1.2 | 1.2 / 1.2 |
| Predose drawn at 23.95 h | 24-48 | 1.4 | 1.2 e^(-0.05 λz) (Q1) | NA / 1.2 |
| Next predose drawn at 47.95 h | 24-48 | NA | 1.2 | 1.2 / 1.2 |
| Last dose, no finite end | 48-Inf | NA | 1.4 | 1.4 / 1.4 |
| Last dose, finite end with no next dose | 48-72 | 1.5 | 1.4 | 1.4 / 1.4 |
| First dose of the regimen | 0-24 | 1.2 | 0 | 0 / 0 |
| Interval spanning two doses | 0-48 | 1.4 | 0 | 0 / 0 |
| Interval not starting at a dose | 12-24 | 1.2 | NA | 2.5 / 2.5 |
| Single dose | 0-24 | 1.2 | 0 | 0 / 0 |
| Single dose, no finite end | 0-Inf | NA | 0 | 0 / 0 |

`ctrough` and `cstart` do not change (decision 1).  What changes is the set of
parameters in the generated intervals (section 12).

## 5. `PPTESTCD` and `PPANMETH`

See sections 10 and 11.

## 6. Backward compatibility

Bill's standing rule is that nothing that works stops working and every moved
value is named.  No value of `ctrough`, `cstart`, `ptr`, `aucabove.trough.all`,
`ctrough.dn`, or `be_assess()` moves.  The generated multiple-dose and
steady-state intervals change their parameters (section 12), and NEWS names
that as a breaking change with an example.

## 7. Options considered

A (redefine `ctrough`), B (make `cstart` follow the rule), and C (a new
parameter).  Bill chose C.

## 8. The questions Bill answered

1. A, B or C?  C.
2. The window:  none; interpolate or extrapolate as aucint does.
3. An interval that does not start at a dose:  `NA` with a reason.
4. The first dose and a single dose:  the measured predose value.

## 9. Answer 2, exactly

### 9.1 The function and its arguments

`pk.calc.auxcint()` (R/aucint.R) estimates a concentration at the start of the
interval with `interp.extrap.conc.dose()` (R/interpolate.conc.R) and
`out.after = FALSE`:  the concentration at the dose time, before the dose.
The new parameter calls the same function with the same arguments, for the
one time `start`:

```r
interp.extrap.conc.dose(
  conc = conc.group, time = time.group, time.out = start, out.after = FALSE,
  time.dose = time.dose.group, route.dose = route.group,
  duration.dose = duration.dose.group,
  auc.type = "AUCinf", lambda.z = lambda.z, options = options
)
```

with `formalsmap` to the group data, as the `aucint.*` registrations have
(`conc = "conc.group"`, `time = "time.group"`, `time.dose =
"time.dose.group"`, and so on), and `depends = "lambda.z"` (Q1).  No `clast`
is given:  `iecd_extrap_value()` extrapolates from the last measurement
before the dose, which is not the Tlast of the whole profile.  Before the
call, as in `pk.calc.auxcint()`, the measurements after the first dose at or
after `end` are dropped, and the measurements go through `clean.conc.blq()`
with the analysis's `conc.blq` and `conc.na` (Q4).

Which rule of `interp.extrap.conc.dose()` applies at `start`, when `start` is
a dose time:

| Data | Rule | Value |
|---|---|---|
| A measurement at `start` | "Observed concentration" | that measurement |
| No measurement at `start`; measurements after the previous dose (or before the first dose, Q2) | "Extrapolation" (`iecd_extrap_value()`) | `extrapolate.conc()` from the last measurement before `start`, back to the dose that started that run of measurements |
| No measurement before `start` at all | "Before all events" | `conc.origin`, 0 by default |
| A dose with no measurement between it and `start` | "Doses with no concentrations between" | `NA`, with the warning of that rule |

Because the dose at `start` is an event, the estimate never interpolates
across it:  a measurement after the dose is not used.

### 9.2 Which aucint rule:  the half-life

`extrapolate.conc()` past the last measurement before the dose depends on
`auc.type`, and the three aucint families differ there.  For the prototype's
profile (C(24) = 1.47 measured; the predose drawn at 23.95 h instead):

| `auc.type` (as in) | Value at 24 h |
|---|---|
| `"AUCinf"` (`aucint.inf.obs`, `aucint.inf.pred`), λz = 0.08 | 1.4641 |
| `"AUCinf"`, λz `NA` | `NA` |
| `"AUClast"` (`aucint.last`) | 0 |
| `"AUCall"` (`aucint.all`) | 0 |

The AUClast and AUCall rules give 0 for any predose sample not drawn exactly
at the dose time, which is not a trough, so the rule here is the one of
`aucint.inf.*`:  `pk.calc.auxcint()` already re-estimates the start of an
AUCinf interval with the half-life for the same reason, as its documentation
says:  an unmeasured trough before the dose that starts the interval lies
past the Tlast of the profile before that dose.  The half-life is the
interval's `lambda.z`, as for `aucint.inf.*`:  the half-life of the profile
after the dose that starts the interval.  With no sample at 24 h at all
(the last one before is at 12 h), the value is 1.4665.

When the half-life is missing, see Q1.

### 9.3 Before the first dose

Answer 4 is the measured predose value.  With a sample at the dose time, the
rule gives it.  Without one, `interp.extrap.conc.dose()` gives:

- with no measurement before the first dose:  `conc.origin`, 0 by default
  ("Before all events");
- with measurements before the first dose (for example a baseline at -2 h of
  0.3):  the last of them extrapolated to the dose time with the half-life of
  the first interval, 0.2556 with λz = 0.08, and `NA` without a half-life.
  That half-life describes the decline after the dose, not the baseline.

Both are Q2.

### 9.4 Imputation and `end_conc_drop`

On main, the `aucint.*` family reads `conc.group`, which no imputation
touches.  Bill's earlier ruling that aucint follows the interval's imputation
and `end_conc_drop` is on the branch `fix/aucint-imputation` (47461af8, not
yet on main):  `pk.nca.interval()` replaces the group's data within the
interval by the imputed interval data (`impute_group_data()`) and keeps the
samples outside the interval.  Following aucint's rules therefore means:

- `start_predose` and `start_predose_conc0` put a value at `start`:  the latest
  predose sample within `start_predose`'s window, carried to `start` (or 0
  for `start_predose_conc0` without one).  The rule then reads that value
  ("Observed concentration"), so the window that answer 2 removed comes back
  through the imputation.
- `start_cmin` puts the interval's minimum at `start` when nothing is
  measured there, and `start_conc0` puts 0.  The value of the new parameter
  would then be the imputation itself.  `impute_exclusions()` exists for
  exactly this case (it excludes `cmin` and `tmin` under `start_cmin`); an
  excluded parameter is calculated in its own row without imputation, not
  dropped.
- `end_conc_drop` drops the measurement at the end of the interval.  The
  value is at the start, and the samples before the start are outside the
  interval and untouched, so `end_conc_drop` does not change it and the new
  parameter needs no exclusion for it.

The generated intervals impute `start_cmin` for multiple dosing and
`start_predose` for steady state, so this decides the default results.  It is
Q3.

## 10. `PPANMETH`

The method attribute, one entry per fact, in the form the `aucint.*` family
uses:

- a measurement at the dose time:  `"Predose: measured at the dose time"`;
- extrapolated:  `"Predose: extrapolated from <time of the last measurement
  before the dose>"` and the shared `"Extrapolation: half-life"`
  (`pknca_extrap_method_prefix` and `pknca_extrap_method_halflife`), so that
  the half-life exclusions of `exclude_nca.R` apply when the half-life was
  used and not when it was not, as for `aucint.*` (#270);
- before the first dose with nothing measured:  `"Predose: none measured
  before the first dose (conc.origin)"` (if Q2 keeps that value);
- taken from an imputed value (if Q3 keeps imputation):  `"Predose: imputed
  (<method>)"`.

## 11. Name and `PPTESTCD` (Bill to confirm)

- Name:  `ctrough.predose`, so that it sorts and searches with `ctrough`, and
  says which trough it is.
- `PPTESTCD` `CPREDOSE`, `PPTEST` "Conc Predose", sponsor-defined.  Whether
  the CDISC PK parameters codelist has a code for the predose concentration of
  the current dose has not been checked; if it has one, that code replaces
  `CPREDOSE`.
- Description:  "Predose conc (at the dose that starts the interval)";
  pretty name "Ctrough,predose"; tier `common`; unit type `conc`; selection
  `dosing = c("multiple", "steady_state")`; concept `trough_conc`, as
  `ctrough`.

## 12. Generated intervals and NEWS

The generated multiple-dose and steady-state intervals select
`ctrough.predose` in place of `ctrough` (decision 1).  For the data of
section 4, `PKNCAdata()` without intervals gives 0-24, 24-48 and 48-72 with
`ctrough` 1.2, 1.4 and 1.5 today; afterwards those intervals have no
`ctrough` row and have `ctrough.predose` 0, 1.2 and 1.4.  `ptr` and
`aucabove.trough.all`, if a generated interval requests them, still compute
`ctrough` as their dependency.  NEWS lists this under "Breaking changes" with
that example (see Q5).

## 13. Questions for Bill

**Q1.  The half-life is missing and no sample is at the dose time.**  The
aucint rule of section 9.2 gives `NA` (the extrapolation needs λz).

- (a) `NA` with the reason "the half-life is NA", as `aucint.inf.*` gives for
  an infinite interval without one;
- (b) the last measurement before the dose, unchanged (a window by another
  name, which answer 2 set aside);
- (c) the AUClast or AUCall rule, 0, as `aucint.last` and `aucint.all` give.

**Q2.  The first dose with no sample at its time.**  Answer 4 says the
measured predose value; the aucint rule gives `conc.origin` (0) with nothing
measured before, and the half-life extrapolation of the last baseline sample
when there is one.

- (a) the aucint rule as it is (0 or the extrapolated baseline);
- (b) `conc.origin` (0) with nothing before, and the last measurement before
  the first dose, not extrapolated, when there is one;
- (c) `NA` with the reason "no predose sample at the first dose".

**Q3.  Imputation.**  Section 9.4.

- (a) follow the interval's imputation as aucint does on
  `fix/aucint-imputation`, with `ctrough.predose` excluded (calculated
  without imputation) under `start_cmin` and `start_conc0`, where the value
  would be the imputation itself.  Under `start_predose` (the steady-state
  default) a sample inside the window is carried to the dose time and read as
  measured; outside the window the value is extrapolated.
- (b) never imputed:  excluded under every `start_*` method, so the value is
  always the rule of section 9 on the measured data.  The steady-state and
  multiple-dose defaults then give the same value.
- (c) follow every imputation, `start_cmin` and `start_conc0` included.

(b) is the one where the value never depends on the imputation and the window
does not come back; (a) is the closest to "the same rules as aucint".

**Q4.  A predose sample below the limit of quantification.**  The aucint rule
cleans the group's data with `conc.blq`, whose default drops a BLQ value in
the middle of the profile (`middle = "drop"`).  A BLQ predose sample at 24 h
is in the middle of the group's data, so it is dropped and the value is
extrapolated from the samples before it (1.4665 in the prototype, where the
sample said 0).  With `middle = "keep"` it is 0.

- (a) the aucint rule:  `conc.blq` of the analysis, as for `aucint.*`;
- (b) a BLQ sample at the dose time is the value (0, or the `conc.blq` value
  for the first point), whatever `middle` says.

A missing (`NA`) sample at the dose time is skipped by `conc.na` the same way
and the value is extrapolated, under both options.

**Q5.  `ctrough` in the generated intervals.**  Decision 1 has the generated
intervals select `ctrough.predose` instead of `ctrough`.  A script that reads
`ctrough` from the default results finds no row afterwards, which the
standing rule ("nothing that works stops working") counts as stopping.

- (a) instead of `ctrough`, as decided, with NEWS naming it;
- (b) both, `ctrough` and `ctrough.predose`, in the generated intervals.

**Base branch for the code.**  If Q3 is (a) or (c), the code needs
`impute_group_data()` from `fix/aucint-imputation`, so it builds on that
branch or waits for it to merge.  If Q3 is (b), it can start from main.
