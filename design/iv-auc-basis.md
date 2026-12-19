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
  via `common_basis_counterparts()`.  In CDISC output, the C0-back-extrapolated
  AUC, percent extrapolated, and clearance parameters share the standard CDISC
  PKPARMCD codes of their plain counterparts (`AUCLST`, `AUCALL`, `AUCIFO`,
  `AUCIFP`, `AUCINT`, `AUCPEO`, `AUCPEP`, `CLO`, `CLP`), with `pknca_parameter`
  identifying the PKNCA parameter, while `cl.ivint.inf.obs` keeps its
  sponsor-defined code like `cl.int.inf.obs`.
- **Plain parameters excluded from bolus defaults, reachable by name.**  In
  `pknca_interval_table()` (and therefore `choose.auc.intervals()` and
  `PKNCAdata()`), `context_parameters()` restricts basis-dependent parameters
  to the chosen AUC basis, so plain `auclast`, `aucinf.obs`, `cl.inf.obs`,
  `vz.inf.obs`, `aucint.*`, `cl.int.*`, `vz.int.*`, and `vss.int.*` are not
  selected for `route = "iv_bolus"` at either tier.  Naming any plain
  parameter in `include =` still selects it.
- **IV MRT and Vss.**  `mrt.iv.all`, `vss.iv.all`, `mrt.ivint.*`, and
  `vss.ivint.*` are built on `auciv*`/`aumciv*` and are selected for
  `route = "iv_bolus"` when `tier = "all"`.  `mrt.iv.{last,inf.obs,inf.pred}`,
  `vss.iv.{last,inf.obs,inf.pred}`, `mrt.ivmd.*`, and `vss.ivmd.*` are updated
  to switch to the C0 basis for a bolus in a separate change; until then they
  depend on the plain AUC/AUMC family and remain reachable for an IV bolus via
  `include =`.
- **Sparse designs.**  Sparse IV bolus tables (`sparse = TRUE`) request the
  same C0-back-extrapolated parameters as dense IV bolus tables, with
  `start_conc0` imputation on single and first doses (leaving `c0` on its own
  unimputed row) and no imputation on later repeated doses.  `aucivlast`,
  `aucivall`, `aucivinf.obs`, and their `aumciv*` forms use the sparse
  estimators (producing `_se` and `_df` companions); the remaining IV bolus
  parameters (`aucivinf.pred`, `aucivint.*`, `aucivpext.*`, `aucivpbext.*`,
  `cl.iv.*`, `cl.ivint.*`, `vz.iv.*`, `vz.ivint.*`, `vss.ivint.*`, `c0`) are
  calculated from the arithmetic-mean profile (with `aucivpext.inf.obs` using
  the sparse `aucivlast` and `aucivinf.obs` estimates).
