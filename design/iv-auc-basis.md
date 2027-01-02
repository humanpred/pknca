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
  excludes every parameter in `c0_only_params()` (`c0`, `ratio.c0`, `mr.c0`,
  and any parameter that depends on `c0` alone for the interval's route) from
  every imputation method and every dosing pattern (`single`, `first_dose`,
  `multiple`, `steady_state`), for both dense and sparse tables.  Whenever the
  interval carries any imputation, those parameters are placed on an unimputed
  row with `impute = NA_character_`, while composite `c0` + AUC parameters
  stay on the imputed row.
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
- **Percent back-extrapolated (`aucivpbext.*`).**  `aucivpbext.*` stays on the
  imputed row alongside the other composite `c0` + AUC parameters: placing it
  on an unimputed row would evaluate its plain-AUC dependency (`auclast`,
  `aucinf.*`) without imputation and emit `pknca_warning_auc_before_first` on
  every default IV bolus run without a `t = 0` sample.  Instead,
  `pk.nca.interval()` selects every parameter registered with
  `FUN = "pk.calc.auciv_pbext"` (via `params_by_fun()`) and supplies it the
  unimputed `conc` and `time` sources (`source_map_unimputed`), while passing
  its `auc` and `auciv` inputs from the imputed row.  `pk.calc.auciv_pbext()`
  therefore tests the unimputed data for a measured concentration at the
  interval start and returns `NA` with the reason
  `"Percent back-extrapolated requires a measured concentration at time 0"`
  whenever no concentration was measured there, even when an imputation added a
  start point (including on hand-written imputed interval rows).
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

## 2. The default family by route

### Decision and reason

Interval specifications generated for an IV bolus (`route = "iv_bolus"`) use
the C0-back-extrapolated AUC and AUMC family (`auciv*`, `aumciv*`, and the
interval forms `aucivint.*`, `aumcivint.*`) and the parameters calculated from
them (`cl.iv.*`, `vz.iv.*`, `cl.ivint.*`, `vz.ivint.*`, `vss.ivint.*`,
`mrt.ivint.*`, `aucivpext.*`, `aucivpbext.*`, `cav.iv.*`, `cav.ivint.*`).
Infusions (`"iv_infusion"`, `"iv_continuous_infusion"`) and extravascular routes
keep the plain family (`auclast`, `aucinf.obs`, `aucpext.inf.obs`, `cl.inf.obs`,
`aucint.inf.obs`, `cl.int.inf.obs`, and their derivatives).

After an IV bolus, drug enters the bloodstream immediately at the dose time,
so integrating from a zero concentration imputed at `t = 0` omits the area
between `C0` and the first measured sample and biases clearance high.
Back-extrapolating `C0` and using the `auciv*` basis includes that initial
area.  An infusion starts from zero concentration at the start of the
infusion (or the predose trough at steady state) and rises over the infusion
duration, so there is no instantaneous post-bolus `C0` and no back-extrapolated
triangle.

### Behaviour

- **Route-aware AUC basis (`context_auc_basis()`).**  `context_auc_basis()`
  takes `route` (default `"extravascular"`).  For `route = "iv_bolus"`, it
  returns the `auciv*`/`aumciv*` roots for a single dose (`aucivlast` or
  `aucivall`, and `aucivinf.obs` or `aucivinf.pred`) and the
  `aucivint.*`/`aumcivint.*` roots for a repeated dose (`first_dose`,
  `multiple`, `steady_state`).  For every other route it returns the plain
  `auc*`/`aumc*` and `aucint.*`/`aumcint.*` roots.
- **Common tier for the bolus basis.**  The bolus counterparts of the plain
  common-tier AUC, extrapolation, and clearance parameters are classified in
  the `"common"` tier:  `aucivlast`, `aucivinf.obs`, `aucivpext.inf.obs`,
  `aucivpbext.inf.obs`, `cl.iv.inf.obs` (single dose), `aucivint.inf.obs`
  (`first_dose`, `multiple`, `steady_state`), and `cl.ivint.inf.obs`
  (`steady_state`).  `aucpext.inf.*` is on the plain basis and `aucivpbext.*`
  measures the back-extrapolated initial share rather than the extrapolated
  tail, so `aucivpext.inf.obs` supplies the extrapolated tail percentage on
  the C0 basis (and `exclude_nca_max.aucinf.pext()` checks `aucivpext.inf.*`
  as well).  Because all seven apply only to `"iv_bolus"`, extravascular and
  infusion tables are unchanged.  As for the plain family, `auc_type = "all"`
  and `clast_type = "pred"` substitute their twins (`aucivall`,
  `aucivinf.pred`, `aucivpext.inf.pred`, `aucivpbext.inf.pred`,
  `cl.iv.inf.pred`, `aucivint.all`, `aucivint.inf.pred`, `cl.ivint.inf.pred`)
  via `common_basis_counterparts()`.  In CDISC output, the
  C0-back-extrapolated AUC, AUMC, percent extrapolated, clearance, and
  terminal volume parameters share the standard CDISC PKPARMCD codes of their
  plain counterparts wherever those are real CT codes (`AUCLST`, `AUCALL`,
  `AUCIFO`, `AUCIFP`, `AUCINT`, `AUCPEO`, `AUCPEP`, `AUMCLST`, `AUMCIFO`,
  `AUMCIFP`, `CLO`, `CLP`, `VZO`, `VZP`), with `pknca_parameter` identifying
  the PKNCA parameter, while `cl.ivint.inf.obs` keeps its sponsor-defined code
  like `cl.int.inf.obs`.
- **Plain parameters excluded from bolus defaults, reachable by name.**  In
  `pknca_interval_table()` (and therefore `choose.auc.intervals()` and
  `PKNCAdata()` unless the user sets `single.dose.aucs`, which wins for
  single-dose data across all routes and sparse designs; see
  [auto-intervals.md](auto-intervals.md)), `context_parameters()` restricts basis-dependent parameters
  to the chosen AUC basis, so plain `auclast`, `aucinf.obs`, `cl.inf.obs`,
  `vz.inf.obs`, `aucint.*`, `cl.int.*`, `vz.int.*`, and `vss.int.*` are not
  selected for `route = "iv_bolus"` at either tier.  Naming any plain
  parameter in `include =` still selects it.
- **IV MRT and Vss.**  `mrt.iv.all`, `vss.iv.all`, `mrt.ivint.*`, and
  `vss.ivint.*` are built on `auciv*`/`aumciv*` and are bolus-only.
  `mrt.iv.{last,inf.obs,inf.pred}`, `vss.iv.{last,inf.obs,inf.pred}`,
  `mrt.ivmd.*`, and `vss.ivmd.*` apply to every IV route and switch via
  `by_route$iv_bolus` between the C0-back-extrapolated basis for a bolus and
  the plain basis for an infusion (see Section 3, "MRT and Vss by route"), so
  they are selected for `route = "iv_bolus"` at `tier = "all"` alongside the
  rest of the C0-back-extrapolated family.
- **Sparse designs.**  Sparse IV bolus tables (`sparse = TRUE`) request the
  same C0-back-extrapolated parameters and default imputations as dense IV
  bolus tables (leaving `c0` and any other `c0_only_params()` on an unimputed
  row).  `aucivlast`,
  `aucivall`, `aucivinf.obs`, and their `aumciv*` forms use the sparse
  estimators (producing `_se` and `_df` companions); the remaining IV bolus
  parameters (`aucivinf.pred`, `aucivint.*`, `aucivpext.*`, `aucivpbext.*`,
  `cl.iv.*`, `cl.ivint.*`, `vz.iv.*`, `vz.ivint.*`, `vss.ivint.*`, `c0`) are
  calculated from the arithmetic-mean profile (with `aucivpext.inf.obs` using
  the sparse `aucivlast` and `aucivinf.obs` estimates).

## 3. Route-specific inputs

### Decision and reason

`add.interval.col()` accepts a `by_route` argument (default `list()`), a named
list keyed by route classes from `pknca_routes()` (`"extravascular"`,
`"iv_bolus"`, `"iv_infusion"`, `"iv_continuous_infusion"`), whose elements are
named lists with `formalsmap` and/or `depends` that replace the parameter's
defaults for intervals of that route class.  `by_route` is refused when `FUN`
is `NA` (including sparse-only parameters), and `by_route` formalsmaps may not
contain `pknca_ref()` (`pknca_error_by_route_pknca_ref`).

The alternative—passing both plain and C0-back-extrapolated inputs to each
calculation function and choosing between them at run time—was rejected because
an infusion would still expand, calculate, and report `c0`, `auciv*`, and
`cl.iv.*`, and route classification and exclusion rules would need special
cases to undo those dependencies.

### Continuous infusion and governing dose

- **Continuous-infusion rule (`dose_route_for_intervals()`).**  An
  intravascular dose is `"iv_continuous_infusion"` for an interval when its
  infusion lasts at least to the last concentration sample of the interval
  (`time.dose + duration >= last_sample_time`, within `time_same()`).
  Otherwise a nonzero duration is `"iv_infusion"` and a zero or missing
  duration is `"iv_bolus"`.  Without `time.dose` or `last_sample_time`,
  `dose_route_for_intervals()` cannot identify a continuous infusion and
  returns `"iv_infusion"` for nonzero duration.  `choose.auc.intervals()` takes
  `duration.dosing` and `route.dosing` (forwarded by `PKNCAdata()`), and
  `interval_route_for_build()`, `interval_route_class()`,
  `intervals_route_classes()`, and CDISC output
  (`resolve_interval_governing_doses()`) all pass the dose times and interval last sample times (via
  `interval_last_sample_time()` and `governing_route()`) so every path applies
  the same continuous-infusion rule:  continuous-infusion intervals use the
  `"iv_continuous_infusion"` parameter table (no `ceoi`),
  `by_route$iv_continuous_infusion` overrides, and `"iv_continuous_infusion"`
  as the CDISC governing route class.
- **Shared dose-matching and last-sample helpers (`governing_dose_indices()`,
  `interval_last_sample_time()`, `governing_route()`).**  Given dose times and
  an interval `[start, end)`, `governing_dose_indices()` returns the indices of
  the governing doses using the existing CDISC rule:  all doses tied at the
  latest dose time `<= start`, falling back when none exists to all doses tied
  at the earliest dose time strictly `< end`.  `interval_last_sample_time()`
  finds the latest sample time in `[start, end]` within `time_same()`.
  `governing_route()` combines `governing_dose_indices()`, `NA`-route filtering,
  and `dose_route_for_intervals()`, and is shared by `interval_route_for_build()`,
  `interval_route_class()`, `intervals_route_classes()`, and
  `resolve_interval_governing_doses()`.

### Mechanism

- **Route resolved only when needed (`pk.nca.interval()`).**  `pk.nca.interval()`
  expands the requested parameters with the union over routes
  (`spec_all_depends()`) and resolves `interval_route_class()` only when at
  least one parameter in the resulting set has a `by_route` override.
  Otherwise `interval_route` stays `NULL` (default inputs), so intervals
  without any `by_route` parameter emit no route-resolution warnings even when
  doses have mixed routes.
- **Run-time expansion and dispatch (`pk.nca.interval()`).**  When a route is
  resolved, dependency expansion reads `spec_depends_for_route()`,
  `c0_only_params()` follows the interval's route dependencies, and
  `parameter_arg_spec()` resolves and caches the argument mapping per
  `(param, sparse, route)` in `interval_cols_derived()`.  Only the dependencies
  of the interval's route are calculated and reported.

### Dependency graph by caller

- **Union over routes (`route = NULL`):**
  - `sort_interval_cols()` (`spec_all_depends()`), so every parameter sorts
    after every dependency it may take on any route.
  - `get.parameter.deps()` (both `recursive = FALSE` and `recursive = TRUE`),
    so downstream/upstream queries cover every route.
  - `interval_requested_params()` (including `secondary_legacy_resolvable()`,
    so its "calculable without linkage" check agrees with `pk.nca.interval()`),
    `halflife_only_PKNCAdata()`,
    `classify_dosing()`, `classify_sparse()`, `classify_secondary()`,
    `parameter_spec_is_secondary()`, `expand_secondary_auto()`,
    `exclude_nca_halflife_affected_parameters()`, and
    `exclude_nca_count_conc_measured()`.
- **Default inputs only:**
  - `secondary_param_info()` reads `spec$formalsmap` and `spec$depends`
    directly because `by_route` formalsmaps cannot contain `pknca_ref()`.
- **Per-route graph (`parameter_deps_index(route = ...)` / `parameter_deps_for_route()`):**
  - `pk.nca.interval()` (dependency expansion, `c0_only_params()`, and
    `parameter_arg_spec()`), using the interval's resolved route class (or
    `NULL` when no `by_route` parameter is in scope).
  - `classify_routes()`, checking each non-bolus route against its own graph
    for `c0`/bolus-only reachability and checking `extravascular` for
    `requires_dose_dur`, so a parameter reaching `c0` only in its `iv_bolus`
    override stays available on non-bolus routes.
  - `pknca_interval_table()` (`auc_basis_families(route = route)`,
    `context_parameters()`, `basis_twin_names()`, `finite_interval_params()`,
    `impute_exclusions(impute, route = route)`), judging parameters on the
    table's route.
  - `interval_consistent_sets(route = ...)` and
    `warn_inconsistent_interval_parameters(intervals, route = ...)` (called
    from `assert_intervals()` with `intervals_route_classes()`), judging each
    row on its route (falling back to the union when a row spans multiple
    routes or no route is supplied).
  - `exclude_nca_max.aucinf.pext()`, taking the union over routes of
    `setdiff(deps(aucinf, r), deps(aucivinf, r))` so a route-switching
    parameter remains excluded by `aucpext.inf.*` on infusions and by
    `aucivpext.inf.*` on IV boluses (suppressing plain `aucpext.inf.*` on
    route-switching parameters only when `aucivpext.inf.*` is present and not
    `NA` in the interval's results).
  - `full_join_PKNCAdata()`, passing `route = "extravascular"` to
    `uncalculable_without()` when dosing is absent.

### MRT and Vss by route

`mrt.iv.{last,inf.obs,inf.pred}`, `vss.iv.{last,inf.obs,inf.pred}`,
`mrt.ivmd.{inf.obs,inf.pred}`, and `vss.ivmd.{inf.obs,inf.pred}` keep their
names across all IV routes and register `by_route$iv_bolus` overrides:

- **Single dose.**  `mrt.iv.inf.obs`, `mrt.iv.inf.pred`, and `mrt.iv.last` map
  `auc` and `aumc` to `aucivinf.obs`/`aumcivinf.obs`,
  `aucivinf.pred`/`aumcivinf.pred`, and `aucivlast`/`aumcivlast` on
  `"iv_bolus"`, while `vss.iv.inf.obs`, `vss.iv.inf.pred`, and `vss.iv.last`
  map `cl` to `cl.iv.inf.obs`, `cl.iv.inf.pred`, and `cl.iv.last`.  Because
  `auciv*`/`aumciv*` back-extrapolate `c0`, bolus MRT and Vss need no sample at
  `t = 0` and do not integrate a predose zero row.
- **Steady state.**  `mrt.ivmd.inf.obs` and `mrt.ivmd.inf.pred` map `auctau`,
  `aumctau`, and `aucinf` to `aucivint.inf.*`, `aumcivint.inf.*`, and
  `aucivinf.*` on `"iv_bolus"`, and `vss.ivmd.inf.obs` and `vss.ivmd.inf.pred`
  map `cl` to `cl.ivint.inf.*`.
- **Single-bolus rule and multi-dose intervals.**  The C0-back-extrapolated
  bolus basis (`by_route$iv_bolus`) applies only when an interval holds a
  single dose and it is an IV bolus.  The doses an interval holds are its
  governing dose(s) plus every dose with a time inside `(governing time, end)`,
  or every dose given when dose times are absent; a dose without a route, or
  without a time when times are given, is not counted.  Because `c0` is not
  calculated when an interval holds more than one dose, selecting the bolus
  inputs on a multi-dose interval would give `NA`.  When the governing route
  class is `"iv_bolus"` and the interval holds more than one dose (such as two
  boluses, a loading bolus plus a maintenance infusion, `[0, Inf)` across
  several doses, or a bolus on day 1 and an infusion on day 7 in `[0, Inf)`),
  `governing_route()` resolves the interval to the plain-basis class
  (`"iv_continuous_infusion"` if any held IV dose is a continuous infusion,
  else `"iv_infusion"`), so `pk.nca()`, consistency checks
  (`intervals_route_classes()`), CDISC output
  (`resolve_interval_governing_doses()`), and interval generation
  (`choose.auc.intervals()`) all agree and multi-dose intervals keep the plain
  basis with the mean input time.  The class only chooses the inputs: a
  generated interval holds one dose, so the `"iv_infusion"` class of a
  multi-bolus interval never adds `ceoi` to a default table, and a requested
  `ceoi` is `NA` there for holding more than one dose.
- **Infusions and downstream parameters.**  Infusions, continuous infusions,
  and multi-dose intervals use the default plain inputs
  (`aucinf.*`/`aumcinf.*`, `auclast`/`aumclast`,
  `aucint.inf.*`/`aumcint.inf.*`, `cl.*`, `cl.int.inf.*`), so infusion and
  multi-dose results are unchanged and `c0`/`auciv*` are neither expanded nor
  computed for them.  `mrt.iv.all` and `vss.iv.all` remain bolus-only.
  Downstream parameters of `mrt.iv.*` (`kel.iv.*` and `thalf.eff.iv.*`) inherit
  the interval's route automatically and remain available on all IV routes.
- **Date-time route resolution (`intervals_route_classes()`).**  Before
  matching doses to interval bounds for consistency checking,
  `intervals_route_classes()` converts date-time and `difftime` inputs with
  `pknca_datetime_convert(..., warn = FALSE)` whenever concentration data are
  present, so POSIXct concentration and dose times with relative numeric
  intervals (such as `start = 0, end = 24`) resolve the governing route on the
  same relative time scale as `pk.nca()`.
