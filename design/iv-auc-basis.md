# IV AUC basis and C0 decisions

This document records the decisions on back-extrapolated IV parameters, the
unified dosing rule for `auciv*`/`aumciv*`, and the behaviour that follows
from them.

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
imputed trough or minimum instead of back-extrapolating from the post-dose
samples, corrupting `c0` and every parameter calculated from it.

### A concentration measured at the dose time

A nonzero concentration measured at the dose time is `c0` only when it is
above the first concentration after the dose (the `"c0_above_c1"` method of
`pk.calc.c0()`, first in its default order).  At or below it, it is a trough
measured before the dose, as when a steady-state predose sample is recorded at
the dose time, and `c0` is back-extrapolated.  After an IV bolus the
concentration rises above the trough, so a value at the dose time that is not
above the next one cannot be the concentration just after the bolus.  The IV
AUCs and AUMCs (`auciv*`, `aumciv*`, `aucivint.*`, `aumcivint.*`) calculate
each bolus `C0` with `pk.calc.c0()` in the same way from the unimputed group
concentrations, so they agree with `c0`.

### Behaviour

- **Interval builder (`pknca_interval_table()`).**  `impute_exclusions_method()`
  excludes every parameter in `c0_only_params()` (`c0`, `ratio.c0`, `mr.c0`,
  and any user-registered parameter that depends on `c0` alone) from every
  imputation method and every dosing pattern (`single`, `first_dose`,
  `multiple`, `steady_state`), for both dense and sparse tables.  Whenever the
  interval carries any imputation, those parameters are placed on an unimputed
  row with `impute = NA_character_`, while the IV AUCs (`auciv*`, `aumciv*`,
  `aucivint.*`, `aumcivint.*`) and parameters built on them stay on the imputed
  row because they read the unimputed concentrations (`conc.group.measured`,
  `time.group.measured`) directly to estimate `C0`.
- **Run-time guard (`pk.nca.interval()`).**  Even when an interval row requests
  `c0` (directly, or as a dependency of a secondary parameter such as
  `ratio.c0` or `mr.c0`) alongside an imputation supplied by
  `PKNCAdata(impute = ...)`, `interval_add_impute()`, or a hand-written
  `impute` column, `pk.nca.interval()` evaluates `c0` and any parameter that
  depends on `c0` alone (`c0_only_params()`) from the unimputed data sources
  and omits the `"Imputation: ..."` prefix from their `PPANMETH`.
- **Percent back-extrapolated (`aucivpbext.*`).**  `aucivpbext.*` stays on the
  imputed row alongside the IV AUCs: placing it on an unimputed row would
  evaluate its plain-AUC dependency (`auclast`, `aucinf.*`) without imputation
  and emit `pknca_warning_auc_before_first` on every default IV bolus run
  without a `t = 0` sample.  `aucivpbext.*` receives the unimputed group
  concentrations and times (`conc.group.measured`, `time.group.measured`) and
  the group dosing arguments (`time.dose.group`, `route.group`,
  `duration.dose.group`, plus `start` and `end`), while `pk.nca.interval()`
  also supplies `source_map_unimputed` to any parameter registered with
  `FUN = "pk.calc.auciv_pbext"` (via `params_by_fun()`) so custom parameters
  without a `formalsmap` remain guarded.  In dosing mode,
  `pk.calc.auciv_pbext()` classifies doses via `auxciv_classify_doses()`:
  doses for which the IV AUC is `NA` return `NA` with that reason; intervals
  with no IV bolus (infusions only) return `0` when `auciv` is calculated (or
  `NA` with `auciv`'s reason otherwise); a single IV bolus at `start` tests
  the unimputed data at `start` (returning `NA` with `"Percent
  back-extrapolated requires a measured concentration at time 0"` when none
  was measured there, even when an imputation added a start point) and
  computes `100 * (1 - auc / auciv)`; and any other dosing (multiple doses
  with a bolus, or a bolus after `start`) returns `NA` with `"The percent
  back-extrapolated is calculated only for a single IV bolus at the start of
  the interval"`.
- **Unimputed intervals.**  When an interval has no imputation, `c0` is
  calculated directly from the interval's data; a nonzero concentration
  measured at the dose time is returned by `pk.calc.c0()` when it is above the
  next one (see "A concentration measured at the dose time" above).

## 2. One rule for the IV AUCs, and no route exceptions

### Decision and reason

All IV AUC and AUMC parameters (`aucivlast`, `aucivall`, `aucivinf.obs`,
`aucivinf.pred`, `aucivint.*`, and the matching `aumciv*` and `aumcivint.*`)
follow one shared dosing-aware rule (`auxciv_run_dosing()` in `R/auciv.R`, and
the matching rule in `sparse_auxciv_result()` / `sparse_auxc_obs()` for sparse
PK):

- **IV bolus:** back-extrapolate to `C0` from the unimputed concentrations
  between the bolus and the next dose or interval end.  Single-bolus results
  match `pk.calc.c0()`.
- **IV infusion:** nothing to back-extrapolate; the result is the plain AUC or
  AUMC.  Without a sample at the start of the infusion, the start concentration
  follows the same interpolation/extrapolation rule as `aucivint.*` (using `0`
  only when there is no dose before the interval start, and returning `NA` with
  the same reason as dense when interpolation returns `NA`, for both dense and
  sparse estimators), so `aucivlast` and its siblings are not `NA` where
  `aucivint.last` has a value.
- **Multiple doses in the interval:** the profile is back-extrapolated after
  each IV bolus in `[start, end)` (splitting at each interior bolus while
  preserving `time_origin = start` for AUMC weighting); infusions in between
  add nothing.  Each piece before an interior IV bolus needs a concentration
  directly before that bolus (a post-bolus sample at the bolus time does not
  count) unless the piece ends in BLQ, in which case the concentration before
  the bolus is `0` and nothing is missing.  Without one, every estimator
  (`aucivlast`, `aucivall`, `aucivint.last`, `aucivint.all`, `*.inf.*`, the
  matching AUMCs, and their sparse estimators, with the extrapolated term
  included in the sparse standard error) decides the gap through the shared
  helper `auxciv_prebolus_gap()`.  When there is no concentration at all
  between the preceding dose and the later IV bolus (not even a BLQ sample),
  there is nothing to extrapolate from, so `NA` is returned with `"No
  concentration between the dose at <prev> and the IV bolus dose at <bolus>"`
  (and `lambda.z` is marked unused).  Otherwise, it extrapolates from the last
  concentration of that piece to the bolus with a positive `lambda.z`, and
  returns `NA` with the reason `"No concentration directly before the IV bolus
  dose at <time>, and no half-life to extrapolate to it"` when `lambda.z` is
  missing or non-positive.  This applies equally to an infusion followed by a
  bolus and to a bolus during an infusion.  When `lambda.z` did not enter a result (one bolus,
  an infusion, or several boluses with a sample or BLQ before each), `lambda.z`
  is marked unused (`exclude_unused_args`) so half-life calculation failures do
  not exclude the result; when `lambda.z` did enter the result, `PPANMETH`
  records `"Extrapolation: half-life"` and a missing or excluded half-life
  from `pk.nca()` reaches the result through its arguments.  As for
  `aucint.*` and `aucivint.*`, half-life QC rules (`exclude_nca_span.ratio()`
  and the fit-quality rules) never exclude `aucivlast`, `aucivall`,
  `aumcivlast`, `aumcivall`, or parameters calculated only from them.
- **Interval starting before its first IV dose:** the IV AUCs and AUMCs are
  calculated whenever the first dose inside `[start, end)` is an IV dose,
  whether or not it is at `start`.  The part of the interval before the first
  dose is integrated as the plain AUC does.  Without an earlier dose, the
  concentration there and directly before the first bolus is `0` when nothing
  was measured (no gap and no half-life needed).  With an earlier dose (an
  interval that starts between two doses), the pre-bolus gap rule applies.
- **No IV dose or non-IV first dose, or missing dose times:** an interval with
  no dose in `[start, end)` returns `NA` with `"No IV dose in the interval"`,
  and an interval whose first dose in `[start, end)` is not an IV dose returns
  `NA` with `"The first dose in the interval is not an IV dose"` (or
  `"dose time is missing"` when dose times are missing), for dense and sparse
  estimators alike.
- **Direct calls with and without `time.dose`:** calling `pk.calc.auciv()`,
  `pk.calc.aumciv()`, or `pk.calc.auxciv()` with `time.dose` enters dosing
  mode (`method`, `conc.blq`, and `conc.na` in `...` take precedence over
  `options`; unknown arguments in `...` abort, and supplying a non-`NA` `c0`
  with `time.dose` aborts).  Calling them without `time.dose` keeps the direct
  meaning of a single IV bolus at time 0; supplying `start`, `end`, `route`, or
  `duration.dose` without `time.dose` aborts.

Because every `auciv*`/`aumciv*` parameter gives the right answer for boluses,
infusions, and multi-dose IV intervals alike, there are no route-specific
dependency overrides anywhere in the parameter registry:

- Every `.iv`, `.ivint`, and `.ivmd` parameter uses the `auciv*`/`aumciv*` or
  `.iv` parameter of its name for every IV route.  In particular,
  `mrt.iv.{last,all,inf.obs,inf.pred}` use `auciv*`/`aumciv*`, `vss.iv.*` use
  `cl.iv.*` and `mrt.iv.*`, `mrt.ivmd.*` use `aucivint.*`/`aumcivint.*` and
  `aucivinf.*`, `vss.ivmd.*` use `cl.ivint.*` and `mrt.ivmd.*`, and
  `mrt.ivint.*`/`vss.ivint.*` use `aucivint.*`/`aumcivint.*` and `cl.ivint.*`.
- `deg.fluc` always uses `cav.last`, and `deg.fluc.iv` (CDISC code `DEGFLCIV`)
  uses `cav.iv.last`.
- `add.interval.col()` has no route-specific overrides, and the dependency graph,
  `get.parameter.deps()`, `c0_only_params()`, `parameter_arg_spec()`,
  `interval_consistent_sets()`, and `exclude_nca_max.aucinf.pext()` are all
  route-independent.

## 3. The default family by route

### Decision and reason

Interval specifications generated for an IV bolus (`route = "iv_bolus"`) use
the C0-back-extrapolated AUC and AUMC family (`auciv*`, `aumciv*`, and the
interval forms `aucivint.*`, `aumcivint.*`) and the parameters calculated from
them (`cl.iv.*`, `vz.iv.*`, `cl.ivint.*`, `vz.ivint.*`, `vss.ivint.*`,
`mrt.ivint.*`, `aucivpext.*`, `aucivpbext.*`, `cav.iv.*`, `cav.ivint.*`,
`deg.fluc.iv`).  Infusions (`"iv_infusion"`, `"iv_continuous_infusion"`) and
extravascular routes keep the plain family (`auclast`, `aucinf.obs`,
`aucpext.inf.obs`, `cl.inf.obs`, `aucint.inf.obs`, `cl.int.inf.obs`,
`deg.fluc`, and their derivatives).

After an IV bolus, drug enters the bloodstream immediately at the dose time,
so integrating from a zero concentration imputed at `t = 0` omits the area
between `C0` and the first measured sample and biases clearance high.
Back-extrapolating `C0` and using the `auciv*` basis includes that initial
area.  An infusion starts from zero concentration at the start of the
infusion (or the predose trough at steady state) and rises over the infusion
duration, so there is no instantaneous post-bolus `C0` and no back-extrapolated
triangle; the plain family is kept in default infusion tables, while IV MRT
and Vss parameters (`mrt.iv.*`, `vss.iv.*`, `mrt.ivint.*`, `vss.ivint.*`,
`mrt.ivmd.*`, `vss.ivmd.*`, `kel.iv.*`, `thalf.eff.iv.*`) apply to every IV
route because they require a dose duration and their `auciv*`/`aumciv*` inputs
equal the plain AUC/AUMC for an infusion.

### Behaviour

- **Route classification (`classify_routes()`).**  `c0` and anything depending
  on `c0` is `"iv_bolus"`; anything else needing a dose duration (the IV MRT,
  Vss, Kel, and effective half-life families) applies to every IV route
  (`"iv_bolus"`, `"iv_infusion"`, `"iv_continuous_infusion"`); the `auciv*`,
  `aumciv*`, `aucivint.*`, and `aumcivint.*` parameters declare
  `selection = list(route = "iv_bolus")`, so they and the remaining parameters
  calculated from them without a dose duration (`cl.iv.*`, `vz.iv.*`,
  `cav.iv.*`, `deg.fluc.iv`, `aucivpext.*`, `aucivpbext.*`, and their
  interval forms) classify as `"iv_bolus"` so infusion tables keep the plain
  family.
- **Route-aware AUC basis (`context_auc_basis()`).**  `context_auc_basis()`
  takes `route` (default `"extravascular"`).  For `route = "iv_bolus"`, it
  returns the `auciv*`/`aumciv*` roots for a single dose (`aucivlast` or
  `aucivall`, and `aucivinf.obs` or `aucivinf.pred`) and the
  `aucivint.*`/`aumcivint.*` roots for a repeated dose (`first_dose`,
  `multiple`, `steady_state`).  For every other route it returns the plain
  `auc*`/`aumc*` and `aucint.*`/`aumcint.*` roots.  In `context_parameters()`,
  repeated-dose parameters built on a single-dose AUC (`deg.fluc` vs
  `deg.fluc.iv`) follow `context_auc_basis()` for the table's route so IV bolus
  tables select `deg.fluc.iv` and non-bolus tables select `deg.fluc`.
- **Common tier for the bolus basis.**  The bolus counterparts of the plain
  common-tier AUC, extrapolation, and clearance parameters are classified in
  the `"common"` tier:  `aucivlast`, `aucivinf.obs`, `aucivpext.inf.obs`,
  `aucivpbext.inf.obs`, `cl.iv.inf.obs` (single dose), `aucivint.inf.obs`
  (`first_dose`, `multiple`, `steady_state`), and `cl.ivint.inf.obs`
  (`steady_state`).  `aucpext.inf.*` is on the plain basis and `aucivpbext.*`
  measures the back-extrapolated initial share rather than the extrapolated
  tail, so `aucivpext.inf.obs` supplies the extrapolated tail percentage on
  the C0 basis (and `exclude_nca_max.aucinf.pext()` checks `aucivpext.inf.*`
  beside `aucpext.inf.*`, letting `aucivpext.inf.*` judge `aucivinf.*` and its
  dependents when present and non-`NA`, and falling back to `aucpext.inf.*`
  otherwise).  As for the plain family, `auc_type = "all"` and
  `clast_type = "pred"` substitute their twins via
  `common_basis_counterparts()`.  In CDISC output, the C0-back-extrapolated
  AUC, AUMC, percent extrapolated, clearance, and terminal volume parameters
  share the standard CDISC PKPARMCD codes of their plain counterparts wherever
  those are real CT codes (`AUCLST`, `AUCALL`, `AUCIFO`, `AUCIFP`, `AUCINT`,
  `AUCPEO`, `AUCPEP`, `AUMCLST`, `AUMCIFO`, `AUMCIFP`, `CLO`, `CLP`, `VZO`,
  `VZP`), with `pknca_parameter` identifying the PKNCA parameter, while
  `cl.ivint.inf.obs` keeps its sponsor-defined code like `cl.int.inf.obs`.
- **Plain parameters excluded from bolus defaults, reachable by name.**  In
  `pknca_interval_table()` (and therefore `choose.auc.intervals()` and
  `PKNCAdata()` unless the user sets `single.dose.aucs`, which wins for
  single-dose data across all routes and sparse designs; see
  [auto-intervals.md](auto-intervals.md)), `context_parameters()` restricts
  basis-dependent parameters to the chosen AUC basis, so plain `auclast`,
  `aucinf.obs`, `cl.inf.obs`, `vz.inf.obs`, `aucint.*`, `cl.int.*`, `vz.int.*`,
  `vss.int.*`, and `deg.fluc` are not selected for `route = "iv_bolus"` at
  either tier.  Naming any plain parameter in `include =` still selects it.
- **Sparse designs.**  Sparse IV bolus tables (`sparse = TRUE`) request the
  same C0-back-extrapolated parameters and default imputations as dense IV
  bolus tables (leaving `c0` and any other `c0_only_params()` on an unimputed
  row).  `aucivlast`, `aucivall`, `aucivinf.obs`, and their `aumciv*` forms
  use the sparse estimators (producing `_se` and `_df` companions) and follow
  the same bolus/infusion/multi-dose rule as the dense estimators; the
  remaining IV parameters are calculated from the arithmetic-mean profile.

## 4. Continuous infusion and governing dose

- **Continuous-infusion rule (`dose_route_for_intervals()`).**  An
  intravascular dose is `"iv_continuous_infusion"` for an interval when its
  infusion lasts at least to the last concentration sample of the interval
  (`time.dose + duration >= last_sample_time`, within `time_same()`).
  Otherwise a nonzero duration is `"iv_infusion"` and a zero or missing
  duration is `"iv_bolus"`.  Without `time.dose` or `last_sample_time`,
  `dose_route_for_intervals()` cannot identify a continuous infusion and
  returns `"iv_infusion"` for nonzero duration.  `choose.auc.intervals()` takes
  `duration.dosing` and `route.dosing` (forwarded by `PKNCAdata()`), and both
  `interval_route_for_build()` and CDISC output
  (`resolve_interval_governing_doses()`) pass the dose times and interval last
  sample times (via `interval_last_sample_time()` and `governing_route()`) so
  interval generation and CDISC route resolution apply the same
  continuous-infusion rule:  continuous-infusion intervals use the
  `"iv_continuous_infusion"` parameter table (no `ceoi`) and
  `"iv_continuous_infusion"` as the CDISC governing route class.
- **Shared dose-matching and last-sample helpers (`governing_dose_indices()`,
  `interval_last_sample_time()`, `governing_route()`).**  Given dose times and
  an interval `[start, end)`, `governing_dose_indices()` returns the indices of
  the governing doses using the CDISC rule:  all doses tied at the latest dose
  time `<= start`, falling back when none exists to all doses tied at the
  earliest dose time strictly `< end`.  `interval_last_sample_time()` finds the
  latest sample time in `[start, end]` within `time_same()`.
  `governing_route()` combines `governing_dose_indices()`, `NA`-route
  filtering, and `dose_route_for_intervals()`, falling back from `"iv_bolus"`
  to `"iv_infusion"` (or `"iv_continuous_infusion"`) when an interval holds
  more than one dose (since `c0` is not calculated for more than one dose).
