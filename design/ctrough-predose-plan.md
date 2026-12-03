# Ctrough:  the start of the interval when the end is not estimable

Against main 3bd08209.  No code before Bill has read this.  `ctrough` keeps
its meaning, the concentration at the end of the interval; when that is not
estimable in a multiple-dose interval, it falls back to the concentration
at the start of the interval, the predose concentration of the dose that
starts it.  Section 0 records how the decision was reached; sections 1 to 10
state the rule and what it changes; section 11 records Bill's answers to the
last four questions.  Nothing is left open.  The code starts once PR 738
(with `fix/aucint-imputation`) and the PR of `fix/start-predose-window` are
on main (section 10).  Values come from `pk.nca()` and `interp.extrap.conc.dose()` on main
and from prototypes in scripts, not from package code.

## 0. History of the decision

**2026-11-30, the first four answers** (dialog, verbatim):

1. How the rule enters PKNCA:  "C: a new parameter (Recommended)".
2. No sample at the dose time:  "Interpolate or extrapolate the
   concentration using the same rules as aucint".
3. An interval that does not start at a dose:  "NA with a reason
   (Recommended)".
4. The first dose of a regimen and a single dose:  "The measured predose
   value (Recommended)".

**2026-12-01, about 00:50 UTC, the questions of the first version of this
note** (dialog; Bill's answers verbatim):

- Q1, no sample at the dose time and no half-life (verbatim):  "The last
  sample before a dose if it is within 5% of the dosing interval. 5% is
  configurable by an option."
- Q2, the first dose without a sample at its time (with nothing measured
  before the dose the aucint rule gives 0; with a baseline of 0.3 at 2 h
  before, it gives 0.2556 with λz 0.08, or `NA` without a half-life):
  "Baseline as measured (Recommended)", offered as "0 when nothing was
  measured before the first dose; when a baseline sample exists, that
  measured value unchanged (0.3 in the example)".  Superseded in effect:
  under clarification 3 a first dose's interval has no fallback, so this
  value is never reported.
- Q3, imputation (verbatim):  "Follow it, except cmin and conc0
  (Recommended)".
- Q4, a BLQ predose sample (verbatim):  "The BLQ sample is the value
  (Recommended)".
- Q5, `ctrough` in the generated intervals once the new parameter is
  selected there:  "Both parameters (Recommended)" (keep `ctrough` and add
  the new one).  Superseded by clarification 1:  the generated intervals
  stay as they are.
- The name of the new parameter:  "ctrough.predose (Recommended)" (offered
  with `PPTESTCD` `CPREDOSE`, against "cpredose").  Superseded by
  clarification 1:  no new parameter; `ctrough` keeps `CTROUGH`.

**2026-12-01, about 01:10 UTC, the change of mind** (typed, verbatim):  "I've changed my
mind. When ctrough at the end of an interval is not estimable, it should use
the start of the interval if it is multi-dose."

**2026-12-01, three clarifications** (dialog, verbatim):

1. Scope:  "Replace: no new parameter".  `ctrough` keeps its
   end-of-interval meaning and gains the fallback; no `ctrough.predose`; the
   generated intervals stay as they are.
2. What "the start of the interval" is for the fallback:  "The predose value
   as defined today (Recommended)", that is, the answers to Q1, Q3 and Q4
   above and section 9 of the first version (here section 5).
3. What "multi-dose" is:  "A dose before the interval's start
   (Recommended)".

**2026-12-01, about 01:50 UTC, QA to QD of section 11** (dialog, verbatim):

- QA, an interval without a finite end:  "Yes, the fallback applies
  (Recommended)".
- QB, the dosing interval of the 5% window:  "Previous dose to this dose
  (Recommended)".
- QC, the half-life (his own words, not an offered option):  "ctrough
  depends on half-life if it's extrapolated. It can always depend on
  half-life but an NA half-life for an interpolated ctrough is still
  esimtable."
- QD, `start_predose`'s window:  "start_predose reads the option too
  (Recommended)".

## 1. The rule

`ctrough` of an interval is:

1. the concentration at the end of the interval, when it is estimable
   (section 4), exactly as today;
2. otherwise, when the interval starts at a dose and the subject has a dose
   before that one, the start value of section 5, with a method text that
   says so (section 8);
3. otherwise `NA`, with today's reason.

No value of `ctrough` that exists today changes; `NA` becomes a value only in
case 2.

## 2. What `ctrough` does today

`pk.calc.ctrough(conc, time, end)` reads the interval's data after imputation
(`formalsmap = list(end = "time.end")`):  the concentration whose time equals
`end` exactly.  It is registered with `PPTESTCD` `CTROUGH` ("Conc Trough"),
tier `common`, selection for multiple and steady-state dosing (so every
generated multiple-dose interval has it), and no `depends`.  It gives no
`PPANMETH`.  `end_conc_drop` imputation excludes it in
`pknca_interval_table()` (calculated in its own row without imputation),
because dropping the end sample removes what it reports.

On main, for doses at 0, 24 and 48 h and the interval 24-48
(`pk.nca()` with `ctrough`, `ptr`, `aucabove.trough.all` requested):

| End of the interval | `ctrough` today | Reason |
|---|---|---|
| A sample at 48 h | the sample (1.68) | |
| No sample at 48 h (drawn at 47.95 h) | `NA` | "No non-missing concentration at the end of the interval" |
| A missing (`NA`) sample at 48 h | `NA` | the same |
| A sample at 48 h below the LOQ (0) | 0 | (`ptr` is `NA`, "Ctrough is zero") |
| `impute = "end_conc_drop"` on a user interval | `NA` | the same as no sample |
| The 48 h sample excluded by the `exclude` column of `PKNCAconc()` | `NA` | the same as no sample |
| 48-Inf | `NA` | "The interval has no finite end" (and the interval check warns that `ctrough` needs a finite end) |

## 3. The external definitions

As given in the brief, not re-checked here:  CDISC C102394 (`CTROUGH`),
"Concentration at end of a dosing interval, immediately before the next dose
is administered"; EMA, C-tau, the concentration at the end of the dosing
interval; FDA, Cmin,ss.  The fallback keeps `ctrough` the end of the interval
wherever that is measured.  At steady state the predose concentration of the
dose that starts the interval estimates the same quantity; before steady
state the two differ, and the fallback reports the start value only where
the end has none.

## 4. "Not estimable at the end"

Decided from Bill's words and the code; each case is today's `NA` above.

- **No sample at the end time:**  not estimable; the fallback applies.
- **A missing (`NA`) sample at the end:**  not estimable; the fallback
  applies.  (`pk.calc.ctrough()` already treats it as no sample.)
- **The end sample dropped by `end_conc_drop`:**  not estimable; the
  fallback applies.  In the generated intervals `ctrough` is calculated
  without `end_conc_drop`, so it reads the end sample as today and nothing
  changes there; in a user's interval with `end_conc_drop`, `NA` becomes the
  start value.
- **The end sample removed by the `exclude` column:**  not estimable; the
  fallback applies.  The excluded sample is not used for the start value
  either.
- **A sample below the limit of quantification at the end:**  estimable.
  `ctrough` is 0 today, and by Bill's answer to Q4 a BLQ sample is a value,
  so it stays 0 and the fallback does not apply.
- **An interval without a finite end** (the last dose, 48-Inf):  not
  estimable; the fallback applies (QA).  The interval consistency check stops
  counting `ctrough` among the parameters that need a finite end
  (`interval-consistency.R`), so it no longer warns for it.  In the example,
  48-Inf gives 1.68, the sample at 48 h.

Exclusions applied to the results afterwards (`exclude()`, the
`exclude_nca_*()` rules) act on the result as they do today; see section 7
for the half-life rules.

## 5. The start value

The concentration at the time of the dose that starts the interval, before
that dose, from the group's data (as the `aucint.*` family reads it):

1. **A sample at the dose time** is the value, a sample below the LOQ
   included (Q4:  0, not dropped by `conc.blq`'s `middle = "drop"`).  A
   missing (`NA`) sample there is no sample.
2. **Otherwise, with a half-life,** the last sample before the dose
   extrapolated to the dose time with the half-life, as
   `pk.calc.auxcint()` estimates the start of an AUCinf interval:
   `interp.extrap.conc.dose(conc.group, time.group, time.out = start,
   out.after = FALSE, time.dose.group, route.group, duration.dose.group,
   auc.type = "AUCinf", lambda.z = lambda.z, options = options)`.  The
   half-life is the interval's `lambda.z` (the profile after the dose), as
   for `aucint.inf.*`.  It never crosses the dose:  samples after it are not
   used.  A last sample before the dose below the LOQ stays 0.  Prototype
   (true C(24) = 1.47, λz = 0.08):  the predose drawn at 23.95 h gives
   1.4641; with no sample between 12 h and the dose, 1.4665.
3. **Otherwise, without a half-life** (`lambda.z` `NA`, Q1):  the last
   sample before the dose, unchanged, if it is within 5% (the option of
   section 6) of the dosing interval before the dose.  The dosing interval is
   the time from the previous dose to the dose that starts the interval
   (QB), which is always defined when the fallback applies.  Measured back
   from the dose time, so a sample from long before the dose never
   qualifies.  With none in the window, `NA` (section 8).  Doses at 0 and
   24 h:  the window before 24 h is 1.2 h, so a sample at 23 h counts and one
   at 22 h does not.
4. **Imputation (Q3):**  the interval's imputation is followed, except
   `start_cmin` and `start_conc0`:
   - `start_predose` puts the latest predose sample within its window at the
     start time; it is then read as the sample at the dose time (case 1).
   - `start_cmin` and `start_conc0`, and the zero of `start_predose_conc0`,
     would make the start value the imputation itself; under them the start
     value is calculated on the data without imputation (cases 1 to 3).
   - `end_conc_drop` changes only the end (section 4).

   The end value of `ctrough` keeps reading the imputed interval data
   exactly as today.

The start value is used only when the interval starts at a dose
(`start %in% time.dose.group`) and some dose is earlier
(`any(time.dose.group < start)`).  The first dose's interval, an interval
that does not start at a dose, single-dose data, and data without dosing keep
`NA` with today's reason.

## 6. The option for the 5%

- A `PKNCA.options()` entry, so that it can be set for the session or for one
  analysis (`PKNCAdata(options = )`), validated in `.PKNCA.option.check`.
- Name `predose_window`, because both `ctrough` and `start_predose` read it
  (QD) (the newer options use underscores:  `hl_method`,
  `sparse_lambda_z_se`).  A fraction, default 0.05, a single number from 0
  to 1 (0 accepts only a sample at the dose time).  Bill to confirm the name
  if he wants another.
- `ctrough`'s fallback applies it to the time from the previous dose to the
  dose that starts the interval (QB).
- `start_predose` (QD):  its `max_shift` argument, an absolute time, keeps
  winning when given.  When it is not, the default becomes the option times
  the base `start_predose` uses today:  `end - start`, or the time from
  `start` to the last sample for an infinite end.  At the default 0.05 that
  is today's `0.05 * (end - start)`, so no `start_predose` value moves.  The
  two bases differ on purpose:  `start_predose` keeps its own, so that its
  results do not move.

## 7. The half-life:  dependency and exclusions

The start value needs `lambda.z`, which `ctrough` does not depend on today.

- **Dependency (QC).**  Bill:  "ctrough depends on half-life if it's
  extrapolated. It can always depend on half-life but an NA half-life for
  an interpolated ctrough is still esimtable."  Read as:  `ctrough` declares
  `depends = "lambda.z"` for every interval, and a missing half-life makes
  `ctrough` `NA` only when the value would be extrapolated with it.  A value
  measured at the end, measured at the dose time, imputed by
  `start_predose`, or from the window stands with an `NA` half-life.  A
  dependency only where extrapolation happens is not possible:  a
  registered dependency is fixed per parameter, and whether `ctrough`
  extrapolates is known only once it is calculated.  The cost of the fixed
  dependency is in the results:  the generated multiple-dose and
  steady-state intervals request `half.life` already (checked on main), so
  they gain nothing; a user's interval that requests `ctrough` without the
  half-life gains the half-life rows and their warnings, such as too few
  points.  On main, an interval that requests only `ctrough` reports 1 row;
  with `lambda.z` added it reports 13 (`tmax`, `tlast`, `ctrough`,
  `lambda.z`, `r.squared`, `adj.r.squared`, `lambda.z.corrxy`,
  `lambda.z.time.first`, `lambda.z.time.last`, `lambda.z.n.points`,
  `clast.pred`, `half.life`, `span.ratio`).  NEWS names that.
- **Exclusions.**  `pk.nca.interval()` carries the exclusion of an argument
  into the parameter calculated from it, so a `ctrough` given `lambda.z`
  would take the half-life's exclusion ("Too few points for half-life
  calculation ...") even when it is the end sample.  As `aucint.*` does
  (#270), `ctrough` returns `exclude = "DO NOT EXCLUDE"` whenever the
  half-life did not enter its value (the end sample, a sample at the dose
  time, the window), so no existing value is excluded.  When the half-life
  did enter, the method text carries the shared "Extrapolation: half-life"
  (`pknca_extrap_method_prefix`, `pknca_extrap_method_halflife`), so the
  half-life exclusions of `exclude_nca.R` reach it exactly as they reach
  `aucint.inf.*`.

## 8. `PPANMETH` and the reason for `NA`

- The end sample:  no method, as today (the column stays empty, so no
  existing output changes).
- The fallback, one entry per fact, in the form the `aucint.*` family uses:
  - `"Ctrough: start of the interval (no concentration at the end)"`;
  - then one of `"Predose: measured at the dose time"`, `"Predose:
    extrapolated from <t> h with the half-life"` with `"Extrapolation:
    half-life"`, `"Predose: last sample before the dose, <d> h before it"`,
    or `"Predose: imputed (start_predose)"`.
- `NA` where the fallback does not apply (first dose, not at a dose, no dose
  data):  today's reason, unchanged.
- `NA` where the fallback applies but finds nothing:  today's reason
  followed by why, for example "No non-missing concentration at the end of
  the interval; no sample within 5% of the dosing interval before the dose
  and the half-life is NA".

## 9. What moves

Only `NA` results move, to values, and only in case 2 of section 1:

- `ctrough`;
- `ptr` (`cmax/ctrough`), `aucabove.trough.all` (area above `ctrough`), and
  `ctrough.dn` (`ctrough/dose`), which the registry shows are all that read
  `ctrough` (transitively) on main;
- the summary of `ctrough` in `summary()` (counts, means), which includes
  the new values;
- `be_assess()` results on `ctrough` and `ctrough.dn` (Ctau,ss), which gain
  the subjects whose `ctrough` was `NA`;
- any secondary parameter a user builds from `ctrough` (the ratio rules on
  the open secondary-parameter branches).

In the example of section 2, the interval 24-48 with the 48 h sample drawn
at 47.95 h, missing, dropped by `end_conc_drop`, or excluded gives 1.47, the
sample at 24 h, where it gives `NA` today.  In the default results, an end
sample of a generated multiple-dose interval that is off its nominal time,
missing, or excluded now gives the start value; the first interval of a
regimen does not change.  The last interval of a regimen without a finite
end gives the start value too (QA).

Other changes that NEWS names under "Breaking changes", with the 24-48
example of section 2:

- an interval that requests `ctrough` without the half-life now also
  reports the half-life (section 7);
- where the fallback applies and finds nothing, the exclusion text of the
  `NA` is today's reason followed by why (section 8); that is the only case
  whose text changes;
- the interval check no longer warns that `ctrough` needs a finite end.

`pk.tss()` names its own `ctrough.ss` and is not affected.

## 10. What the code needs from other branches

- **`fix/aucint-imputation`** (in PR 738, not merged):  `impute_group_data()`
  in `pk.nca.interval()`, which replaces the group's data within the interval
  by the imputed data.  Following `start_predose` (section 5, case 4) needs
  it, as `aucint.*` does.  It also drops the group's samples before `start`
  when an imputation sets the start value, so excluding `start_cmin` and
  `start_conc0` needs the group's data before imputation as well, or the
  names of the methods applied:  a new source for `ctrough`, because a user's
  interval does not go through `impute_exclusions()`.  In the generated
  intervals, adding `ctrough` to the `start_cmin` and `start_conc0` entries
  of `impute_exclusions()` gives the same result (those methods only add a
  start sample, which the end value never reads, so no existing value
  moves; the generated table gains a row per interval for it).
- **`fix/start-predose-window`** (2ddb913c, no PR yet):  on main,
  `start_predose` measures its window as if every interval started at 0, so
  after the first dose any earlier sample is carried to the start.  Following
  `start_predose` in the fallback gives the right value only with that fix.

The code branch starts from a freshly fetched `origin/main` once both PR 738
and the PR of `fix/start-predose-window` are merged (the planner's
decision; no stacking on unmerged branches).  Before hand-back it gets the
Linux run and the R 4.1 run on picasso.

## 11. Bill's answers to QA to QD (2026-12-01)

The questions as they stood, with the answers (verbatim in section 0) and
where the note now carries them:

- **QA.  An interval without a finite end** (the last dose, 48-Inf;
  today `NA`, "The interval has no finite end").  Options:  the fallback
  applies, or `NA` as today.  Answer:  the fallback applies (section 4).
- **QB.  "The dosing interval" of the 5% window.**  Options:  the time from
  the previous dose to the dose that starts the interval, or the NCA
  interval `end - start`.  Answer:  previous dose to this dose (section 5,
  case 3).
- **QC.  The half-life dependency.**  Options:  `ctrough` depends on
  `lambda.z`, or it uses the half-life only when the interval calculates it
  anyway.  Answer, in his words:  it may always depend on the half-life, and
  a missing half-life matters only for an extrapolated value (section 7).
- **QD.  `start_predose`'s window.**  Options:  unchanged, or its default
  reads the option too.  Answer:  it reads the option too; an explicit
  `max_shift` still wins (section 6).
