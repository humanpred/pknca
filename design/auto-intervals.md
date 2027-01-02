# Automatic interval selection and `single.dose.aucs`

This document records the decisions on how `choose.auc.intervals()` and
`PKNCAdata()` combine the `pknca_interval_table()` builder, the
`single.dose.aucs` option, and `auto.interval.method = "legacy"`.

## 1. User-set `single.dose.aucs` wins for single-dose data

### Decision and reason

When the user sets `single.dose.aucs`, single-dose data use those intervals
under `auto.interval.method = "builder"` (the default) as well as under
`"legacy"`.  Otherwise, `auto.interval.method = "builder"` builds a single
interval `[dose_time, Inf)` with `pknca_interval_table()`.

Users who explicitly set `single.dose.aucs` via `PKNCA.options()`,
`PKNCAdata(options = )`, or `choose.auc.intervals(single.dose.aucs = )` expect
their interval table to be used rather than validated and silently ignored.

### Detection mechanism

"Set by the user" is detected without adding a separate state tracker to
`.PKNCAEnv`:

- Given directly as the `single.dose.aucs` argument to `choose.auc.intervals()`
  (`!is.null(single.dose.aucs)`).
- Given in `PKNCAdata(options = list(single.dose.aucs = ...))` (which
  `PKNCAdata()` records on its merged options object via
  `mark_pknca_options_merged(..., user_names = names(ret$options))`) or in a
  plain `options` list passed directly to `choose.auc.intervals()`
  (`"single.dose.aucs" %in% names(options)` when `options` is not a
  `pknca_options_merged` object).
- Set globally via `PKNCA.options(single.dose.aucs = ...)` to a value that
  differs from `PKNCA_options_defaults("single.dose.aucs")` after normalizing
  with `check.interval.specification()` (so registering a new parameter via
  `add.interval.col()` does not make an untouched global option look custom).

Setting `PKNCA.options(single.dose.aucs = )` to a value that matches the
default after `check.interval.specification()` cannot be distinguished from
leaving it unset; users who want the default 0 to 24 and 0 to `Inf` table set
`auto.interval.method = "legacy"`.

### Behaviour

- **Precedence.**  `PKNCA.choose.option()` resolves `single.dose.aucs` in the
  standard order: direct argument to `choose.auc.intervals()`, then
  `PKNCAdata(options = )` / `options`, then global `PKNCA.options()`.
- **Shifting and imputation.**  The given intervals are normalized with
  `check.interval.specification()` and shifted by the single dose time, with no
  automatic imputation added.  Users who want imputation supply `impute` (in
  `PKNCAdata(impute = )` or as a column on `single.dose.aucs`).
- **Scope.**  Applies only to single-dose groups (one unique dose time with at
  least one sample after it).  Multiple-dose groups use the builder under
  `"builder"` (or `legacy_interval_table()` under `"legacy"`), including when
  an analysis contains both single-dose and multiple-dose groups.
- **Routes and sparse designs.**  The user's `single.dose.aucs` wins across all
  routes (extravascular, IV bolus, IV infusion, IV continuous infusion) and
  sparse designs alike, without switching to the IV bolus C0-back-extrapolated
  family or splitting `c0` onto an unimputed row.
- **Non-hours unit warning.**  `pknca_warning_single_dose_aucs_unit` applies
  only when `auto.interval.method = "legacy"` uses the global default
  `single.dose.aucs` table and never appears for a table supplied by the user.

## 2. Builder-only arguments under `auto.interval.method = "legacy"`

### Decision and reason

Under `auto.interval.method = "legacy"`, `choose.auc.intervals()` does not use
`route`, `impute`, `duration.dosing`, or `route.dosing`.  Silently ignoring
those arguments on a direct call misleads callers who expect route-aware or
imputed intervals.

### Behaviour

- A direct call to `choose.auc.intervals()` with
  `auto.interval.method = "legacy"` (global or in `options`) that supplies any
  of `route`, `impute` (non-`NULL`), `duration.dosing` (non-`NULL`), or
  `route.dosing` (non-`NULL`) aborts with `pknca_error_legacy_interval_args`,
  naming the offending argument(s).
- `PKNCAdata()` omits those four arguments when calling
  `choose.auc.intervals()` under `auto.interval.method = "legacy"`, so
  `PKNCAdata()` continues to work with IV dosing and `PKNCAdata(impute = )`
  under `"legacy"`.
