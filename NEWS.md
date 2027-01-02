Note that backward compatibility of function arguments will not be
(near-)guaranteed until version 1.0.  Argument and function changes
will continue until then.  These will be especially noticeable around
the inclusion of IV NCA parameters and additional specifications of
the dosing including dose amount and route.

# Development version

## Breaking changes

* IV infusions are no longer back-extrapolated to `C0`: `auciv*`, `aumciv*`,
  `aucivint.*`, and `aumcivint.*` return the plain AUC or AUMC, and
  `aucivpbext*` is `0` for them.  For a 2 h IV infusion of 100 (`k = 0.15`,
  `V = 10`, sampled 0 to 24 h), `aucivlast` and `aucivint.last` now return
  `64.478` instead of `65.080`, `aucivinf.obs` returns `66.602` instead of
  `67.204`, and `mrt.iv.last` is unchanged (`5.929`).

* The IV AUCs (`auciv*`, `aumciv*`, `aucivint.*`, and `aumcivint.*`) require an
  IV dose as the first dose in the interval.  It may come after the start of
  the interval: for an IV bolus of 100 (`V = 10`, half-life 4.62 h) at 2 h in
  the interval 0 to 24 h, 0.12.1 gave `aucivlast` `83.48` and `mrt.iv.last`
  `7.33`, whereas now they are `64.21` and `5.82`.  With another first dose, or
  no dose in the interval, the result is `NA` with an exclusion reason.

* An interval may now hold several IV doses (0.12.1 stopped with an error):
  `C0` is back-extrapolated after each IV bolus while infusions add nothing.

* When there is no sample directly before a later IV bolus in the interval,
  concentrations are extrapolated to it with the half-life; without a half-life
  (or without any concentration after the preceding dose), the result is `NA`
  with an exclusion reason.  A BLQ value before the bolus counts as `0`.

* Requesting `aucivlast` or `aucivall` (or `aumcivlast`, `aumcivall`,
  `aucivint.last`, `aucivint.all`, `aumcivint.last`, `aumcivint.all`) therefore
  also calculates the half-life, with its warnings.

* `aucivpbext*` is calculated only for a single IV bolus at the start of the
  interval (returning `0` for intervals with infusions only, and `NA` with an
  exclusion reason for several doses with a bolus or a bolus after the start).

* Descriptions (`desc`), LaTeX formulas (`formula`), and the CDISC test names
  (`PPTEST`) of PKNCA's own codes for the combinatorial parameter families
  (`thalf.eff.*`, `kel.*`, `cl.*`, `f.*`, `mrt.*`, `vz.*`, `vss.*`, and
  `cav.*`) now follow one uniform pattern (`<label> (<context>, <AUC basis>)`,
  for example `CL (IV, AUCint,last)`), and every parameter in these families
  now has a formula.  Parameter names, CDISC `PPTESTCD` codes, published CDISC
  `PPTEST` texts, and calculated results do not change; code that matched the
  previous descriptions or sponsor-defined `PPTEST` text needs an update.

* Arguments that were previously accepted and silently ignored now signal
  classed errors or warnings:
  * `pk.tss()`, `pk.tss.monoexponential()`, `pk.tss.stepwise.linear()`, and
    `pk.calc.time_above()` now abort with `pknca_error_unknown_argument`
    (with a closest-match suggestion) on unrecognized arguments in `...`;
    `pk.tss()` also rejects method-specific arguments (`tss.fraction`,
    `output`, `min.points`) when the matching `type` is not requested.
  * `pk.calc.ae()` now validates `check` (`pknca_error_check_invalid`) and
    checks concentrations with `assert_conc()` when `check = TRUE`.
  * `exclude()` now validates `reason` and warns with
    `pknca_warning_exclude_reason_unused` when `reason` is supplied alongside
    a `FUN` that returns character exclusion reasons.

* `exclude_nca_span.ratio()`, `exclude_nca_max.aucinf.pext()`, and
  `exclude_nca_min.hl.r.squared()`, when called without an explicit limit, now
  use the option recorded by `pk.nca()` in `object$data$options` (from
  `PKNCAdata(options =)` over the global `PKNCA.options()` at calculation time)
  before falling back to `PKNCA.options()` from when the rule was created.
  Results therefore change for analyses that pass `min.span.ratio`,
  `max.aucinf.pext`, or `min.hl.r.squared` to `PKNCAdata(options =)`, or when
  the global option changes between `pk.nca()` and `exclude()`.  Pass the limit
  as an argument to the rule to choose it explicitly.

* `pk.calc.auciv()`, `pk.calc.aumciv()`, `pk.calc.auxciv()`,
  `pk.calc.auciv.int()`, `pk.calc.aumciv.int()`, and `pk.calc.auxciv.int()`
  integrate the full profile with `C0` in place (directly when `time.dose` is
  supplied, or by full-profile difference from `auc`/`aumc` in direct `c0`
  calls without `time.dose`), rather than replacing only the first segment.
  Under `auc.method = "lin-log"`, every segment's integration method (including
  Tmax) reflects the profile with `c0` in place: for concentrations
  `c(5, 3, 10, 4, 2)` at times `c(0, 1, 2, 4, 6)` with `c0 = 15`, `aucivlast`
  and `aucivint.last` now return `32.13716` (using the log trapezoid on every
  segment of `15, 3, 10, 4, 2`) instead of `32.90785`; when `c0` is not the
  profile maximum, the measured Tmax still governs.  Results under `"linear"`
  and `"lin up/log down"` are unchanged except when `conc.blq = "keep"` keeps a
  BLQ (zero) concentration right after `time = 0` before a later positive
  sample (previously the two-point segment difference treated that zero as
  after Tlast and returned `auc` unchanged): for concentrations
  `c(5, 0, 8, 4, 2)` at times `c(0, 0.25, 1, 2, 4)` with `c0 = 15` and
  `conc.blq = "keep"`, linear `aucivlast` now returns `16.875` instead of
  `15.625`.

* `pk.calc.auc()`, `pk.calc.aumc()`, `pk.calc.auc.all()`, `pk.calc.aumc.all()`,
  `pk.calc.auciv()`, `pk.calc.aumciv()`, and `pk.calc.aucabove()` with
  `auc.type = "AUCall"` and a finite `interval` end past the last measured
  sample no longer add a triangle to the interval end when the last measured
  concentration is above the LOQ.  AUCall adds only the triangle from Clast to
  the first BLQ measurement after it, so when the last measurement is above the
  LOQ, AUCall equals AUClast (matching `interval = c(0, Inf)`,
  `pk.calc.aucint.all()`, `pk.calc.aumcint.all()`, and `pk.nca()`).  For
  concentrations `c(0, 2, 1)` at times `0:2` over `interval = c(0, 4)` with
  `method = "linear"`, `pk.calc.auc.all()` now returns 2.5 (was 3.5),
  `pk.calc.aumc.all()` returns 3 (was 5), and `pk.calc.aucabove()` with
  `conc_above = 0.5` returns 1.5625 (was 1.8125).

* `PKNCAconc(time.nominal = )` now stops with
  `pknca_error_timenominal_not_in_data` naming the missing column when
  `time.nominal` is not a column in `data` (matching `PKNCAdose()`, whose
  message now also names the missing column).  Previously, `PKNCAconc()`
  silently added an all-`NA` column of that name.

* `PKNCAdata()`, `set_intervals()`, `assert_intervals()`, and
  `pknca_interval_table()` now validate imputation method names via
  `assert_impute_method()` and stop with `pknca_error_impute_funs_not_found`
  when any method (from the `impute` argument, an intervals imputation column,
  or a comma- or space-separated list) is not found.  Previously, misspelled
  imputation method names passed `PKNCAdata()` and failed only when `pk.nca()`
  calculated an interval.  Custom `PKNCA_impute_method_*()` functions are still
  found in the global environment and attached packages as `pk.nca()` finds
  them, and must now be defined before calling `PKNCAdata()`,
  `set_intervals()`, `assert_intervals()`, or `pknca_interval_table()` (the
  error message states this).

* `pk.calc.auxcint()` (`pk.calc.aucint*()` and `pk.calc.aumcint*()`),
  `pk.calc.auxciv.int()` (`pk.calc.auciv.int()` and `pk.calc.aumciv.int()`),
  and `interp.extrap.conc.dose()` now apply `conc.blq` per dose profile when
  dose times are given, rather than once across all doses.  Previously, a
  measured zero between two positive doses was treated as a "middle" BLQ and
  dropped under the default rules, causing an interval starting at the later
  dose to extrapolate across the washout from the earlier dose instead of
  starting from the measured zero, and causing `AUCall` interpolation before a
  later dose to return `0` instead of interpolating down to the washout zero.
  A point-in-time concentration sample at a dose time is treated as predose
  and counts for both adjacent doses, except at an IV bolus where a sample
  strictly above both the previous and next measured samples in the same
  profile (or strictly above the next when there is no previous sample; BLQ
  counts as 0 and missing values are skipped regardless of `conc.blq` and
  `conc.na`, decided once on the measured total concentrations and reused for
  total, unbound, and sparse parameters) is treated as drawn just after
  injection and counts only for the new dose across `pk.nca()`, BLQ cleaning,
  interval AUC/AUMC, and dose-aware interpolation/extrapolation; a sample at
  or below a higher previous sample (such as a falling metabolite or a smaller
  bolus after a larger earlier dose) is kept as predose, and collection data
  with a volume or positive duration (such as urine or feces) are never
  excluded by this rule.  In `pk.nca()`, every parameter leaves a post-bolus
  sample out of an interval ending at the bolus and keeps it in intervals
  starting at or containing the bolus, while `pk.calc.auxcint()` splits an
  interval spanning the bolus so the piece before it integrates as if the
  interval ended there.  Sample, dose, output, and interval-bound times that
  differ only by floating-point rounding are matched consistently across all
  dosing routes (within subject for sparse data, with an exact match taking
  precedence over another distinct sample within tolerance).  Results without
  `time.dose`,
  or with a single dose at or before the earliest sample (except intervals
  ending at an IV bolus with a post-bolus sample), are unchanged.

* `pk.tss()`, `pk.tss.monoexponential()`, and `pk.tss.stepwise.linear()` now
  work from and return time since each subject's first dose (the earliest of
  that subject's `time.dosing` when `subject.dosing` is given, or the earliest
  `time.dosing` otherwise), aligning subjects before pooling troughs.  Every
  returned estimate, confidence interval, `"estimates"` attribute value,
  warning, and message is on that scale, and subtracting the first dose aborts
  with `pknca_error_tss_time_overflow` if the time span overflows to a
  non-finite value.  Stepwise-linear results therefore change when the first
  dose is not at time 0 (for example, 132 becomes 108 when dosing starts at
  24 h), monoexponential estimates are no longer biased by a non-zero start
  time, and staggered cohorts align to synchronized cohorts.  In
  `pk.tss.stepwise.linear()`, when subjects' dose times differ slightly, doses
  closer together than half the usual dosing interval are treated as the same
  dose (never two from one subject): each step drops one such dose from all
  subjects, `min.points` counts doses, the model uses actual times, and the
  reported time is the median across subjects.  Results when every subject
  shares the same dose times starting at time 0 (or without `subject`) are
  unchanged.

* `PKNCAconc()`, `PKNCAdose()`, and `parse_formula_to_cols()` now require
  formulas to match the supported structure (`dep ~ indep` or
  `dep ~ indep | groups`, with one column name, `.`, or nothing on the left of
  `~`, one column name or `.` before `|`, and column names joined with `+` and
  at most one `/` after `|`; names in backticks are supported, and each column
  name may appear at most once, while `.` is not a name and may occur twice as
  `. ~ .`).  Formulas with a repeated column name (within groups, across `/`,
  or across `dep`, `indep`, and `groups`), parentheses, function calls (such as
  `log(conc) ~ time` or `conc ~ I(time/24)`), numbers, unsupported operators
  (`*`, `:`, `-`, `^`), more than one `/` or `|`, or more than one name where
  one is expected (which previously collected variable names with `all.vars()`,
  silently ignoring transformations, dropping duplicates, or picking the wrong
  `subject`) now abort with `pknca_error_formula_structure`.

* Ratio (`ratio.*`) and metabolite-to-parent ratio (`mr.*`) parameters whose
  base has a matching CDISC controlled-terminology term now use published
  CDISC `PKPARMCD` (`C85839`) and `PKPARM` (`C85493`) terms in
  `pknca_cdisc_codes()` and
  `as.data.frame(<PKNCAresults>, out_format = "cdisc")`:  `RACMAX` ("Ratio
  CMAX") for `cmax`; `RACMIN` ("Ratio Min Conc") for `cmin`; `RACTRGH` ("Ratio
  Conc Trough") for `ctrough`; `RACAVG` ("Ratio Average Concentration") for
  every `cav.*` variant; `RARECINT` ("Ratio Amt Rec from T1 to T2") for `ae`;
  `RAAUCLST` ("Ratio AUC to Last Nonzero Conc") for `auclast` and `aucivlast`;
  `RAAUCALL` ("Ratio AUC All") for `aucall` and `aucivall`; `RAAUCIFO` ("Ratio
  AUC Infinity Obs") for `aucinf.obs` and `aucivinf.obs`; `RAAUCIFP` ("Ratio
  AUC Infinity Pred") for `aucinf.pred` and `aucivinf.pred`; and `RAAUCINT`
  ("Ratio AUC from T1 to T2") for every `aucint.*` and `aucivint.*` variant
  (32 bases, 64 parameters across `ratio.*` and `mr.*`), replacing the non-CT
  codes `RCMAX`, `RAUCLST`, `RAUCIFO`, `RAUCIFP`, `RAUCINL`, and `RAUCINA`,
  the unmapped parameter-name codes, and their generic `PPTEST` text.  The six
  bases without a specific CDISC ratio term (`c0`, `clast.obs`, `cstart`,
  `ceoi`, `aucabove.predose.all`, and `aucabove.trough.all`) keep their
  parameter name as `PPTESTCD`.  Pretty names and descriptions are unchanged.

* `as.data.frame(<PKNCAresults>, out_format = "wide")` now returns one row per
  group and interval even when some parameters are excluded (with
  `filter_excluded = FALSE`), instead of splitting an interval into separate
  rows by its `exclude` values.  Excluded parameter values remain in their
  columns, and the `exclude` column summarizes the row (`NA` when nothing is
  excluded; otherwise each distinct reason listed after the comma-separated
  PKNCA parameter names without units to which it applies, in result order,
  such as `"cmax, tmax: reason; half.life: other reason"`).
  `filter_excluded = TRUE` is unchanged.

* Interval specifications now require logical parameter columns and numeric or
  date-time `start` and `end` bounds in `check.interval.specification()`,
  `assert_intervals()`, `PKNCAdata()`, `set_intervals()`, and `pk.nca()`:
  non-logical parameter columns (such as `0`/`1`, `"TRUE"`/`"FALSE"`, or
  factors, which previously passed `%in%` and could be silently skipped) now
  abort with `pknca_error_interval_col_not_logical` naming the columns, and
  character or factor `start`/`end` bounds abort with
  `pknca_error_interval_start_end_not_numeric` (without coercion).

* Multi-arm bioequivalence analyses (`be_assess()`, `be_compare()`,
  `be_fit_models()`, `be_fit_model_single()`, and `be_extract_param()` on
  studies with more than two treatment arms) now analyze each
  test-versus-reference comparison pairwise by default
  (`comparison = "pairwise"`), excluding data from treatment arms not involved
  in that comparison, following ICH M13A (2024, section 2.2.3) and the EMA
  bioequivalence guideline (CPMP/EWP/QWP/1401/98 Rev. 1).  Multi-arm results
  change for every model type (`"anova"`, `"lmer"`, `"nlme"`, `"gls"`, and
  `"isc"`): for `"anova"`, the ratio and confidence interval were already
  pairwise while `gm_*` came from all arms, whereas for the mixed and GLS
  models every quantity came from all arms; now every reported quantity
  (`gm_*`, `gmr_percent`, confidence interval, degrees of freedom, pair
  `design`, and any residual or within-subject variance) comes from the
  two-arm fit.  Pass `comparison = "all_arms"` to fit a single all-arm model
  across every model type (with per-arm within-subject variances for each test
  arm).  Two-arm studies are unaffected.  `be_table()` also gained `comparison`
  and a `comparison` column; `be_assess()` and `be_compare()` record the
  choice in a `comparison` attribute (shown in `print()` and `summary()`).
  Invalid `comparison` values signal `pknca_error_be_comparison_invalid`, a
  fit/extract mismatch signals `pknca_error_be_comparison_mismatch`, and for
  sparse bootstraps `comparison = "all_arms"` signals
  `pknca_error_be_bootstrap_argument`.

* `pk.tss.stepwise.linear()` (and `pk.tss()` with the stepwise-linear method)
  without `subject` now tests the slope with the t interval on the residual
  degrees of freedom instead of the z interval 0.12.1 used, so steady state is
  found earlier on few points (in the single-subject Theoph example, 36 rather
  than 60); the false-positive rate for a zero slope is now the nominal 5%.

* `as_PKNCAdata()` on a `PKNCAresults` object now returns only the options
  given to `PKNCAdata(options = )` (an empty list when none were given),
  instead of every option `pk.nca()` used as in 0.12.1; the options a
  calculation ran with remain in `res$data$options`.  Calling
  `pk.nca(as_PKNCAdata(res))` therefore uses the current `PKNCA.options()` for
  anything the analysis did not set.

* `time_calc()` now accepts the base-R `difftime` units (`"secs"`, `"mins"`,
  `"hours"`, `"days"`, `"weeks"`) and their common spellings (`"sec"`, `"s"`,
  `"min"`, `"minute"`, `"minutes"`, `"hr"`, `"h"`, `"hour"`, `"day"`, `"wk"`,
  `"week"`), working with or without the `units` package installed, and stops
  with `pknca_error_time_calc_units` (listing the accepted spellings) for any
  other `units`, including `"auto"` (which mixed seconds and minutes for
  date-times) and values numeric times used to ignore (such as `"hrs"`).  The
  same base-R time unit spellings also work without the `units` package in
  `find.dose.regimen()`, `find.tau()`, `choose.auc.intervals()`, and
  `PKNCAdata()` (including the `pknca_warning_single_dose_aucs_unit` warning
  under `auto.interval.method = "legacy"`), and are recognized in metabolite
  ratio unit bases and CDISC ISO 8601 durations (`PPSTINT`/`PPENINT`,
  including `"P...W"` for weeks).

* `PKNCA.options()`, `PKNCAdata(options = )`, and `PKNCA.set.summary()` apply
  stricter option validation, and every option validator now signals a classed
  `pknca_error_invalid_option_<name>` error inheriting from
  `pknca_error_invalid_option`.  Inputs that were previously accepted (or
  warned on) and now error:
  * `debug` now defaults to `FALSE` (was `NULL`) and must be a single non-`NA`
    logical; `debug = NULL` errors instead of deleting the option.
  * `NULL` for any option whose default is not `NULL` (including `auc.method`).
  * `max.aucinf.pext` above `100` (used to warn) or `Inf`.
  * `Inf` for `min.span.ratio`, `min.hl.points`, or `tobit_n_points_penalty`.
  * `tau.choices` with zero, negative, or infinite values, or empty.
  * `progress` other than a logical flag, a title string, or a named list.
  * `max.hl.points` not strictly greater than `min.hl.points` at set time.
  * `PKNCAdata(options = )` names that are not PKNCA options (such as `check`
    or `default`), which now signal `pknca_error_invalid_option_check`.
  * `conc.na` vectors of length > 1, and `PKNCA.set.summary(rounding = )`
    lists without a single integer under `"signif"` (>= 1) or `"round"`.

* `span.ratio`, `ptr`, and the ratio parameter families (`ratio.*` and `mr.*`)
  now use `unit_type = "unitless"` rather than `"fraction"`, because they are
  ratios of two quantities rather than fractions of a whole.  In
  `pknca_units_table()`, their default unit label (`PPORRESU`, and `PPSTRESU`
  when two convertible sides of a `ratio.*` are reconciled) is `"unitless"`
  instead of `"fraction"` (`mr.*` still uses `"g/g"` or `"mol/mol"` when the
  base units identify a mass or amount of substance, and `"unitless"`
  otherwise).  A user conversion from `"fraction"` to `"%"` now leaves these
  ratio parameters unchanged while continuing to convert bioavailability
  (`f.*`, which stays `unit_type = "fraction"`).  Converting ratios to `"%"`
  now uses `PPORRESU = "unitless"` (defined as `"1"` in `units`, like
  `"fraction"`), which also converts the other unitless parameters (such as
  `r.squared`).  Fraction excreted (`fe`) keeps `unit_type = "amount_dose"` and
  converts automatically to `"fraction"` when amount and dose units are
  convertible.

* Multiple-dose MRT and Vss (`mrt.md.inf.obs`, `mrt.md.inf.pred`,
  `mrt.ivmd.inf.obs`, `mrt.ivmd.inf.pred`, `vss.md.inf.obs`,
  `vss.md.inf.pred`, `vss.ivmd.inf.obs`, `vss.ivmd.inf.pred`, and their
  historical aliases) now use the interval AUC, AUMC, and clearance over the
  dosing interval (`aucint.inf.*`, `aumcint.inf.*`, and `cl.int.inf.*` for
  `mrt.md.*` and `vss.md.*`, and `aucivint.inf.*`, `aumcivint.inf.*`,
  `aucivinf.*`, and `cl.ivint.inf.*` for `mrt.ivmd.*` and `vss.ivmd.*`)
  instead of `auclast`, `aumclast`, and `cl.last`.  When the last measurable
  sample precedes the end of the interval (`tlast < tau`), values change
  because `auctau` and `aumctau` are extrapolated to the end of the interval,
  so `aucinf - auctau` is the tail after `tau` rather than from `tlast`.  An
  interval whose length is not `tau` (`end - start != tau`) gives `NA` with
  the reason "The interval is not one dosing interval (end - start must equal
  tau)"; before, the result used the AUC to the end of the interval as if it
  were the AUC over `tau`.  Because these parameters are built on interval
  AUCs, they are now judged by the interval AUC-basis consistency check,
  refused at `end = Inf` (`pknca_error_aucint_infinite_end`), and offered
  only for `dosing = "steady_state"` in `pknca_interval_table()`.  The
  documentation for `pk.calc.mrt.md()` and
  `vignette("v03-selection-of-calculation-intervals")` now states that the
  steady-state MRT equation holds for linear (time-invariant) PK and takes the
  steady-state extrapolated `aucinf`, not a single-dose AUC.

* `c0` takes a nonzero concentration measured at the dose time as C0 only
  when it is above the first concentration after the dose (@billdenney).  One
  at or below it is a trough measured before the dose, as when a steady-state
  predose sample is recorded at the dose time, and C0 is back-extrapolated.
  The new method `"c0_above_c1"` of `pk.calc.c0()` does this, and it replaces
  `"c0"` first in the default order; `"c0"` is still used when `method`
  names it.  For a trough of 2 at the dose time followed by 80 and 64 at 0.25
  and 0.5 hours, `c0` was 2 and is now 100, and the parameters calculated
  from it (`aucivlast`, `cl.iv.last`, `mrt.iv.last`, and the others) change
  with it.  `pk.calc.c0()` now applies the BLQ and missing-value rules
  (`conc.blq`, `conc.na`) before its methods, as the AUCs do, and takes
  `options`:  for 10, 0, 30, and 20 at 0, 0.5, 1, and 2 hours, the BLQ zero
  is dropped, 10 is the trough, and `c0` is 45 (from 30 and 20), where it
  was 10.  The sparse IV AUCs and AUMCs (`pk.calc.aucivlast_sparse()` and
  the others) take a mean at time 0 as C0 by the same rule.

* Per-row imputation resolution in `get_impute_method()`, `pk.nca()`,
  `interval_add_impute()`, and `interval_remove_impute()` now reads the
  intervals column first and falls back to the `impute` argument of
  `PKNCAdata()` per row when the column is absent or a row's value is `NA` or
  `""`.  When both fall through, no imputation is performed (`NA_character_`),
  and `get_impute_method()` always returns one value per row of `intervals`.
  Previously, a method-string `impute` argument ignored an existing `"impute"`
  column and returned a single value, and `impute = ""` meant no imputation
  even with an `"impute"` column; `""` now falls back to the column as `NA`
  does, so an intervals column is turned off by removing it or setting its
  rows to `NA`.  A method string is checked even when no interval uses it.
  When `PKNCAdata()` generates intervals
  automatically, the interval builder writes its context default into the
  `impute` column only when `impute` is `NA`, `""`, or `NULL`; a method string
  leaves the generated intervals without a column default so the argument
  applies to every generated interval.  `choose.auc.intervals()` gained an
  `impute` argument forwarded to `pknca_interval_table()`.

* `checkProvenance()` is defunct and provenance no longer carries a hash; the
  `provenance` attribute records the session information (`sessionInfo`), date
  and time (`datetime`), and system information (`sysInfo`) of the session that
  created the object, and `print.provenance()` no longer prints a hash.
  Objects saved by earlier versions keep their `hash` field, which is ignored.
  `pknca_unit_conversion()` on a `PKNCAresults` object keeps its provenance
  rather than recording a new one; `update()` still records a new one.

* `PKNCAdose()` now uses existing `route` and `duration` columns in `data` when
  those arguments are omitted (with a message) and validates them, instead of
  overwriting them with `"extravascular"` and `0` as it used to while printing
  that it was using them.  `setRoute()` and `setDuration()` (on both
  `PKNCAdose` and `PKNCAconc`) behave the same way; passing an explicit value
  still replaces the column.  Code that passed data containing an unrelated or
  invalid `route` or `duration` column without overriding it now either uses
  those values or stops with a validation error (`pknca_error_invalid_route`,
  `pknca_error_dose_invalid_duration`, or `pknca_error_conc_invalid_duration`).
  `setDuration()` on a `PKNCAconc` with no `duration` column and no
  `duration` argument says that it assumes point concentration measurements.

* `superposition()` to steady state (`n.tau = Inf`) gives the exact steady
  state.  Once every time in a dosing interval is after Tlast, each further
  interval adds the last one's amount times `exp(-lambda.z * tau)`, so the rest
  is summed in one step.  It stopped when the last dosing interval added less
  than `steady.state.tol`, which with a half-life long compared with `tau` was
  short of steady state:  with `tau = 24`, the trough was 0.4% low at a 100 h
  half-life, 2.8% at 500 h, and 6.5% at 1200 h.  The `steady.state.tol`
  argument no longer changes the result and is deprecated.

* An AUC or AUMC over an interval that starts or ends between two samples
  (`pk.calc.auc()`, `pk.calc.aumc()` and their forms with an `interval`,
  `pk.calc.aucint*()`, `pk.calc.aumcint*()` and `pk.calc.aucabove()`)
  integrates each part of the segment between those samples by the method of
  the whole segment, so the AUCs of the parts add up to the whole.  The method
  was chosen for the part alone, which changed it in two cases.  For AUCall,
  the line from Clast down to the first BLQ sample after it was integrated as
  log in part:  with 1 at time 5 and BLQ at 7, `[5, 6]` gave 0.721 instead of
  0.75, and `[5, 6]` plus `[6, 7]` did not equal `[5, 7]` (@SAUMYARSH, #817).
  With `conc.blq = "keep"`, a fall to a BLQ sample within the profile was taken
  as after Tlast:  with 4 at time 1, BLQ at 2 and 6 at 3, `[1, 2]` gave 0
  instead of 2, while `[1, 3]` gave 5.  With `"lin-log"`, a part ending at or
  before the interval's own Tmax is linear, as before, so an interval cut after
  a second peak can still differ from the sum of its parts.  A linear AUMC, and
  an interval AUMC (weighted by the time since the interval's start), do not add
  up over parts in any case.

* `pk.calc.time_above()` (the `time.above` parameter) cleans concentrations
  as the AUC does, following the `conc.blq` and `conc.na` options (or
  arguments), instead of dropping missing values and keeping every zero.  With
  the default `conc.blq` (`middle = "drop"`), a BLQ concentration between
  measured ones is dropped, which changes the result:  for concentrations 6, 0,
  6, 0 at times 1 to 4 above 5, it is 2.17 instead of 0.5 (`conc.blq = "keep"`
  gives 0.5).  It also accepts `auc.method = "lin-log"`, where it used to stop
  with an internal error, and with `lin up/log down` it counts a fall through
  the threshold to a negative concentration, which it missed.

* Requesting an interval AUC or AUMC parameter (`aucint.*`, `aumcint.*`,
  `aucivint.*`, `aumcivint.*`, or their historical `.dose` aliases) or any
  parameter derived from one (such as `cl.int.*`, `clr.int.*`, `f.int.*`,
  `ratio.aucint.*`, `mr.aucint.*`, or `cav.int.*`) on an interval with
  `end = Inf` is now an error (`pknca_error_aucint_infinite_end`) raised by
  `assert_intervals()` (and therefore by `PKNCAdata()`, `set_intervals()`, and
  `pk.nca()`, including after direct edits to `data$intervals`).  The error
  names the matching non-interval parameter to use instead (for example,
  `aucinf.obs` for `aucint.inf.obs` and `auclast` for `aucint.last`), or asks
  for a finite interval end when no non-interval parameter exists
  (@billdenney, #815).

* When rows of the intervals that differ only in their imputation method split
  an interval (for example, `aucinf.obs` with `impute = "start_conc0"` and
  `half.life` without imputation), the results keep the imputation column, as
  if it were named in the `keep_interval_cols` option, so that each method's
  results stay apart even when their values agree.  `summary()`, `exclude()`
  with `FUN` (which stopped with "Should not see more than one" on such
  results), and the CDISC `PPGRPID` treat each method as its own interval, as
  they do for intervals told apart by a `keep_interval_cols` column
  (@billdenney, #812).

* `PKNCAconc()` and `PKNCAdose()` refuse a grouping column named for another
  grouping column or an NCA parameter followed by `_ref` or `_ref_vary` (for
  example, `subject_ref` with `subject`), because those names hold the
  secondary-parameter links (`pknca_error_group_col_ref_reserved`)
  (@billdenney, #812).  Any other grouping column ending in `_ref` or
  `_ref_vary` (for example, `arm_ref`) now emits one warning per object
  (`pknca_warning_group_col_ref_suffix`) and works in `pk.nca()` and
  `pknca_unit_conversion()`, including with secondary parameters and
  hand-made units tables.

* `pk.nca()`, and so `as_PKNCAresults()` on a `PKNCAdata` object, stops with an
  error (`pknca_error_no_results`) when it calculates no results:  when there
  are no intervals (a zero-row table given with `set_intervals()` or assigned
  directly), or when no group has concentration data in any of its intervals
  (@billdenney).  It warned and returned an empty `PKNCAresults` object, which
  `summary()` could not summarize.  A group without an interval or without
  data in an interval (for example, placebo) still only warns when other
  groups give results.

* `pk.calc.aucabove()`, and so `aucabove.predose.all` and
  `aucabove.trough.all`, now interpolates the time when the concentration
  crosses the threshold, and uses log interpolation on the measured
  concentrations (@SAUMYARSH, #696).  Measured concentrations below the
  threshold are no longer treated as BLQ, so a trough between two peaks is no
  longer dropped.  Results change when a profile crosses the threshold, and
  for log intervals when the threshold is not zero.

* A negative numeric dose amount is an error (`pknca_error_dose_negative`,
  naming the first rows and their count), in `PKNCAdose()` and again in
  `pk.nca()` for a dose made negative later, for example by `mutate()`
  (@billdenney).  Code that passed a negative dose before now stops.  A zero
  or missing dose amount is allowed as before, a dose row excluded with
  `exclude` is not checked, and a dose column that is not numeric is not
  checked here.

* The excretion rates `ertlst`, `ermax`, `ertmax`, and `erlst` are now `NA`
  when a collection with a volume has no concentration, as `ae`, `fe`, and
  `erint` already were (@billdenney, #729).  They were calculated
  from the other collections, with the reason "1 of 4 concentrations are
  missing"; the amount in that collection is unknown, so the rate of the
  interval is too.  The reason is unchanged, with "At least one concentration
  associated with a collection volume was missing" beside it.  A collection
  missing both its concentration and its volume, or a known concentration
  with a missing volume, leaves the rates as they were.

* The units of `volpk` (the total urine volume) are now the amount units over
  the concentration units, for example "ng/(ng/mL)" (which converts to "mL"),
  from the new unit type `"collected_volume"` (@billdenney).  `volpk` had the
  units of a volume of distribution, the dose units over the concentration
  units ("mg/(ng/mL)"), which do not describe a collected volume.  A units
  table from `pknca_units_table()` changes for `volpk` only, and `volpk` now
  has `NA` units when the amount units are not given.  `"collected_volume"`
  can also be used as the `unit_type` of a parameter added with
  `add.interval.col()`.

* `pknca_units_table()`, and so the units table that `PKNCAdata()` builds from
  the units given to `PKNCAconc()` and `PKNCAdose()`, now converts volumes to
  `"L"` and clearances to `"L/<time>"` (or `"mL/kg"` and `"mL/kg/<time>"` when
  the dose units have `"kg"` in the denominator, such as `"mg/kg"` or
  `"mg kg-1"`), renal clearances to `"L/<time>"`, collected
  volumes (`volpk`) to `"L"`, and `fe` to `"fraction"`, using `doseu_pref` and
  `timeu_pref` when they are given (@billdenney).  The new `volumeu_pref`
  argument of `PKNCAconc()` and `pknca_units_table()` replaces `"L"` and `"mL"`
  in those units (with `volumeu_pref = "mL"`, volumes and collected volumes are
  in `"mL"` and clearances in `"mL/<time>"`).  It must be a volume
  (`pknca_error_units_volumeu_pref_not_volume`), and it is ignored with a
  warning (`pknca_warning_volumeu_pref_without_auto_convert`) when automatic
  conversion is off.  Results with units therefore gain `PPSTRES` and
  `PPSTRESU` for those parameters.  A row of `conversions` for the same units replaces the
  automatic one, and units that do not convert (such as a dose per m^2) are
  left as they are.  `auto_convert = FALSE`, or the new option
  `auto_convert_units = FALSE`, keeps the earlier units tables.  Without the
  `units` package installed, nothing is converted automatically, and a
  message (`pknca_message_units_auto_convert_unavailable`) says so once.  With
  preferred units, a row of `conversions` for units that the preferred units
  leave unchanged is now applied instead of stopping with
  `pknca_error_units_pporresu_no_match`; the error remains for units that are
  not in the table.

* Renal clearance with a zero or negative AUC is `NA` with the reason "AUC is
  zero or negative", as total clearance (`cl.*`) is (@billdenney).  It was
  `Inf` for a zero AUC and a negative clearance for a negative AUC, with no
  reason.  This moves `pk.calc.clr()` and every renal clearance parameter:
  `clr.last`, `clr.all`, `clr.inf.obs`, `clr.inf.pred`, `clr.obs`, `clr.pred`,
  `clr.int.last`, `clr.int.all`, `clr.int.inf.obs`, and `clr.int.inf.pred`.
  A missing amount excreted or AUC gives `NA` as before, and a result longer
  than one has no reason attribute, as for the other vectorised functions.

* A calculation function that returns `NA` because of missing or unusable data
  now returns it with an `exclude` attribute that gives the reason, as the AUC
  functions already did, so that `pk.nca()` reports why (@billdenney, #727).
  The value is unchanged.  The functions are `pk.calc.cmax()`, `pk.calc.cmin()`,
  `pk.calc.tmax()`, `pk.calc.tmin()`, `pk.calc.tlast()`, `pk.calc.tfirst()`,
  `pk.calc.clast.obs()`, `pk.calc.aucpext()`, `pk.calc.cl()`, `pk.calc.f()`,
  `pk.calc.mrt()`, `pk.calc.mrt.iv()`, `pk.calc.mrt.md()`,
  `pk.calc.mrt.md.iv()`, `pk.calc.cav()`, `pk.calc.ctrough()`,
  `pk.calc.cstart()`, `pk.calc.ptr()`, `pk.calc.tlag()`, `pk.calc.deg.fluc()`,
  `pk.calc.ceoi()`, `pk.calc.totdose()`, and `pk.calc.dn()`; the vectorised
  ones give the attribute only for a result of length one.  For a result `x`
  such as `pk.calc.cmax(c(NA, NA))`:
  * these now fail:  `identical(x, NA)`, `isTRUE(all.equal(x, NA))`,
    `expect_equal(x, NA)`, `expect_identical(x, NA)`, and
    `expect_equal(x, NA_real_)`;
  * the attribute is carried by `x * 2` and by `data.frame(a = x)$a`;
  * `is.na()`, `ifelse()`, `c()`, `sapply()`, `sum()`, `max()`, and `paste()`
    are unaffected;
  * `as.numeric(x)` drops the attribute (giving `NA_real_`, where `cmax`,
    `cmin`, `tmax`, `tmin`, `tlast`, and `tfirst` gave a logical `NA`).

* Parameter names and descriptions follow one style, so some column headers of
  `summary()` and some descriptions change (@billdenney):
  * Pretty names write lambda.z as math (`$\lambda_z$`), including "Number of
    points used for $\lambda_z$", and prose, descriptions, and messages call
    it `lambda.z`.  The method text for a manual half-life selection is
    "Lambda z: Manual selection", in the CDISC spelling.
  * Pretty names are in sentence case ("Interval start", "Interval end",
    "Total urine volume", "Time above concentration").
  * AUMC, interval AUC, and MRT variants are written like the AUC ones
    ("AUMClast", "AUMCinf,obs", "AUCint,last", "MRTlast").
  * Qualifiers read "based on" ("Renal clearance (based on AUClast)",
    "Bioavailability (based on AUCinf,obs)"), "for IV dosing" replaces "IV
    dose interval", and "for multiple dosing" replaces "for multiple-dose".
  * Pretty names that were shared by several parameters now tell them apart
    ("Cav (based on AUCint,last)", "AUC above predose", "AUC above trough",
    "Sparse AUMClast standard error").
  * Descriptions write the display names with commas ("AUCinf,obs") and
    "Dose-normalized" with a hyphen.

* `PKNCAconc()` no longer adds `volume` and `duration` columns to the data when
  those arguments are not given.  They are only used by urine and fecal
  calculations, so most datasets carried two columns of `NA` and `0` that
  nothing read (#166).  The object's column map changed to match:
  `x$columns$volume` and `x$columns$duration` are `NULL` unless the argument was
  given, where before they held the literal names `"volume"` and `"duration"` on
  every object.  Code that reads one of those and passes it on will now pass
  `NULL` rather than a column name, so guard for it (this broke `aNCA`, which
  forwarded `x$columns$volume` into a function that only tested `missing()`).
  Requesting an excretion rate parameter (`ermax`, `ertmax`, `ertlst`) without a
  `duration` is an error naming those parameters.
  The error class for a missing volume changed from `pknca_error_missing_volume`
  to `pknca_error_missing_conc_input`, which now covers both inputs.

* Requesting a parameter that needs a sample volume (`ae`, `fe`, `volpk`,
  `clr.last`, and similar) when no `volume` was given to `PKNCAconc()` is now
  an error naming those parameters, rather than silently reporting them as
  not calculated (#194).

* `pk.nca()` now runs `assert_intervals()` on the intervals of the `PKNCAdata`
  object it is given, so intervals assigned directly to `data$intervals` after
  `PKNCAdata()` get the same checks as intervals given to `PKNCAdata()` or
  `set_intervals()`.  Previously a direct assignment skipped them, so an
  interval column that is not a grouping column, an NCA parameter, or listed in
  the `keep_interval_cols` option was silently ignored; it is now the
  `pknca_error_invalid_interval_columns` error, as it already was in
  `PKNCAdata()`.  Add such columns to `keep_interval_cols`, or drop them, before
  calling `pk.nca()` (this broke `aNCA`, whose test fixtures assign intervals
  that carry `DOSETRT`, `ROUTE`, and `STUDYID`). (@billdenney)

* The `exclude_half.life` and `include_half.life` columns must now be logical
  (`TRUE`/`FALSE`/`NA`).  A non-logical column (e.g. character `"yes"`)
  previously was accepted silently and excluded or included nothing; it is now
  an error.  Likewise, an `exclude_half.life` or `include_half.life` column name
  that does not exist in the data previously created an all-`NA` column silently
  (so a typo deactivated the point selection); it is now an error naming the
  missing column (#583).

* `include_half.life` and `exclude_half.life` cannot both be used for the same
  interval; doing so is an error (#406).

* `pk.calc.half.life()` with `manually.selected.points = TRUE` (and `pk.nca()`
  with `include_half.life`) now raises an error
  (`pknca_error_halflife_manual_before_end_of_dose`) when a selected point that
  would enter the fit lies at or before the end of the last dose
  (`max(time.dose + duration.dose)`), naming the offending times and the
  end-of-dose time; previously such points were silently dropped.  In direct
  calls to `pk.calc.half.life()`, `tmax` and `tlast` (when not supplied) are
  now computed before the end-of-dose filter so that they agree with `pk.nca()`:
  when the peak is at the end of an infusion or at the time of an IV bolus,
  `tmax` is that time, and with `allow.tmax.in.half.life = FALSE` the first
  point after it stays eligible for the fit.  A dose with a missing
  `duration.dose` ends no earlier than its dose time, so such a dose is no
  longer ignored when finding the end of the last dose (@billdenney, #791).

* In `pk.nca()`, a dose (such as an infusion) that started before an interval
  and is still running at its start now bounds the earliest half-life point by
  its end (`time.dose + duration.dose`), using the latest end of any dose of the
  group starting before the interval end.  Previously, only doses starting
  within the interval were passed to `pk.calc.half.life()`.  Other parameters
  keep the interval's own doses (@billdenney, #797).

* `group_vars()` on a `PKNCAresults` object now includes `start` and `end`,
  so code that groups or joins results by `group_vars()` also matches on the
  interval.  For sparse PK results, it omits the subject column, matching
  `getGroups()` and the columns of the results.

* The pre-existing `pknca_*` condition classes were renamed to carry an explicit
  `error`/`warning`/`message` element, so code that catches them by class must
  be updated.  For example, `pknca_conc_none` is now
  `pknca_warning_no_concentration`, `pknca_no_intervals` is now
  `pknca_warning_no_intervals`, and `pknca_all_warnings_no_results` is now
  `pknca_warning_no_results`, and `pknca_sparse_auclast_change_auclast` is now
  `pknca_error_auc_last_type_override`.

* With `verbose = TRUE`, `pk.nca()` reports one "Starting PK NCA calculations."
  message (condition class `pknca_message_pk_start`) in place of the separate
  dense and sparse start messages (classes `pknca_message_dense_pk_start` and
  `pknca_message_sparse_pk_start`), since there is now one pass.

* To supply `PPANMETH`, the AUC and AUMC calculation functions (`pk.calc.auc()`,
  `pk.calc.aumc()`, and their `.last`, `.all`, `.inf`, `.inf.obs`, and
  `.inf.pred` variants; the `pk.calc.aucint*()` and `pk.calc.aumcint*()`
  families; `pk.calc.auclast_sparse()` and `pk.calc.aumclast_sparse()`) and
  `pk.calc.half.life()` with manually selected points return their value with a
  `"method"` attribute, such as `"AUC: lin up/log down"`.  `pk.nca()` moves it
  into `PPANMETH` and removes it, so `pk.nca()` results are unchanged, but a
  direct call keeps the attribute, and it carries through arithmetic on the
  value.  Code that compares a direct result to a bare number with `identical()`
  or `testthat::expect_equal()` will now fail on the attribute; use
  `as.numeric()` to drop it (this broke a `pmxTools` test).  (#457)

* `pk.nca()` calculates the sparse and dense parameters of a group in one pass
  instead of two.  The exported `pk.nca.interval()` therefore no longer takes a
  `sparse` argument, and takes `conc.sparse`, `time.sparse`,
  `conc.sparse.group`, and `time.sparse.group` (the pooled individual samples)
  alongside the mean profile in `conc`/`time`.  Those four names, and
  `subject`, can also be named in a `formalsmap`.  The results are unchanged.

* **Breaking for packages that register their own NCA parameters:** the
  `sparse` argument of `add.interval.col()` is retired.  `sparse = TRUE` is now
  an error; register a sparse-only parameter with `FUN = NA` and
  `FUN_sparse = <the calculation function>` (and `formalsmap_sparse` in place
  of `formalsmap`) instead, which is what now makes a parameter sparse-only.
  An explicit `sparse = FALSE` is still accepted and does nothing.  Registry
  entries no longer carry a `sparse` field:  `get.interval.cols()[[<name>]]`
  has no such element, and `pknca_parameter_table()$sparse` -- which reports
  whether a parameter needs sparse data -- is derived from the registration.
  A newly registered sparse-only parameter requested for dense data is refused
  the way the `_se`/`_df` companions are; the deprecated `sparse_*` names are
  still only skipped.

* On sparse PK data, `auclast` and `aumclast` are now estimated with the sparse
  methods (the Bailer point estimate with the Nedelman-Jia/Holder standard
  error) instead of a trapezoid on the arithmetic-mean profile, and the new
  `auclast_se`, `auclast_df`, `aumclast_se`, and `aumclast_df` parameters report
  the standard error and degrees of freedom.  The values match `sparse_auclast`
  and `sparse_aumclast`, which still work, and every parameter derived from an
  AUC (`cl.last`, `mrt.last`, `vz.last`, the dose-normalized variants, ...) now
  picks the sparse estimate up by name.  Because the sparse methods are
  linear-trapezoidal only, `auclast` on sparse data no longer follows the
  `auc.method` option (`pk.nca()` says so when the option asks for anything
  else), and `pk.calc.sparse_auc()` (whose `method` now defaults to `"linear"`,
  as in `pk.calc.sparse_aumc()`) stops with `pknca_error_sparse_auc_method`
  for any `method` other than `"linear"` instead of silently ignoring it.
  Requesting one of the new `_se`/`_df` parameters for dense data is an
  error rather than an empty result.

* The eleven interval-specification names that requested sparse calculations
  before -- `sparse_auclast`, `sparse_auc_se`, `sparse_auc_df`,
  `sparse_aumclast`, `sparse_aumc_se`, `sparse_aumc_df`, `cl.sparse.last`,
  `mrt.sparse.last`, `kel.sparse.last`, `vss.sparse.last`, and `vz.sparse.last`
  -- are deprecated.  Only the first three were in a release (PKNCA 0.12.1 and
  earlier); the other eight were added during this development version and are
  deprecated before their first release.  They still calculate and give the
  same values as their unified replacements, warning once per session with the
  unified name to use instead; the old names keep working.  The functions
  behind them (`pk.calc.sparse_auclast()`, `var_sparse_auc()`, `cov_holder()`,
  and the rest) are not deprecated:  they are what the unified estimators call
  (@billdenney, #810).

* On sparse data, both `vz.last` and the deprecated `vz.sparse.last` divide
  sparse clearance by the `lambda.z` fitted on the arithmetic-mean profile (the
  standard toxicokinetic approach, returning `NA` when the mean profile has too
  few points after its peak to fit one, and excluded by half-life exclusion
  rules) rather than by `1/MRT`.  All eleven deprecated sparse parameter names
  therefore match their unified replacements -- `kel.last`, like the rest of
  PKNCA's `kel` family, is `1/MRT`, so it matches `kel.sparse.last`; ask for
  `lambda.z` for the terminal rate constant itself (@billdenney, #810).

* The `.dose` interval parameters (`aucint.last.dose`, `aumcint.inf.pred.dose`,
  and the rest of the `*int.*.dose` family) are deprecated now that every
  `aucint` parameter is dose-aware (#539).  Each is an earlier name of the
  parameter without `.dose`:  it gives that parameter's value, under the name
  requested, and warns once per session (`pknca_warning_deprecated_parameter`).

* Bioavailability names the AUC basis it is built on: the `f` parameter is
  renamed `f.inf.obs` (AUCinf,obs-based), joined by the new variants
  `f.inf.pred`, `f.last`, `f.all`, `f.int.last`, `f.int.all`, `f.int.inf.obs`,
  and `f.int.inf.pred`, matching how the `clr.*` family is named.  An interval
  specification requesting the old name `f` gets an error pointing at
  `f.inf.obs`.  `f.inf.obs` takes `dose1`/`auc1` from the reference interval
  and calculates `dose2`/`auc2` in its own interval as `totdose` and
  `aucinf.obs`; `dose2` and `auc2` interval columns are ignored (#76).

* `pk.calc.auciv_pbext()` gains `conc` and `time` arguments. The percent
  back-extrapolated (`aucivpbextlast`, `aucivpbextint.last`, and the rest) is
  now `NA` unless a concentration was measured at time 0.  Without one, the AUC
  it compares against either cannot be calculated or, for the `aucint` family,
  already extrapolates back to time 0 with `conc.origin`, so it does not
  describe the observed part of the IV AUC (#352).

* Migrated input validation across the package from base R checks
  (`stopifnot()`, `is.character()`, `is.numeric()`, etc.) to `checkmate`
  assertions, and standardized error/warning signaling on classed
  `rlang::abort()`/`rlang::warn()` conditions (e.g. `pknca_error_*`,
  `pknca_warning_*`) instead of unclassed base `stop()`/`warning()`. This
  makes failure modes catchable by class rather than by matching message
  text. As a side effect, some validations became stricter (rejecting
  previously-accepted edge cases like non-finite numbers); see the entries for
  `pk.calc.aucabove()` and `get_impute_method()`.

* `pk.calc.aucabove()` now requires `conc_above` to be finite. Previously,
  `Inf` or `-Inf` were silently accepted and produced a degenerate result
  (AUC of 0 for all profiles, since `conc - Inf` is always `-Inf`). Passing
  a non-finite `conc_above` now raises an error instead.

* `get_impute_method()` now requires `impute` to be an atomic scalar (via
  `checkmate::assert_scalar()`). Previously, a bare `length(impute) == 1`
  check meant a length-1 list (e.g. `list("start_conc0")`) could pass through,
  relying on `%in%`'s implicit list coercion downstream instead of failing
  clearly. Passing a list now raises an error instead.

* An interval AUC or AUMC to infinity (`aucint.inf.obs`, `aucint.inf.pred`,
  and what is calculated from them, such as `cav.int.inf.*`) over a finite
  interval that runs past the last measurable concentration, when the
  half-life is not estimable, uses `AUCall` for the region after the last
  measurable concentration, and the method (`PPANMETH`) column says so
  ("Extrapolation: AUCall (half-life not estimable)").  PKNCA 0.12.1 gave `NA`
  there, excluded with the half-life's reason.  For example, for
  `10*(exp(-0.15*t) - exp(-2*t))` sampled at 0, 0.5, 1, 2, 4, 8, 12, and 24
  hours with every point excluded from the half-life, `aucint.inf.obs` and
  `aucint.inf.pred` over 0 to 48 hours are 59.24, not excluded, where PKNCA
  0.12.1 gave `NA` with "Too few points for half-life calculation
  (min.hl.points=3 with only 0 points)".  The new `aumcint.inf.*`,
  `aucivint.inf.*`, and `aumcivint.inf.*` do the same, and the IV forms report
  the method of the interval AUC they start from (@billdenney).

* The half-life exclusion rules (`exclude_nca_span.ratio()`,
  `exclude_nca_min.hl.r.squared()`, `exclude_nca_min.hl.adj.r.squared()`, and
  the new Tobit residual rules) no longer exclude the interval AUCs and AUMCs
  (`aucint.*`, `aumcint.*`, `aucivint.*`, `aumcivint.*`, and their
  dose-normalized forms), the IV AUCs and AUMCs to last or all (`aucivlast`,
  `aucivall`, `aumcivlast`, `aumcivall`), or the parameters that depend on the
  half-life only through them (such as `cl.int.inf.*`, `cav.int.inf.*`,
  `mrt.int.inf.*`, `vss.int.inf.*`, `kel.int.inf.*`, `thalf.eff.int.inf.*`,
  `f.int.*`, `cl.iv.last`, `mrt.iv.last`, and `vss.iv.last`).  A half-life that
  fits poorly can still extrapolate well over a short span within an interval;
  the method (`PPANMETH`) column still says when the half-life was used.
  Parameters that also depend on the half-life another way, such as
  `aucinf.obs`, `aucivinf.obs`, `vz.int.inf.*`, and `vz.iv.last`, are still
  excluded.  The set is computed from the parameter registry, so a parameter
  added later follows the same rule (@billdenney, #806).

* On R 4.1 and 4.2, an argument that must be one value now gives its classed
  error (see "Bug fixes") when it is given a longer value, as it does on R 4.3
  and later (@billdenney).  R before 4.3 used the first element of the value
  in some uses (R 4.1 warned "the condition has length > 1 and only the first
  element will be used"), so these calls gave a result there and now stop:
  - on R 4.1 only, as R 4.2 already stopped with an R error:  `check` of
    `pk.calc.auc()` and its siblings and of `pk.calc.ceoi()` (for example,
    `check = c(TRUE, FALSE)`), `duration.dose` of `pk.calc.ceoi()`,
    `manually.selected.points` of `pk.calc.half.life()`, `summarize_n` of
    `summary()`, `default` of `PKNCA.options()`, `scaling` of
    `be_fit_model_single()`, `auc` of `pk.calc.auciv.int()` and `aumc` of
    `pk.calc.aumciv.int()`, and `lambda.z.n.points` of the sparse AUCinf and
    AUMCinf;
  - on R 4.1 and 4.2:  `lambda.z` of the sparse AUCinf and AUMCinf, and
    `not_calculated` of `summary()`.

  A flag (`check`, `manually.selected.points`, `summarize_n`, `default`, and
  `scaling`) is checked by rules written out from what R does with one value,
  not by evaluating it, so every one value that gave a result still gives the
  same result on every R version.

## Changes to automatically generated calculation intervals

When `PKNCAdata()` is given no `intervals`, the intervals it generates now take
their parameters from `pknca_interval_table()` rather than the hard-coded set of
AUClast, Cmax, Tmax, and half-life from PKNCA 0.12.1.  Each interval gets the
parameters and the imputation that suit its context: a single dose, the first
dose of a regimen, a later dosing interval, or the last dose at steady state.
Set the new `auto.interval.method` option to go back to the 0.12.1 parameter
lists:

``` r
PKNCA.options(auto.interval.method = "legacy")
```

**Default results change.**  Four things differ from PKNCA 0.12.1 for an
analysis that relied on the generated intervals:

* Single-dose data gets one interval from the dose to infinity instead of a 0 to
  24 hour window (`auclast`) plus a window to infinity (`cmax`, `tmax`,
  `half.life`, and `aucinf.obs`), so the interval no longer assumes that time is
  measured in hours.  There is no longer a separate `auclast` over 0 to 24;
  `auclast` now runs to infinity.  When `single.dose.aucs` is set by the user
  (passed to `choose.auc.intervals()`, in `PKNCAdata(options = )`, or via
  `PKNCA.options()` to a value other than the default), single-dose data still
  use those intervals as given, shifted to the dose time with no automatic
  imputation added, across all routes and sparse designs.
* Generated intervals now carry context-specific imputation where PKNCA 0.12.1
  applied none, for both dense and sparse designs:  the single-dose interval
  and the first dosing interval carry `start_predose_conc0`, a later dosing
  interval before steady state carries `start_cmin`, and the steady-state
  interval after the last dose carries `start_predose`.  For an IV bolus (dense
  or sparse),
  `c0` is never calculated from imputed concentrations:  whenever an interval
  carries imputation, `c0` and any parameter depending on `c0` alone
  (`ratio.c0`, `mr.c0`) are split onto an unimputed row, and
  `pk.nca()` also evaluates `c0` (and any parameter depending on `c0` alone)
  from the unimputed data even when imputation is supplied via `PKNCAdata()`,
  `interval_add_impute()`, or a hand-written `impute` column.  **AUC values
  change when no sample sits at the start of the interval**, because the
  concentration at the start is now imputed rather than the AUC being
  unavailable.  For a profile sampled at 0.25, 1, 2, 4, 8, and 24 hours after a
  dose at time 0, `auclast` and `aucinf.obs` used to be `NA`, excluded with
  "Requesting an AUC range starting (0) before the first measurement", and are
  now integrated from 0 hours with a concentration of 0 imputed there.
* The default parameter sets change from PKNCA 0.12.1:
  - A single dose (`[0, Inf]`) calculates `auclast`, `cmax`, `tmax`,
    `count.conc`, `half.life`, `aucinf.obs`, `aucpext.inf.obs`, and `cl.inf.obs`
    (plus `c0` for an IV bolus or `ceoi` for an IV infusion), gaining
    `count.conc`, `aucpext.inf.obs`, and `cl.inf.obs`.
  - A dosing interval reports `aucint.inf.obs`, the AUC over the interval
    extrapolated to its end, in place of `auclast`, which PKNCA 0.12.1
    calculated on every dosing interval.  The first dosing interval (from the
    first recorded dose to the second) reports `cmax`, `tmax`, `count.conc`, and
    `aucint.inf.obs` (plus `c0` or `ceoi` for IV); a later dosing interval
    before steady state adds `ctrough` and `half.life`; and the steady-state
    interval after the last dose adds `cl.int.inf.obs` too.  A dosing interval
    before steady state gains no clearance, because the dose divided by the AUC
    over one dosing interval is larger than the clearance until steady state.
  - When the first recorded dose in the data is not the regimen's first dose
    (for example, doses at 48 and 72 hours with a predose sample at 47.9 hours),
    its interval is still treated as a first dose:  `start_predose_conc0`
    carries the predose sample to the dose time rather than imputing zero, and
    `ctrough` and `half.life` are not requested.  Without a sample at 48 hours
    exactly, PKNCA 0.12.1 generated only the steady-state interval there
    (`[72, 96]` with `auclast`, `cmax`, and `tmax`).
  - Of the parameters PKNCA 0.12.1 calculated, `cmax`, `tmax`, `half.life`,
    and `aucinf.obs` keep their values when a sample sits at the start of the
    interval.  `auclast` is not unchanged:  for a single dose it runs to
    infinity instead of to 24 hours, and a dosing interval no longer calculates
    it (it reports `aucint.inf.obs` instead).
* An IV infusion whose duration lasts at least through the last concentration
  sample of its interval (`dose time + duration >= last sample time`) gets the
  continuous-infusion parameters (no `ceoi`), while a shorter infusion gets the
  infusion parameters (with `ceoi`).

`auto.interval.method = "legacy"` restores all four.

* `choose.auc.intervals()` matches sample times to interval boundaries within a
  tolerance rather than exactly.  A sample drawn a little before its nominal
  time, such as a trough at 167.5 hours or a predose sample at -0.05 hours, now
  bounds the interval it belongs to.  The window is the new
  `auto.interval.tolerance` option, a fraction of the interval's length that
  defaults to 0.05.  It only reaches backward, so a concentration drawn after a
  dose no longer stands in for the predose sample.
* `find.tau()` takes the interval from the new `find.dose.regimen()` (the period
  of the segment with the most doses) and no longer reports an interval that
  matches no real dose spacing.  Dose times are sorted first and the ones that
  repeat are dropped, so the order they arrive in and a dose recorded twice no
  longer change the answer.  An interval that the whole pattern of doses
  repeats over (for at least two complete intervals) is looked for before
  anything is read as a missed dose, so a regimen with a regular gap in it,
  such as dosing three times a day at 0, 6, and 12 hours, is reported as a daily
  interval rather than a 6 hour one with doses missing overnight.  Dose times
  are compared on the log scale within a tolerance rather than exactly, so a
  dose recorded at 23.6 hours is a daily dose, and dose times that floating
  point cannot hold exactly, such as dosing three times a day with time
  measured in days, are recognized as evenly spaced.  Missed doses and doses
  off schedule give the underlying interval with a new
  `"pknca_warning_tau_irregular_dosing"` warning that names them, rather than a
  wrong interval passed silently into `mrt.md.*` and `vss.md.*`:
  three-times-daily dosing with a dose not given stays three times daily, and a
  dose off schedule among daily doses gives a daily interval.  (@billdenney)
* The new `find.dose.regimen()` describes the dosing regimen of one subject as
  a table with one row per segment:  the period the doses repeat over, the dose
  times within one period (`offsets`), a nominal label such as `"BID"`, and
  counts of missed and off-schedule doses.  It and `find.tau()` take a `timeu`
  argument; with it and no `tau.choices`, intervals are matched to the usual
  nominal intervals from every 4 hours to every 12 weeks, and a unit that
  cannot be converted to hours is an error.  An interval that matches no
  nominal one gives a new `"pknca_warning_tau_not_nominal"` warning, and a
  change of regimen within the dose times gives a new
  `"pknca_warning_tau_regimen_change"` warning; both messages include the
  regimen table.  (@billdenney)
* `PKNCAdata()`, `choose.auc.intervals()`, and the `tau` that `pk.nca()` detects
  for multiple-dose parameters now use the time unit of the concentration data
  (the `timeu` given to `PKNCAconc()`) when matching the dosing interval, through
  a new `timeu` argument to `choose.auc.intervals()` and `pk.nca.interval()`.
  **Times without a unit are taken to be hours**, as date-times already were,
  so the built-in nominal intervals (every 4 hours to every 12 weeks) apply to
  them too:  `find.tau(c(0, 24, 50))` is 24 (once daily) rather than the median
  spacing of 25.  **Results change:**  dose times recorded a little early or
  late give the nominal interval (24 rather than, say, 24.5 hours), which moves
  the interval generated for the last dose and multiple-dose parameters such as
  `mrt.md.obs`, and an interval that matches no nominal interval, such as
  dosing every hour, now gives a `"pknca_warning_tau_not_nominal"` warning
  where it was silent.  Data recorded in minutes or days without saying so are
  compared with intervals in hours and usually give that warning; give `timeu`
  to `PKNCAconc()` to avoid it.  A unit that cannot be converted to hours (or
  `timeu = NA` to `find.tau()` and its relatives) leaves the interval to the
  dose times, as before.  (@billdenney)
* After a change of regimen in a group's dose times (more than one segment from
  `find.dose.regimen()`), `choose.auc.intervals()` and so `PKNCAdata()` choose
  the intervals by segment:  one steady-state interval for each segment at its
  own period, the interval after the first dose, and the interval after any
  other dose that is sampled densely (at least `dense.samples` samples, 3 by
  default, within one period after it).  Each usable sample counts once:  by its
  nominal time when the data carry `time.nominal` (which must share the actual
  times' origin; nominal times that restart at each dose fall back to the actual
  times with a `"pknca_warning_intervals_nominal_restart"` warning), by its
  actual time otherwise, and not at all without a concentration.  An earlier
  segment's steady-state interval ends at the dose that starts its next cycle,
  so it never contains a later dose, and like the interval after the last dose
  it needs only a sample at its end.  The last dose uses the last segment's
  period even when an earlier segment has more doses.  When a dosing interval
  coincides with a segment's steady-state interval, the steady-state interval
  supersedes it while keeping every imputation-split row of each interval (such
  as the unimputed `c0` row alongside the imputed primary row for an IV bolus).
  A new `"pknca_warning_intervals_by_segment"` warning, also a
  `"pknca_warning_tau_regimen_change"` warning, names the segments and each
  distinct interval window.  **Results change for dense data with a regimen
  change:**  the last-dose interval used the period of the segment with the
  most doses, and every sampled dosing interval got an interval.  Sparse data
  and a single regimen keep their intervals, except where the interval for the
  last dose used to contain a later recorded dose (see the next item).
  `choose.auc.intervals()` gains the `time.conc.nominal`,
  `time.dosing.nominal`, `dense.samples`, and `conc` arguments; the nominal
  times are checked (numeric, one per time) only when they are used.
  (@billdenney)
* The interval for the last dose no longer contains a later recorded dose, for
  sparse and dense data and with or without a change of regimen.  When dose
  times are recorded a little early it starts at the dose that begins the last
  cycle:  once-daily doses at 0, 24.3, and 47.8 hours used to give an interval
  from 24.3 to 48.3, which contains the dose at 47.8, and now give the last
  cycle from 47.8.  Each dose is matched to its place in the regimen rather
  than counted in whole periods from the first dose, and when the last two
  doses are less than a period apart at the same place in the regimen, the
  interval starts at the last dose.  (@billdenney)
* Without the units package, a time unit other than `"hr"` now gives a
  `"pknca_message_tau_units_fallback"` message, once for each group, saying
  that the dosing interval is the one found in the dose times and that
  installing units enables the comparison with the nominal intervals.
  `find.dose.regimen()` and `find.tau()` used to stop for such a unit, and
  `PKNCAdata()` and `pk.nca()` fell back silently.  (@billdenney)
* `PKNCAdata()` stops with a `"pknca_error_no_intervals"` error when no group
  gets an automatically generated interval, after the warnings that say why for
  each group.  It used to stop with an unrelated error about a
  `data_intervals` column.  (@billdenney)
* The interval generated for the last dose now starts at the first dose of the
  last complete dosing cycle, so a regimen giving more than one dose per
  interval no longer gets an interval that contains a dose that was never
  recorded.  Twice-daily doses ending at 106 hours give 96 to 120 hours rather
  than 106 to 130.
* `choose.auc.intervals()` gains `route`, `sparse` and `route.dosing`
  arguments, and `PKNCAdata()` passes the routes recorded with the doses, so
  an intravenous bolus uses the C0-back-extrapolated family (`c0`, `aucivlast`,
  `aucivinf.obs`, `aucivpext.inf.obs`, `aucivpbext.inf.obs`, `cl.iv.inf.obs`,
  `aucivint.inf.obs`, `cl.ivint.inf.obs`), an infusion keeps the plain family
  plus `ceoi`, and a sparse design gets the same parameters and default
  imputation as the matching dense design.  A group giving more than one route
  gives a new `"pknca_warning_multiple_dose_routes"` warning, and each
  generated interval uses the route of the dose that governs it.
* `choose.auc.intervals()` passes `options` to `find.tau()`, so `tau.choices`
  given to `PKNCAdata(options = )` is honored when intervals are chosen.
* A concentration group with no dose rows gives no intervals with a
  `"pknca_warning_no_dose_times_for_group"` warning instead of aborting, and a
  group with no samples after its dose gives no intervals rather than intervals
  that cannot be calculated.  When the dosing interval cannot be determined, the
  interval that would have been generated for the last dose is reported as
  dropped with a new `"pknca_warning_no_tau_for_intervals"` warning.
* Two doses separated by a washout, such as two treatment periods in one group,
  give an interval for each dose instead of one AUClast spanning the washout.
* `PKNCAdata()` no longer aborts when sparse concentration data are given
  without intervals; the sparse concentrations were passed through to the
  interval specification, where they were rejected as an unknown column.

(@billdenney, #642)

## Time to steady state (`pk.tss()`)

### Breaking changes

* Time to steady state (`pk.tss()`, `pk.tss.monoexponential()`, and
  `pk.tss.stepwise.linear()`) changes its results in these ways
  (@billdenney):
  * Every result now has the `"estimates"` attribute (see New features), so
    comparing a result with a plain data frame by `identical()` or
    `testthat::expect_equal()` fails on the attribute.  Compare without it
    (for example, `expect_equal(..., ignore_attr = "estimates")`).
  * The `single` monoexponential output fits each treatment's own troughs.
    Before, every treatment was given the fit of all the data (in the
    example data, 27.88 for both treatments where the treatments alone give
    29.52 and 26.17).  The documentation, which said that `single` fits all
    the data, now says that it fits each treatment.
  * The `population` output always has one row per subject, with the
    subject's `treatment` when the data have more than one treatment (after
    `subject`, before the estimates).  Before, it had one row without a
    `subject` column when the selected model had no random effect on Tss,
    and it had no `treatment` column, so with treatments its rows were
    cross-joined with the `single` output (24 rows for 12 subjects, each
    subject under every treatment).  A factor `subject` keeps its levels.
  * `pk.tss.stepwise.linear()` with fewer dose times than `min.points`
    returns `data.frame(tss.stepwise.linear = NA_real_)` instead of a bare
    `NA`, which `pk.tss()` merged into a column named `y`.  The estimate is
    a numeric `NA` (it was a logical `NA`) when steady state is not found.
    Code that tests `identical(x, NA)` should read the column instead.
  * With `subject`, two records for the same subject, treatment (if given),
    and time are an error (`pknca_error_tss_duplicate_rows`, also
    `pknca_error_duplicate_rows`) when `check = TRUE`.  Every record given
    is checked, before missing and BLQ concentrations are handled and
    before the troughs are selected, so a repeated record is an error even
    at a time that is not a dose time.  They were fitted together:  plasma
    and blood rows that no group separated gave a Tss of 31.6 where plasma
    alone gives 27.1.  Without `subject`, repeated times are pooled troughs
    and are still allowed.
  * When `check = TRUE`, a missing value in `subject` or `treatment` is an
    error (`pknca_error_tss_subject_na` or `pknca_error_tss_treatment_na`).
    Those rows were used with a missing group.
  * Of the warnings that nlme gives while fitting the candidate population
    models, only those of the selected model are given, as one
    `pknca_warning_tss_population_fit_warning` that quotes them; those of
    the other candidates do not bear on the estimate and are no longer
    given.  A gnls fit for `individual` or `single` that fails (`NA`) gives
    `pknca_warning_tss_individual_fit_failed`, where it was silent (gnls
    printed its reason), and warnings of a gnls fit that gives an estimate
    are one `pknca_warning_tss_individual_fit_warning`.  A subject (or
    treatment) with fewer than three troughs is not fit:  its estimate is
    `NA` with `pknca_warning_tss_insufficient_data`.  With
    `verbose = TRUE`, each candidate's warnings are shown as a
    `pknca_message_tss_candidate_warnings` message.  Because the warnings
    are caught as they are raised, under `options(warn = 2)` a candidate is
    no longer dropped for its warnings, so the selected model can differ
    there; the selected model's warning then becomes the error.
  * A confidence interval that nlme cannot compute gives
    `pknca_warning_tss_interval_failed`, and the `"estimates"` attribute
    says why.
  * Through `pk.tss()`, the `level` argument is now also the confidence
    level of the monoexponential intervals (see New features).

* The BLQ rules (`conc.blq`) of time to steady state are applied to each dose
  profile within each subject (and treatment) on its own, with each predose
  sample ending the profile of the dose before it, so which troughs are fitted
  can change (@billdenney).  Before, they were applied across all subjects and
  all doses pooled:  a zero trough between two doses (for example, a 24 h zero
  trough after a positive 2 h post-dose peak in a full profile, or a subject's
  zero trough between positive troughs of other subjects or doses) was treated
  as a "middle" BLQ and dropped under the default rules, although it ends the
  preceding dose's profile ("last" when post-dose concentrations are positive,
  or "first" when the dose profile is all BLQ) and is kept.  With trough-only
  data, each zero trough is a profile of its own and so follows the "first"
  rule.  With the rules by Tmax, each dose profile uses its own Tmax rather
  than the pooled Tmax in row order.  In PKNCA's test data, with one
  subject's troughs at 1 to 3 hours below the limit of quantification, that
  subject's zeros at 2 and 3 hours were dropped and are now kept:  its
  individual Tss changes from 8.20 to 15.04 hours and the population Tss from
  4.68 to 4.70.  Data whose only zero troughs are at the first dose of every
  subject do not change.  A subject whose troughs are all zero keeps them all
  with the default rules, as `clean.conc.blq()` does for one profile.  Without
  `subject`, each treatment's dose profiles are cleaned on their own, and
  without either, all concentrations are split by dose time.

### New features

* `pk.tss()`, `pk.tss.monoexponential()`, and `pk.tss.stepwise.linear()` say
  how each estimate came about, in an `"estimates"` attribute of their result
  (a data frame with one row per estimate; see `?pk.tss`).  Its `status`
  separates what an `NA` could not:  `"estimated"`, `"not_reached"` (steady
  state is not observed in the data; a monoexponential estimate is still
  given, extrapolated beyond the last trough, and a stepwise linear one is
  `NA`), `"fit_failed"`, `"insufficient_data"`, and `"no_random_effect"`.
  `fit_warning` holds the warnings of the fit that gave the estimate, and
  `message` says why there is no estimate or no interval.  Read the attribute
  from the result of the call:  `merge()` and selecting columns drop it, and
  selecting rows and dplyr verbs keep it unchanged (@billdenney).
* The `"estimates"` attribute gives confidence intervals (`lower`, `upper`,
  and `level`) for the monoexponential Tss where one can be defended:  the
  Wald interval of `nlme::intervals()` for the population Tss (each
  treatment's, when the selected model has a Tss by treatment), and for the
  gnls fits of `individual` and of `single` with one subject.  There is none
  for `popind` (predictions of random effects), for `single` with several
  subjects (the troughs of a subject are correlated), or for stepwise linear
  (the earliest dose time of a sequence of tests); the `message` says so.
  `pk.tss.monoexponential()` gains `level = 0.95` (@billdenney).

### Bug fixes

* `pk.calc.ceoi()` is more robust (#695, @billdenney):
  an interval with more than one dose row now gives `NA` with the reason "More
  than one dose in the interval (use one interval per dose)", instead of R's
  "the condition has length > 1"; a negative `duration.dose` is now an error;
  and the new `time.dose` argument (default 0) locates the end of an infusion
  that starts after the interval start, as `time.dose + duration.dose`.
  Because it now uses the dose time, `ceoi` requires the dose time, so data
  without dose times no longer get `ceoi`.

* `pk.tss()` and `pk.tss.monoexponential()` no longer stop with "subscript out
  of bounds" when the population model with a Tss by treatment has the lowest
  AIC.  That model is now written `tss ~ treatment - 1`, so the population
  output gives each treatment its own Tss (@billdenney).

* `pk.tss()` and `pk.tss.monoexponential()` asked only for outputs that need
  several subjects (`population`, `popind`, or `individual`) when the troughs
  are from one subject no longer stop with the internal error "Error in
  selection of return values for pk.tss.monoexponential".  They give `NA`
  with the status `"insufficient_data"` in the `"estimates"` attribute, after
  the warning they already gave (@billdenney).

* In `pk.tss()` with `subject.dosing`, a dose recorded more than once for a
  subject and time selects its trough once; it was fitted once per dose
  record (@billdenney).

## New features

* New parameter `deg.fluc.iv` (CDISC code `DEGFLCIV`) computes the degree of
  fluctuation from `cav.iv.last`, while `deg.fluc` always uses `cav.last`;
  `pknca_interval_table()`, its presets, and automatic intervals select
  `deg.fluc.iv` for `"iv_bolus"` and `deg.fluc` for all other routes.

* `exclude()` on a `PKNCAresults` object now signals a single warning of class
  `pknca_warning_exclude_parameter_missing` (with `missing_parameters`,
  `unchecked_parameters`, `n_missing_intervals`, and `n_total_intervals`
  fields) when a built-in exclusion rule (`exclude_nca_by_param()`,
  `exclude_nca_count_conc_measured()`, `exclude_nca_max.aucinf.pext()`,
  `exclude_nca_span.ratio()`, `exclude_nca_min.hl.r.squared()`,
  `exclude_nca_min.hl.adj.r.squared()`, `exclude_nca_max.hl.tobit.residual()`,
  `exclude_nca_max.hl.adj.tobit.residual()`, `exclude_nca_tmax_early()`,
  `exclude_nca_tmax_0()`, or `exclude_nca_tmax_coverage()`) cannot check
  non-missing requested results because the parameter it reads is not in the
  results (whether not calculated or removed by filtering, or when
  `exclude_nca_by_param()` with its default `affected_parameters` targets a
  parameter absent from the results altogether).  The warning names the missing
  parameter(s), the count of affected intervals, and the unchecked parameter(s)
  (shortened when long), and advises requesting the parameter in the intervals
  and running `pk.nca()` again, or keeping it when filtering the results.
  Parameters calculated as `NA` or under deprecated names count as present (and
  giving a deprecated name to `exclude_nca_by_param()` matches the current name
  too, keeping the given name in the exclusion reason), intermediate
  calculation dependencies not requested in the intervals do not trigger the
  warning, user-written functions without rule metadata and `exclude()` on
  `PKNCAconc`/`PKNCAdose` stay silent, and excluded results are unchanged.

* The `conversions` argument of `pknca_units_table()` (both the default and
  `PKNCAdata` methods) now accepts an optional `PPTESTCD` column so a
  conversion can target a single parameter rather than every parameter with
  that `PPORRESU`.  Rows without `PPTESTCD` (or with `NA` in it) continue to
  apply to all matching parameters, and keyed rows take precedence over rows
  without `PPTESTCD`, automatic conversions, and preferred-unit conversions.
  Unknown `PPTESTCD` values abort with `pknca_error_invalid_param_name`,
  duplicated keyed `(PPTESTCD, PPORRESU)` pairs (including supplying both the
  displayed `"g/g"` or `"mol/mol"` and pre-relabel `"unitless"` rows for the
  same metabolite ratio parameter, with or without `PPTESTCD`) abort with
  `pknca_error_units_pporresu_duplicated`, and unmatched keyed rows warn with
  `pknca_warning_units_unexpected_conversions` (or abort with
  `pknca_error_units_pporresu_no_match` when preferred units are supplied).

* `be_assess()`, `be_fit_models()`, `be_table()`, and `be_compare()` now warn
  with `pknca_warning_be_trt_aliased_period` (naming the affected endpoint and
  comparison pair) when a crossover or replicate design does not allow the
  treatment effect to be separated from period (and sequence) effects, such as
  a single-sequence crossover, while keeping the computed ratio and confidence
  interval (and without warning on paths that error before reporting a ratio).
  `be_compare()` collapses repeated warnings across frameworks to one per
  distinct endpoint and pair.

* The excretion-rate parameters use distinct concepts in `pknca_concepts()` and
  `pknca_parameter_table()`: `ermax` has concept `"peak_excretion_rate"`,
  `ertmax` has `"peak_time"`, `ertlst` has `"last_time"` (matching `tmax` and
  `tlast`), and `erint` and `erlst` keep `"excretion_rate"`.  In
  `pknca_interval_table()`, `include = "excretion_rate"` selects `erint` and
  `erlst`, while `pknca_presets()$mass_balance` includes all four concepts so
  the preset continues to select all five excretion-rate parameters.

* `be_within_var()` gained `comparison = c("pairwise", "all_arms")` (matching
  `be_assess()`) and supports studies with more than one test formulation; the
  returned `be_within_var` object records the choice in a `comparison`
  element.  With multiple test arms, outputs are named and ordered by the
  sorted test levels: under the default `"pairwise"`, each test arm is
  analyzed with the reference only (including derived sequences for
  `model_type = "isc"` with `sequence = NULL`, and per-pair replication checks
  for `model_type = "nlme"`), and both the reference quantities (`swR`,
  `s2wR`, `cvwr_percent`, `df_wR`) and test-arm quantities (`swT`, `s2wT`,
  `cvwt_percent`, `df_wT`, `sw_ratio`, and `sw_ratio_ci_upper`) are named
  vectors; under `"all_arms"`, the reference quantities remain scalars from
  the joint model while the test-arm quantities are named vectors.  For
  two-arm studies, every existing element is unchanged in shape and value
  under either setting.

* New parameters `aucivpext.inf.obs` (common tier) and `aucivpext.inf.pred`
  give the percent of the AUC extrapolated after Tlast for an IV bolus, on
  the AUCs with C0 back-extrapolated (`aucivlast` and `aucivinf.*`).  The
  default intervals for an IV bolus include `aucivpext.inf.obs`, and
  `exclude_nca_max.aucinf.pext()` checks both beside `aucpext.inf.obs` and
  `aucpext.inf.pred`.

* A new data set, `horseshoe_crab_enrofloxacin`, holds hemolymph
  concentrations of enrofloxacin and its metabolite ciprofloxacin in one data
  set, from Kirby et al. (2018, J Vet Pharmacol Ther 41:349-353), generously
  contributed by Mark Papich (@billdenney).  The secondary parameters vignette
  uses it for the metabolite ratios `mr.cmax` and `mr.aucinf.obs`.

* `pknca_unit_conversion()` is now an exported S3 generic with methods for
  `PKNCAresults` objects and data.frames (@billdenney).  It is the last step of
  making a `PKNCAresults` object, and it can be rerun on existing results with
  a new units table (made with `pknca_units_table()`) to report them in other
  units without recalculating.  The conversion is always from the original
  results (`PPORRES`), so converting again replaces the earlier units rather
  than compounding them, and the new units table becomes the units table of
  the results' `PKNCAdata` object.

* A ratio of any concentration, AUC, or amount to its value in a reference
  interval is available as `ratio.<base>`, made by a rule from the base
  parameter instead of being registered by name (@billdenney, #770).  The base
  is calculated directly, is not dose-normalized, is not secondary, and is not
  an earlier name of another parameter; AUMCs are not bases.
  `pknca_parameter_rules()` lists the rule and its 38 bases.
  * Every ratio is registered when PKNCA is loaded, so every session has the
    same parameters.  `get.interval.cols()`, `pknca_parameter_table()`,
    `pknca_interval_table()`, the intervals `PKNCAdata()` generates, and the
    units table have 32 more parameters than before (`ratio.<base>` for each
    base that `pknca_parameter_rules()` lists other than the six below).  They
    come after the other parameters and before the earlier names, in the order
    of their bases.  Like every secondary parameter, they are never requested
    by default.
  * A parameter registered with `add.interval.col()` after PKNCA is loaded does
    not get a ratio.
  * A ratio applies where its base does:  it has its base's route, dosing, and
    sample type (`ratio.ceoi` is for an IV infusion, as `ceoi` is).
  * `interval_add_param()` and `interval_remove_param()` with `param_pattern`
    select what they selected before:  a new ratio is selected only when the
    pattern does not also select its base, so `param_pattern = "clast.obs"`
    selects `clast.obs` alone, and `param_pattern = "^ratio[.]"` selects the
    ratios.
  * A new ratio's `PPTESTCD` is its name until a controlled-terminology code is
    confirmed, so most are longer than the 8 characters SDTM allows; its
    `PPTEST` and description are kept within 40 characters (by using the base's
    name in place of its pretty name when needed).  The six ratios that existed
    (`ratio.cmax`, `ratio.auclast`, `ratio.aucinf.obs`, `ratio.aucinf.pred`,
    `ratio.aucint.last`, and
    `ratio.aucint.all`) now come from the rule, in their places, with their
    codes, descriptions, and results unchanged.
  * A name of the form `ratio.<parameter>` that the rule does not make is an
    error (`pknca_error_parameter_rule_ineligible`, which is also
    `pknca_error_invalid_interval_columns` or
    `pknca_error_invalid_param_name`) that says why:  the base is an AUMC,
    dose-normalized, secondary, an earlier name, not calculated by a function
    of its own, not a concentration, AUC, or amount, or registered after
    PKNCA was loaded.  The message of those errors, which lists the names that
    are not allowed, now ends with that reason for each such name.

* A ratio (`ratio.*`, and the metabolite ratios `mr.*` below) whose reference
  is zero or negative is `NA` with the reason "The reference is zero or
  negative" in the `exclude` column, where it was `NA` with none
  (@billdenney, #742).  `pk.calc.ratio()` gives that reason for a
  single value.  A missing reference carries its own reason, as before.

* A metabolite to parent ratio is available as `mr.<base>` for the same 38
  bases as `ratio.<base>` (@billdenney, #742).  Its reference is the
  same interval of the parent analyte, named with `group_ref` in `PKNCAdata()`
  (for example, `group_ref = data.frame(PCTEST = "parent")`) or with a
  `mr.<base>_ref` pointer; without either, requesting one is
  `pknca_error_mr_needs_parent` (also a `pknca_error_secondary_needs_ref`).  Its
  concept is the new `"metabolite_ratio"`, its `PPTESTCD` is its name, and it is
  summarized by the geometric mean and geometric CV.  The 38 members are
  registered when PKNCA is loaded, after the 32 new ratios and before the
  earlier names, so `get.interval.cols()`, `pknca_parameter_table()`,
  `pknca_interval_table()`, the generated intervals, and the units table have
  38 more parameters; none is requested by default.  As for the ratios, a
  metabolite ratio has its base's route, dosing, and sample type, and
  `param_pattern` selects it only when the pattern does not also select its
  base.  A metabolite ratio of two masses is in `"g/g"` and of two amounts of
  substance in `"mol/mol"`; a units table per analyte that converts each to
  moles gives the molar ratio (see the bullet on standardized secondary values
  below).

* A secondary parameter whose reference is found automatically is judged group
  by group within an intervals row (@billdenney, #740).  `group_ref`
  and the automatic finder are new in this version, so nothing changes against
  PKNCA 0.12.1; against the development version, one value becomes `NA` (the
  cross-subject renal clearance below), and the others described here were
  `NA` or absent.  A row covering every analyte gives each metabolite its
  `mr.<base>` (or `ratio.<base>`) to the parent, and the parent's own result is
  `NA` with the reason "The profile is the reference itself (it matches
  `group_ref`)"; before, every result of such a row, the metabolites'
  included, was `NA`.  The row is its own reference when the reference differs
  only in group columns the intervals do not have, `group_ref` names those
  columns, and the row calculates what the reference supplies (as a metabolite
  ratio's base is), so the intervals no longer need the analyte column.  The
  groups of one row may have different references (for example, a plasma
  reference for one subject and a serum reference for another), each created
  and announced as before, where before the row's results were `NA` with "The
  interval's groups need different reference profiles".  A reference interval
  that is created calculates what the reference supplies, so a row may now
  give results it did not request (such as `auclast` for the plasma reference
  of a renal clearance), as created references already did.  A reference is
  always the subject's own profile:  a profile that differs in the subject
  column and in another group column is another subject's, and is not a
  candidate (unless `group_ref` names the subject column).  A profile that
  differs in the subject column alone is the subject's own:  the subject column
  is the last group column unless `PKNCAconc(subject = )` says otherwise, so in
  `conc~time|subject+PCSPEC` it is the sample type.  A subject without the
  reference profile gets `NA` with "No reference profile is available for ...
  (a reference is the subject's own profile)".  For renal clearance without
  `group_ref`, a spot-sample profile is the reference itself ("it has no
  collection volume").  The value that becomes `NA`:  with `group_ref =
  data.frame(PCSPEC = "plasma")`, intervals per subject, and a subject with
  serum but no plasma, that subject's renal clearance used another subject's
  plasma (`"Reference interval: PCSPEC=plasma, subject=1"`) and is now `NA`.  With
  the subject as the only group column, nothing tells another subject from
  another sample type:  a urine-only subject's reference would be a
  plasma-only subject's profile, and it is `NA` with "Add 'subject' to the
  intervals", as before.  A metabolite whose nearest parent within the row
  differs in a column that `group_ref` does not name (another subject when the
  subject column is the analyte, or another study) is `NA` with that reason, as
  is a crossover's test profile in a row covering both periods, whose
  reference is in the other period; `ref_vary = "period"` gives it its ratio.
  Results that had a value keep it, except that one; only results that were
  `NA` gain one, and a result that stays `NA` may give a different reason.  A
  group that is the reference itself raises no
  `pknca_warning_secondary_auto_reference` when other groups of its row have
  their results.  When no group of a row has a reference, each group gives
  its own reason, and the parameter's base is still calculated, as for
  a linked request:  a request alone on its row (such as `ratio.cmax` with
  nothing else requested) now returns `NA` rows for the parameter and rows for
  its base, where it returned no rows at all and no
  `pknca_warning_secondary_auto_reference`.

* The standardized value of a secondary parameter (`PPSTRES`) is the quotient
  of its two sides' standardized values, each converted with its own group's
  conversion, so a units table per analyte that converts each analyte to moles
  with its molecular weight gives the molar metabolite ratio (@billdenney,
  #738).  Metabolite ratios and secondary parameters linked to a reference
  interval are new in this version, so nothing changes against PKNCA 0.12.1;
  the values that move against the development version are named below.  For a
  parent of 325.8 `g/mol` and a metabolite of 341.8 `g/mol` in ng/mL, converted
  to `nmol/L`, `mr.auclast` is the ratio of the masses in `PPORRES` (`"g/g"`)
  and that ratio times 325.8/341.8 in `PPSTRES` (`"mol/mol"`); see
  `vignette("v09-secondary-parameters")`.
  - A metabolite ratio (`mr.*`) is in `"g/g"` between two masses and `"mol/mol"`
    between two amounts of substance.  The kind of
    amount is read from what the unit measures, its numerator:  a mass
    (`"ng/mL"`, `"hr*ng/mL"`, `"ug/g"`, `"mg"`) or an amount of substance
    (`"nmol/L"`, `"nM"`, `"mmol/g"`).  Anything else, such as an activity or a
    count (`"IU/mL"`, `"cpm/g"`), an equivalent (`"ng eq/mL"`), or a unit
    PKNCA does not recognize (`"NG/ML"`), keeps `"unitless"` and is never an
    error.  Between
    analytes in different units its `PPORRESU` stays the quotient of the two
    (such as `"(ug/mL)/(ng/mL)"`), and its `PPSTRESU` is `"g/g"` or `"mol/mol"`.
    A conversion on the parameter's own row (such as `"unitless"` to `"%"`)
    still applies to it, in a single table and in a table per analyte.  In the
    tables `PKNCAdata()` builds, these are the only units that change, no
    conversion factor changes, and the rows of a metabolite ratio between an
    analyte in mass units and one in molar units are left out (see below).
  - A units table given to `PKNCAdata()` that has group columns (one table per
    analyte, bound together) is stored as it was given, and the rows for each
    pair of groups are built from it when `pk.nca()` reports the results, as
    for a table `PKNCAdata()` builds.  A ratio (`ratio.*`), bioavailability
    (`f.*`), or renal clearance (`clr.*`) linked between groups whose
    conversions differ is standardized with each side's conversion:  in the
    example above, `ratio.cmax` is the ratio of the molar concentrations, still
    in `"unitless"`.  A conversion on the parameter's own row (such as a renal
    clearance to `"L/hr"` or `"mL/hr"`, `"unitless"` to a custom unit via
    `conversions`, or hand-edited `PPSTRESU` and `conversion_factor` values)
    is applied to the composed units in both `PKNCAdata()`-built and
    user-supplied tables, including with `auto_convert = FALSE`.  Group
    columns of any type (integer, double, factor, or character) are matched.
    Before, such a result took the units row of its own group alone, so two
    groups in different units gave a value in the wrong units.  Against the
    development version, the standardized value of a linked result moves
    whenever one side of its quotient is converted and the other is not; the
    cases below are instances of that rule:
    - `clr.last` with a table per sample type and the urine's time in minutes
      (urine 350 mg over 0 to 24 hours, plasma AUC 144 hr*ng/mL, conversion
      to "L/hr"):  `PPORRESU` `"mg/(min*ng/mL)"` becomes `"mg/(hr*ng/mL)"` and
      `PPSTRES` 145833.3 becomes 2430.556 L/hr.  With hours on both rows it
      stays 2430.556 L/hr.
    - `f.last` with a table per period, hours in the IV period and minutes in
      the oral one:  `PPORRESU` "fraction" becomes
      `"((min*ng/mL)/mg)/((hr*ng/mL)/mg)"`, and `PPSTRES` is 0.00624 where it
      was not given (`PPORRES` is 0.3744 in both).
    - `ratio.auclast` and `mr.auclast` between two analytes with time in hours
      and minutes:  `PPORRESU` becomes `"(min*ng/mL)/(hr*ng/mL)"` (from
      `"unitless"` / `"g/g"`) and `PPSTRES` 0.4 becomes 0.00667.
    - `clr.last` with the amount excreted converted from `mg` to `ug` in both
      rows of a table per sample type, or in one table without group columns:
      `PPSTRES` 2.430556 `"mg/(hr*ng/mL)"` becomes 2430.556 `"ug/(hr*ng/mL)"`.
      The two layouts give the same units:  in one table, a result linked to
      a reference interval is composed from its two sides as in a table per
      group, while a renal clearance within one interval keeps the row the
      table gives it, as in 0.12.1.
    - `clr.last` with the AUC alone converted from `"hr*ng/mL"` to
      `"hr*ug/mL"` (the amount excreted not converted), in a table per sample
      type or in one table without group columns:  `PPSTRES` 2.430556
      `"mg/(hr*ng/mL)"` becomes 2430.556 `"mg/(hr*ug/mL)"`.  A renal clearance
      within one interval keeps the table's row and stays 2.430556
      `"mg/(hr*ng/mL)"`, so with only one side converted the two show
      different units.
    - `clr.last` with the urine in `ug/L` and the plasma in `ng/mL`:  `PPORRESU`
      `"mg/(hr*ug/L)"` becomes `"mg/(hr*ng/mL)"`, since the AUC is the plasma's.
    - `ratio.cmax` with the metabolite in `ug/mL`, the parent in `ng/mL`, and
      "unitless" converted to "%":  `PPSTRES` 40 becomes 40000 (and
      `ratio.auclast` 46.37931 becomes 46379.31).
    - `f.last` with the oral dose in `ug` and the IV dose in `mg`:  `PPSTRES` is
      170.398 where it was not given (`PPORRES` 0.1704).
    - In these cases `f.*` and `ratio.*` now have `PPSTRES` and `PPSTRESU`
      (`"fraction"` for `f.*`, `"unitless"` for `ratio.*` and for `mr.*`
      without a mass or molar basis), and their `PPORRESU` is the quotient of
      the two groups' units, rather than `"fraction"` (for `f.*`) or
      `"unitless"` (for `ratio.*`) alone.
  - A units table per analyte that converts only the concentration (not the
    AUC) gives a molar `mr.cmax` and a mass `mr.auclast`:  each metabolite
    ratio is in the units the table gives its parameter.
  - A metabolite ratio between a mass and an amount of substance stops with
    `pknca_error_mr_units_mixed`, naming both analytes and their units, judged
    on the standardized units when any conversions are present (treating rows
    left unconverted when tables with and without conversions are bound
    together as keeping their original units with a factor of 1) and on the
    original units otherwise.  An analyte measured in mass units and converted
    to molar units therefore pairs with an analyte measured in molar units
    (`PPORRESU` is the composite quotient of the original units, `PPSTRESU` is
    `"mol/mol"`, and `PPSTRES` is scaled by the conversion factor), whereas
    converting only one of two mass-measured analytes stops with
    `pknca_error_mr_units_mixed`.  A metabolite ratio whose two analytes a
    given table does not both describe stops with
    `pknca_error_units_secondary_missing`, which is also a
    `pknca_error_units_partial_missing`, the error any other result without
    units gives; with `PKNCA.options(allow_partial_missing_units = TRUE)` its
    units are `NA` with a warning, as for any other result.  Before, both gave
    a value in the units of the row of the requesting analyte.

* `set_intervals()` adds rows to the units table that `PKNCAdata()` built for a
  requested parameter that has none, such as one registered with
  `add.interval.col()` after the data object was built (@billdenney, #770).  A
  units table given to `PKNCAdata()`, or a built one that was edited, is kept
  as it is.

* The earlier names of renamed parameters (such as `cl.obs` for `cl.inf.obs`
  and `cav` for `cav.last`) are declared with the new `historical_names`
  argument of `add.interval.col()`, and `pknca_parameter_renames()` lists them
  with their current names (@billdenney, #756).  Each earlier name
  still calculates the value of its current name, as before.  Requesting one
  still warns (`pknca_warning_deprecated_parameter`), and the warning no longer
  says the name "will be an error in the next minor release":  earlier names,
  and the deprecated sparse names, keep working.  No result changes.
  * A parameter that a user registers under an earlier name (for example,
    `add.interval.col("cl.obs", ...)`) is that user's parameter, as before:
    it replaces the alias for the session, in the alias's place in
    `get.interval.cols()`, with a `pknca_message_historical_name_replaced`
    message.
  * A parameter registered after the package is loaded comes after the
    earlier names in `get.interval.cols()`, as before.

* Cav is available for every AUC that covers only the interval, as `cav.last`
  (from `auclast`), `cav.all` (from `aucall`) and, for IV bolus dosing, `cav.iv.last`, `cav.iv.all`,
  `cav.ivint.last`, `cav.ivint.all`, `cav.ivint.inf.obs`, and
  `cav.ivint.inf.pred` (from the `auciv*` AUCs), alongside the `cav.int.*`
  variants.  Each is its AUC divided by the
  interval duration.  There is no Cav from AUCinf,obs or AUCinf,pred, which
  include the area after the interval.  New `aucivint.inf.obs` and
  `aucivint.inf.pred` complete the IV interval AUCs (`aucint.inf.obs` and
  `aucint.inf.pred` with C0 back-extrapolated, as `aucivint.last` and
  `aucivint.all` are); the segment they replace starts from the concentration
  that `aucint.inf.*` estimated at the start with the half-life, so over an
  interval that ends at a sample they equal `aucivint.last`, as do the AUMC
  forms and what is calculated from them.  The new parameters other than
  `aucivint.inf.obs`, which is common-tier for an IV bolus, are in the
  `"uncommon"` tier, so `pknca_interval_table()` offers the ones matching the
  interval's AUC basis when `tier = "all"` or when `include` names them or
  their concept.  CDISC
  PKPARMCD has no codes for the `cav.*` parameters, so they carry
  sponsor-defined PPTESTCD codes (`CAVGALL`, `CAVGIVL`, `CAVGIVA`, `CAVGIVIL`,
  `CAVGIVIA`, `CAVGIVIO`, `CAVGIVIP`), while `aucivint.inf.obs` and
  `aucivint.inf.pred` share `AUCINT` (@billdenney).

* `cav` and `cav.dn` are deprecated in favor of `cav.last` and `cav.last.dn`,
  whose names say which AUC they are calculated from.  They still calculate the
  same values, but requesting them gives the classed warning
  `pknca_warning_deprecated_parameter` (once per session), and
  `pknca_interval_table()` no longer offers them.  `deg.fluc` is now calculated
  from `cav.last` (@billdenney).

* Parameter names follow one pattern:  the suffix names the AUC the parameter
  is calculated from, as the AUC names do, and words are separated by dots.
  The old names are deprecated; they still calculate the same values, but
  requesting them gives the classed warning
  `pknca_warning_deprecated_parameter` (once per session for each set of
  names), and `pknca_interval_table()` no longer offers them (@billdenney):
  * Parameters calculated from AUCinf say so with `.inf`:  `cl.obs` is now
    `cl.inf.obs`, and likewise for `cl`, `kel`, `mrt`, `vz`, `vss`, and
    `thalf.eff` (with their `.iv` forms), `mrt.md`, `vss.md`, `mrt.ivmd`,
    `vss.ivmd`, `f`, `f.int`, `clr`, and `aucpext` (`aucpext.obs` is now
    `aucpext.inf.obs`).
  * The percent back-extrapolated separates its AUC with a dot:
    `aucivpbextlast` is now `aucivpbext.last`, and likewise for `all`,
    `inf.obs`, `inf.pred`, `int.last`, and `int.all`.
  * Underscores become dots:  `count_conc` is now `count.conc`,
    `count_conc_measured` is `count.conc.measured`, `time_above` is
    `time.above`, `tobit_residual` and `adj_tobit_residual` are
    `tobit.residual` and `adj.tobit.residual`, and `lambda.z.n.points_blq` is
    `lambda.z.n.points.blq`.  The `_se` and `_df` suffixes of the sparse
    estimates, which name a statistic of the parameter rather than the
    parameter, are unchanged, as is the `conc_above` interval column, which is
    an argument rather than a parameter.  The columns that
    `pk.calc.half.life()` and `fit_half_life_tobit()` return are renamed the
    same way (`tobit.residual`, `adj.tobit.residual`, and
    `lambda.z.n.points.blq`).
  * Requesting an old name gives its value under the old name, and the
    exclusion rules (`exclude_nca_max.aucinf.pext()`,
    `exclude_nca_count_conc_measured()`, and any rule built with
    `exclude_nca_by_param()`) read a parameter requested by its old name.
    `pknca_parameter_table()` and `pknca_units_table()` still list the old
    names.

* Families that had some AUC variants now have all of them, in the
  `"uncommon"` tier (@billdenney):  `aumcivint.inf.obs` and
  `aumcivint.inf.pred`; `cl`, `kel`, `mrt`, `vss`, and `vz` from the IV
  interval AUCs extrapolated to infinity (`cl.ivint.inf.obs`,
  `cl.ivint.inf.pred`, and so on); the effective half-life on every AUC
  (`thalf.eff.all`, `thalf.eff.int.*`, `thalf.eff.iv.all`, and
  `thalf.eff.ivint.*`); bioavailability from AUCall (`f.all`); and renal
  clearance from AUCall and the interval AUCs (`clr.all` and `clr.int.*`).
  They carry the sponsor-defined PPTESTCD codes `AUMIVIIO`, `AUMIVIIP`,
  `CLWO`, `CLWP`, `KELWO`, `KELWP`, `MRTWO`, `MRTWP`, `VSSWO`, `VSSWP`,
  `VZWO`, `VZWP`, `EFFAHL`, `EFFILHL`, `EFFIAHL`, `EFFIOHL`, `EFFIPHL`,
  `EFFIVAHL`, `EFFWLHL`, `EFFWAHL`, `EFFWOHL`, and `EFFWPHL`, and the new
  bioavailability and renal clearance variants share the CDISC codes of their
  families (`FAB` and `RENALCL`).

* An interval specification whose parameters are not calculated on one basis
  now gives one classed warning, `pknca_warning_interval_inconsistent_parameters`,
  from `PKNCAdata()`, `set_intervals()`, and `pk.nca()` (one warning for the
  whole specification, listing each problem with the number of intervals it
  affects).  Each parameter calculated from AUCs is placed on the AUC bases
  that `pknca_interval_table()` builds intervals on (single-dose or interval
  AUCs, AUClast or AUCall, AUCinf,obs or AUCinf,pred), and parameters that no
  basis holds together are reported:  `aucint.all` with `cav.last`, `cl.last` with
  `vz.all`, and `cl.inf.obs` with `vz.inf.pred`, for example.  Secondary parameters
  (`f.*`, `ratio.*`) and renal clearance (`clr.*`), which name their AUC with
  `pknca_ref()`, are judged by the AUC they reference.  A parameter that needs a
  finite interval end (an average concentration, a parameter that applies
  only to repeated dosing, or an interval AUC or AUMC or a parameter calculated
  from one) requested for an interval that ends at infinity is reported too.  The AUCs, AUMCs, and percent extrapolated are not judged
  against each other, nor against the other parameters on AUCinf,obs or
  AUCinf,pred, because reporting them both ways is common; a parameter
  calculated from no AUC, or that applies only to repeated dosing (whose
  definitions combine bases, as in `pknca_interval_table()`), is not judged;
  and routes and sample types are not judged, because one interval commonly
  covers both arms of a crossover or plasma and urine (@billdenney, #815).
* `pknca_interval_table()` has a new `auc_type` argument (`"last"`, the
  default, or `"all"`) to build an interval on AUCall (`aucall` or `aucint.all`
  and the parameters calculated from it; with the default `tier = "common"`,
  `aucall` takes the place of `auclast` for a single dose, and `aucint.all` is
  added beside `aucint.inf.obs` or `aucint.inf.pred` for a first, multiple, or
  steady-state dose).  With `clast_type = "pred"`, the parameters extrapolated
  from the predicted last concentration take the place of their observed twins
  in either tier (`aucinf.pred`, `aucpext.inf.pred`, and `cl.inf.pred` in the
  common tier for a single dose), and neither tier gives both twins.  An
  interval that ends at infinity no longer gets parameters that need a finite
  end (an average concentration, which would be zero, a parameter that
  applies only to repeated dosing, or an interval AUC or AUMC or a parameter
  calculated from one, which would equal its non-interval twin); asking for one
  of them with `include` (whether by parameter name or through a concept) gives
  the classed warning `pknca_warning_interval_include_finite_end`
  (@billdenney, #815).
* `PKNCAconc()` has a new `frac_unbound` argument: a value or the name of a
  column, greater than 0 and at most 1, with `NA` where fraction unbound does
  not apply (for example, urine).  When it is given, `pk.nca()` calculates the
  parameters on the total concentration and on the unbound concentration
  (concentration times `frac_unbound`), and the results have a new first
  grouping column, `frac_unbound`, with the values `"total concentration"` and
  `"unbound concentration"`.  Within an interval, the values for a group must be
  all `NA` or all non-`NA`.  Rows with `NA` are not used for unbound results,
  and intervals without any non-`NA` `frac_unbound` observations (such as urine
  intervals requesting `ae`, `fe`, `volpk`, or linked `clr.last` alongside
  plasma intervals) are omitted from the unbound run while keeping their total
  results, so parameters such as unbound renal clearance are not calculated for
  them.  Works for dense and sparse PK (@PavanLomati, #544, #683).  In CDISC
  output (`out_format = "cdisc"`) unbound results have `PPCAT` "UNBOUND
  CONCENTRATION" and a `UNB.` prefix in `PPGRPID`; this mapping is a proposal
  pending review.

* `PKNCAconc()` now checks the values of the `lloq` argument:  every non-missing
  value must be numeric, finite (not `NaN` or `Inf`), and greater than zero, and
  anything else is the
  `pknca_error_conc_invalid_lloq` error (@billdenney).  Missing values (`NA`)
  are still allowed, and a column or scalar that is entirely `NA` of any class
  (such as the logical `NA` of a column read from a file with no LLOQ) is
  accepted and stored as numeric `NA`.  Before, only the class was checked,
  with a `checkmate` error.

* The Tobit half-life (`hl_method = "tobit"`) now works with sparse PK:  the
  mean profile, which the half-life is calculated from, carries the LLOQ of
  each time (the median of the LLOQs of its samples, given by the `lloq`
  argument of `PKNCAconc()`, ignoring missing ones), so a time whose mean is set
  to zero because more than half of its samples are BLQ is censored at the
  LLOQ.  Before, the mean profile had no LLOQ and the Tobit half-life was an
  error.

* Missing samples and Tmax coverage (#269, @billdenney):
  * `pknca_missing_samples()` lists, for each subject, the nominal times of
    its group's sampling schedule that have no usable concentration, with the
    reason (`"no row"`, `"NA concentration"`, or `"excluded"`).  It takes a
    `PKNCAconc`, `PKNCAdata`, or `PKNCAresults` object and needs the
    `time.nominal` argument of `PKNCAconc()`.  Groups where a subject's
    nominal times restart while its actual times increase (as when the
    nominal times restart at each dose) are not reported, with a classed
    warning.
  * The `exclude_nca_tmax_coverage()` exclusion rule flags subjects whose
    samples miss the usual Tmax times of their summary group, and excludes
    only beyond the outer fences.  With Tukey's fences around the subjects'
    Tmax values, each range `[a, b]` (inner and outer, after limiting at the
    interval start) is widened by `range_tolerance` (default `0.1`, 10%) to
    `[a * (1 - range_tolerance), b * (1 + range_tolerance)]`, so small sampling
    deviations are kept for a shared Tmax after the interval start.  When a
    range is `0` to `0` (after an intravascular bolus or without dosing data)
    and `range_tolerance > 0`, a subject whose first sample comes before the
    group's next sampling time after `0` (from the other subjects sampled at
    `0`, on the rule's time basis) is also kept, while one first sampled at or
    after that time is judged against `0` to `0`; `range_tolerance = 0`
    switches both off.  A subject with no sample within the outer fences
    (`k_exclude = 3` interquartile ranges) has every result of its interval
    excluded; one with no sample within the inner fences (`k_warn = 1.5`)
    gets the classed `pknca_warning_tmax_coverage_outlier` warning; and one
    missing some of the group's nominal times within the inner fences gets the
    classed `pknca_message_tmax_coverage_partial` message.  A sample at the
    interval start counts after an intravascular bolus or when there are no
    dosing data, and is taken as predose after an extravascular dose or an
    intravascular infusion (noted in the reason for a `0` to `0` range).
    Groups with fewer than
    `min_subjects` (default 4) subjects, sparse data, and groups whose nominal
    times disagree with the interval (as when the nominal times restart at each
    dose) are not checked, with a classed message or warning.

* CDISC output (#403):
  * `as.data.frame.PKNCAresults()` gains `out_format = "cdisc"`, which
    translates PPTESTCD to CDISC standard codes and adds a PPTEST column.
    Route-dependent translations are resolved per result row from the last
    included dose at or before the interval start, or with none, the first
    dose in the interval (the group's included doses when doses have no
    time).  It keeps
    the original PKNCA parameter name in a `pknca_parameter` column, placed
    just before `PPTESTCD`:  the translation is many-to-one (`aucint.last` and
    `aucint.inf.obs` both resolve to `AUCINT`, for example), so
    `pknca_parameter` is the only column that identifies which PKNCA
    calculation produced a row.  It is lowercase so it cannot be mistaken for
    an SDTM PP variable, and it should be dropped before submission.
  * `add.interval.col()` gains `pptestcd_cdisc` and `pptest_cdisc` arguments
    for the CDISC parameter code and name.  Each is a character string, a list
    with one element named `route` whose value is a named list (to give the
    intravascular and extravascular codes of route-dependent parameters such as
    CL, VZ, MRT, and VSS), or a list of exactly the elements `dense` and
    `sparse`; anything else is an error.
  * Every `"common"` tier parameter has a `pptestcd_cdisc` that is a real
    CDISC PKPARMCD code and a `pptest_cdisc` matching its decode text exactly,
    except three that have no CDISC PP parameter code at all (`count.conc`,
    `cl.int.inf.obs`, and `cl.ivint.inf.obs`); see their `add.interval.col()`
    registrations.  The C0-back-extrapolated IV bolus parameters (`auciv*`,
    `aumciv*`, `aucivpext.inf.*`, `cl.iv.inf.*`, and `vz.iv.inf.*`) share the
    CDISC codes of their plain counterparts wherever those are real CT codes
    (`AUCLST`, `AUCALL`, `AUCIFO`, `AUCIFP`, `AUCINT`, `AUCPEO`, `AUCPEP`,
    `AUMCLST`, `AUMCIFO`, `AUMCIFP`, `CLO`, `CLP`, `VZO`, and `VZP`), while
    `cl.ivint.inf.obs` keeps a sponsor code like `cl.int.inf.obs`.  The
    percent back-extrapolated `aucivpbext.inf.obs` and `aucivpbext.inf.pred`
    are `AUCPBEO` and `AUCPBEP`.  CDISC
    has one "AUC from T1 to T2" code regardless of the extrapolation basis, and
    no code for a sparsely estimated AUClast, so those parameters share a code
    and `PPANMETH` records the method.  Every registered `pptestcd_cdisc` is at
    most 8 characters and `pptest_cdisc` at most 40, except the code of
    `count_conc_measured`.
  * `pknca_cdisc_codes()` lists every registered `pptestcd_cdisc` and
    `pptest_cdisc` (expanded across route and dense/sparse variants) and
    whether each code is a CDISC PKPARMCD term.  Its `in_ct` column is checked
    against the installed `cdiscdata` package (Suggests, `>= 0.2.0`) and is
    `NA`, with a message, when `cdiscdata` is not installed.
  * `PPANMETH` falls back to a parameter's registered `formula_note` when its
    calculation function sets no method attribute at run time, as for `c0`,
    whose `formula_note` documents the order in which its methods are tried.

* `as.data.frame(out_format = "cdisc")` gives every result row its time point
  reference as SDTMIG 3.4 defines it:  PPSTINT and PPENINT (ISO 8601
  durations in the preferred time unit, `timeu_pref`, or otherwise `timeu`)
  relative to the reference named in the PPTPTREF column, and PPRFTDTC as that
  reference's date-time.  For every
  parameter, the reference is the dose that starts the interval (the last
  included dose at or before the interval start for that subject and group;
  PPTPTREF `"LAST DOSE PRIOR TO INTERVAL"`), so a steady-state dosing interval
  reads `"PT0H"` to `"PT24H"` and its PPRFTDTC is the date-time of that dose,
  which can differ between the intervals of one subject.  A subject without an
  included dose uses its first concentration (PPTPTREF `"FIRST OBSERVATION"`),
  as the date-time references of `PKNCAdata()` do.  PPENINT is `NA` for an
  interval to infinity; an interval starting before its reference (possible
  with a first-observation reference) has a negative duration such as
  `"-PT0.5H"`; durations are never written in scientific notation.
  PKNCA is the source of truth for these columns, so downstream SDTM writers
  (such as nca.reporter) need not recompute them.  (@billdenney)

* `as.data.frame(results, out_format = "cdisc")` gives the record group
  identifier `PPGRPID`, `"<prefix1><value1>.<prefix2><value2>.I<nn>"` (such as
  `"A.P1.I01"`), from the grouping columns that the new `grpid_cols` argument
  names and the number of the row's interval within each combination of the
  subject, analyte, and `grpid_cols` columns (an interval with no result rows
  has no number).  `PKNCAdata()` takes `grpid_cols` too, as the default for
  every output of one analysis, and `grpid_numeric` (also a `PKNCAdata()`
  argument) writes columns such as the period as whole numbers. (@billdenney)

* `pk.nca()` output now includes a `PPANMETH` column describing the analysis
  methods used for each parameter: imputation and the AUC and half-life
  calculations (#457).

* The method (`PPANMETH`) column for an `aucint` or `aumcint` parameter reports
  whether the calculation was dose-aware and how the region after Tlast was
  handled:  with the half-life, with `AUCall` when the half-life is not
  estimable, or not at all when the interval ends at or before Tlast (#539).

* Concentration and dose times may be date-times (POSIXct) or dates (Date,
  taken as 08:00).  `PKNCAdata()` checks them and keeps them, and `pk.nca()`
  converts them to numeric time relative to the first included dose within
  the grouping variables shared by the concentration and dose formulas (for
  example, each subject's first dose in each study part), directly in the
  preferred time unit:  `timeu_pref` (which takes precedence over `timeu`),
  otherwise `timeu`, otherwise hours.  When other units (such as `concu`,
  `amountu`, or `doseu`) are given without `timeu` or `timeu_pref`, the units
  table built by `PKNCAdata()` and `pknca_units_table()` uses `"hr"` for the
  converted hours (and no units table is built when no units are given).
  Numeric durations are in that unit and difftime durations are converted to
  it.  The results keep the converted data, with the reference of each group
  in `results$data$time_reference`, and `as.data.frame(out_format = "cdisc")`
  reports it as PPRFTDTC (formatted by lubridate, which PKNCA now imports).
  A subject without an included dose time (or all subjects, without dosing
  data) uses its first concentration as the reference instead, with a warning
  when dosing data exist, and the `time_reference_type` column records which
  kind of reference each group has.  Mixing numeric and date-time times,
  mixing time zones, and a dose formula without the subject of dense data are
  errors; sparse data use one reference per group.  (@billdenney)

* With date-time data, intervals may be given as date-times (POSIXct, or Date
  for 08:00 on that date).  `PKNCAdata()` and `set_intervals()` check them, and
  `pk.nca()` converts each row relative to the time reference of the group it
  applies to, so intervals can change after `PKNCAdata()`; a row that
  does not name every reference group becomes one row per group, since an
  absolute window is a different relative window for each subject.  An `end`
  of `Inf` (numeric or POSIXct) stays infinite, and converted intervals are
  marked with `interval_time_kind`.  Date-time bounds mixed with finite
  numeric bounds, an infinite start, date-time intervals for numeric data, and
  a different time zone are errors (checked by `assert_intervals()`).
  (@billdenney)

* `pknca_difftime_to_unit()` is now exported.  It converts a `difftime`, such
  as a collection duration that is the difference of two date-times, into a
  number in an analysis time unit, the conversion `pk.nca()` applies to
  date-time times and `difftime` durations.  Base-R `difftime` units (`"secs"`,
  `"mins"`, `"hours"`, `"days"`, `"weeks"`) and their common spellings
  (`"sec"`, `"s"`, `"min"`, `"minute"`, `"minutes"`, `"hr"`, `"h"`, `"hour"`,
  `"day"`, `"wk"`, `"week"`) work without the `units` package installed,
  matching the `units`-package path; other time units require `units`.  A value
  that is not a `difftime` stops with `pknca_error_difftime_not_difftime`, and
  a unit that is not a recognized time unit (or not in the accepted spellings
  when `units` is absent) stops with `pknca_error_difftime_unit`, where a unit
  that cannot be converted used to give `NA`.  (@billdenney)

* Added bioequivalence (BE) assessment via a single calculation path.
  `be_assess()` computes the full regulatory pass/fail decision for average
  bioequivalence, the EMA/Health Canada/GCC expanding-limits (ABEL) frameworks,
  and the FDA reference-scaled (RSABE), narrow therapeutic index (NTID), and
  highly variable NTID (HVNTID) frameworks, with the model auto-selected from
  the regulator and design; `be_compare()` assesses one dataset under several
  frameworks at once.  These are coordinated by `be_fit_models()`, which runs
  the pipeline `be_dataset()` -> `be_fit_model_single()` -> `be_extract_param()`
  -> `be_table()`; the supporting functions `be_design()`, `be_within_var()`,
  `be_regulator()`, and `be_expand_limits()` are also exported.  All regulatory
  constants and criteria are internalized, so no additional packages are
  required beyond `lme4`/`lmerTest`/`emmeans` (suggested) for the average-BE
  model.  Model fits set explicit treatment contrasts on their factors and
  extract treatment effects by contrast vector, so results do not depend on
  `options("contrasts")` or treatment level names.  Period levels in
  `be_dataset()`, `be_design()`, and `be_within_var()` keep the order of their
  values: numeric order for numbers, numeric text (`"10"` after `"9"`), and
  text with a shared non-digit prefix followed by a whole number (`"P1"` to
  `"P10"`, `"Period 1"` to `"Period 10"`), factor level order for factors, and
  chronological order for dates.
  For `model_type = "anova"`
  and `"isc"` with repeated subjects, arm geometric means and their confidence
  intervals come from the `"lmer"` mixed model (requiring `lme4`, `lmerTest`,
  and `emmeans`; a mixed model that cannot be fitted stops with
  `pknca_error_be_lmer_failed`, and `lme4`'s singular-fit messages can appear),
  while parallel designs keep the subject-free `lm` fit.  Units may differ
  between endpoints but must be consistent within each endpoint: `be_dataset()`
  stops with `pknca_error_be_units_mixed` for mixed units and
  `pknca_error_be_units_partial_missing` when only some rows lack a unit, while
  all-missing or absent units signal `pknca_warning_be_units_missing` and keep
  the `units` column as `NA`.  Non-positive (`<= 0`) values in requested
  endpoints are dropped with a `pknca_warning_be_nonpositive_dropped` warning,
  a reference formulation with no usable values stops with
  `pknca_error_be_reference_unusable`, and missing test levels stop with
  `pknca_error_be_no_test_levels` (both inherit from
  `pknca_error_be_not_estimable`).  In crossover and replicate designs,
  `be_assess()`, `be_compare()`, `be_fit_models()`, `be_fit_model_single()`,
  and `be_extract_param()` exclude subjects without usable data for both test
  and reference (or for the reference and at least one test under
  `comparison = "all_arms"`) per endpoint and per comparison before fitting
  for every model type on non-FDA frameworks (`"ABE"`, `"EMA"`, `"GCC"`,
  `"HC"`, and `"descriptive"`, following ICH M13A section 2.2.3.2 and EMA
  section 4.1.8); subjects in a replicate design missing only a replicate
  period stay, parallel designs are unchanged, and the FDA scaled frameworks
  (`"FDA"`, `"NTID"`, `"HVNTID"`) on replicate designs keep their guidance data
  rules unchanged.  When sequence or period columns show a crossover yet no
  subject has both treatments, every subject is incomplete and assessment stops
  with `pknca_error_be_too_few_subjects` (inheriting
  `pknca_error_be_not_estimable`).  `n` counts the subjects analyzed, and one
  `pknca_message_be_incomplete_subjects` message per call names the excluded
  subjects and endpoints (also inheriting
  `pknca_message_be_design_levels_dropped` if period or sequence levels are
  lost).  See the new `vignette("v50-bioequivalence")`.
  Based on work by @Sang-j111 (#490)

* `be_assess()`, `be_compare()`, and `be_fit_models()` gain three options for
  treatment comparisons beyond a bioequivalence decision:
  * `heteroscedastic = TRUE` estimates a separate residual variance for each
    treatment, with `nlme::lme()` and `varIdent(~ 1 | treatment)` for crossover
    and replicate designs and with `nlme::gls()` and the same variance
    structure (new `model_type = "gls"`) for parallel designs.  Without
    reference scaling the `nlme` model now accepts non-replicated designs and
    several test formulations.  `lme4::lmer()` cannot estimate
    treatment-specific residual variances, so `heteroscedastic = TRUE` with
    `model_type = "lmer"` is an error.
  * `covariates` adds columns to every model as additive fixed effects;
    `be_dataset()` carries them as `.cov_<name>` columns.  Missing, constant,
    or aliased covariates are errors.
  * `regulator = "descriptive"` reports the geometric means, their ratio, and
    its confidence interval with no acceptance limits and no `pass` column, for
    food-effect and drug-drug interaction comparisons.  The caption states that
    no regulatory decision was applied.

* `be_assess()` works on parallel designs:  the fixed-effects ratio does not
  include subject as a fixed effect when each subject has one observation, and
  the intra-subject contrasts, which do not exist there, are reported as
  missing.  With several test formulations, each test's contrast is matched by
  its exact name, so a test level whose name appears inside another level's
  name (`"T"` inside `"AT"`) gets its own ratio.  The `nlme` within-subject
  variances carry the design-based degrees of freedom, so the NTID
  variance-ratio bound is available with `model_type = "nlme"`.

* `be_design()` marks a formulation as replicated when at least one sequence
  gives it two or more times together with another formulation, evaluated
  separately for the reference and each test formulation, so a
  two-formulation replicate design such as `TRT`/`RTR` or `TRTR`/`RTRT` is
  classified as `"full_replicate"` and `TRR`/`RTR`/`RRT` as
  `"partial_replicate"`, while a three-treatment crossover giving each
  formulation once is not test-replicated (@SAUMYARSH, #823).  Balaam's design
  (`TR`/`RT`/`TT`/`RR`) is `"2x2x2"`, since its `RR` and `TT` subjects never
  cross over, and `RR`/`TT` is `"parallel"` with repeated measures.  The
  returned object adds `n_replicated_reference` and `n_replicated_test`
  (subjects receiving the formulation at least twice and another formulation
  at least once; the smallest per-formulation count across test
  formulations) while keeping `reps_reference` and `reps_test` as
  informational medians.  When `replicate_reference` is `TRUE` and
  `n_replicated_reference < 12`, `be_design()` warns with
  `pknca_warning_be_few_replicated_subjects` without changing `design` or
  `feasible`; `be_compare()` collapses repeated occurrences across regulators
  to one warning.  `be_assess()` fits repeated-measures parallel designs
  (`RR`/`TT`) without a sequence fixed effect, comparing treatments between
  subjects with a subject random effect.

* The intra-subject contrasts used by the FDA RSABE, NTID, and HVNTID
  frameworks follow the FDA progesterone and warfarin guidances:  only subjects
  with every test and reference administration their sequence calls for
  contribute, the ratio is the unweighted mean of the sequence means of the
  contrasts, and its standard error and `n - m` degrees of freedom (`n`
  subjects, `m` sequences) come from the one-way model on sequence, so period
  effects do not enter the ratio or its interval.  A subject without a single
  known sequence is an error for these frameworks, and without a sequence
  column the sequence is the subject's treatment-by-period pattern.
  (@billdenney)

* `be_within_var()` gains `model_type = "isc"`, the FDA progesterone and
  warfarin guidance estimator (each subject's difference between its two
  administrations of a formulation, centered within sequence, on `n - m`
  degrees of freedom), and a `sequence` argument used by `model_type = "isc"`
  and `model_type = "nlme"` (which fits the same mixed model as
  `be_assess()`, including `sequence` as a fixed effect when supplied).  The
  FDA RSABE, NTID, and HVNTID frameworks in `be_assess()` use `"isc"` for
  `swR`, `swT`, and the `swT`/`swR` bound; it equals the EMA ANOVA estimate
  for `TRTR`/`RTRT` and differs for `TRR`/`RTR`/`RRT`.  `be_extract_param()`
  reports it in `isc_`-prefixed columns.  (@billdenney)

* The unscaled 80.00-125.00% criterion of the FDA frameworks (RSABE when
  `swR < 0.294`, NTID, and HVNTID) uses the model of `model_type`.  The
  default, `model_type = "isc"`, is for a replicate design the mixed-effects
  model of the FDA progesterone and warfarin guidances (SAS
  `RANDOM TRT/TYPE=FA0(2)`, `REPEATED/GRP=TRT`, `DDFM=SATTERTH`): correlated
  treatment random effects for each subject, a residual variance per
  treatment, REML, and Satterthwaite degrees of freedom, fit by subject so
  that large studies stay fast; the `"lmer"` mixed model gives the geometric
  means for repeated subjects, and a design without a replicated formulation
  keeps the ANOVA ratio.
  The reference-scaled criterion keeps the intra-subject contrasts, and each
  row of `be_assess()` shows the ratio and interval that its decision used.
  When the mixed model cannot be fit (too few subjects, a formulation whose
  replicates agree exactly, or no convergence), `be_extract_param()` reports
  the message in `model_error`, and only a decision that needs the unscaled
  criterion stops, with an error of class `pknca_error_be_fda_model`.  The
  `be_assess()` caption for HVNTID states its criteria (the conventional
  interval and the `swT`/`swR` bound).  (@billdenney)

* For the FDA frameworks, the `n` column of `be_assess()` counts the subjects
  behind the ratio each row shows: the subjects with every test and reference
  administration their sequence calls for when the intra-subject contrasts
  decide, and every subject with the test or the reference formulation when the
  model decides.  The caption says so, and `be_extract_param()` reports the
  intra-subject contrast count as `isc_n`.  (@billdenney)

* `be_dataset()`, and so `be_assess()` and `be_compare()`, stops with
  `pknca_error_be_design_missing` when the subject, sequence, period, or
  treatment is missing in a row that would be analyzed, and with
  `pknca_error_be_sequence_inconsistent` when a subject has more than one
  sequence, so no model drops such rows while the subject count includes them.
  (@billdenney)

* `be_assess()`, `be_compare()`, and `be_fit_models()` classify the design from
  the subjects, periods, and treatments of the requested endpoints, one row per
  subject and period, so long data with several `PPTESTCD` values give the
  study design:  a 2x2 crossover with Cmax and AUC rows is `"2x2x2"`, where
  reference scaling is not feasible, and a parallel study with two endpoints is
  `"parallel"` and uses the fixed-effects ANOVA.  An administration whose value
  is missing (an `aucinf.obs` without an estimable lambda.z) still counts, so
  missing values do not change the design.  `be_dataset()` stops with
  `pknca_error_be_dataset_duplicate_period` when an endpoint has more than one
  value for a subject and period (results with several intervals), and with
  `pknca_error_be_dataset_design_conflict` when endpoints disagree on a
  subject's treatment or sequence in a period; `be_compare()` raises both once.
  An endpoint left with one value per subject stops a mixed model with
  `pknca_error_be_endpoint_not_repeated`.  `be_design()` and `be_within_var()`
  stop with `pknca_error_be_design_duplicate_period` and
  `pknca_error_be_within_var_duplicate_period` when a subject has more than one
  row in a period, which is what the rows of several endpoints look like.  A
  covariate missing only in rows of an endpoint that is not assessed is not an
  error.  (@billdenney)

* `be_dataset()`, and so `be_assess()`, `be_compare()`, and `be_fit_models()`,
  need no period column when each subject has one row per requested endpoint,
  as in the results of a parallel study without a period grouping; the data are
  then a single period (the `.period` column, 1 for every row) and the design is
  classified as `"parallel"`.  When a subject has several rows of an endpoint,
  the period column is still required.  An endpoint that cannot give a
  comparison stops `be_fit_model_single()`, and so `be_assess()` and
  `be_fit_models()`, with an error of class `pknca_error_be_not_estimable`
  instead of the model's own unclassed error:  before any model is fit,
  `pknca_error_be_too_few_subjects` for fewer than two subjects and
  `pknca_error_be_single_treatment` without values for both the reference and a
  test formulation; and `pknca_error_be_lmer_failed`, with the `lme4` error as
  its parent, when `lme4::lmer()` cannot fit the mixed model (such as a 2x2
  crossover of two subjects).  (@billdenney)

* The expanding-limits frameworks of `be_assess()` widen only the endpoints
  their guidances allow (@billdenney).  The EMA and the GCC widen Cmax and keep
  AUC at 80.00-125.00%.  Health Canada follows its Notice to stakeholders -
  Implementation of ICH M13A (27 December 2025, for submissions filed after
  that date), modifying the 2018 Comparative Bioavailability Standards
  guidance (the earlier rule judging Cmax by its ratio alone and widening only
  AUC applied to submissions before that date): both Cmax-like and AUC-like
  endpoints widen when `swR > 0.294`, capped at 66.7-150.0% (`swR > 0.534`),
  with the ratio of geometric means within 80.0-125.0%, while `cmin*` and (by
  PKNCA's choice) `ctrough*` keep a one-sided point-estimate rule (at least
  80.0%, with no CI requirement and `limit_upper = Inf`).
  The other parameters the guidances name are judged like Cmax (Cmax,ss,
  Cmin,ss, Ctau,ss, and the urinary Rmax, `ermax`) or like AUC (AUC(0-tau),
  AUC(0-72h), Cav, and the urinary Ae, `ae`), matched by PKNCA name or CDISC
  `PPTESTCD` code.  For `"EMA"` (CPMP/EWP/QWP/1401/98 Rev. 1, section 4.1.8),
  the default `model_type` is fixed-effects ANOVA (`"anova"`; an explicit
  `model_type` overrides it), and pass/fail compares the confidence limits,
  point-estimate constraint, and conventional or widened acceptance limits
  after rounding to two decimal places (half away from zero) while reported
  values keep their full precision.  The GCC follows its guidelines version 3.2
  (2024) for limit widening, keeping the design-selected default model and
  full-precision comparisons.  The `rule` column names the criterion each row
  used (`"ABE"`,
  `"ABEL"`, `"PE"`, `"RSABE"`, `"NTID"`, or `"HVNTID"`), the caption names each
  endpoint's rule and cites the source guidance, and `be_regulator()` documents
  the limits of every framework with links to its sources.  The
  `widen_endpoints` argument adds endpoints to those that widen, for example
  `"aucint.last"` for a partial AUC of a modified-release product under the EMA
  modified-release guideline, and `widen_default = FALSE` drops the
  framework's own choice, as when the protocol did not specify widening in
  advance.  The expanding-limits frameworks require a replicated reference only
  when at least one requested endpoint can widen: when no requested endpoint
  widens (such as AUC alone under `"EMA"` or `"GCC"`, `cmin*` or `ctrough*`
  alone under `"HC"`, or any endpoints with `widen_default = FALSE` and no
  `widen_endpoints`), non-replicated designs are accepted and judged under the
  framework's non-widening rules (and `be_compare()` includes those frameworks
  rather than skipping them); when at least one requested endpoint can widen on
  a non-replicated design, `be_assess()` stops with
  `pknca_error_be_infeasible_design`, naming the endpoints that require a
  replicated reference and how to assess without widening (such as
  `widen_default = FALSE`).  `be_compare()` adds `widen_endpoints` to each
  framework's own choice.  An endpoint that is neither a PKNCA parameter nor a
  CDISC code keeps 80.00-125.00% under these frameworks, with a warning, unless
  it is named in `widen_endpoints`.  Widened limits never narrow below
  80.00-125.00%.

* Secondary parameters can now be calculated by linking intervals with
  `interval_id` and `<parameter>_ref` columns in the interval specification.
  The reference interval supplies the cross-profile input (the plasma AUC for
  renal clearance, the reference dose and AUC for bioavailability), it gains
  the source parameter it needs without any change to the intervals the user
  gets back, and exclusions on the reference values carry through to the
  secondary result with a reason naming the reference parameter and interval,
  both during `pk.nca()` and when applied afterward with `exclude()` (#76).
  An interval split across rows by imputation is treated as one logical
  interval for a link:  own-side inputs, result rows, and propagated
  exclusions stay on the requesting row's kept interval columns, and
  reference source parameters resolve to the single split row that requests
  them (while genuinely ambiguous references still stop with
  `pknca_error_secondary_ambiguous_reference`).
  `update()` recalculates all groups when the intervals request a secondary
  parameter, since a change to either group changes it (@billdenney, #808).

* `interval_add_secondary()` writes that linkage for you:  given the parameter
  and a data.frame describing the reference profile (the plasma profile for a
  renal clearance, the first dosing interval for an accumulation ratio, the
  parent analyte for a metabolite ratio), it requests the parameter, gives the
  reference interval an `interval_id`, points the calculating intervals at it,
  and creates the reference interval when the specification does not have one
  yet (#76).  On intervals split across rows by imputation (such as IV bolus
  tables from `pknca_interval_table()`), it requests the secondary parameter
  and any added source parameter on one row per logical interval, preferring
  the row that already calculates its inputs or whose imputation does not
  exclude them.

* When `interval_add_secondary()` on a `PKNCAdata` object creates a spot-sample
  reference for an excretion analysis (renal clearance), the created interval
  spans the excreta collections whole:  a collection that begins inside the
  interval contributes its full amount, so a collection running past the
  interval's end extends the created reference to cover its duration, and the
  paired plasma AUC covers the same span as the amount excreted (#76).

* A secondary parameter that names no reference interval now has one derived
  from the data:  requesting renal clearance on a urine collection finds the
  matching plasma profile, and the plasma interval it needs is created for the
  calculation.  The derived interval is used for the calculation only and does
  not appear in `PKNCAresults$data$intervals`, and each linkage is reported with
  a `pknca_message_secondary_ref_created` message and named in `PPANMETH`.  When
  no single reference can be derived, or an automatically linked reference value
  is missing, the affected results are `NA` with the reason in the `exclude`
  column and one `pknca_warning_secondary_auto_reference` warning per parameter,
  rather than stopping the analysis; explicit `<parameter>_ref` links are
  tracked per interval row and still stop with
  `pknca_error_secondary_ref_value_missing` when a reference value is missing,
  even when an automatic link for the same parameter points to the same
  `interval_id` (#76).

* `PKNCAdata()` gains `group_ref`, a data.frame of group values steering which
  profiles the derivation may use.  It narrows an otherwise ambiguous choice
  (`group_ref = data.frame(PCSPEC = "PLASMA")`) and directs comparisons that
  have no other way to tell the profiles apart, such as a metabolite ratio to
  its parent analyte (`group_ref = data.frame(PCTEST = "midazolam")`).  It
  applies to every secondary parameter, or per parameter through a `parameter`
  column or a named list of data.frames, so one object can steer renal
  clearance by `PCSPEC` and a metabolite ratio by `PCTEST`.  The printed
  `PKNCAdata` object shows it (#76).

* `interval_add_secondary()` accepts `reference = NULL` (its default), writing
  the same derivation into the intervals it returns instead of leaving it to
  [pk.nca()].  On a `PKNCAdata` object it uses that object's `group_ref` when
  one is set (#76).

* An `interval_id` identifies one interval.  `interval_add_secondary()` with a
  `ref_id` stops with a `pknca_error_secondary_ref_ambiguous_spec` error naming
  the identifiers found when the `reference` rows carry more than one
  `interval_id` (two intervals sharing a window and groups), and
  `assert_intervals()` (so `set_intervals()`, `PKNCAdata(intervals=)`, and
  `pk.nca()`) raises `pknca_error_secondary_id_conflict`, as
  `check.interval.specification()` does, when rows sharing an `interval_id`
  differ in `start`, `end`, or the groups.  (@billdenney)

* A secondary parameter's reference may now differ from the interval
  calculating it in named group columns.  In a crossover grouped by period, the
  reference treatment was given in a different period than the test treatment,
  so the IV profile for an oral profile in period 2 was looked up in period 2
  and not found, and every bioavailability (`f.obs`, `f.pred`, `f.last`, ...)
  stopped with "the value 'totdose' from the reference interval is not
  available".  `interval_add_secondary(ref_vary = "period")` declares that the
  reference may come from another period:  it is matched on every other group
  column (the subject always among them) and found in whichever period has it.
  More than one candidate (a replicate design giving the reference twice) is a
  `pknca_error_secondary_ref_vary_ambiguous` error naming the candidates,
  resolved by naming the occasion in `reference`.  The declaration is stored
  per link in a `<parameter>_ref_vary` column of the intervals, and
  `PKNCAdata(ref_vary = "period")` declares it once for every link of the data,
  including the links `pk.nca()` derives.  Nothing varies by default, so
  existing analyses are unchanged (@billdenney, #76).

* New `ratio.cmax`, `ratio.auclast`, `ratio.aucinf.obs`, `ratio.aucinf.pred`,
  `ratio.aucint.last`, and `ratio.aucint.all` parameters give the ratio of a
  parameter between the interval calculating it and its reference interval, for
  accumulation ratios, metabolite ratios, and any other two-profile comparison
  (#76).

* The units of a secondary parameter are composed from the units of the values
  it was actually calculated from.  A renal clearance dividing a urine amount in
  `mg` by a plasma AUC in `hr*ng/mL` is reported in `mg/(hr*ng/mL)`, not in the
  urine group's own `mg/(hr*mg/L)`.  `pknca_units_table()` on a `PKNCAdata`
  object keeps one row per group stratum and parameter (without
  `<group column>_ref` columns, matching the layout of a per-group table given
  to `PKNCAdata()`), and `pk.nca()` and `pknca_unit_conversion()` compose the
  secondary parameter units on demand for the linked group pairs present in the
  results; results gain `<group column>_ref` columns naming the group each
  secondary value took its reference from, and a hand-supplied units table that
  already provides `<group column>_ref` columns is joined as given.  No value is
  ever converted or made `NA` for unit reasons:  where the two sides of a
  quotient are convertible (a `ratio.*` of two analytes reported in `ng/mL` and
  `mg/L`) the raw quotient is standardized to a `PPSTRESU` of `"unitless"` (or
  `"fraction"` for bioavailability `f.*`) through `PPSTRES`, and where they are
  not (a bioavailability between an `mg` dose and a `mg/kg` dose) the composite
  units stand and say so.  A per-group analysis with such a quotient therefore
  gains `PPSTRES` and `PPSTRESU` result columns, which equal `PPORRES` and
  `PPORRESU` for every other parameter (#76).

* `add.interval.col()` gains a `secondary` element in `selection`, marking a
  parameter that needs inputs from more than one profile.  Bioavailability
  compares two administrations and renal clearance needs both an amount
  excreted and a plasma AUC, so one interval cannot supply what they need;
  they are never chosen automatically but remain available by name.

* `add.interval.col()` accepts `pknca_ref()` in `formalsmap` to declare an
  argument that comes from the reference interval rather than the current one
  (tested with `is_pknca_ref()`).

* `add.interval.col()` rejects parameter names ending in `_ref` or `_ref_vary`
  and the name `interval_id`, which are reserved for the interval-linkage
  columns of the interval specification.

* The `interval_id` and `<parameter>_ref` columns hold identifiers of any
  comparable class: character names, factors, or numbers such as row indices.
  The linkage columns must share one class (factors must also share their
  levels) so that the values can be compared.

* A new vignette, "Secondary Parameters"
  (`vignette("v09-secondary-parameters")`), works through the parameters that
  need two profiles:  linking intervals by hand, letting PKNCA derive the
  reference, steering it with `group_ref`, writing the linkage with
  `interval_add_secondary()`, bioavailability and its AUC bases, how exclusions
  and differing units are handled, and what is not yet supported.
  "Writing PKNCA Parameter Functions" gains a section on registering a
  parameter that needs another interval (#76).

* `pknca_interval_table()` builds an interval specification from a description
  of the analysis:  when the interval runs, how the drug was given, how often,
  and what was collected.  Given only a start, an end, `dosing`, and `route` it
  chooses the parameters usually reported for that context, the AUC they are
  built on (the C0-back-extrapolated `auciv*`/`aucivint.*` family and its
  `cl.iv.*`, `cl.ivint.*`, `vz.iv.*`, `vz.ivint.*`, `mrt.iv.*`, `vss.iv.*`,
  `mrt.ivint.*`, `vss.ivint.*`, `mrt.ivmd.*`, `vss.ivmd.*`, `aucivpext.*`, and
  `aucivpbext.*` derivatives for `route = "iv_bolus"`, and
  the plain family for infusions and extravascular routes), and the imputation
  to calculate them from, and it keeps a parameter out of the imputation when
  the imputed value would become the answer.  Extra grouping columns passed via
  `...` are applied per interval (each must be uniquely named, must not reuse
  an NCA parameter or internal interval column name, and must have length 1 or
  the number of intervals).  `pknca_presets()` gives named
  argument sets for common analyses.

* `pknca_interval_table()` with `sparse = TRUE` (and the `sparse_single_dose`
  preset) now gives the same parameters and default imputation as the matching
  dense design (`start_predose_conc0` for a single or first dose, `start_cmin`
  for a later dose before steady state, and `start_predose` at steady state),
  and the intervals that `PKNCAdata()` chooses automatically for sparse data
  follow the same rule; sparse and dense presets differ only in the estimators
  used on sparse data.  No preset selects a deprecated name, and no context
  selects a parameter that needs sparse data:  the `_se` and `_df` companions
  arrive as estimator output without being requested.

* NCA parameters are now classified so that they can be chosen automatically
  for a calculation interval.  `pknca_parameter_table()` shows the
  classification:  the `concept` a parameter computes, its reporting `tier`,
  and the route, dosing, and sample-collection contexts it applies to.  Most of
  it is derived from the existing registry (for routes, `c0` and parameters
  descending from `c0` apply only to `"iv_bolus"`, other parameters needing a
  dose duration apply to every intravenous route, and remaining parameters
  descending from a bolus-only seed apply only to `"iv_bolus"`);
  `add.interval.col()` gains a `tier` argument and a `selection` argument for
  the few cases that cannot be derived.
  A parameter's concept is declared on its calculation function with
  `pknca_concept()` (and `pknca_concept<-`), so a parameter added by another
  package can carry one too; `pknca_tiers()` and `pknca_sample_types()` list
  the valid tiers and sample types.  An unclassified parameter is simply never
  chosen automatically, and `pknca_check_parameter_classification()` reports
  those.

* `pknca_dosing()` gains `"first_dose"`, the interval from the first dose of a
  repeated-dose regimen to the second, such as Day 1 of a study with daily
  dosing.  It is imputed as a single dose is (`start_predose_conc0`), since
  nothing was given before it, and it uses
  the parameters of a dosing interval except the half-life and the other
  results of its fit (`lambda.z`, `r.squared`, `span.ratio`, `clast.pred`, and
  the like), the trough and what is calculated from it (`ptr`), and the
  steady-state measures (`mrt.md.*`, `vss.md.*`, `swing`, `deg.fluc`, and the
  interval clearances).  A half-life fitted within the first dosing interval
  is usually of low quality (with a low span ratio, for example), so it is not
  reported, but it is still calculated for what needs it:  `aucint.inf.obs`
  extrapolates with it to the end of the interval.  When the half-life cannot
  be estimated for a first dose, that failure is visible only in
  `as.data.frame()` (with its `exclude` reason) and in the warning from
  `pk.nca()`, not in `summary()`, and `aucint.inf.obs` then extrapolates with
  the `AUCall` tail.  Naming any of those parameters in `include` still
  calculates it whenever the interval can give it (a parameter that needs a
  finite end is dropped with `pknca_warning_interval_include_finite_end` when
  `end = Inf`); a concept in `include` expands only to the parameters the
  context (`dosing`, `route`, `sample_type`, and AUC basis, across both tiers)
  offers, so `include = "half_life"` adds nothing for `dosing = "first_dose"`
  while `include = "half.life"` adds `half.life`.  The intervals that
  `PKNCAdata()` chooses automatically use `"first_dose"` for the interval after
  the first recorded dose.  `dosing = "multiple"` still describes a first
  dosing interval when it is asked for (@billdenney).

* `tlag` and `aucint.last` are in the `"uncommon"` tier of
  `pknca_interval_table()`, not in its default sets; they are calculated when
  asked for by name or with `tier = "all"`.  The default AUC of a dosing
  interval is `aucint.inf.obs`; `auc_type = "all"` adds `aucint.all` beside it
  (@billdenney).

* The interval clearances (`cl.int.*` and `cl.ivint.*`), and the volumes
  calculated from them (`vz.int.*`, `vss.int.*`, `vz.ivint.*`, `vss.ivint.*`),
  apply only at steady state:  before it, the dose divided by the AUC over one
  dosing interval is larger than the clearance.  `pknca_interval_table()`
  offers them only for `dosing = "steady_state"`; naming one in `include`
  still calculates it for any dosing over an interval with a finite end
  (@billdenney, #815).

* A dosing declared with `add.interval.col(selection = list(dosing = ...))`
  says where a parameter is valid, and passes to every parameter calculated
  from the declaring parameter.  A parameter calculated from more than one
  declaring parameter applies to the dosing patterns all of them allow, and
  declarations with no dosing pattern in common are an error
  (`pknca_error_selection_dosing_disjoint`).  With the new
  `dosing_propagates = FALSE`, the declaration says instead where the
  parameter is reported:  it covers the parameter, the other results of its
  calculation (those with no calculation function of their own that depend on
  the declaring parameter alone), and their dose-normalized forms (those whose
  function is `pk.calc.dn`), and nothing calculated from them, which is still
  offered and still calculates the parameter when it needs it.  The half-life
  uses it, so it is not reported for a first dose while `aucint.inf.obs` still
  extrapolates with it there (@billdenney).

* New functions simplify the modification of intervals:
  `interval_add_param()`, `interval_remove_param()`, `interval_add_impute()`,
  and `interval_remove_impute()`.  Each accepts either a `PKNCAdata` object or
  a data.frame of intervals, and the change may be restricted to specific
  parameters (`target_params`) or specific intervals (`target_groups`).  When
  the parameters within an interval no longer share the same imputation, the
  interval is split into as many rows as are needed, and rows that come to
  share every value are merged (#379).

* `PKNCAdata(impute = )` now works when it names an interval column other
  than `"impute"`.  `assert_intervals()` (so `set_intervals()`,
  `PKNCAdata(intervals=)`, and `pk.nca()`) allows the column that `impute`
  names, requires it to be a character column
  (`pknca_error_interval_impute_not_character`), and does not count it as part
  of an interval's definition when rows share an `interval_id`.
  `check.interval.specification()` gained an `impute` argument for the same
  purpose.  `interval_add_impute()` and `interval_remove_impute()` edit the
  named column rather than creating an `"impute"` column, and an imputation
  column of only `NA` (a logical column) is read as no imputation.  The error
  for an imputation method that is not found now says that the setting may be a
  column of the intervals.  (@billdenney)

* `get_impute_method()` is now exported, so that other packages read the
  `impute` argument of `PKNCAdata()` the way `pk.nca()` does:  per interval
  row, a non-empty value in the imputation column (the column named by `impute`
  when it matches a column in `intervals`, otherwise `"impute"` when present)
  wins, `NA` or `""` falls back to a method-string `impute` argument, and if
  both fall through no imputation (`NA_character_`) is returned, with one value
  per row of `intervals`.  (@billdenney)

* `get_impute_column()` is now exported beside `get_impute_method()`.  It gives
  the name of the intervals column that `get_impute_method()` reads first (the
  column named by a non-empty `impute`, else `"impute"` when present), or
  `NULL` when neither holds, so other packages can inspect the column without
  reading `impute` themselves.  (@billdenney)

* `PKNCA_options_defaults()` returns the default value of one or more options
  (or all of them) without changing the current options, unlike
  `PKNCA.options(default = TRUE)`, which resets them.  (@billdenney)

* A new imputation method, `start_predose_conc0`, uses a predose concentration
  as the start concentration when one is available and 0 when it is not, and
  keeps a concentration measured at the start time.  The chain
  `"start_predose,start_conc0"` cannot express this because `start_conc0`
  overwrites whatever `start_predose` shifted.  Keeping a measured start
  concentration matters after an intravenous bolus dose, where it may be the C0
  for that dose.

* New imputation method `PKNCA_impute_method_end_conc_drop()` drops a
  concentration observed exactly at the end of the interval from that interval
  (e.g. a predose sample from the next dose measured at the interval boundary)

* `assert_conc_time()`, `assert_PKNCAconc()`, `assert_PKNCAdose()`,
  `assert_PKNCAresults()`, `PKNCA_impute_fun_list()`, and the new
  `assert_impute_method()` (which checks an imputation specification the way
  `PKNCAdata()` and `pk.nca()` resolve it) are exported so that applications
  can check data and PKNCA objects.  The duplicate-row error
  (`pknca_error_duplicate_rows`) now carries the duplicated row numbers in its
  `rows` field.  (@billdenney)

* `add.interval.col()` gains `FUN_sparse` and `formalsmap_sparse` for
  registering a parameter's sparse-specific estimator.  A parameter without one
  keeps falling back to `FUN` on the arithmetic-mean profile, which is what
  sparse data have always done.  `pptestcd_cdisc` and `pptest_cdisc` gain a
  form keyed by whether the analysis is sparse (`list(dense = ..., sparse =
  ...)`) alongside the existing route-keyed one, for a parameter whose sparse
  estimate has a CDISC code of its own.  No built-in parameter uses it:
  `auclast` reports the same code for dense and sparse analyses.

* `pk.calc.sparse_aumc()` calculates the AUMC for sparse data (with variance
  from the newly exported `var_sparse_aumc()`), as `pk.calc.sparse_auc()`
  does the AUC.

* `summary()` of sparse results shows `auclast` and `aumclast` (and the
  deprecated `sparse_auclast` and `sparse_aumclast`) as the estimate with its
  standard error in brackets, with the standard error taken from the
  `auclast_se` and `aumclast_se` (or `sparse_auc_se` and `sparse_aumc_se`)
  results of the same group, and the caption says so ("estimate and standard
  error").  In PKNCA 0.12.1, the one `sparse_auclast` estimate in a
  summary cell was shown alone and described as a geometric mean with a
  geometric coefficient of variation.  The standard errors get no summary column
  of their own.  A summary row that would combine more than one sparse estimate
  (after `drop_group` removes the group that separates them, or for intervals
  with the same start and end that no kept interval column tells apart) is the
  `pknca_error_summary_multiple_spread` error, since each standard error
  describes one estimate.  `PKNCA.set.summary()` gains a `spread_for` argument
  to summarize a parameter with the spread from another parameter's results
  this way.  (#170)

* With sparse PK, `aucinf.obs` and `aumcinf.obs` are now estimated as the sparse
  AUClast or AUMClast plus the extrapolation from the mean concentration at
  tlast, with standard errors and degrees of freedom in the new
  `aucinf.obs_se`, `aucinf.obs_df`, `aumcinf.obs_se`, and `aumcinf.obs_df`
  parameters (`pk.calc.aucinf.obs_sparse()` and `pk.calc.aumcinf.obs_sparse()`).
  The standard error extends Yuan's (1993) to any sampling design and to the
  AUMC and, by default, adds the uncertainty of `lambda.z` with the delta
  method, including its covariance with Clast and the AUClast; the new
  `sparse_lambda_z_se` option set to `"none"` gives Yuan's standard error, which
  treats `lambda.z` as known.  Before, these parameters were calculated on the
  arithmetic-mean profile with the `auc.method` option and had no standard
  error; like the sparse AUClast, they now use the linear trapezoidal rule.
  Like the sparse AUClast, they need a concentration at the start of the
  interval, measured or imputed.  See `vignette("v24-sparse-auc-to-infinity")`.
  (#428)

* `sparse_bootstrap()` resamples sparse data with the stratified nonparametric
  bootstrap of Shen and Machado (2017):  the animals are resampled with
  replacement within each set of sampling times (each time with serial
  sacrifice, each batch in a batch design), keeping an animal's samples
  together, and paired groups (such as the treatments of a crossover) and
  analytes are resampled together.  It returns a sparse `PKNCAconc` object with
  the original data and the replicates (200 by default) as a new group, storing
  the random seed.  `pk.nca()` calculates every parameter for every replicate,
  and its results are a `PKNCAresults_sparse_bootstrap` object:  `summary()`
  summarizes the replicates the way it summarizes the subjects of dense data
  (with `N` the number of animals in the study and the number of replicates in
  the caption), and `be_assess()` and `be_compare()` give the ratio of a test
  to a reference group with the percentile interval of the replicate ratios
  for bioequivalence (the `"ABE"` and `"descriptive"` frameworks).  The
  `min_replicates` argument (a fraction in `(0, 1]` of `n_boot`, `0.9` by
  default, or a whole count greater than `1`) requires at least that many
  finite replicate ratios per endpoint and test formulation, aborting with
  `pknca_error_be_bootstrap_too_few_replicates` below it (and
  `pknca_error_be_min_replicates_not_bootstrap` when it is given for data that
  are not a sparse bootstrap); the caption reports the surviving replicate
  count out of `n_boot`.  `be_assess()` and `be_dataset()` are now S3 generics.
  It supports both a subject column in the formula and one supplied via
  `subject =` (requiring a non-analyte subject column, otherwise aborting with
  `pknca_error_sparse_bootstrap_subject`), and `PKNCAdata()` matches doses and
  units on the original subject and group columns so each replicate inherits
  its group's dosing and units without multiplying rows.  (#295)

* With sparse PK, `PKNCAdata()` and `pknca_units_table()` ignore the subject
  column when building the units table because samples are pooled across
  subjects, so subjects in the same sparse group must share the same
  concentration and dose units (`pknca_error_units_nonuniform_groups`).

* With sparse PK, `aucall` and `aumcall` are now sparse estimators like
  `auclast` and `aumclast`, with standard errors and degrees of freedom in the
  new `aucall_se`, `aucall_df`, `aumcall_se`, and `aumcall_df` parameters
  (`pk.calc.aucall_sparse()` and `pk.calc.aumcall_sparse()`).  Before, they
  were calculated on the arithmetic-mean profile with the `auc.method` option
  and had no standard error.

* With sparse PK for IV dosing, `aucivlast`, `aucivall`, `aucivinf.obs`,
  `aumcivlast`, `aumcivall`, and `aumcivinf.obs` are now sparse estimators with
  standard errors and degrees of freedom (the new `_se` and `_df` parameters,
  such as `aucivlast_se` and `aucivlast_df`; `pk.calc.aucivlast_sparse()` and
  its siblings).  Without a sample at time 0, C0 is back-extrapolated from the
  mean profile with the methods of `pk.calc.c0()`, and its uncertainty is added
  to the standard error with the delta method; as for `pk.calc.c0()`, a zero at
  time 0 (measured or imputed) is not used as C0.  The other IV parameters
  (`aucivint.*`, `aucivinf.pred`, and the AUMC equivalents) are calculated from
  the mean profile, as before.

* With sparse PK, the sparse estimators (such as `auclast` and `aucinf.obs`)
  now support start-time imputations (`start_conc0`, `start_predose`,
  `start_predose_conc0`, and `start_cmin`) as well as known zeros added at
  times without samples:  an added start value (taking the imputed mean
  profile's value, such as Cmin of the mean profile for `start_cmin`) or
  measured start values forced to zero by `start_conc0` enter as known fixed
  values with zero variance at the interval start, so sparse AUCs match the
  dense AUC of the mean profile.  `as_sparse_pk()` marks imputed
  concentrations with a missing subject, and a time cannot mix imputed and
  measured concentrations (`pknca_error_sparse_pk_mixed_imputed`).
  Imputations that drop samples (such as `end_conc_drop`), modify non-start
  samples, or add nonzero values outside the interval start are refused
  (`pknca_error_sparse_impute`).

* The sparse degrees of freedom (`auclast_df`, `aumclast_df`, and the deprecated
  `sparse_auc_df` and `sparse_aumc_df`) are now calculated when subjects
  contribute more than one sample, as in batch designs, with the Satterthwaite
  approximation of Nedelman and Jia (1998, equation 6) and the covariance
  estimator of Holder (2001) that the standard error already uses.  Before
  (including PKNCA 0.12.1), they were `NA` with a "Cannot yet calculate sparse
  degrees of freedom for multiple samples per subject" warning; that warning
  (classes `pknca_warning_sparse_df_multi` and
  `pknca_warning_sparse_aumc_df_multi`) is no longer given.  With one sample per
  subject the result is unchanged, and the degrees of freedom are `NA` when a
  time has a single subject.  The results match the PK package for batch designs
  and the published example of Nedelman and Jia (1998).  (#170)

* New derived PK parameters to complete coverage across all AUC variants
  (#152):
  * 10 clearance parameters (`cl.*`)
  * 8 elimination rate constant parameters (`kel.*`)
  * 5 mean residence time parameters (`mrt.*`)
  * 3 IV mean residence time parameters (`mrt.iv.*`)
  * 8 volume of distribution at steady state parameters (`vss.*`)
  * 12 terminal volume of distribution parameters (`vz.*`)

  The `*.sparse.last` parameters added with them are not counted here; they
  are among the deprecated sparse names.

* New IV dosing AUMC parameters with C0 back-extrapolation (`aumciv*`)

* New interval AUMC parameters with interpolation/extrapolation support
  (`aumcint*`), mirroring the existing `aucint` family (#152)

* New parameters `mrt.ivmd.obs`, `mrt.ivmd.pred`, `vss.ivmd.obs`, and
  `vss.ivmd.pred` give the multiple-dose (steady-state) MRT and Vss for an IV
  infusion.  They subtract half of the infusion duration, the correction that
  the `mrt.md.*` and `vss.md.*` parameters do not apply, so those were high by
  `duration.dose/2` and by `cl.last*duration.dose/2` respectively for an
  infusion (#151).

* IV bolus AUC and AUMC parameters (`aucivlast`, `aucivinf.obs`, `aumcivlast`,
  and the rest of the `auciv`/`aumciv` family) no longer require a measured
  concentration at time 0.  When the profile starts after the dose, `c0`
  supplies the concentration at time 0 and the AU(M)C is calculated from it
  (#352).

* New excretion parameter: `volpk` ("Sum of Urine Vol", the total urine
  volume for an interval) (#433)

* New excretion rate parameters: `ermax` (maximum excretion rate), `ertmax`
  (collection midpoint of the maximum excretion rate), and `ertlst`
  ("Midpoint of Interval of Last Nonzero ER") (#433).  When no collection has a
  usable excretion rate (empty data, missing or zero volumes, or missing or
  zero collection durations), `ermax`, `ertmax`, `ertlst`, and `erlst` return
  `NA` with the cause in the `"exclude"` attribute.  For zero collections,
  `ermax`, `ertmax`, `ertlst`, `erlst`, and `pk.calc.ae()` report
  `"All concentrations and volumes are missing"` instead of repeating three
  missing-data reasons (`"All concentrations and volumes are missing; All
  concentrations are missing; All volumes are missing"`).  For all-BLQ urine
  with usable collections, `ertmax` and `ertlst` return `NA` with
  `"No concentration is above zero"` (matching `tmax` and `tlast` in plasma),
  while `ermax` and `erlst` return `0` (matching `cmax` and `clast.obs`).

* Two excretion parameters were added:  `erint`, the excretion rate over the
  interval (the amount recovered divided by the interval duration), and
  `erlst`, the last measurable excretion rate.  Both are standard CDISC
  parameters (`ERINT` and `ERLST`) that PKNCA calculated internally but did
  not report.

* New `tmin` parameter (`pk.calc.tmin()`), with a new `first.tmin` option
  (default `TRUE`) to choose the first or last time when `cmin` ties.

* `pk.calc.half.life()` now supports Tobit regression for half-life estimation
  via `hl_method = "tobit"` (`hl_method` defaults to `NULL`, using `options` or
  `PKNCA.options("hl_method")`).  Tobit regression treats BLQ observations as
  left-censored rather than discarding them, which generally improves half-life
  accuracy when some measurements are below the LLOQ; a zero or negative
  concentration is such an observation.  Each candidate window is fitted by
  BFGS with an analytic gradient in Olsen's globally concave parameterization,
  using centered times and ordinary least-squares starting values;
  `tobit.residual` is 0 when the above-LLOQ points lie exactly on a line and no
  BLQ point is predicted above its LLOQ.  Automatic window selection follows
  the same order as log-linear:  windows with `NA` `adj.tobit.residual` are
  dropped, windows within `adj.tobit.residual.factor` (additive on the
  criterion scale; the default, 0, selects only the exact minimum) of the
  minimum
  `adj.tobit.residual * n ^ (-tobit_n_points_penalty)` over all candidate
  windows (including any with `lambda.z <= 0`) are retained, `lambda.z > 0` is
  then required, and the largest surviving window (most total points,
  `n = lambda.z.n.points`) is chosen.  Here
  `adj.tobit.residual = tobit.residual * sqrt((n_tlast - 1) / (n_tlast - 2))`
  uses the points at or before `tlast`, or all points when `tlast` is `NA`, and
  is `NA` for `n_tlast <= 2`; `tobit_n_points_penalty >= 0` is neutral at 0
  and favors larger windows when positive.  The new
  `lloq` argument (required for Tobit) accepts a positive finite numeric scalar
  or per-observation vector (missing values are allowed:  measured
  concentrations with `NA` `lloq` are treated as above the LLOQ, while BLQ
  observations without an LLOQ are left out of the fit with a
  `pknca_warning_tobit_lloq_na` warning).  New PKNCA options:
  `hl_method` (default `"log-linear"`), `adj.tobit.residual.factor` (default
  0), `tobit_n_points_penalty` (default 0), and `tobit_optim_control`.  New
  NCA output columns:
  `tobit_residual`, `adj_tobit_residual`, and `lambda.z.n.points_blq`
  (@billdenney, #796, #798, #801, #803, #804, #805).

* `PKNCAconc()` gains an `lloq` argument (a column name or a numeric scalar)
  that `pk.nca()` passes to `pk.calc.half.life()`, so the Tobit half-life
  method (`hl_method = "tobit"`, set with
  `PKNCAdata(options = list(hl_method = "tobit"))`) can be used in a full
  analysis.

* Two new exclusion rules check the Tobit half-life fit:
  `exclude_nca_max.hl.tobit.residual(max.hl.tobit.residual = NA)` and
  `exclude_nca_max.hl.adj.tobit.residual(max.hl.adj.tobit.residual = NA)`.
  Their default `NA` excludes nothing so the selected half-life stands; when
  given a non-negative finite threshold, they exclude half-life-dependent
  parameters whose `tobit.residual` or `adj.tobit.residual` exceeds the
  threshold.  All four half-life goodness-of-fit exclusion rules now verify
  that the results were fitted with the matching `hl_method` and stop with
  `pknca_error_exclude_halflife_method_mismatch` otherwise
  (`exclude_nca_min.hl.r.squared()` and `exclude_nca_min.hl.adj.r.squared()`
  reject Tobit results; `exclude_nca_max.hl.tobit.residual()` and
  `exclude_nca_max.hl.adj.tobit.residual()` reject log-linear results; results
  without half-life parameters give no error) (@billdenney, #807).

* `pk.calc.half.life()` now also returns `lambda.z.corrxy`, the correlation
  between the time and the log-concentration of the lambda z points (numeric
  `NA` when it cannot be computed).

* `pk.calc.half.life()` accepts `units` objects for `conc` and `time` with
  either method.  `tmax`, `tlast`, `time.dose`, `duration.dose`, and
  `min.hl.start.time` are converted to the unit of `time`, and `lloq` to the
  unit of `conc`; a plain number is taken to be in that unit already, and a
  `units` value is an error (`pknca_error_units_without_reference`) when `time`
  or `conc` has no units, or (`pknca_error_units_incompatible`) when it cannot
  be converted.  The result has plain-number columns (@billdenney, #802).

* Half-life point selection can now use the unadjusted r-squared instead of
  the adjusted r-squared:  set the new `r.squared.factor` option, or the
  `pk.calc.half.life()` argument of the same name, to the allowance.  The two
  factors are alternatives, so setting either one takes the other out of use
  and `adj.r.squared.factor` no longer has to be set to `NA` by hand.  In
  `pk.calc.half.life()`, at most one of `adj.r.squared.factor` and
  `r.squared.factor` may be given as an argument (giving both stops with
  `pknca_error_halflife_both_r_squared_factors`), an explicit argument
  overrides `options` and `PKNCA.options()`, and when both appear in
  `options` the later one wins (matching `PKNCA.options()` and `pk.nca()`).
  Both options now accept `NA`, which selects on the other r-squared.  The
  default is unchanged:  selection on adjusted r-squared.  Suggested by
  @cahn88 (#337, #795)

* Two new options limit automatic half-life point selection, as the "Lambda Z
  Rules for Best Fit" of Phoenix WinNonlin do:  `max.hl.points` is the most
  points a fit may use (`Inf`, the default, for no limit; under automatic
  selection it must be more than `min.hl.points`), and `min.hl.start.time` is
  the earliest time a fit may start (0, the default, for no restriction; within
  `pk.nca()` it is the time since the start of the interval).  Both are also
  arguments of `pk.calc.half.life()`, apply to the log-linear and Tobit methods,
  and are ignored for manually selected points.  Suggested by @bachapman
  (#638, #798)

* A new function `get_halflife_fit()` gives the slope, intercept, and time
  range of the half-life fit for each group and interval so that the fitted
  line can be drawn or predicted from.  Times are given on the same scale as
  the concentration data rather than relative to the interval start.  An
  interval without a half-life has a row with an `NA` fit, and an interval
  split by imputation method has a fit for each method (#342, #812).

* A new function `get_halflife_curve()` interpolates and extrapolates
  concentrations along the half-life fit.  Give `tout` for specific times or
  `n` for equally-spaced times, as with `stats::approx()`.  Extrapolation
  after the last concentration used for the fit is done by default and
  extrapolation before the first is not; both are controlled by the
  `extrapolate_later` and `extrapolate_earlier` arguments.  `tout` must be
  finite (#342, #812).

* `get_halflife_points()` can now be used on PKNCAdata objects to see which
  points would be used for half-life calculation (#476)

* `pknca_units_table()` is now an S3 generic with a `PKNCAdata` method.  When
  called on a `PKNCAdata` object it automatically builds the unit conversion
  table from any unit columns stored in the underlying `PKNCAconc` and
  `PKNCAdose` objects, supporting per-analyte or per-specimen unit
  stratification.  The table is also built automatically on `PKNCAdata()`
  construction when no `units` argument is supplied.  Concentration and dose
  data may share a unit column name (for example `UNIT`) or use names such as
  `timeu`, `amountu`, `concu`, or `doseu` without colliding.  Unit columns with
  more than one value (including `NA`) within a group are an error naming the
  column and offending groups (`pknca_error_units_nonuniform_groups`).

* New post-processing functions normalize PKNCA result parameters by any column
  of the `PKNCAconc` data (`normalize_by_col()`) or by a custom normalization
  table (`normalize()`).  The normalization table must include a positive
  finite `normalization` column (and a non-missing `unit` column when the
  results carry units, which labels each group's results, so units may differ
  by group), and every other column must match a group column of the data.  A
  table with no group columns applies its single row to all results; a grouped
  table must match unique groups present in the data and have a row for every
  group of the results being normalized, the requested parameters must be in
  the results, a normalized name must not already be a parameter name or a
  column of the results, intervals, or groups, and missing parameter units stay
  `NA`.  `normalize_by_col()` supports ungrouped data, normalizing by a
  grouping column, sparse PK results, and concentration datasets with groups
  that have no interval rows.
  Normalized parameters added to a `PKNCAresults` object are kept by
  `as.data.frame(..., filter_requested = TRUE)`, summarized by `summary()`
  using their base parameter's summary instructions, and converted by
  `pknca_unit_conversion()` using the units and conversion factor of the
  nearest parameter in the normalization chain that has a row in the units
  table, divided by the recorded normalization unit(s) of any remaining
  step(s) (with no unit, and `pknca_error_units_partial_missing` unless
  missing units are allowed, when a remaining step had no `unit` column).

* `update()` on a `PKNCAresults` object recalculates the results with new
  concentration or dose data, running only the groups whose data changed, for
  applications that repeat an analysis with small changes such as excluding a
  point (#416, @billdenney).  It handles analyses without dosing data,
  ungrouped data, and group deletions (returning only the remaining groups, or
  raising `pknca_error_no_results` when no groups with results remain).  Sparse
  results (`PKNCAconc(..., sparse = TRUE)`) are always recalculated in full when
  the concentration or dose data change (signaling
  `pknca_warning_full_recalculation`), and return unchanged with
  `pknca_message_no_changes` when the data do not change.  It drops the rows
  that `normalize()` added, with a warning, so normalize the updated results
  again.  Date-time times and intervals and `difftime` durations are converted
  to numeric as in `pk.nca()` before comparing and stored in the converted
  form, so unchanged date-time or `difftime` data return without recalculating
  and single-group changes update only the affected groups.  Formulas are
  compared by content rather than environment, so rebuilding unchanged or
  edited data inside a function (such as a Shiny reactive) avoids unnecessary
  full recalculation.

* `filter()` on a `PKNCAresults` object whose expressions use only group columns
  (the columns after the `|` in the formula) is evaluated once on the results,
  and the concentration data, the dose data, and the intervals in `$data` keep
  the groups that remain, so that a filtered result is consistent with its
  data.  Filters that use other result columns (`PPTESTCD`, `PPORRES`,
  `exclude`) or choose columns without naming them (`.data[[var]]`,
  `across()`) filter the result table only, as before.  `filter()` on PKNCA
  objects now passes `.by` on to dplyr.  (@billdenney)

* `pknca_routes(synonyms = TRUE)` lists the spellings that data uses for a route
  of administration ("po", "p.o.", "sc injection", "intravenous bolus", CDISC
  `ROUTE` terms, ...) with the route PKNCA uses for each (`"iv"` when the
  spelling does not say bolus or infusion) and the `PKNCAdose(route=)` value it
  implies, and `pknca_match_route()` looks character vectors up in that table,
  giving `NA` for spellings it does not know.  Packages that detect a route
  column no longer need their own synonym lists.  `pknca_routes()` without
  arguments is unchanged.  (@billdenney)

* `pknca_impute_methods()` lists the imputation methods
  (`PKNCA_impute_method_*()`) with the names imputation strings use, their
  descriptions, and their arguments and defaults.  Each method is registered
  with its description next to its definition, as the exclusion rules are for
  `pknca_exclude_rules()`, and tests require every exported method to be
  registered and its documentation to begin with the registered description.
  (@billdenney)

* `pknca_exclude_rules()` lists the automatic exclusion rules
  (`exclude_nca_*()`) with their descriptions, their arguments (each with its
  description and default, in the `arguments` column), the `PKNCA.options()`
  entries they use, and the parameters each can exclude.  Each
  rule is registered with its description next to its definition (as interval
  columns are with `add.interval.col()`); the options and parameters come from
  the function the rule returns, which records them in its
  `pknca_affected_parameters` and `pknca_options` attributes, so they are stated
  in one place only.  Tests require every exported rule to be registered, its
  documentation to match the registered description, and each rule to exclude
  exactly the parameters it records.  The rule descriptions now all read
  "Exclude based on ...".  (@billdenney)

* `add.interval.col()` accepts an `I()`-wrapped value in `formalsmap` to pass a
  constant to the calculation function instead of naming a data source or
  another parameter.  See `vignette("v80-writing-parameter-functions")`.

* `add.interval.col()` gains `formula` and `formula_note` arguments giving the
  calculation as a LaTeX expression.  They are shown in the parameter table in
  `vignette("v03-selection-of-calculation-intervals")` (#507).

* `get.parameter.deps()` gains a `recursive` argument.  The default is
  unchanged and returns the parameters calculated from `x`; `recursive = TRUE`
  returns what `x` is calculated from, following each dependency back to raw
  inputs such as `conc`, `time`, and `dose`.

## Bug fixes

* Log-trapezoid AUC and AUMC are now accurate when two consecutive
  concentrations are nearly equal.  Before, rounding the ratio
  `conc.2 / conc.1` before taking its logarithm could cause large relative
  errors in both quantities.  A partial log step whose interpolated endpoints
  are equal now takes the linear limit instead of returning `NaN`
  (@jacobach5025-blip, #942).

* Log-trapezoid area above a concentration (`pk.calc.aucabove()`) is now
  accurate when two consecutive concentrations are nearly equal
  (@jacobach5025-blip, #942).

* `print.PKNCAdose()` with `summarize = TRUE` now prints the first `n` rows of
  dosing data, matching `print.PKNCAconc()`, so `summary()` of a `PKNCAdata`
  object shows the dosing rows too.

* BLQ cleaning (`clean.conc.blq()` and the grouped path used by
  `pk.calc.auxcint()`, `interp.extrap.conc.dose()`, and `pk.tss.data.prep()`)
  with `before.tmax`/`after.tmax` rules now uses the analysis's `first.tmax`
  option (falling back to the global `PKNCA.options("first.tmax")` only when
  not set on the analysis) instead of always reading the global `first.tmax`.
  For concentrations `c(0, 5, 0, 5, 2.5, 1.25, 0.6, 0.15)` at times
  `c(0, 1, 2, 3, 4, 6, 8, 12)` with
  `conc.blq = list(before.tmax = 0.5, after.tmax = 2)`, `auclast` is now
  19.8072 when the analysis sets `first.tmax = TRUE` and 17.7374 when it sets
  `first.tmax = FALSE`, regardless of the global `first.tmax` setting.  A
  direct `pk.calc.half.life(first.tmax = )` call now uses that value for BLQ
  cleaning, too.

* `exclude(object, FUN = ...)` without `reason` no longer fails when the
  object's data have zero rows; the object is returned unchanged.

* `pk.calc.auxcint()` (`pk.calc.aucint*()` and `pk.calc.aumcint*()`) now
  always attaches an exclusion reason when returning `NA` (using `"AUC cannot
  be calculated with only one measured concentration"` when only one measured
  concentration is present, such as a single sample at time 0 with a dose at
  time 0), and documents that single-concentration profiles with no sample at
  the dose time integrate from `conc.origin` and can be excluded with
  `exclude_nca_count_conc_measured(min_count = 2)`.

* `pk.calc.auxcint()` on empty concentration data without `time.dose` now
  reports `"No data for AUC calculation"` instead of `"no concentration data
  before the dose after the interval"`.

* `pk.calc.auc.inf*()` and `pk.calc.aumc.inf*()` (via `pk.calc.auxc()`) with
  `lambda.z = NA` now return `NA` with the fallback exclusion reason `"the
  half-life is NA"` (kept on direct calls and used by `pk.nca()` only when no
  input already gave a reason, via `exclude_fallback = TRUE`; see
  `vignette("v80-writing-parameter-functions")`) while keeping the `"method"`
  attribute, matching `pk.calc.auxcint()`.

* `pk.calc.auciv()` and `pk.calc.aumciv()` (via `pk.calc.auxciv()`) with a
  measured `time = 0` and `auc = NA` (or `aumc = NA`) without an `"exclude"`
  attribute now return `NA` with the fallback exclusion reason `"AUC is not
  calculated"` (`exclude_fallback = TRUE`) and the `"method"` attribute,
  preserving any existing `"exclude"` attribute on `auc`/`aumc`.

* `pk.calc.auxcint()` with `check = FALSE` and `NA` concentrations that are
  otherwise all zero now returns `0` (`exclude = "DO NOT EXCLUDE"`), matching
  `pk.calc.auxc()`.

* `pk.calc.auxc()` and `pk.calc.auxcint()` now share input checks for `check`,
  `lambda.z`, and `clast`: invalid `check` (including `NA`), `lambda.z`
  (including non-NA logicals, and non-positive or non-finite values via
  `pknca_error_numeric_between` even when the half-life is not used), and
  `clast` (including non-NA logicals) raise the same classed errors
  (`pknca_error_check_invalid`, `pknca_error_lambdaz_invalid`,
  `pknca_error_numeric_between`, `pknca_error_clast_invalid`) in both; any
  single atomic `NA` (such as `NA_character_`) is normalized to `NA_real_`;
  and `clast = NA` with a usable `lambda.z` returns `NA` with the fallback
  exclusion reason `"clast is NA"` (used by `pk.nca()` only when no input
  already gave a reason) instead of aborting with an internal bug error.

* Direct calls to `pk.calc.auc()` and `pk.calc.aumc()` (and their wrappers) now
  snap sample times within floating-point tolerance to the interval bounds via
  `snap_time()` (with exact sample times taking precedence), matching
  `pk.calc.auxcint()`.

* Internal group keys (`pknca_grpid_key_text()`, `pknca_interval_group_key()`,
  and `pknca_interval_window_key()`) now format whole double values within the
  integer range through `as.integer()`, so a numeric group identifier such as
  `100000` produces the same key whether stored as integer (`100000L`) or
  double (`100000`, which `as.character()` formats as `"1e+05"`).  Cross-table
  group matching with mixed integer and double subject or group IDs now agrees
  for CDISC route and time-point reference lookup in
  `as.data.frame(out_format = "cdisc")`, `exclude_nca_tmax_coverage()`,
  route-aware interval consistency checking, secondary-parameter group-by-group
  linking and exclusion propagation, and per-group secondary unit pairing.

* When a units table with conversions and one without are bound together,
  `pk.nca()` and `pknca_unit_conversion()` report `PPSTRES` and `PPSTRESU` in
  their original units (conversion factor 1) for every parameter in the
  unconverted rows (for example, `cmax` of 4 `"ng/mL"` gives `PPSTRES` 4 and
  `PPSTRESU` `"ng/mL"`), where both columns were previously `NA`.

* Analyses with units that produce no result rows (in `pk.nca()`, `update()`,
  `get_halflife_points()`, `get_halflife_fit()`, or `PKNCAresults()`) no longer
  stop with an internal `dplyr` join error (`Problem with PPTESTCD`) inside
  `pknca_unit_conversion()`.  Zero-row `PKNCAresults` objects carry the
  standard result columns (and unit columns when units are given), so
  `pk.nca()` raises `pknca_error_no_results` after the same warnings with or
  without units, `update()` and the half-life helpers work with units on
  empty subsets, and `summary()` and `as.data.frame()` (`"long"`, `"wide"`,
  and `"cdisc"`) return consistent zero-row tables.

* `summary()` on `PKNCAresults` objects no longer stops with `factor level is
  duplicated` when distinct groups paste to the same text (for example,
  `study = "A"` with `arm = "B C"` and `study = "A B"` with `arm = "C"`, or
  `NA` alongside `"NA"`), and dropping every group column (including `start`
  and `end`) now returns one summary row instead of an error:  subject counts
  (`N`) are aligned to the summary groups by joining on the group columns
  directly, preserving row and column order for non-colliding groups.  Internal
  group and window keys elsewhere in the package (including CDISC interval
  numbering, secondary-parameter override and reference-tie matching, unit
  reconciliation caching, and bioequivalence model caching) now escape
  separator and missing-value markers (and bioequivalence replicate detection
  checks `(subject, treatment)` pairs directly) so group values containing
  spaces, `"\r"`, or control bytes cannot collide.

* Reading `timeu` from a `PKNCAconc` object's `$units` list now uses exact
  indexing (`[["timeu"]]`) instead of `$timeu`, which partially matched
  `timeu_pref` whenever `timeu` was given as a column alongside `timeu_pref`.
  CDISC interval durations (`PPSTINT`/`PPENINT` in
  `as.data.frame(out_format = "cdisc")`, e.g., `"PT2H"` for 120 minutes with
  `timeu_pref = "hr"` instead of `"PT120H"`), automatic dosing-interval
  detection, the `pknca_warning_single_dose_aucs_unit` warning under
  `auto.interval.method = "legacy"`, and `difftime` duration conversions now
  use the column's original time unit instead of `timeu_pref`.

* `interp.extrap.conc()` now forwards `options` and `conc.origin` to
  `interpolate.conc()` (and `options` to `extrapolate.conc()`), and honors
  `conc.origin` before the first measurement on all-zero profiles.  Previously,
  `conc.origin` and per-call options such as `first.tmax` under `"lin-log"`
  were dropped, affecting `interp.extrap.conc()`, `interp.extrap.conc.dose()`,
  `pk.calc.auc()`, and `pk.calc.aucint()`.  `interp.extrap.conc()`,
  `interpolate.conc()`, `extrapolate.conc()`, `interp.extrap.conc.dose()`, and
  `pk.calc.auxcint()` also now reject unknown, unnamed, or duplicate arguments
  in `...` with `pknca_error_unknown_argument` instead of silently ignoring
  them, and validate `conc.origin` with `pknca_error_conc_origin_invalid`.

* `superposition()` with `auc.type = "AUClast"` or `"AUCall"` no longer fits a
  half-life or returns all `NA` when `lambda.z` is not estimable and
  `tau * n.tau > tlast`, because neither extrapolation type uses `lambda.z`.
  `auc.type = "AUCinf"` continues to warn and return `NA` when no half-life can
  be estimated.

* `PKNCAdose()` and `setDuration()` with a misspelled or non-numeric `rate`
  now stop with `pknca_error_dose_invalid_rate` (inheriting from
  `pknca_error_dose_invalid_duration`) naming the missing column instead of
  base R's `"non-numeric argument to binary operator"`.  `PKNCAdose()` errors
  for missing columns in `formula`, `route`, `duration`, and `exclude` (via
  `setExcludeColumn()`) also now name the missing column or invalid value.

* When `pk.nca()` subsets and shifts an interval's data, times (and dose times
  or infusion ends) within floating-point tolerance (`time_same()`) of the
  interval `start`, `end`, dose times, or infusion ends are snapped to those
  exact values, so every parameter (including `ctrough`, `ptr`, `cstart`,
  `ceoi`, `c0`, `half.life`, `auclast`, `aucall`, `aumclast`, `aucinf.*`,
  `aucint.*`, `auciv*`, `cav.*`, and the sparse estimators) and interval
  imputation see exact boundary and dose times.  For sparse PK, snapping runs
  within each subject so each subject's closest sample within tolerance moves
  to the boundary, dose time, or infusion end even when another subject has
  the exact value, keeping replicates at one time aligned in both the mean
  profile and the pooled sparse samples.  Direct calls to
  `pk.calc.half.life()`, `pk.calc.c0()`, and `pk.calc.ceoi()` snap times the
  same way against dose times, infusion ends, `min.hl.start.time`, `tmax`, and
  `tlast`.  Within one subject, an exact match always wins, and without one at
  most the unique closest distinct time is snapped (never colliding with or
  crossing another sample), so two different samples within the tolerance keep
  their order, are never made equal, and a second distinct sample whose own
  time lies outside the interval stays outside the interval.  Previously,
  non-zero interval starts could leave a sample at the start, end, or end of
  an infusion off by rounding (for example, `0.1 + 0.2 != 0.3` or
  `(0.1 + 0.2) - 0.1 > 0.2`), causing `auclast`, `aucall`, `aumclast`,
  `aucinf.obs`, `cav.*`, `cstart`, `ctrough`, or `ptr` to return `NA`,
  automatic half-life selection to include the end-of-infusion point and
  manual selection to accept it instead of raising
  `pknca_error_halflife_manual_before_end_of_dose`, or `pk.calc.c0()` to
  misclassify a sample at `time.dose`.

* `get.best.model()` now finds and returns the single model with the lowest AIC
  across nested lists of any depth (previously it indexed only the top-level
  list using the flattened `AIC.list()` mask, returning the wrong model, a
  sublist, or `NULL` when the best model was inside a sublist), treats `NULL`
  and `"try-error"` elements as failed fits like `NA`, forwards `...` (such as
  `k`) to `stats::AIC()` at every depth, and signals classed errors
  (`pknca_error_best_model_not_list` for non-list inputs and
  `pknca_error_best_model_no_aic` when the list is empty or no model has a
  non-missing AIC, instead of base subscript or data-frame errors).

* `pk.calc.half.life()`, `pk.calc.c0()`, and `pk.nca()` now compare shifted
  times against dose times, infusion ends, `min.hl.start.time`, `tmax`,
  `tlast`, and interval boundaries with floating-point tolerance
  (`time_same()`), matching `pk.calc.ceoi()`.  Previously, shifting
  concentration times by a non-zero interval start could leave a sample at the
  end of an infusion slightly above `duration.dose` (for example,
  `(0.1 + 0.2) - 0.1 > 0.2`), causing automatic half-life selection to include
  the end-of-infusion point and manual selection to accept it instead of
  raising `pknca_error_halflife_manual_before_end_of_dose`, and could drop a
  sample at `min.hl.start.time` or the interval `end` or misclassify a sample
  at `time.dose` in `pk.calc.c0()`.

* `pk.calc.half.life()` (and `pk.nca()`) no longer emits per-candidate
  warnings for spans that are not chosen:  with `min.hl.points = 2`,
  `pknca_warning_adjr2_2points` is no longer emitted during automatic
  candidate fitting, so automatic selection gives no warning when three or
  more points are chosen and only `pknca_warning_halflife_2points` when a
  two-point fit with `lambda.z > 0` is chosen (two-point manual log-linear
  fits still emit `pknca_warning_adjr2_2points` once, without
  `pknca_warning_halflife_2points`); flat or tied-time candidate spans no
  longer emit `"the standard deviation is zero"` (under
  `hl_method = "log-linear"`) or `pknca_warning_tobit_no_variability` /
  `pknca_warning_tobit_too_few_points` (under `hl_method = "tobit"`); and
  non-converging Tobit candidate spans no longer emit
  `pknca_warning_tobit_no_convergence` when another span is chosen (emitting
  it only for a non-converging manual fit, or once when no span could be
  chosen and at least one candidate failed to converge).  Direct calls to
  `adj.r.squared()` are unchanged.

* `pk.tss.stepwise.linear()` (and `pk.tss()` with `type = "stepwise.linear"`)
  no longer fails with a contrasts error when treatment arms have unequal
  lengths and late start times contain troughs from only one treatment:  it
  now fits without the `treatment` term when one treatment remains (and drops
  unused treatment factor levels when two or more remain).  When an estimate
  comes from a start time at which only a subset of treatments remains,
  `message` in `attr(result, "estimates")` names those treatment(s).

* `be_assess()`, `be_dataset()`, and `PKNCAdata()` now abort with
  `pknca_error_unknown_argument` on unused `...` arguments (named or unnamed),
  suggesting the closest valid argument name when one is close (as do the
  interval editing helpers).  `PKNCAdata()` notes that arguments other than
  `data.conc` and `data.dose` must be named only when an argument is unnamed.

* `as.data.frame(<PKNCAresults>, out_format = "cdisc")` now resolves the
  CDISC route (`PPTESTCD`/`PPTEST`) and time point reference (`PPSTINT`,
  `PPENINT`, `PPTPTREF`, `PPRFTDTC`) consistently with `pk.nca()` for sparse
  data, date-time inputs with `difftime` durations, and floating-point
  interval boundaries; route-specific interval consistency warnings and
  `exclude_nca_tmax_coverage()` (which now also counts untimed doses and
  ignores excluded doses) use the same governing-dose rules.  In `pk.nca()`
  as well, dose times that differ from an interval bound only by rounding
  count as at that bound when selecting the interval's governing dose.

* `interp.extrap.conc.dose()` now sorts its internal timeline numerically and
  removes duplicate dose times rather than relying on `merge()`'s character
  order, so unsorted or duplicated `time.out` or `time.dose` values return the
  same result as evaluating each `time.out` individually.

* `pk.calc.cav()` (and `cav.*` parameters in `pk.nca()`) over an infinite
  interval (such as `end = Inf`) with a finite `auc` still returns `0`, and now
  signals `pknca_warning_cav_infinite_interval` and attaches `"The interval has
  no finite end"` as its `"exclude"` attribute (for a single value).  A missing
  `auc` stays `NA` without warning.  In `pk.nca()`, the warning is given once
  per run (pointing to the `exclude` column of the results), while `cav.last`,
  `cav.all`, `cav.iv.last`, `cav.iv.all`, `cav`, `cav.last.dn`, and `cav.dn`
  each report `0` with that exclusion reason and `deg.fluc` reports `NA` with
  `"The interval has no finite end; Cav is zero"`.

* `getDepVar()`, `getIndepVar()`, and `print()` on `PKNCAconc` and
  `PKNCAdose` objects now extract single columns with `[[` instead of
  `[, col]`, so objects whose data are a tibble or grouped tibble (for
  example after `dplyr::group_by()` or `dplyr::ungroup()`) return a vector
  and report the true subject count (including for zero rows), and `pk.nca()`
  now rejects negative doses on grouped, ungrouped, and joined dose objects
  with `pknca_error_dose_negative`.  `dplyr::group_by()` on `PKNCAconc`,
  `PKNCAdose`, and `PKNCAresults` objects now passes `.add` on and respects
  `.drop` via `dplyr::group_by_drop_default()`.

* `pk.calc.auxciv()` (used by `pk.calc.auciv()`, `pk.calc.aumciv()`, and
  `pk.nca()` for `auciv*` and `aumciv*` parameters) now locates the `time = 0`
  row by its time instead of assuming rows 1 and 2 are `time = 0` and the next
  sample.  An IV interval whose only measured concentration is at the dose time
  (or with no sample after `time = 0`) now returns `NA` with exclusion reason
  `"AUC cannot be calculated with only one measured concentration"` instead of
  stopping `pk.nca()` with an internal error, and direct calls with a negative
  time before `time = 0` now replace the `[0, t1]` segment with `c0` instead of
  ignoring `c0`.

* `PKNCAconc()`, `PKNCAdose()`, and `assert_unit()` now treat a factor unit
  column (`concu`, `amountu`, `timeu`, `doseu`) as a column of unit labels
  rather than falling back to treating the column name as a literal unit
  value.  The column is kept as a factor in the stored data (preserving factor
  type and level order when it is also a grouping column) and read as
  character, while columns of other non-character types (such as numeric) keep
  the existing fallback to a unit value.

* `be_dataset()` (and so `be_assess()`, `be_fit_models()`, and `be_compare()`)
  now builds `design_rows` only from treatment arms that have at least one
  usable (positive, non-missing) value across the requested endpoints, so an
  all-zero or all-missing arm (such as a placebo arm) no longer alters the
  classified study design or blocks replicated-design frameworks (`"NTID"`,
  `"HVNTID"`, and heteroscedastic `"EMA"`).  A missed or unusable period inside
  an analyzed arm still counts toward the design, and a reference arm with no
  usable values still aborts with `pknca_error_be_reference_unusable`.
  Omitting one or more non-reference arms with no usable values now signals
  `pknca_warning_be_unusable_arms_dropped` naming the omitted arm(s) (combined
  with `pknca_warning_be_nonpositive_dropped` into a single warning when
  non-positive values were also dropped, and collapsed across frameworks in
  `be_compare()`).

* `be_dataset()` now filters `data` to the requested `endpoints` before
  building factor levels, treatment levels (`test_levels`), covariate columns,
  and `design_rows` (matching the sparse-bootstrap method), so unrequested
  `PPTESTCD` rows and treatment arms that appear only in unrequested endpoints
  are not carried in `ds$data` or `ds$test_levels`.  `be_fit_model_single()`
  now stops with `pknca_error_be_fit_multiple_endpoints` when given data with
  more than one `PPTESTCD` value and with
  `pknca_error_be_fit_duplicate_period` when a subject has more than one row in
  a period.

* `be_assess()`, `be_fit_models()`, `be_table()`, and `be_compare()` now
  signal a warning of class `pknca_warning_be_isc_period_unbalanced` (naming
  the affected endpoint, comparison, non-canceling periods, and whether the
  ratio for `"RSABE"` or the scaled criterion for `"NTID"` may carry a period
  effect) when the FDA intra-subject contrast (ISC) estimate leaves non-zero
  net weight on any period across the sequences entering the estimate -- for
  example in a two-sequence `TRR`/`RTR` study or a `TRR`/`RTR`/`RRT` study
  where no `RRT` subject has complete data -- while keeping the estimate
  unchanged.  The warning is signaled once per endpoint and comparison
  wherever the ISC estimate is reported or decides (`"RSABE"` and `"NTID"`),
  never for decisions using a model with a period term (such as the unscaled
  `"ABE"` fallback or `"HVNTID"`), with identical warnings collapsed in
  `be_compare()`.

* `pknca_units_table()` now coerces factor `PPTESTCD`, `PPORRESU`, and
  `PPSTRESU` columns in `conversions` to character instead of warning with
  `"invalid factor level, NA generated"`.

* `pknca_units_table()` now collects every row whose missing
  `conversion_factor` the `units` package cannot compute and aborts once with
  `pknca_error_units_conversion_factor_needed` (inheriting from
  `pknca_error_units_conversion`), wrapping the first caught `units` error as
  `parent` instead of letting the package's version-dependent error through
  unclassed.  The message puts the advice first (supplying `PPORRESU`,
  `PPSTRESU`, and `conversion_factor`, and optionally `PPTESTCD`, in
  `conversions`), groups failing parameters by `PPORRESU -> PPSTRESU` pair
  and failure reason, and wraps lines to at most 80 characters.

* `pknca_units_table()` now keys preferred-unit and automatic conversions by
  both `PPTESTCD` and `PPORRESU` instead of `PPORRESU` text alone, so
  parameters whose units share the same string no longer share a conversion
  or collide with `pknca_error_units_pporresu_duplicated`.  For example, a
  tissue concentration in `"ng/mg"` is no longer converted alongside `fe`
  when `doseu_pref = "ug"` is given, and percentage parameters
  (`aucpext.inf.obs`, `deg.fluc`, `swing`) are no longer converted when
  `concu = "%"` and `concu_pref = "fraction"`.  Automatic conversions also
  convert each eligible parameter on its own even when another parameter
  shares its unit text (for example, `fe` in `"ng/mg"` now converts
  automatically to `"fraction"` when concentration is also `"ng/mg"`, and
  when `doseu` and `amountu` are both `"mg/kg"`, clearances (`cl.*`) convert
  to `"mL/kg/<time>"` and volumes (`vz.*`, `vss.*`, and the like) convert to
  `"mL/kg"`).

* `pknca_error_be_trt_not_estimable`, `pknca_error_be_isc_insufficient`
  (including `pknca_error_be_isc_sequence_missing` and
  `pknca_error_be_isc_sequence_inconsistent`),
  `pknca_error_be_covariate_constant`, `pknca_error_be_covariate_aliased`, and
  `pknca_error_be_fda_model` (including `pknca_error_be_fda_model_unavailable`
  and the FDA mixed-model fit errors) now inherit from
  `pknca_error_be_not_estimable`, so one class catches these data-driven
  estimability failures alongside missing-arm, insufficient-subject, zero-df,
  failed-fit, non-finite, and bootstrap replicate-shortfall errors.  Errors
  from the underlying model-fitting and model-summary functions (`lm()`,
  `nlme::lme()`, `nlme::gls()`, `emmeans`, `stats::optim()` in the FDA mixed
  model, and `lmer()` as before) are now raised as
  `pknca_error_be_model_failed` subclasses (`pknca_error_be_lm_failed`,
  `pknca_error_be_nlme_failed`, `pknca_error_be_gls_failed`,
  `pknca_error_be_emmeans_failed`, `pknca_error_be_fda_model_failed`, and
  `pknca_error_be_lmer_failed`) inheriting `pknca_error_be_not_estimable`,
  with the original error as the parent.  When every requested framework of
  `be_compare()` fails with an error inheriting
  `pknca_error_be_not_estimable`, `be_compare()` re-signals that data error
  instead of stopping with `pknca_error_be_no_frameworks`.

* `be_dataset()` (and so `be_assess()`, `be_fit_models()`, and `be_compare()`)
  now rejects numeric covariates containing non-finite values (`Inf`, `-Inf`,
  or `NaN`) in analyzed rows with `pknca_error_be_covariate_not_finite`
  (inheriting `pknca_error_be_covariate_missing`), instead of failing inside
  `qr()` with a raw foreign-function error.

* With `model_type = "isc"`, an R error from `stats::optim()` or starting-value
  setup in the FDA mixed-model fit is now caught as
  `pknca_error_be_fda_model_failed` (inheriting `pknca_error_be_fda_model`) and
  deferred instead of stopping the fit with a raw error: when the first
  starting value (`rho = 0.9`) errors, the second starting value (`rho = 0`) is
  tried; if optimization still fails, assessments that do not need the unscaled
  FDA ratio (high-variability FDA RSABE and `descriptive`) still report, FDA
  decisions needing the unscaled ratio (low-variability FDA RSABE, NTID, and
  HVNTID) stop with `pknca_error_be_fda_model_unavailable`, and the other
  decision frameworks that take the ratio from the model estimate (ABE, EMA,
  HC, and GCC) stop with `pknca_error_be_estimate_not_finite`.

* `be_assess()`, `be_fit_models()`, `be_fit_model_single()`,
  `be_extract_param()`, and `be_compare()` with `"lmer"` or `"nlme"` stop with
  the same error and message as `"anova"` (`pknca_error_be_trt_not_estimable`
  when the fixed-effects treatment contrast is aliased and
  `pknca_error_be_contrast_no_df`, inheriting `pknca_error_be_no_df` and
  `pknca_error_be_not_estimable`, otherwise) whenever a crossover design leaves
  zero within-subject residual degrees of freedom in the fixed-effects design
  with a subject effect (for example, two complete subjects in a 2x2 crossover,
  with or without excluded incomplete subjects).
  `"lmer"` also stops with `pknca_error_be_contrast_no_df` when its
  Satterthwaite contrast degrees of freedom are below 1 (with a `1e-3`
  tolerance for iterative REML precision) or not finite (with non-finite
  degrees of freedom reporting that the model gives no finite degrees of
  freedom).  `emmeans` contrast calculations also pass `lmerTest.limit` and
  `pbkrtest.limit` for the dataset size so studies with more than 3000
  observations compute finite Satterthwaite degrees of freedom instead of
  falling back to `Inf`.

* `assert_intervals()`, `set_intervals()`, `PKNCAdata()`, and
  `check.interval.specification()` now compare `difftime` interval `start` and
  `end` bounds in a common unit (seconds) instead of stripping units with
  `as.numeric()`, so bounds such as `30 mins` to `1 hours` are accepted and
  bounds such as `1 hours` to `30 mins` are rejected.

* Interval bound validation (`check.interval.specification()`,
  `assert_intervals()`, `set_intervals()`, and `PKNCAdata()`) now uses one
  end-after-start check whose error inherits from both
  `pknca_error_interval_end_not_after_start` and
  `pknca_error_interval_start_gte_end` and names the offending rows
  ("Interval `end` must be after `start`; rows: ...").  An `end` of `-Inf` now
  signals an error inheriting from both `pknca_error_interval_end_invalid` and
  `pknca_error_interval_start_gte_end` across all entry points.

* `getGroups()` on a `PKNCAresults` object now handles zero and negative
  numeric `level` values (such as `level = -1` to drop the first grouping
  level) the same way as `PKNCAconc` and `PKNCAdose` objects instead of
  stopping with an error or returning the first group, and `print()` on
  `PKNCAconc` and `PKNCAdose` objects clamps negative row counts
  (`n < -nrow(x)`) to zero instead of printing a negative count (matching
  `summary()` on `PKNCAdose`).

* Group keys throughout the package now keep missing (`NA`) values distinct
  from the literal string `"NA"` (and from numeric `NaN`) in grouping columns:
  `sparse_bootstrap()` and `summary()` on sparse-bootstrap results no longer
  merge `NA` and `"NA"` into one resampling group and animal count, and
  interval-ID checks (`assert_interval_ids_identify_one()`) and
  secondary-parameter reference grouping and lookup
  (`interval_reference_groups()`, `secondary_lookup_key()`) likewise tell them
  apart.  When a resampling group column contains `NA`, `sparse_bootstrap()`
  with the same `seed` can produce different replicates than before because the
  strata order changes.

* Sparse data now support `start_conc0` over measured start-time values
  (setting them to a known 0 with zero variance at the interval start whatever
  the number of subjects sampled there), `start_cmin` (adding the mean
  profile's Cmin at the interval start as a fixed value with no variance), and
  nonzero shifted predose values from `start_predose` and
  `start_predose_conc0` (likewise added as the mean profile's fixed value), so
  sparse AUCs match the dense AUC of the mean profile.

* `pk.calc.sparse_auc()` and `pk.calc.sparse_aumc()` now share the
  `sparse_auxc_obs()` core with the other sparse estimators (and
  `pk.calc.sparse_aumc()` now carries the `"method"` attribute as
  `pk.calc.sparse_auc()` does), unifying edge-case handling across all sparse
  AUC and AUMC estimators:
  - A single time point after BLQ cleaning (at any time) returns `NA` for the
    estimate, standard error, and degrees of freedom (changing sparse IV and
    `AUCinf` estimators from `0` to `NA` at time 0), with the one-point exclude
    reason on direct calls.
  - Negative (predose) times are dropped from both the estimate and the
    variance so they cover `[0, Inf)` consistently.
  - An all-negative mean profile is integrated linearly with a matching
    standard error and degrees of freedom (matching `pk.calc.tlast()`).
  - An invalid `auc.type` always signals `pknca_error_sparse_auc_type` before
    any early return.
  - A subject sampled more than once at the same time point now signals
    `pknca_error_sparse_duplicate_subject_time` (naming the subject and time)
    in `as_sparse_pk()` instead of failing inside `cov_holder()`.
  - When every stratum's variance is zero, degrees of freedom are `NA` instead
    of `NaN`.

* `signifString()` with a vector `digits` keeps each value's digits when `x`
  has missing, non-finite, or zero values, and a `digits` length other than 1
  or `length(x)` errors (`pknca_error_digits_length`, as for `roundString()`).

* `pk.calc.auciv.int()`, `pk.calc.aumciv.int()`, `pk.calc.aucint()`, and the
  other AUCint and AUMCint functions (`pk.calc.aucint.*()`,
  `pk.calc.aumcint()`, `pk.calc.aumcint.*()`, and `pk.calc.auxcint()`) treat a
  `NULL` `route` or `duration.dose` as the default (`"extravascular"`,
  duration `0`) instead of stopping with an error.

* `pknca_units_table()` on a `PKNCAdata` object (via
  `select_minimal_grouping_cols()`) no longer collides unit tuples or grouping
  tuples containing underscores (such as `("a", "b_c")` and `("a_b", "c")`);
  distinct unit strata keep their grouping columns instead of dropping them and
  failing the units join.

* Sparse date-time `PKNCAconc` objects whose subject column appears in the
  formula (such as `conc ~ time | treatment + id` with `sparse = TRUE`) now
  drop the subject from `pknca_datetime_ref_groups()`, matching the
  `subject =` argument form.  Without dose times, serial-sacrifice profiles
  with one sample per animal now take the group's earliest sample as their time
  reference rather than each animal's own sample (which collapsed all relative
  times to 0 and made `auclast` `NA`).

* `pk.tss.stepwise.linear()` and `pk.tss()` now require `min.points` to be a
  finite whole number of at least 3 (signaling
  `pknca_error_tss_min_points_invalid`, inheriting from
  `pknca_error_tss_argument_invalid`, for values such as `3.5` or `Inf`), and
  `pk.tss.monoexponential.population()` computes population estimates and
  confidence intervals only when `"population"` is requested (avoiding a
  spurious `pknca_warning_tss_interval_failed` warning when only `"popind"` is
  requested).

* `add.interval.col()` and `get.interval.cols()` now abort with
  `pknca_error_interval_cols_dependency_cycle` naming the parameters in the
  cycle when a parameter registration introduces a circular dependency
  (including a self-dependency), instead of looping indefinitely in
  `sort_interval_cols()`.  Re-registering an existing parameter in place with
  new dependencies now re-sorts the registry (keyed on the registry version
  token), so the parameter and its dependents are always ordered after their
  dependencies while keeping unchanged positions when the dependency order
  allows it.

* Remaining unclassed errors, warnings, and messages now signal classed
  `pknca_*` conditions, and diagnosed `pknca_error_*` errors from `pk.nca()`
  (including under `debug = TRUE` and before the interval calculation) keep
  their PKNCA class directly rather than being wrapped in `purrr_error_indexed`
  (which is kept as the parent error); their message now starts with the
  failing group (and, for interval errors, the interval) description:
  - `assert_conc()`, `assert_time()`, `assert_conc_time()`,
    `assert_intervaltime_single()`, `assert_numeric_between()`,
    `assert_param_name()`, `assert_unit_col()`, and `assert_unit_value()`
    signal `pknca_error_conc_not_finite`, `pknca_error_conc_invalid`,
    `pknca_error_time_invalid`, `pknca_error_conc_time_length`,
    `pknca_error_interval_invalid`, `pknca_error_interval_infinite_start`,
    `pknca_error_interval_start_invalid`, `pknca_error_interval_end_invalid`,
    `pknca_error_numeric_between`, `pknca_error_invalid_param_name`, and
    `pknca_error_invalid_unit`.
  - `pk.calc.erint()` now errors for a vector `start` as well as `end`,
    validating scalar `start` and `end` with
    `pknca_error_interval_start_invalid` and
    `pknca_error_interval_end_invalid`.
  - `superposition()` signals `pknca_warning_superposition_zero_conc` when
    zero concentrations remain at steady state and classed
    `pknca_error_superposition_*_invalid` errors for invalid `n.tau`,
    `clast.pred`, `tlast`, `auc.type`, and `additional.times`.
  - `update.PKNCAresults()` signals `pknca_message_update_no_changes` when no
    group's data changed and `pknca_error_update_results_not_df` for
    non-data-frame inputs in `combine_updated_results()`.
  - `sparse_bootstrap()`, `be_dataset()` on sparse bootstraps, and the
    internal data preparation helpers signal `pknca_error_not_concdata`,
    `pknca_error_not_dosedata`, `pknca_error_bootstrap_*_invalid`,
    `pknca_error_be_reference_col_invalid`, `pknca_error_be_endpoints_invalid`,
    and `pknca_error_standardize_*_invalid`.
  - `PKNCA.choose.option()` now validates `options` as a named list or `NULL`
    with `pknca_error_invalid_option_list` instead of silently falling through
    to the global option, and `min.hl.points` and `max.hl.points` now reject
    non-numeric values (`pknca_error_invalid_option_min_hl_points`,
    `pknca_error_invalid_option_max_hl_points`).  `PKNCA_options_defaults()`,
    `validate_pknca_options()`, and `PKNCA.set.summary()` signal
    `pknca_error_unknown_options`, `pknca_error_invalid_option_check`,
    `pknca_error_options_flag_invalid`,
    `pknca_error_summary_description_invalid`,
    `pknca_error_summary_point_invalid`, `pknca_error_summary_spread_invalid`,
    and `pknca_error_summary_spread_for_invalid`.

* In `pk.nca()`, `aucivpbext.*` parameters (calculated by
  `pk.calc.auciv_pbext()`) no longer treat an imputed concentration at the
  interval start (such as from `start_predose_conc0`, `start_conc0`,
  `start_predose`, or `start_cmin`) as a measured concentration at time 0.
  `pk.nca.interval()` passes the unimputed concentrations and times to
  `pk.calc.auciv_pbext()`, so without a measured concentration at the interval
  start `aucivpbext.*` returns `NA` with the reason `"Percent back-extrapolated
  requires a measured concentration at time 0"` while keeping `aucivpbext.*` on
  the imputed row so default IV bolus runs emit no
  `pknca_warning_auc_before_first` warning.

* `pknca_interval_table()` now excludes every parameter that depends on `c0`
  alone (`c0`, `ratio.c0`, `mr.c0`, and any custom parameter depending only on
  `c0`) from imputation, placing them on the `impute = NA` row rather than
  only `c0`.  Composite `c0` and AUC parameters stay on the imputed row, and
  `pk.nca()` results are unchanged because `pk.nca.interval()` already
  evaluates `c0`-only parameters from unimputed data.

* `pk.calc.auciv_pbext()` (and the `aucivpbext.*` parameters) now returns `0`
  instead of `NaN` when both `auc` and `auciv` are `0` (such as on an all-zero
  profile with a measured concentration at time 0), because nothing was
  back-extrapolated.

* `choose_interval_method()` now assigns `"log"` only when both endpoints of a
  step are strictly positive (and distinct), for both `"lin up/log down"` and
  `"lin-log"`, falling back to linear integration and interpolation otherwise.
  Previously, a step with a negative endpoint was marked `"log"`, producing
  `NaN` in AUC, AUMC, and `interpolate.conc()` (and unexplained `NA` in
  `mrt.last`, `deg.fluc`, and derived parameters).  `pk.calc.time_above()`,
  `pk.calc.auxc()`, `pk.calc.auxcint()`, and `pk.calc.aucabove()` now rely on
  `choose_interval_method()` on the measured concentrations as the single
  source of this rule; `pk.calc.aucabove()` now also warns
  `pknca_warning_negative_concentration` for negative concentrations (as
  `pk.calc.auc()` does) and changes results on partial intervals with a
  negative threshold (interpolating boundaries on the measured concentrations
  rather than the shifted values).  `pk.calc.c0.method.logslope()` now requires
  `c2 > 0` (returning `NA` rather than `NaN` with a warning when `c2` is
  negative).

* `assert_intervals()` (and therefore `PKNCAdata()`, `set_intervals()`, and
  `pk.nca()`) now reads `keep_interval_cols` through `PKNCA.choose.option()`,
  so setting `PKNCA.options(keep_interval_cols = ...)` globally allows those
  interval columns instead of aborting with
  `pknca_error_invalid_interval_columns`, and `update()`, `exclude()`,
  `summary()`, and CDISC output now resolve `keep_interval_cols` the same way.
  `assert_intervals()` and `set_intervals()` also require `start` and `end`
  columns (raising `pknca_error_interval_missing_cols`), including for zero-row
  tables.

* `superposition()` on a `PKNCAconc` object now keeps the condition classes of
  worker errors, warnings, and messages (the `Theoph` example now stops with
  `pknca_error_superposition_blq` instead of a subscript error); an unexpected
  worker failure stops with `pknca_error_superposition_worker`, and `parallel`
  is now in `Imports`.

* `summary.PKNCAdose()` now summarizes a `PKNCAdose` object (its formula,
  nominal time column, route, duration, and nested groups) instead of crashing
  with `no applicable method for 'is_sparse_pk'` via an alias to
  `summary.PKNCAconc()`, and `summary.PKNCAconc()` now forwards `...` to
  `print.PKNCAconc()`.  `print.PKNCAconc()`, `print.PKNCAdose()`,
  `print.PKNCAdata()` (and their `summary()` methods), and `print.provenance()`
  now return `x` invisibly instead of the printed head data frame, options
  list, `NULL`, or printed text.

* `superposition()` on a `PKNCAconc` object now re-raises worker errors,
  warnings, and messages with their original condition classes instead of
  failing with a subscript error on `parallel::mclapply()` worker failures or
  downgrading warnings to plain strings; an unexpected worker failure (a
  `try-error` or `NULL` from `parallel::mclapply()`) aborts with
  `pknca_error_superposition_worker`.

* In `time_calc()`, a zero-length `time_obs` gives zero rows, empty or all-`NA`
  date-time events give `NA` rows without a warning from `min()`, and the help
  page names the returned columns.

* `pk.business()` now honors its `max.missing` argument (checking it with the
  `max.missing` option check) instead of unconditionally overwriting it with
  `PKNCA.options("max.missing")`.  When `max.missing` is omitted or `NULL`, the
  returned function accepts an `options` argument and resolves `max.missing`
  through `PKNCA.choose.option()`, and `summary.PKNCAresults()` now passes
  summary options to summary functions that accept `options`, so
  `PKNCAdata(options = list(max.missing = ...))` takes effect during
  summarization.  Options explicitly passed to `PKNCAdata(options = )` take
  precedence over the current `PKNCA.options()` at summary time, while all
  other options are read from the current `PKNCA.options()` rather than the
  snapshot recorded during `pk.nca()`.

* `PKNCA.options()` and `pk.nca()` fix option-handling bugs:
  * `PKNCA.options(debug = FALSE)` no longer enables debugging mode in
    `pk.nca()`.
  * Setting an option whose default is `NULL` (such as
    `PKNCA.options(keep_interval_cols = NULL)` or via `PKNCAdata(options = )`)
    now stores `NULL` instead of removing the option or failing validation.
  * `PKNCA.options(name = ..., value = NULL)` returns the single named option
    as documented instead of all options, vector queries such as
    `PKNCA.options(c("min.hl.points", "auc.method"))` return the requested
    list (and raise `pknca_error_unknown_options` listing all unknown names),
    and `PKNCA.options.describe()` raises `pknca_error_unknown_options` for an
    unknown option name.

* `pknca_units_table()` now parenthesizes unit strings with spaces, `"."`, or a
  signed exponent when composing derived units (the `vz.*` and `vss.*`
  conversion factor for `concu = "ng mL-1"` with `doseu = "mg"` was wrong by
  `1e12`).  Bare digit exponents such as `"cm3"` are not wrapped.  The `mr.*`
  amount basis reads `"ng mL-1"` as a mass.  A dose per kg written `"mg kg-1"`
  gets the weight-based automatic conversion.

* Sparse AUC and AUMC variance weights and point estimates
  (`pk.calc.sparse_auc()`, `pk.calc.sparse_aumc()`, `pk.calc.auclast_sparse()`,
  `pk.calc.aucall_sparse()`, `pk.calc.aucinf.obs_sparse()`,
  `pk.calc.aucivlast_sparse()`, and their AUMC counterparts) clean the mean
  profile with `clean.conc.blq()` using the active `conc.blq` setting before
  computing weights and areas.  When a middle BLQ mean is dropped by the
  default rule, the standard error and degrees of freedom match the dropped
  estimator rather than the `"keep"` weights; numeric BLQ replacements enter as
  known constants (zero variance and covariance); and `aucinf.obs` /
  `aumcinf.obs` integrate the same cleaned profile as `auclast` / `aumclast` so
  `aucinf.obs >= auclast`.  These functions also honor `conc.blq` passed
  directly in `...` and raise `pknca_error_sparse_unused_argument` for
  arguments they cannot use (such as `interval`, `conc.na` or `lambda.z` where
  it does not apply) instead of ignoring them.

* `PKNCAdata()` stops with `pknca_error_dose_unmatched_groups`, naming the
  columns, when grouping columns of the doses that the concentrations lack
  give one concentration group more than one dose group (for example a
  crossover whose doses are grouped by period or formulation while the
  concentrations are not, or doses grouped only by a treatment that the
  concentrations lack).  Before, each concentration profile was joined to
  every one of its dose groups, giving duplicated results, or the units table
  stopped with a misleading non-uniform-units error.

* With more than one dose in an interval, `c0` and the parameters calculated
  from it (such as `ratio.c0` and `mr.c0`) are `NA` with
  the reason "More than one dose in the interval (use one interval per dose)",
  as `ceoi` is, instead of stopping `pk.nca()` for every subject with
  "time.dose must be a scalar".  `pk.calc.c0()` with an invalid `time.dose`
  (empty, not a number, or infinite) stops with the class
  `pknca_error_time_dose_invalid`.

* With more than one dose in an interval, the dose-normalized parameters
  (`*.dn`) and fraction excreted (`fe`) now divide by the total dose of the
  interval (`totdose`) instead of stopping with an error.  A zero dose gives
  `NA` with the reason "Dose is zero" instead of `Inf` or `NaN` for
  `pk.calc.dn()` and `pk.calc.fe()`, and a missing dose for `pk.calc.fe()`
  gives the reason "Dose is missing".  As for any parameter calculated from
  another, `totdose` is now among the results of an interval that requests a
  dose-normalized parameter or `fe`, and in the wide and CDISC outputs
  (`as.data.frame(filter_requested = TRUE)` leaves it out).

* `roundString()` formats two or more values that meet `sci_range` with a
  scalar `digits` (for example, `roundString(c(1e7, 1e8), digits = 2,
  sci_range = 5)`) instead of stopping with "the condition has length > 1", and
  returns `character(0)` for an empty input instead of `logical(0)`.

* `interp.extrap.conc.dose()`, and `pk.calc.aucint.last()` and the other
  interval AUCs given dose times, interpolate a time between the last sample of
  a dosing interval and a sample taken at the next dose, instead of stopping
  with the error that `interpolate.conc()` does not extrapolate.

* `pk.calc.auc()`, `pk.calc.aumc()`, and their `.last`, `.all`, and `.inf.*`
  forms, called with an `interval` other than `c(0, Inf)`, keep the samples in
  time order.  With the start at a sample time and no sample between the start
  and the end, the end concentration came from the wrong sample:
  `pk.calc.auc(c(0, 1, 10, 2, 1), c(0, 1, 2, 4, 8), interval = c(2, 3))` gave
  4.65 instead of 6.87, the value of `pk.calc.aucint.last()`, and other
  intervals stopped with an error that the times must be sorted.  The
  concentrations at both ends use `lambda.z`, `clast`, and `options`, and Clast
  is taken from the same samples as Tlast, so AUCinf over a finite interval is
  the AUC to the end plus the tail extrapolated from the concentration there,
  where it used the tail from Clast (on `c(1, 3)` above, with `lambda.z = 0.2`,
  34.73 instead of 17.37); a missing `lambda.z` after Tlast gives `NA` with a
  reason.  `pk.nca()` always uses `c(0, Inf)` and is unaffected.

* `pk.calc.aucint.last()` and the other interval AUCs follow `conc.blq` and
  `conc.na` given as arguments when estimating the concentrations at the ends
  of the interval.  They followed only `options` there, so with
  `conc.blq = "keep"` an end next to a BLQ sample was interpolated as if the
  BLQ sample were dropped (31.78 instead of 11.92 in one example).

* The IV AUCs back-extrapolated to C0 (`aucivlast`, `aucivall`,
  `aucivinf.obs`, and `aucivinf.pred`, from `pk.calc.auciv()`) follow
  `auc.method` given in `options` to `PKNCAdata()` or to the call on the
  segment from time 0, which used the global option:  with `auc.method =
  "linear"`, `aucivlast` was 29.43 (lin up/log down) instead of 30.

* Interval AUC and AUMC functions (`pk.calc.aucint.*`, `pk.calc.aumcint.*`),
  the interpolation functions (`interp.extrap.conc()`,
  `interp.extrap.conc.dose()`, and `interpolate.conc()`), and `superposition()`
  no longer treat a profile with no non-missing concentration as all zero.  The
  interval AUC and AUMC give `NA` with the exclusion reason "No data for AUC
  calculation" (as `auclast` does), the interpolation functions give `NA`, and
  `superposition()` stops with `pknca_error_superposition_no_data`.  A profile
  of zeros (all BLQ) still gives zero, unless `conc.blq = "drop"` removes every
  point, which gives `NA` "No data for AUC calculation" as `auclast` does.
  `pk.calc.auc.last()` and its siblings with `check = FALSE` give the same `NA`
  for an all-missing profile instead of zero.

* AUC to infinity starting at the last measured concentration no longer returns
  `NA`.  Called directly, `pk.calc.aucint.inf.obs()` and its siblings starting
  after the last measured concentration (for example from 6 to infinity when
  Tlast is 4) integrate the tail from the concentration extrapolated to the
  start, so the intervals before and after the start add up to the whole.
  (`pk.nca()` does not calculate an interval AUC to infinity.)

* `pk.calc.aucpext()` now requires `auclast` and `aucinf` to be the same length
  without recycling: passing a scalar with a longer vector, which previously
  gave `NA` after the first element, or an empty vector with a scalar, which
  previously gave `NA`, is now an error
  (`pknca_error_auclast_aucinf_length`; @billdenney, #809).

* `pk.nca()` no longer stops when manually-selected half-life points
  (`include_half.life`) give a `lambda.z` that is not positive (@SAUMYARSH,
  #719).  `pk.calc.half.life()` now gives `lambda.z` as `NA` in that case,
  with its exclusion reason, so parameters calculated from `lambda.z` are
  missing, and other intervals and subjects are not affected.

* When manually-selected half-life points give a `lambda.z` that is not
  positive, every other value from the half-life fit (such as `half.life`,
  `span.ratio`, `clast.pred`, the fit statistics, and the times and number of
  points used) is now `NA` with `lambda.z`, instead of numbers from the
  excluded fit such as a negative half-life (@ashjindal96, #784).  Likewise,
  manual selection with fewer than two distinct times (or fewer than two
  distinct above-LLOQ times for `hl_method = "tobit"`) now returns `NA` for
  every value from the fit with a too-few-points exclusion reason and warning
  (`pknca_warning_halflife_too_few_points` or
  `pknca_warning_halflife_too_few_points_tobit`) without attempting a fit,
  instead of fitting a degenerate single point or tied times
  (@billdenney, #799).

* With `check = FALSE`, `pk.calc.half.life()` removes missing concentrations
  and times, and non-positive concentrations, before taking logarithms.  An
  `NA` concentration left an all-`NA` row that stopped manual selection in
  `stats::.lm.fit()`, and a negative concentration warned `"NaNs produced"`
  from `log()` (@billdenney, #796).

* Arguments of the calculation functions that stopped with an R error (such as
  "argument is of length zero", "missing value where TRUE/FALSE needed", or
  "invalid 'x' length") now give a classed error that names the argument as
  the caller gave it (@billdenney).  Only those inputs are refused:  a call
  that returned a value on R 4.3 or later still returns the same value (for R
  4.1 and 4.2, see "Breaking changes"), and an argument is
  checked only where the calculation uses it (for example, `lambda.z` and
  `clast` only for AUCinf).  `pk.nca()` results do not change.  The classes,
  each with an input that gives it:
  - `pknca_error_lambdaz_invalid`:  `lambda.z = "0.1"` for
    `pk.calc.auc(auc.type = "AUCinf")`, `pk.calc.aucint()`, and their AUMC
    forms, and a `lambda.z`, `lambda.z.time.first`, `lambda.z.time.last`, or
    `lambda.z.n.points` that is not one number for the sparse AUCinf and
    AUMCinf (`lambda.z = c(0.1, 0.2)`); the message names which one.
  - `pknca_error_clast_invalid`:  `clast = character(0)` for AUCinf.
  - `pknca_error_c0_invalid` and `pknca_error_auxc_invalid`:  `c0 = c(1, 2)`
    or `auc = "10"` for `pk.calc.auciv()`, and the same for its siblings; the
    message names `auc` or `aumc`.
  - `pknca_error_tmax_invalid` and `pknca_error_tlast_invalid`:
    `tmax = c(1, 2)` for `pk.calc.half.life()`.
  - `pknca_error_manually_selected_points_invalid`:
    `manually.selected.points = logical(0)` for `pk.calc.half.life()`.
  - `pknca_error_duration_dose_invalid`:  `duration.dose = c(1, 2)` for
    `pk.calc.ceoi()`.
  - `pknca_error_check_invalid`:  `check = c(TRUE, TRUE)` for `pk.calc.auc()`
    and its siblings, or `check = logical(0)` for `pk.calc.ceoi()`.
  - `pknca_error_summary_string_invalid`, `pknca_error_summary_n_invalid`, and
    `pknca_error_summary_point_invalid`:  `not_calculated = c("a", "b")`,
    `summarize_n = c(TRUE, FALSE)`, or a summary function
    (`PKNCA.set.summary(point = )`) that returns more than one value, for
    `summary()`.
  - `pknca_error_options_flag_invalid`:  `PKNCA.options(default = NA)`.
  - `pknca_error_be_scaling_invalid` and `pknca_error_be_column_invalid`:
    `scaling = NA` for `be_fit_model_single()`, or `subject = c("a", "b")`
    for `be_dataset()`.  `be_dataset()` of results whose concentration data
    have no groups now looks for the subject column by name, as for a data
    frame, and says which names it tried when none is there
    (`pknca_error_be_subject_column_not_found`).
  - `pknca_error_units_zero_length`:  a zero-length unit, and
    `pknca_error_tss_argument_invalid`:  an invalid `tss.fraction`,
    `min.points`, `level`, or `output` (such as zero-length, `NA`,
    non-numeric, `min.points < 3`, or an unknown `output`) for `pk.tss()`,
    `pk.tss.monoexponential()`, and `pk.tss.stepwise.linear()`, checked
    before data preparation.

  Calls that stopped and now give a result:  `pk.calc.half.life()` with
  `tmax = NA` gives `NA` with too few points after Tmax, as `pk.nca()`
  already did for an interval with no measurement; the sparse AUCinf and
  AUMCinf with `lambda.z.n.points = NA` give the estimate without its
  standard error and warn (`pknca_warning_sparse_lambda_z_points`); and
  `summary()` with `not_calculated = NA` (or another single value of a type
  other than text) works when the summary counts subjects.

* `aucint.*` and `aumcint.*`, their IV forms (`aucivint.*`, `aumcivint.*`,
  `aucivpbext.int.*` and its earlier names `aucivpbextint.last` and
  `aucivpbextint.all`), and everything calculated from them (`cav.int.*`,
  `cl.int.*`, `kel.int.*`, `mrt.int.*`, `thalf.eff.int.*`, `vss.int.*`,
  `vz.int.*`, and their `ivint` forms) now use the interval's imputation, as
  `auclast` and the other AUCs already did (@billdenney).  They are
  calculated from all of the group's data, so that the concentration at an
  interval boundary can be estimated from the samples outside it; within the
  interval, those data are now the imputed ones, and when the imputation sets
  the concentration at the start of the interval, the samples before the
  start are not used.  Every imputation method reaches them, including a
  user-defined `PKNCA_impute_method_*()` function.  With no imputation,
  nothing changes.  Values change in these cases, and no other parameter
  changes:
  - A start imputation (`start_predose`, `start_cmin`, `start_predose_conc0`,
    or a chain of them) where no sample is at the start of the interval:  the
    start is the imputed concentration instead of an estimate from the
    samples around it.  With the predose sample drawn 3 minutes before the
    dose, `aucint.last` over 0 to 24 hours is 76.54 (it was 76.04, or 76.66
    without dosing data), equal to `auclast`; at steady state over 24 to 48
    hours it is 90.93 (it was 90.43).  The default intervals for multiple-dose
    data, which use `aucint.inf.obs` with `start_predose_conc0`, `start_cmin`,
    or `start_predose`, change in the same way.  `aumcint.*` changes only where
    the first segment is integrated with the logarithmic method (a falling
    concentration), because the AUMC weights the start by a time of 0.
  - `start_conc0` where a nonzero concentration is measured at the start:
    the start is 0, as for `auclast` (76.04; it was 76.54).  Where a positive
    sample comes before the start, the imputed 0 is now used:  without dosing
    data and with 0.3 measured 3 minutes before the dose, `aucint.last` over
    0 to 24 hours is 76.04 (it was 76.33), equal to `auclast`, and
    `aucint.inf.obs` equals `aucint.last` when the interval ends at a sample
    (76.04; it was 76.19 with dosing data).
  - `end_conc_drop`:  the sample at the end of the interval is dropped, as for
    `auclast`.  When nothing is measured after the end before the next dose,
    the interval AUC then ends at the last remaining sample, and
    `aucint.inf.*` extrapolates from it to the interval end with the
    half-life:  with doses at 0, 24, and 48 hours, samples at 25, 26, 28, 32,
    36, and 48 hours, and the 48-hour sample dropped, `aucint.last` over 24 to
    48 hours is 66.85 (it was 90.43), ending at 36 hours, and
    `aucint.inf.obs` is 87.73 (it was 90.92).  When samples follow the end
    with no dose at it, the concentration at the end is estimated from the
    samples on either side, as for any end without a sample:  for a single
    dose of `10*(exp(-0.1*t) - exp(-t)) + 0.5` sampled at 0, 1, 2, 4, 8, 12,
    16, 24, and 30 hours, `aucint.last` over 0 to 12 hours is 64.83 (64.76
    without imputation), while `auclast` ends at 8 hours (47.93).
  - A user-defined imputation method:  the interval AUCs use its result, as
    `auclast` does.
  - The IV forms over an interval that starts at an IV bolus after an earlier
    dose.  `aucivint.*` replaces the start of the interval with the
    back-extrapolated C0, so `aucivint.*`, `aumcivint.*`, and what is
    calculated from them do not change with a start imputation.
    `aucivpbext.int.*` is now the percent back-extrapolated relative to the
    imputed start concentration rather than to a start of 0.  For a bolus
    profile of `10*exp(-0.15*t)` after each of two doses 24 hours apart,
    sampled at 0.25, 0.5, 1, 2, 4, 8, 12, and 23.9 hours after each dose (so 6
    minutes before the second), `aucivpbext.int.last` over 24 to
    48 hours is 1.876 with `start_predose` and 1.875 with `start_cmin` (it was
    1.928); with `start_conc0` it is 1.928, as before.  Where the imputed start
    concentration is above C0 (a profile that rises after the dose), it is `NA`
    with a `pknca_warning_auciv_pbext_negative` warning.

  The extrapolation reported in `PPANMETH` follows:  it is "none" where the
  start is now imputed rather than extrapolated, and "AUClast", "AUCall",
  or "half-life" where the end is now estimated after `end_conc_drop`.

* `pknca_interval_table()` keeps a parameter out of a chain of imputation
  methods (such as `"start_predose,start_cmin"`) when any method in the
  chain would make the imputed value its answer; before, a chain kept no
  parameter out (@billdenney).  A method written with its
  `PKNCA_impute_method_` prefix is treated as the method without it.  A
  single method without the prefix is unchanged.  An unknown method, alone
  or in a chain, is still refused only when `pk.nca()` runs.

* `aucivint.*` and `aumcivint.*` over an interval that starts at the first
  dose now use a nonzero concentration measured at the dose time as C0 when
  it is above the first concentration after the dose, as `aucivlast` does,
  so they equal `aucint.*` and `aumcint.*` and the percent back-extrapolated
  (`aucivpbext.int.last`, `aucivpbext.int.all`) is 0 (@billdenney).  They
  back-extrapolated C0 from the concentrations after the dose instead.  The
  results that change, for a bolus profile of 20, 16, 13, 8,
  3.5, 1.5, and 0.1 at 0, 1, 2, 4, 8, 12, and 24 hours:
  * With the measured value above the back-extrapolated C0 (20 against 19.69),
    `aucivpbext.int.last` stopped `pk.nca()` with "Please report a bug ...
    `auciv must be >= auc`".  `aucivint.last` is now 90.39018, the same as
    `aucint.last`, and the percent is 0.  The same holds over an interval that
    ends at the next dose.
  * With the measured value below it (19), `aucivint.last` moves from 90.24681
    to 89.92156 and `aumcivint.last` from 403.24728 to 403.14225, with the
    `.all` and `.inf` forms, and `aucivpbext.int.last` from 0.36 to 0.
  * A concentration that the interval's imputation put at the dose time is
    not measured, so it is not C0 (`pk.calc.auciv.int()` reads the group's
    concentrations before imputation from the new `formalsmap` sources
    `"conc.group.measured"` and `"time.group.measured"`):  with a predose
    sample carried to the dose time by `"start_predose"`, `aucivint.last`
    back-extrapolates C0 and equals `aucivlast`, and a measured C0 that
    `"start_conc0"` sets to 0 is still C0.
  * After an earlier dose, as at the first dose, the measured value is C0
    when it is above the first concentration after the dose and the trough
    otherwise; they calculate C0 with `pk.calc.c0()`, as `c0` does (see the
    `"c0_above_c1"` method under Breaking changes).  A concentration at the
    dose time above C0, which only imputation can give in `pk.nca()`, gives a
    missing percent back-extrapolated with the reason "The concentration at
    the dose time (measured or imputed) is above C0" and a
    `pknca_warning_auciv_pbext_negative` warning, in place of the error.
    `pk.calc.auciv_pbext()` treats an `auciv` below `auc`
    by no more than floating-point noise as 0 percent.

* `aucivint.inf.*` and `aumcivint.inf.*` are excluded with the half-life's
  reason when the half-life changes the segment they replace (the trough
  after an earlier dose, estimated with it).  Otherwise they keep the
  exclusion of the `aucint.inf.*` or `aumcint.inf.*` they start from, which
  carries the half-life's reason when that used it.  They report the method
  (`PPANMETH`) of that interval AUC, with the extrapolation "none" where the
  half-life does not enter their own value (a start that the interval AUC
  estimated with the half-life is replaced by C0), so the half-life rules of
  `exclude()` (such as `exclude_nca_span.ratio()`) exclude them only where the
  half-life enters; with no method reported they were excluded wherever the
  half-life was.  For this, a function
  that calculates a parameter can name the arguments that did not enter its
  result in an `exclude_unused_args` attribute (see
  `vignette("v80-writing-parameter-functions")`). (@billdenney)
* `"lin-log"` AUC and AUMC are no longer `NaN` when two consecutive
  concentrations after Tmax are equal, and `"lin-log"` interval AUCs ending
  after Tlast (e.g. `aucint.inf.pred`) no longer stop with "Contains duplicated
  values" (@kawasakin, #720).

* `start_predose` and `start_predose_conc0` imputation now measure `max_shift`
  back from the start of the interval (@billdenney).  Before, the window was
  measured back from time 0, so it was only right for an interval starting at
  time 0.  For an interval starting later, such as a dosing interval of
  multiple-dose data or a single dose given at 24 hours, the most recent
  predose sample was shifted to the start however long before the start it
  was; for an interval starting before time 0, the window was too narrow.  The
  defect is present in the released PKNCA 0.12.1 (and since 0.10.0).  Results
  move only where the predose sample is more than `max_shift` (by default 5%
  of the interval) before a start other than 0, or within it before a negative
  start:
  * With `start_predose`, the start concentration is no longer imputed, so
    `cstart` is `NA`, `c0` is back-extrapolated instead of taken from the
    predose sample, and `auclast`, `aucall`, `aumclast`, and `aucinf.obs`
    are `NA` (an AUC cannot start before the first measurement).  `cmin` no
    longer includes the shifted predose concentration.  Parameters calculated
    from these, such as `aucpext.inf.obs` and `cl.inf.obs`, move with them.
  * With `start_predose_conc0`, a concentration of 0 is imputed at the start
    instead, so `cstart` and `cmin` become 0, `c0` is back-extrapolated, and
    the AUCs start from 0.
  * With the chain `"start_predose,start_cmin"`, the start concentration is the
    interval minimum instead of the predose sample, so `cstart`, `c0`, and the
    AUCs move.
  * Automatically generated intervals use `start_predose_conc0` for a single
    dose and `start_predose` at steady state, so they move in the same way
    when the dose is not at time 0.  `count.conc` and `tlag`, which are
    calculated from the imputed profile, move with them.
  * For an interval starting before time 0, the reverse:  a predose sample
    within the window is now shifted where it was not before.
  * `start_conc0`, `start_cmin`, and `end_conc_drop` already used the interval
    start and end; their results are unchanged.
* `set_intervals()` completes the intervals as `PKNCAdata()` does, adding each
  parameter that the table does not name as a column that does not request it
  (@billdenney).  Before, it stored the table as given, so `pk.nca()` failed
  with "Please report a bug" (in the released PKNCA 0.12.1, "argument is of
  length zero") for any table that did not name every parameter, including the
  table the object was built with.  `pk.nca()` also completes intervals that
  were assigned directly to the object (`data$intervals <- ...`) or that were
  set before a parameter was registered with `add.interval.col()`.  The
  `intervals` of the object `set_intervals()` returns now have every parameter
  column, as those of `PKNCAdata()` always did.

* `pk.calc.time_above()` with `method = "lin up/log down"` now falls back to
  linear interpolation on falling segments that end at a negative value
  (@chenyangsu, #697).  Previously such segments matched neither the log-down
  nor the zero-endpoint linear-down branch and were silently dropped.

* `PKNCAdose()` with a `rate` column now works with more than one dose row
  (@billdenney, #728).  It stopped with "'length = 2' in coercion
  to 'logical(1)'", because the dose amounts were passed where the name of the
  dose column was expected; one row worked by accident.  Each dose's duration
  is its amount divided by its rate.  A `rate` with no dose amount (a formula
  without a left side) is now the error `pknca_error_rate_without_dose`; it
  was `pknca_error_dose_invalid_duration` with one row and an error without a
  class with more.  A direct `setDuration(object, rate = 5, dose = NA)`
  returned a duration of 0 and is now that error too.

* `pk.calc.tlag()` skips missing concentrations, as `pk.calc.cmax()` and the
  other simple parameters do, and gains a `check` argument like theirs
  (reported by @kawasakin, #723; @billdenney, #727).  Two results change:  a
  missing value before or between the measured ones gave `NA` (for example
  `pk.calc.tlag(c(NA, 40, 80, 10), c(0, 2, 4, 8))`) and now gives the lag time
  of the measured values (2); and a missing value with no increase after it,
  or every value missing, stopped the calculation (in `pk.nca()`, "Please
  report a bug ... missing value where TRUE/FALSE needed") and now gives `NA`.

* `pk.calc.swing()` gives `NA` for a missing `cmin` or `cmax` instead of
  stopping with "missing value where TRUE/FALSE needed" (reported by
  @kawasakin, #723; @billdenney, #727).  In `pk.nca()`, an interval whose
  concentrations are all missing stopped with "Please report a bug" when
  `swing` was requested, which stopped the calculation for every subject, and
  now gives `NA` for that interval.  `pk.calc.swing()` gives one value for
  each pair of `cmax` and `cmin`; a vector of `cmax` with one `cmin` gives the
  values it gave before, except that with a `cmin` of zero or below the result
  is one `Inf` for each `cmax` (before, a single `Inf`).

* A simple parameter that is `NA` because of missing or unusable data now says
  why in the `exclude` column of `pk.nca()` results, where the column was
  empty (@billdenney, #727).  No value changes; only the `exclude` text of
  results that were already `NA`.  The reasons, which the calculation functions
  return as an `exclude` attribute (see "Breaking changes"):
  - "All concentrations are missing":  `cmax`, `cmin`, `tmax`, `tmin`, `tlast`,
    `tfirst`, `clast.obs`, `tlag`.
  - "No concentration is above zero":  `tmax`, `tlast`, `tfirst`.
  - "Concentrations never increase":  `tlag`.
  - "No non-missing concentration at the start of the interval":  `cstart`;
    "No non-missing concentration at the end of the interval" and "The
    interval has no finite end":  `ctrough`; "No non-missing concentration at
    the end of the infusion" and "Dose duration is missing (or there is no
    dose in the interval)":  `ceoi`.
  - "AUC is zero or negative":  `cl.*`, `mrt.*` (all forms), and the reference
    AUC of `f.*`; "AUCinf is zero":  `aucpext.*`; "Cav is zero":  `deg.fluc`;
    "Ctrough is zero":  `ptr`.
  - "Dose is missing":  `cl.*`, `f.*`, `totdose`, and the dose-normalized
    parameters (`*.dn`); "Dose is zero":  `*.dn` when the parameter is also
    zero (the value stays `NaN`); "Dose is zero or negative":  `f.*`; "No dose
    in the interval":  `cl.*`, `totdose`, `mrt.iv.*`, and `mrt.ivmd.*`.
  - "A dose time or duration is missing", or "A dose amount is missing, or the
    doses sum to zero" (when several doses are weighted):  `mrt.iv.*` and
    `mrt.ivmd.*`; "The dosing interval (tau) is not known":  `mrt.md.*` and
    `mrt.ivmd.*`.
  - "The interval start or end is missing", "The interval has zero duration":
    `cav.*`.

  Everything calculated from one of these carries its reason, as for any
  other reason (for example `swing`, `vss.*`, `vz.*`, `kel.*`, `thalf.eff.*`).
  What changes for code reading the results:  `summary()` gives the same
  numbers (it ignores an `NA` either way); `as.data.frame(filter_excluded =
  TRUE)` now leaves out these `NA` rows, as it leaves out any row with a
  reason; and `exclude()` adds its reason after the one already there.

* The `exclude` text of a result that already had a reason now starts with the
  root cause and lists each reason once (@billdenney, #727).  For example,
  the half-life results of an interval with every concentration missing read
  "All concentrations are missing; Too few points for half-life calculation
  (min.hl.points=3 with only 0 points)" instead of starting at "Too few
  points"; `aucabove.trough.all` with no concentration at the end of the
  interval reads "No non-missing concentration at the end of the interval;
  Missing concentration to be above"; and a reason that reached a result from
  two inputs ("X; X") is given once ("X").  Code that matches a reason by its
  exact text must be updated.  The values, and which results have a reason,
  are unchanged.

* `c0` (`pk.calc.c0()`) with no measured concentration (every concentration
  missing, including a lone missing concentration at the dose time) is now
  `NA`, as `cmax` is, with the `pknca_warning_all_concentration_missing`
  warning when the inputs are checked (`check = TRUE`, the default, and
  through `pk.nca()`).  It was 0, because every method of the default order gave `NA` until
  `set0`.  A `method` given explicitly with `set0` in it still returns 0, and
  any measured concentration gives the value it did before (@billdenney).

* `mrt.iv.*`, `mrt.ivint.*`, `mrt.ivmd.*`, and everything calculated from them
  (`vss.iv.*`, `vss.ivint.*`, `vss.ivmd.*`, `kel.iv.*`, `thalf.eff.iv.*`) are
  now correct, and one value per interval, when an interval has more than one
  dose row, such as a variable-rate infusion given as one row per constant-rate
  segment (#694, @billdenney).  Before, the infusion duration of each row was
  subtracted separately, so `pk.nca()` reported one wrong value per dose row
  under the same parameter name.  The correction is now the dose-weighted mean
  input time, `sum(dose*(time.dose + duration.dose/2))/sum(dose)`, with times
  relative to the interval start.  It is the same as before for a single
  infusion that starts at the interval start.  It now also accounts for a
  single dose that starts after the interval start, and for a bolus plus an
  infusion.  `pk.calc.mrt.iv()` and `pk.calc.mrt.md.iv()` gain the arguments
  `dose` and `time.dose` (required to weight more than one dose), and they give
  an error rather than a vector of values when they would return more than one
  value.
  
* Preferred units (`concu_pref`, `doseu_pref`, and the others) with unit
  columns whose units differ between groups no longer stop `PKNCAdata()` with
  "arguments imply differing number of rows: 1, 0" when some groups are
  already in the preferred units.  Those groups now report their own units with
  a conversion factor of 1, and the others are converted (@billdenney).

* `pk.nca()` with units that differ between groups (for example, a subject
  without a dose, or a unit column) no longer stops with "Can't join ... due
  to incompatible types" when a group column is integer, numeric, or a date:
  the units table holds group values as character, and the results are now
  matched to it by value.  This includes the `<group>_ref` columns of
  secondary parameters.  A factor group column also stays a factor in the
  results where it used to become character (@billdenney).

* Group columns that are ordered factors with different levels in the
  concentration data, the dose data, the intervals, or a normalization table
  now join by value.  Before, `PKNCAdata()` with units, `pk.nca()`,
  date-time intervals, `as.data.frame(filter_requested = TRUE)`,
  `summary()` by group, and `normalize()` stopped with "Can't join ... due to incompatible types".  The
  most common case was `update()` on results from `datasets::Theoph` (an nlme
  `groupedData`, whose subsetting drops unused levels), which failed for every
  change.  The joined group column is a factor with the levels of both sides
  (@billdenney).

* `interp.extrap.conc.dose()` warns only about the times requested in
  `time.out`.  It warned about every dose and measurement in the timeline that
  could not be interpolated, so a later IV bolus without a concentration after
  it gave "Cannot interpolate immediately after an IV bolus without a
  concentration next" even when only an earlier time was requested, and every
  `aucint` over an IV multiple-dose interval ending at the next dose gave that
  warning.  The count in the warning is now the number of requested times
  (@billdenney).

* `aucint.inf.obs`, `aucint.inf.pred`, `aumcint.inf.obs`, and
  `aumcint.inf.pred` estimate an unmeasured concentration at the start of the
  interval the same way wherever the interval ends.  When that concentration is
  the trough before the dose that starts the interval, it is extrapolated from
  the profile before the dose with the half-life.  Before, that happened only
  when the interval ended after Tlast; an interval ending at or before Tlast
  extrapolated it as zero, so with doses at 0 and 12 hours and no sample at 12,
  the area from 12 to 24 was smaller than the area from 12 to infinity minus
  the area after 24.  Such an interval now uses the half-life, says so in
  `PPANMETH`, and is excluded with it (@billdenney).

* `ctrough`, `cstart`, and the AUMC over an interval (`aumcint.last`,
  `aumcint.all`, `aumcint.inf.obs`, `aumcint.inf.pred`, the `aumcivint.*`
  parameters built on them, and the `mrt`, `vss`, `kel`, and `thalf.eff`
  parameters calculated from those, such as `mrt.int.last` and
  `mrt.ivint.last`) are correct for an interval that does not start at time 0.  With intervals of 0 to 12 and 12 to 24, `ctrough` for the second
  interval was `NA` instead of the concentration at 24, `cstart` was the
  concentration at 24 instead of at 12, and `aumcint.last` weighted by the time
  since 0 instead of since 12 (544 instead of the 154 that `aumclast` gives).
  `ctrough` and `cstart` compared the interval's times, which are relative to
  the start of the interval, with `start` and `end`, which are on the original
  time scale; they now use the new `time.start` and `time.end` data sources (the
  interval's bounds on the scale of `time`, which a parameter registered with
  `add.interval.col()` can use too).  `pk.calc.auxcint()` and `pk.calc.aumcint()`
  now weight the AUMC by the time since `start`; the AUC is unchanged
  (@billdenney).

* `"mcg"` is accepted as a unit, an alias of `"ug"`, so concentration and dose
  units like `"mcg/mL"` convert to preferred units.  Before, converting
  `"min*mcg/mL"` to `"hr*ng/mL"` stopped with "'mcg' is not recognized by
  udunits".  Loading PKNCA adds `"mcg"` (like `"fraction"`) to the `units`
  package with `units::install_unit()`, which changes the udunits database of
  the whole R session, so `"mcg"` is then available to every package that uses
  `units` (@billdenney).

* The IV interval AUCs and AUMCs (`aucivint.last`, `aucivint.all`,
  `aumcivint.last`, `aumcivint.all`, and the new `aucivint.inf.obs` and
  `aucivint.inf.pred`) are calculated by the new `pk.calc.auciv.int()` and
  `pk.calc.aumciv.int()`.  They back-extrapolate C0 of the IV bolus that starts
  the interval from the concentrations after it, and replace the first segment
  of the AUCint (which starts from the trough before the dose) with the one
  starting from that C0.  Before, they used the `c0` parameter and assumed the
  interval started from a zero concentration, so an interval starting at a
  later dose took the predose trough as C0 and gave the AUCint unchanged.  An
  interval that starts at an IV infusion has nothing to back-extrapolate and
  gives the AUCint (before, an infusion starting at time 0 was
  back-extrapolated as if it were a bolus, so its IV interval AUC and the MRT,
  Vss, and Kel from it change), and an interval with no dose in `[start, end)`
  or whose first dose in `[start, end)` is not an IV dose gives `NA` with the
  reason (@billdenney).

* Running an NCA no longer changes what `get.interval.cols()` returns
  (@billdenney).

* A warning signaled by an exclusion function given to `exclude(FUN = )` now
  reaches the caller with its class and fields.  Before, the function ran inside
  a grouped `dplyr::mutate()`, which collected the warnings and signaled one
  summary warning in their place, so a handler for a classed warning never saw
  it.  An exclusion function that returns neither one value nor one value per
  row of its group is now the `pknca_error_exclude_fun_length` error
  (#269, @billdenney).
* The standard error and degrees of freedom of a sparse AUClast (`auclast_se`
  and `auclast_df`, previously `sparse_auc_se` and `sparse_auc_df`) no longer
  include the times after tlast.  The point estimate stops at tlast, the last
  time with a positive mean, but the variance weighted every sampled time, so a
  profile whose last times have a zero mean (more than half of the samples BLQ)
  had too large a standard error:  in one example 3.68 instead of the 2.10 of
  Bailer's method.  `pk.calc.sparse_auc()` with `auc.type = "AUCall"` includes
  the triangle after tlast in the variance too, and it now refuses other
  `auc.type` values, whose variance it does not calculate
  (`pknca_error_sparse_auc_type`).

* When a sparse AUClast is `NA` because there is no concentration at the start
  of the interval, its standard error and degrees of freedom are now `NA` too,
  instead of the variance of an area that was not estimated.

* The `aucint` and `aumcint` parameters are dose-aware.  The profile
  being integrated ends at the first dose at or after the end of the interval,
  so a concentration measured after that dose is no longer interpolated back
  into the interval.  With the interval covering a whole dosing interval,
  `aucint.last` and `aucint.all` now equal `auclast` and `aucall`, and
  `aucint.inf.obs` and `aucint.inf.pred` extrapolate the region after Tlast with
  the half-life.  When no dosing data are given, the calculation falls back to
  interpolating across the whole profile, except that `aucint.last` adds no
  area after Tlast (see the next bullet) (#508).

* Without dosing data, `aucint.last` adds no area after Tlast (@ashjindal96,
  #783).  Before, an interval ending at a zero
  concentration measured after Tlast included the area down to that zero, and
  an interval entirely after Tlast gave `NaN`.  With concentrations of 0, 5,
  9, 12, 10, 5, 1.6, and 0 at 0, 0.5, 1, 2, 4, 8, 12, and 24 hours,
  `aucint.last` over 0 to 24 hours is 77.98, equal to `auclast` (it was 87.58,
  equal to `aucall`), and over 14 to 20 hours it is 0 (it was `NaN`).
  `aucint.all` does not change.

* Only the start and end of an `aucint` or `aumcint` interval are estimated.  A
  dose within the interval is integrated across using the concentrations
  measured on either side of it, so no concentration is imputed inside the
  interval.  The earlier `.dose` parameters estimated a concentration
  at each dose within the interval (#508).

* `aucint.inf.obs` and `aucint.inf.pred` are excluded with the half-life only
  when they used it.  An interval that ends at or before Tlast is interpolated
  throughout, so it is calculated and reported even when the half-life is
  excluded or was not estimable (#270, #450).

* `aucint` parameters use the route and duration of dosing, so an
  intravenous bolus within the interval is no longer treated as an
  extravascular dose.

* Dose-aware interpolation no longer fails when the concentrations
  around a dose are all below the limit of quantification, its `AUCall`
  extrapolation now finds the first below-the-limit-of-quantification
  measurement after Tlast instead of stopping at the last measured
  concentration, and a concentration estimated before a dose is extrapolated
  from the Clast of the profile before it rather than from the Clast of the
  interval being calculated.

* `aucint.inf.pred` and `aumcint.inf.pred` no longer fail with `tlast (...) must
  occur exactly once in time` when the interval ends at infinity.  (In PKNCA
  0.12.1, with IV data, the whole interval failed instead, with "Please report
  a bug ... the condition has length > 1".)  The
  concentration at tlast is calculated twice so that integration up to tlast
  uses `clast.obs` and integration after tlast starts from `clast.pred`.  When
  nothing in the interval follows tlast, extrapolation to infinity is analytic
  and the duplicate only added a zero-width interval, so it is now omitted
  (#620).

* Requesting `clr.last`, `clr.obs`, or `clr.pred` without its AUC (and
  without a reference interval) silently divided by zero and gave `Inf`.  The
  reference interval is now derived from the data where it can be, and where it
  cannot the result is `NA` with the reason instead of a number.

* The multiple-dose parameters `mrt.md.obs`, `mrt.md.pred`,
  `vss.md.obs`, and `vss.md.pred` can now be calculated by `pk.nca()`.
  Requesting any of them previously stopped with `Cannot find argument 'tau'`
  because nothing supplied the dosing interval.  `tau` is now detected from the
  group's dose times, and the interval specification accepts a `tau` column
  that takes precedence over detection (needed when only the profiled dose is
  in the dosing data, so nothing repeats).  When `tau` can be neither given nor
  detected, the parameters are `NA` with a warning rather than silently
  reducing to their single-dose equivalents (#151).

* `pk.calc.cl()`, `pk.calc.totdose()`, `pk.calc.ae()`,
  `pk.calc.clr()`, and `pk.calc.fe()` return `NA` rather than 0 when an input
  is zero-length.  `sum()` of nothing is 0, so a clearance calculated without
  a dose was reported as 0 instead of as missing (#601).  Counting parameters
  such as `pk.calc.count_conc()` still return 0, which is their documented
  behavior.

* An imputation that a sparse estimator cannot use is now a clear error
  (`pknca_error_sparse_impute`) naming the interval and the imputation method,
  instead of corrupting the subject bookkeeping silently.  An imputed
  measurement belongs to no animal, and the sparse standard error depends on
  which animal contributed which sample.  The error is raised only when the
  imputation changes the pooled samples outside the supported start-time
  imputations and added zeros at unsampled times (see the sparse imputation
  entry under New features):  an imputation that leaves the pooled samples
  unchanged still calculates, as does one requested alongside only
  mean-profile parameters.

* `as_sparse_pk()` now raises an error when `subject` is `NULL` or has a
  different length than `conc`.  Previously the check was inert and such inputs
  passed silently into the sparse calculations.

* `pk.calc.sparse_auc()` and `pk.calc.sparse_aumc()` now use their
  `options` argument when integrating the mean concentration-time profile, so
  per-run options (e.g. `PKNCAdata(options = list(conc.blq = "keep"))`) affect
  sparse AUC and AUMC calculations the same way global `PKNCA.options()`
  settings always did.  The documentation for `sparse_mean()` now correctly
  states that a timepoint mean is zeroed when >50% of the measurements are
  BLQ (#579).

* Sparse calculations in `pk.nca()` no longer abort when the data contain
  missing (`NA`) concentrations; those concentrations are dropped.

* Sparse concentration data whose subject is not a grouping variable (for
  example, `conc~time|treatment` with `subject = "id"`) are no longer rejected
  as duplicates when different subjects share a sampling time; for sparse data,
  duplicates are now the same subject at the same time within a group.
  (@billdenney)

* `superposition()` drops missing concentrations before calculating.
  They previously reached the half-life fit and stopped the calculation with
  `NA/NaN/Inf in 'x'` (#308).

* `superposition()` checks the `method` and `auc.type` arguments for every
  input.  An invalid value was previously ignored when the calculation
  required neither interpolation nor extrapolation (#247).

* `superposition()` now uses a caller-supplied `tlast` instead of overwriting
  it with `pk.calc.tlast()`, ignoring later samples (except trailing BLQ samples
  when no concentration above 0 follows, so `"AUCall"` keeps its triangle) and
  extrapolating after `tlast`.  For a nonzero profile, `tlast` must match the
  time of a sample with a concentration above 0, or `superposition()` raises
  `pknca_error_superposition_tlast_invalid`.

* `superposition()` no longer loops forever when steady-state is
  requested (the default `n.tau = Inf`) and concentrations are extrapolated as
  zero after `tlast` (for example, `auc.type = "AUClast"` when `tlast < tau`).
  Once every time in a dosing interval is past the extrapolation tail,
  accumulation stops and a `pknca_warning_superposition_zero_conc` warning is
  given when zero concentrations remain in the steady-state profile (#580).
  Warnings, messages, and printed output from `superposition()` on a
  `PKNCAconc` object are now raised by the parent process.  Each subject runs
  through `parallel::mclapply()`, which forks on every platform except
  Windows, and a condition raised in a forked worker never reaches the
  caller, so its warnings were lost on every other platform.

* `pk.calc.half.life()` gives the "2 points used for half-life calculation"
  warning (`pknca_warning_halflife_2points`) when, and only when, a 2-point
  fit with `lambda.z > 0` is selected.  With `min.hl.points = 2` and two
  candidate points, it was given even when `lambda.z <= 0` and no half-life
  was returned; and it was not given when `r.squared.factor` selected a
  2-point fit from more candidates (@billdenney, #800).

* `pk.calc.half.life()` now attaches an exclusion reason ("No valid
  terminal phase...") when no candidate window survives point selection (for
  example, when a well-fitting window with `lambda.z <= 0` anchors the adjusted
  r-squared tolerance), instead of returning `NA` with no reason.  The reason
  appears in the `exclude` column of `pk.nca()` results (#583).

* `get_halflife_points()` now correctly accounts for start time != 0 and sets
  times outside of any interval to `NA` (#470)

* `get_halflife_points()` now reports only observations that actually entered a
  half-life fit that was not excluded (@billdenney, #811):
  * supports sparse PK data by mapping the times used in the arithmetic-mean
    profile fit back to the non-missing individual samples in `data_sparse`;
  * with `include_half.life`, returns only the observations actually used
    (excluding missing concentrations, BLQ/zero concentrations under
    `"log-linear"`, BLQ concentrations without an LLOQ under `"tobit"`,
    observations at or before the end of the last dose, and failed fits) rather
    than returning the input flags verbatim;
  * marks missing concentrations, BLQ/zero concentrations under `"log-linear"`,
    BLQ concentrations without an LLOQ under `"tobit"`, and intervals whose
    half-life failed or was excluded via `exclude()` as `FALSE` (matching
    `get_halflife_fit()`);
  * compares `start + lambda.z.time.first` and `start + lambda.z.time.last`
    against observation times within floating-point tolerance (`time_same()`),
    so boundary observations are not dropped by round-trip arithmetic;
  * skips non-half-life intervals instead of raising a false duplicate-row
    error when they overlap a half-life interval.

* `pk.nca()` no longer errors on unsorted concentration-time data.
  Group-level concentration data are now sorted by time before calculation, so
  parameters that use the full group (e.g. `aucint.all` and the other `aucint*`
  parameters) work when the input rows are not in time order (#568).

* `PKNCAconc()` no longer errors in its concentration-time check, and
  `PKNCAdose()` in its missing-time check, when the problem is an excluded
  point (#310).

* `pk.nca()` calculates `fe` and `clr` even when the parameters they depend on
  (such as `ae`) were not requested in the intervals (#473).

* The `start_predose` imputation method no longer stops with `missing
  value where TRUE/FALSE needed` when a concentration has a missing time.  A
  measurement at an unknown time cannot be known to be predose, so it is now
  ignored by the imputation (#361).

* The `start_predose` imputation method no longer shifts a predose
  concentration that is `NA`.  A missing predose value carries no information,
  and shifting it added a missing concentration at the start time where there
  had been no measurement at all.  The most recent predose sample with a
  measured concentration is shifted instead, as long as it is within
  `max_shift` (#361).

* With the `conc.na` option `"drop"` (the default), the `start_predose_conc0`,
  `start_predose`, `start_cmin`, and `start_conc0` imputation methods treat a
  row at the start time with a missing concentration as no measurement, as they
  treat no row (@billdenney, #730).  They tested only whether a row
  existed at the start time, so a missing concentration there stopped the
  imputation and was then dropped.  Each result is now the one for the data
  without that row.  With a numeric `conc.na`, that number is the missing
  concentration, the row stays, and every result is as before.  A profile with
  any volume that is not missing is a set of urine or feces collections, so one
  row with a volume is enough:  such a profile keeps a missing start row, and
  the amount excreted stays missing.  This is decided for each profile, so the
  plasma groups of data that also holds urine are treated as they are alone.
  The row is dropped right before the first of these methods in an imputation
  chain:  a user's own method or `end_conc_drop` before it receives the row
  unchanged, and one after it receives the data without it, on the dense and the
  sparse paths.  The methods called directly see the row as it is given.  The
  results that change, at `conc.na = "drop"`:
  * Every result that depends on the start concentration, or on an AUC that
    starts there, can change with `start_predose_conc0`, `start_cmin`,
    `"start_predose,start_cmin"`, and `start_predose` (when it has a predose
    sample to shift).  Most were `NA` ("Requesting an AUC range starting (0)
    before the first measurement (0.25) is not allowed") and are now
    calculated.  For a profile sampled from 0.25 h with a missing
    concentration at 0, AUClast is 1836.34 with `start_predose_conc0`, 1841.34
    with `start_cmin` and `"start_predose,start_cmin"` (the start is Cmin,
    40), and 1836.96 with `start_predose` shifting a predose concentration of
    5.  A comparison of every parameter on single-dose (0 to 24 and 0 to
    infinity) and multiple-dose profiles found these to change, and no others:
    * AUCs and AUMCs:  `auclast`, `aucall`, `aucinf.obs`, `aucinf.pred`,
      `aumclast`, `aumcall`, `aumcinf.obs`, `aumcinf.pred`, and their `.dn`
      forms; `aucpext.obs`, `aucpext.pred`, `aucpext.inf.obs`,
      `aucpext.inf.pred`; `aucabove.predose.all` and `aucabove.trough.all`.
    * IV AUCs:  `aucivlast`, `aucivall`, `aucivinf.obs`, `aucivinf.pred`,
      `aumcivlast`, `aumcivall`, `aumcivinf.obs`, `aumcivinf.pred`,
      `aucivpbext.last`, `aucivpbext.all`, `aucivpbext.inf.obs`,
      `aucivpbext.inf.pred`, `aucivpbext.int.last`, and `aucivpbext.int.all`
      (and the historical names `aucivpbextlast`, `aucivpbextall`,
      `aucivpbextinf.obs`, `aucivpbextinf.pred`, `aucivpbextint.last`, and
      `aucivpbextint.all`).
    * Average concentrations:  `cav`, `cav.last`, `cav.all`, `cav.iv.last`,
      `cav.iv.all`, `cav.dn`, and `cav.last.dn`; and `deg.fluc`.
    * Clearance, elimination rate, mean residence time, effective half-life,
      and volumes:  every `.last`, `.all`, `.obs`, `.pred`, `.inf.obs`, and
      `.inf.pred` form, with and without `.iv`, of `cl`, `kel`, `mrt`,
      `thalf.eff`, `vss`, and `vz`, and the multiple-dose `mrt.md.*`,
      `mrt.ivmd.*`, `vss.md.*`, and `vss.ivmd.*`.
    * Concentrations and times at the start:  `cstart` and `ceoi` (the
      imputed start concentration); `c0` (a shifted predose concentration in
      place of a back-extrapolated one); `cmin`, `cmin.dn`, and `swing` (an
      imputed 0 or a shifted predose concentration below the others);
      `tfirst` and `tmin` (the start time); and `tlag`.
    * Counts:  `count.conc` and `count.conc.measured` (and the historical
      names `count_conc` and `count_conc_measured`) include the imputed start
      observation (`count.conc.measured` only when it is not 0).
  * The row's other values (duration, half-life inclusion and exclusion, and
    `lloq`) go with it, so the imputed start concentration has the values of
    an added observation.
  * With sparse data, missing samples at the start time are no samples, with
    any imputation.  When every sample there is missing,
    `start_predose_conc0` and `start_conc0` add a known zero and `start_cmin`
    adds the mean profile's Cmin as a fixed value to give the sparse AUCs,
    each as without those rows (`start_predose_conc0` and `start_cmin` gave
    missing AUCs, and `start_conc0` was refused).  `start_conc0` with a
    missing sample beside measured ones at the start was refused and now
    gives the result without the missing sample.  The sparse estimators skip
    missing samples with `conc.na = "drop"`, and a numeric `conc.na` is an
    error (`pknca_error_sparse_conc_na_numeric`).
  * `start_conc0` already set a missing start concentration to 0.  It now
    follows the same rule:  the row is dropped and the 0 is added with the
    values of an added observation, so a half-life flag on the missing row no
    longer reaches it.  A measured start concentration, and a missing one in a
    profile of collections, are still replaced with 0 in place, so a collection
    with a known volume counts as an amount of zero.
  * `pknca_impute_methods()` gains a `drop_missing_start` column saying which
    methods treat a missing start concentration as absent.

* The amount excreted (`ae`), the excretion rates (`ertlst`, `ermax`,
  `ertmax`, `erlst`), and the parameters calculated from them (`fe`, `erint`,
  `clr.*`) add "At least one concentration associated with a collection volume
  was missing" to their exclusion when a collection has a volume and no
  concentration, beside the existing "1 of 4 concentrations are missing"
  (@billdenney, #730).  Direct calls of `pk.calc.ae()`,
  `pk.calc.ertlst()`, `pk.calc.ermax()`, `pk.calc.ertmax()`, and
  `pk.calc.erlst()` return the longer exclusion text as well.  No value
  changes.

* Business functions (used for calculations of means, etc.) now return NA_real_
  for empty inputs rather than giving an error (#559).

* A calculation function registered with `add.interval.col()` whose return
  value has names and values that do not pair up (a data.frame with zero rows
  or with more than one row) now stops with an error naming the function and
  both lengths.  Previously a zero-row return was an obscure error, and a
  multiple-row return silently reported values under the wrong parameter names.
  This includes a one-column data.frame with several rows and a vector with
  several values, which each gave one result row per value under the one
  parameter name instead of stopping.

* `pknca_units_table()` no longer errors when every preferred unit equals its
  original unit.  (@billdenney)

* Printing a `PKNCAdata` object no longer reports "With imputation: NA" when no
  imputation was requested.  (@billdenney)

* `pk.tss.stepwise.linear()` without subjects now fits `stats::lm()` instead of
  `stats::glm()` (see Breaking changes for the resulting t-interval change), so
  it no longer needs the MASS package on R < 4.4 (where its error was
  swallowed).  Zero residual degrees of freedom reports `"insufficient_data"`
  instead of stopping with an error, and an exact plateau (zero slope and
  interval `[0, 0]`) is recognized as steady state.  When steady state is not
  found and some model fits failed, a `pknca_warning_tss_stepwise_fit_failed`
  warning names the failures instead of the `NA` being silent.  (@billdenney)

* `exclude_nca_by_param()` (and so the `exclude_nca_*()` rules built on it) no
  longer needs testthat:  the threshold checks used checkmate's testthat
  expectations (`expect_number()`), which loaded testthat and failed when it was
  not installed.  They now use `assert_number()`.  (@billdenney)

* PKNCA loads in a session where `utils` is not attached (an
  `Rscript` with a trimmed `R_DEFAULT_PACKAGES`, or a `callr` subprocess).
  `add.interval.col()` checks that its `FUN` exists with `utils::getAnywhere()`,
  which looks a dotted name up as a generic and class with an unqualified
  `getS3method()` evaluated in the calling namespace.  Nearly every PKNCA
  function name has a dot in it, so loading the package failed with `could not
  find function "getS3method"`.  `getS3method` is now imported.

* `interval_add_secondary()` works on automatically generated intervals, which
  have one row per subject.  A `reference` such as
  `data.frame(start = 0, end = 12)` matched one row per subject, and the helper
  stopped with `pknca_error_secondary_ref_ambiguous_spec` because it chose
  among those rows by their times alone; each interval now takes the reference
  row of its own group (its own subject), ignoring the group columns named in
  `reference` or `ref_vary`.  The helper also no longer warns about the
  unknown `interval_id` column of tibble intervals.  (@billdenney)

* `PKNCAdata(impute = NA)` and `PKNCAdata(impute = NULL)` now mean the same as
  the default:  the `"impute"` column of the intervals when there is one, else
  no imputation.  Before, `impute = NA` stored no imputation setting and
  `pk.nca()` then stopped with "Assertion on 'impute' failed: Must be of type
  'atomic scalar', not 'NULL'", and `impute = NULL` stopped in `PKNCAdata()`.
  An imputation string with no method in it (`""`, `" "`, or `","`, as the
  `impute` argument or in an imputation column) is now no imputation; before,
  `pk.nca()` stopped with `could not find function "NA"`.  A separator before
  the first method (`" start_conc0"`) no longer makes an empty method name that
  is not found, and `interval_add_impute()` and `interval_remove_impute()` no
  longer leave an empty name in the result (`",start_conc0,start_predose"`)
  (@billdenney).

* Every value given per observation now follows its observation when
  imputation adds or drops one:  the urine and feces volume and collection
  duration, `include_half.life`, `exclude_half.life`, and a per-observation
  `lloq`.  Before, they stayed in their original positions while the
  concentrations gained or lost one, so each applied to the wrong sample:
  `impute = "start_conc0"` without a sample at the interval start gave an `ae`
  of 440 instead of 300 on a urine profile (with only a "longer object length"
  warning), and made `include_half.life` and `exclude_half.life` select the
  observation before the intended one (without a warning).  An observation
  added by imputation counts as a collection of no volume with no excretion
  rate (so the excretion parameters `ae`, `fe`, `clr.*`, `volpk`, `ermax`,
  `ertmax`, `ertlst`, `erlst`, and `erint` are those of the collected
  samples), is neither included in nor excluded from the half-life, and has
  the profile's `lloq` when that is constant (and a missing `lloq` when it
  varies).  An observation is identified by its time.  An imputation step that
  keeps the number of observations, and the position of each one whose time it
  kept, modifies them in place (so a user-defined method may change times that
  way).  A step that both adds and drops observations cannot be told apart from
  one that moved an observation to a new time, so the observation at the new
  time is an added one, and the classed warning
  `pknca_warning_impute_obs_values_dropped` says when a value of a dropped
  observation is lost that way; PKNCA's own methods never do both in one step
  (@roninsightrx, @billdenney).

* `interval_add_param()`, `interval_remove_param()`, `interval_add_impute()`,
  `interval_remove_impute()`, and `interval_add_secondary()` now stop with
  `pknca_error_unknown_argument` for an argument they do not take.  Before, such
  an argument was silently dropped, so
  `interval_add_param(intervals, "auclast", start = 0, end = 12)` added
  `auclast` to every interval.  Select intervals by their times with
  `target_groups = data.frame(start = 0, end = 12)`, which the error message
  suggests.  (@billdenney)

* Every warning raised while `PKNCAdata()` generates a group's intervals now
  starts with the group (`"subject=1: "`), as the dose regimen warnings already
  did.  `pknca_warning_no_tau_for_intervals` (no dosing interval could be found
  from the dose times), `pknca_warning_no_dose_times_for_group` (a group with
  concentrations but no doses), and `pknca_warning_multiple_dose_routes` did
  not say which group they were about, and each is now given once per
  group.  (@billdenney)

* A BLQ value after Tlast that the `conc.blq` option replaces with a number
  (`conc.blq = list(..., last = 0.5)`), or a missing value after Tlast that
  `conc.na` replaces with a number, is now Tlast and Clast (reported by
  @kawasakin, #722; @billdenney).  `auclast` and `half.life` already used it,
  but `tlast` and `clast.obs` came from the data before replacement, so
  `aucinf.obs`, `aucinf.pred`, and everything built on them (`aumcinf.*`,
  `aucpext.*`, `mrt.*`, `cl.*`, `vz.*`, `vss.*`, and `aucint.inf.*` for an
  interval past the replaced point) added the extrapolated tail from the
  earlier Clast to an AUClast that already ended at the replaced point.
  Results with the default `conc.blq` and `conc.na` options do not change.
  - In `pk.nca()`, `tlast`, `clast.obs`, and `clast.pred` now come from the
    replaced value.  `pk.calc.tlast()` and `pk.calc.clast.obs()` gain an
    `options` argument and apply `conc.blq` and `conc.na` when `check = TRUE`.
  - When `clast` is not given, `pk.calc.auc()`, `pk.calc.aumc()`,
    `pk.calc.auc.inf()`, `pk.calc.aumc.inf()`, `pk.calc.aucint()`,
    `pk.calc.aumcint()`, `interp.extrap.conc()`, and `extrapolate.conc()` now
    use the Clast after their `conc.blq` and `conc.na` are applied, as their
    Tlast already did.  Their `clast` argument no longer has a default in the
    function signature.
  - `cmax`, `tmax`, `tfirst`, and the other parameters that do not use the
    `conc.blq` and `conc.na` options still use the data before replacement.

* `interp.extrap.conc.dose()` no longer stops with "Contains missing values"
  when a time just after a dose is interpolated and two or more earlier doses
  have no concentration between them (@billdenney).  A dose without a
  concentration is now skipped when interpolating from a dose to the next
  concentration.  In `pk.nca()`, this stopped the calculation with "Please report a bug"
  for an `aucint` interval with a start imputation that ends just after a
  later dose.  Without a half-life to estimate the concentration at that dose,
  the result is `NA`.

* Summary display names (`pretty_name`) for multiple-dose Vss (`vss.md.obs`
  and `.pred`) now say "AUCinf" (they said "Clast"), and those for effective
  half-life (`thalf.eff.obs`, `thalf.eff.iv.obs`, and their `.pred` forms)
  now say "MRTinf" (they said "MRT").

## Other changes

* Unknown-argument errors (`pknca_error_unknown_argument`) from
  `interp.extrap.conc()`, `interpolate.conc()`, `extrapolate.conc()`,
  `interp.extrap.conc.dose()`, and `pk.calc.auxcint()` (and its `aucint` and
  `aumcint` wrappers), and unknown imputation method errors
  (`pknca_error_impute_funs_not_found`) from `PKNCA_impute_fun_list()`,
  `assert_impute_method()`, and `PKNCAdata()`, now suggest the closest valid
  argument or imputation method name when one is close.

* Automatic reference finding and cross-interval secondary-parameter lookups
  in `pk.nca()` and `interval_add_secondary(reference = NULL)` are much faster
  on multi-row interval tables and large numbers of groups (about 1-2 ms per
  interval row at 25-400 rows, and about 0.2 s for 1,000 subjects in
  secondary-parameter lookups), with identical links, results, reasons,
  messages, and warnings.

* Option values are validated once when set (`PKNCA.options()`, `PKNCAdata()`,
  or a direct `options` argument) instead of on every read during `pk.nca()`,
  `PKNCAdata()`, `summary()`, and `get_halflife_points()`, making `pk.nca()`
  faster (about 24% less elapsed time on 200 single-dose profiles).  Options
  that raise a validation warning (such as `adj.r.squared.factor > 0.01`,
  `max.missing > 0.5`, or coerced `first.tmax`) now warn once when set rather
  than once per profile or summary column, and `PKNCAdata()` stores the
  normalized option values.  Direct calls to `pk.calc.*()` with an `options`
  list still validate every value as before.

* The optional `units` package must now be version 1.1-0 or later.  When an
  older version of `units` is installed, PKNCA treats it as not installed so
  loading the package does not fail when registering `"unitless"` alongside
  `"fraction"`.

* The help of `normalize()` and `normalize_by_col()` says what they return:  for
  a data.frame, only the normalized rows; for a PKNCAresults object (the only
  input of `normalize_by_col()`), the PKNCAresults object with the normalized
  rows added.  The help said both returned a data.frame.

* The help of `get.parameter.deps()` no longer says that `recursive = TRUE`
  mixes parameter names with raw inputs.  It returns only the leaf inputs (data
  such as `"conc"`, `"time"`, and `"dose"`, and other function arguments such
  as `"options"`, `"check"`, and `"manually.selected.points"`), never an
  intermediate parameter.

* The help of `exclude_nca_tmax_early()` no longer says it is often used for
  extravascular dosing with a Tmax of 0:  its default `tmax_early = 0` excludes
  only a Tmax below 0.  The help of `exclude_nca_tmax_0()`, which excludes a
  Tmax of 0 or less, no longer calls it a special case of
  `exclude_nca_tmax_early(tmax_early = 0)`.

* The sparse AUC vignette and the help of `var_sparse_auc()` and
  `sparse_bootstrap()` cite Wolfsegger and Jaki's estimators for serial
  sacrifice, batch, and complete designs and Barnett et al.'s comparison of
  methods for samples below the limit of quantification, and say how PKNCA's
  delta-method standard error relates to them (@billdenney)

* `vignette("v24-sparse-auc-to-infinity")` compares PKNCA's sparse AUC to
  infinity with published methods on the same simulated data:  the asymptotic
  and bootstrap-t intervals of Wolfsegger and Jaki (2005) and of the PK package
  (including its AUMC, MRT, clearance, and Vss intervals in batch designs), a
  bootstrap-t interval on PKNCA's delta-method standard error, and the
  treatments of BLQ samples of Barnett et al. (2021) from the BLOQ package.
  The simulations behind the vignette are now a targets pipeline in
  `data-raw/sparse-simulation/` that reproduces the earlier results exactly.
  Only that pipeline uses the PK and BLOQ packages; the vignette reads its
  stored results, so they are not package dependencies (@billdenney)

* `vignette("v24-sparse-auc-to-infinity")` shows what the sparse half-life and
  AUC to infinity converge to with infinitely many animals, with sampling to
  24, 48, and 72 hours:  the half-life of the mean profile lengthens with the
  sampling duration, and the bias of the AUC to infinity is split into the
  linear trapezoidal AUC to the last time, the mean there, and the
  extrapolation.  BLQ samples counted as zero lower the last mean and steepen
  the fitted slope, which account for most of the bias they add (@billdenney)

* The variance of a sparse AUC or AUMC and its degrees of freedom are
  calculated much faster for serial sacrifice, batch, and complete designs
  (for example, about 260 ms down to 5 ms with 100 animals at each of nine
  times):  when the animals form groups sampled at exactly the same times, the
  same values come from the weighted sum of each animal's samples instead of
  matrices over every pair of measurements.  Other designs use the general
  calculation as before.

* `PKNCAdata()` warns (`pknca_warning_single_dose_aucs_unit`) when it
  generates single-dose intervals from the default `single.dose.aucs` option,
  whose 0 to 24 window is written for hours, and the time unit is a recognized
  time unit other than hours (the window would be 24 minutes or 24 days).  The
  default option is unchanged.  (@billdenney)

* `assert_intervals()` (and so `PKNCAdata()` and `set_intervals()`) requires
  every interval `start` to be a finite, non-missing number (or date-time) and
  every `end` to be after its `start`; an `end` may be `Inf` but not missing,
  `NaN`, or `-Inf`.  Missing `start` or `end` bounds signal
  `pknca_error_interval_na_start` / `pknca_error_interval_na_end` (matching
  `check.interval.specification()`), and `-Inf` or out-of-order ends
  (`pknca_error_interval_end_invalid`,
  `pknca_error_interval_end_not_after_start`) name the offending rows.
  (@billdenney)

* `pk.nca()` only asks for a bug report when it did not diagnose the error
  itself.  A parameter that needs a value from the interval specification
  (such as `conc_above` for `time_above`) now names the parameter and says to
  give it as an interval column, instead of prefixing "Please report a bug."
  to an error that is not one (#367).

* The message about missing dosing information is now raised only when a
  requested parameter actually needs it, and it names the parameters that will
  not be calculated (#538).  Dose amount, time, and duration are checked
  separately, so requesting `c0` with dose times but no amounts is quiet while
  requesting `cl.last` is not.

* Parameter descriptions in `add.interval.col()` longer than 40 characters now
  warn, since SDTM requires descriptions of 40 characters or fewer.  The
  description is still registered, so a package that supplies a longer one
  keeps working and can shorten it before an SDTM submission.

* Corrected registry description strings that did not match the
  implementation (#582).  `adj.r.squared.factor` is described as selecting
  the regression with the most points among those within the tolerance of
  the best adjusted r^2, rather than as a factor added per data point.
  `span.ratio` is described as the lambda z time span divided by the
  half-life; the previous text stated the inverse.

* `pk.nca()` calculates faster without any change to its results, messages, or
  warnings.  Imputation methods are resolved without scanning the search path,
  each interval visits only the parameters it requests rather than every
  registered one, half-life candidate fits are no longer assembled as
  data.frames, the results of an interval become one data.frame instead of
  one per parameter, and input validation no longer builds a data.frame that
  every caller discarded.  How much time this saves depends on the analysis:  a
  dense single-dose data set spends about half as long as it did, and a
  multiple-dose one with several intervals per subject about two thirds.

* `PKNCAdata()` and `get.parameter.deps()` are faster, with the same results.
  `get.parameter.deps()` indexes the registered parameters once per state of
  the registry instead of comparing every pair of them on each call.  For the
  Theoph data, the first `PKNCAdata()` call of a session takes about 1.7
  seconds instead of 6.6, and later calls about 1 second instead of 3
  (@billdenney).

* Automatic interval setup in `PKNCAdata()`, `choose.auc.intervals()`,
  `pknca_interval_table()`, and `check.interval.specification()` is faster,
  with the same intervals and warnings.  `choose.auc.intervals()` builds an
  empty interval template only when no intervals are found,
  `pknca_interval_table()` caches each context's parameters and imputation in
  the parameter registry cache and applies them to each interval's `start` and
  `end`, and `check.interval.specification()` adds absent parameter columns in
  one assignment.  For 100 single-dose profiles, `PKNCAdata()` drops from about
  6.7 seconds to about 0.2 seconds.

* `pknca_exclude_rules()` and the exclusion rule builders look up parameter
  renames once per rule (repeat calls about 9 times faster).

* PKNCA now requires `R (>= 4.1)` and `dplyr (>= 1.1.0)`, and continuous
  integration tests R 4.1.  `%||%`, which base R provides only from R 4.4, is
  imported from rlang.  The bioequivalence functions use the suggested
  packages `lme4`, `lmerTest`, and `emmeans`, so they need the R version that
  `lme4` and `Matrix` need (R 4.4 for the current `Matrix`).  (@billdenney)

* The documentation of the exclusion rules and the imputation methods is
  generated from their registrations, so each description is written once.
  The `pknca_exclude_rules()` and `pknca_impute_methods()` help pages have
  tables of the rules and the methods.
  Tests require every registered rule and method to be documented from its
  registration, and the installed help to agree with the registry.
  (@billdenney)

* The documentation of the `subject` argument of `PKNCAconc()` now matches the
  code:  the default subject is the last grouping variable to the left of any
  `/`.  (@billdenney)

* `pk.calc.count_conc()` and `pk.calc.count_conc_measured()` document how they
  treat imputed concentrations.  Neither distinguishes an imputed concentration
  from a measured one, and `count_conc_measured` counts by value:  an imputed
  zero is excluded because it is not above the limit of quantification, while a
  concentration carried to the start time or a fabricated minimum is counted.

* `vignette("v06-half-life-calculation")` gains a decision tree for choosing
  between automatic curve stripping, `exclude_half.life`, and
  `include_half.life`, and it now states that the points named by
  `include_half.life` are still subject to dropping BLQ values and points
  at or before the end of the last dose (#412).

* Documentation for `include_half.life` and `exclude_half.life` now describes
  the three-state (`TRUE`/`FALSE`/`NA`) per-point behavior, clarifies that a
  column counts as "in use" whenever it is not entirely `NA` (so an all-`FALSE`
  column still engages the method), and states that only one of the two may be
  in use for the same interval. The half-life vignette gains the same note and
  fixes a mislabeled "include" example.

* The sparse NCA vignette now explains how subjects are grouped: sparse
  parameters pool all subjects that share the same concentration grouping
  variables with the subject column removed (#530).

* `PKNCA.set.summary(reset = TRUE)` warns that it may break the use of
  `summary()` (#477)

* The caption from `summary()` on a `PKNCAresults` object describes the
  not-calculated abbreviation (`"NC"`, by default) when the summary shows it,
  so the table says what the abbreviation means.  Summaries with nothing
  not-calculated keep the caption they had (#320).  `summary()` also gains
  `caption_prefix` to prepend text to the generated caption.

## Minor changes (unlikely to affect PKNCA use)

* Remove dead code: unused internal functions, commented-out code, unused
  variable, stale comment, and unused `pmxTools` Suggests dependency

# PKNCA 0.12.1

## Minor changes (unlikely to affect PKNCA use)

* Units for fraction excretion parameter (fe) are now accurately captured as
  amount/dose units rather than "fraction" (#426)
* `get_halflife_points` will ignore points after `lambda.z.time.last`, instead
  of `tlast` (#448)
* `lambda.z` calculations will now only consider time points that occur after
  the end of the latest dose administration (#139)
* `aucint.inf.pred` is `NA` when half-life is not estimable (#450)

## New features

* PKNCA now has a debugging mode to support troubleshooting; it is not intended
  for production use. Debugging mode can be enabled using
  `PKNCA.options(debug = TRUE)`.
* It is now possible to update an existing analysis when data changes but other
  NCA settings stay the same (fix #417)
* New assertion functions were created to ensure that an object is the correct
  type (fix #328)

# PKNCA 0.12.0

## Breaking changes

* PKNCA will now give an error when there are unexpected interval columns.
  The `keep_interval_cols` option can be used to mitigate this error.
* `NA` results from calculating `c0` will now add an exclusion reason.
* AUC for intravenous dosing (all the `auciv*` parameters) now more robustly
  calculate `c0` and does not raise an error when `is.na(c0)` (#353).
* Manual calculation of half.life no longer allows negative half-live values
  (#373).
* pk.calc.half.life() now returns also lambda.z.time.last, the last time point used for terminal slope estimation.

## New Features

* `PKNCAconc()` and `PKNCAdose()` can now accept unit specifications as either
  column names or units to use (#336).
* PKNCA options can now use `tmax` as a reference for BLQ handling by using new
  names in the `conc.blq` argument (`before.tmax`,`after.tmax`)
* A new parameter `count_conc_measured` was added to enable quality checks,
  typically on AUC measurements. An associated exclusion function,
  `exclude_nca_count_conc_measured()` was also added.
* The `PKNCAconc()` arguments of `include_half.life` and `exclude_half.life` now
  allow `NA` values. If all values are `NA`, then no inclusion or exclusion is
  applied (the interval is treated as-is, like the argument had not been given).
  If some values are `NA` for the interval, those are treated as `FALSE`.
* `group_vars()` methods were added for `PKNCAdata` and `PKNCAresults` objects.
* If intervals have attributes on the columns, there will no longer be an error
  during parameter calculation, and the attributes are preserved (#381)
* When adding units, if some but not all units are provided, then an error will
  be raised. This error can be converted to a warning using the option
  `allow_partial_missing_units = TRUE`. (#398)
* A new function `get_halflife_points()` lets users know which points were used
  for half-life calculation. (#387)
* A new function `exclude_nca_min.hl.adj.r.squared()` to allow exclusion of
  half-life results based on a minimum adjusted r-squared threshold.

## Minor changes (unlikely to affect PKNCA use)

* PKNCA will now verify the `intervals` data.frame when creating PKNCAdata. The
  checking includes confirming intended column naming and ensuring the correct
  data types.
* PKNCA now contains a `getGroups.PKNCAdata` function to capture grouping columns.
* Duplicate data checks now account for excluded rows.  So, if a row is
  duplicated and all but one of the duplicated rows is excluded, it is not an
  error.  (#298)
* Removed native pipes (`|>`) so that PKNCA will work with older versions of R
  (#304).
* Missing dosing times to `pk.calc.c0()` will not cause an error (#344)
* `getGroups()` includes the `end` column when applied to a `PKNCAresults` object (#419).

# PKNCA 0.11.0

* PKNCA will now indicate the number of observations included in a summary ("n")
  when it is not the same as the number of subjects included in the summary
  ("N") and the caption will also indicate the definition of "N" and "n".  Note
  that counting of "n" includes all non-missing values that were not excluded
  from summarization; this will included all zeros that are e.g. excluded from
  geometric statistics.
  * If `n == 1`, spread statistics are no longer calculated in the summary.
* A new AUC integration method, "lin-log", has been added using the linear
  method through tmax and log after tmax, with required exceptions for zeros
  (fix #23)
* The parameter `vd` was removed (it was not specific like `vz` or `vss`, and it
  was effectively a duplicate of `vz`).  Use `vz`, instead.
* The `count_conc` NCA parameter was added to assist in data quality checking.
* Subject count ("N") previously counted the number of rows of data, but in
  unusual circumstances, the number of subjects in an NCA result could be fewer
  than the number of rows.  Now the number of subjects is counted (fix #223).
* Extra column in the `intervals` argument to `PKNCAdata()` will no longer cause
  an error (fix #238)
* Many new `assert_*` functions were added to standardize input checking in the
  style of the `checkmate` library.
* Interpolation of zero concentrations in the middle of a set of concentrations
  is now more extensively supported.
* PKNCA has begun the process of deprecating dots in favor of underscores in
  function and parameter names.  Functions with dots instead of underscores
  should continue to work for the foreseeable future (until version 1.0) with
  warnings.
* AUCint will now extrapolate the AUC beyond Tlast using logarithmic
  extrapolation, regardless of the method used (fix #203).
* Imputation will now automatically search for a column named "impute" in the
  interval definition (fix #257).
* Imputation now can look outside the concentration-time of the interval to the
  full concentration-time profile for the group with the `conc.group` and
  `time.group` arguments to the imputation functions.  And,
  `PKNCA_impute_method_start_predose()` imputation performs more reasonably when
  the end of the interval is infinite.
* A progress bar is now available via the `PKNCA.options(progress = )` option
  (fix #193).
* Additional versions of average concentration based on AUCint are now available
  (fix #45).
* A new option "keep_interval_cols" was added to allow keeping a column from the
  intervals in the NCA results.  Note that these are not included in the summary
  groups by default.
* A new argument "filter_requested" for `as.data.frame.PKNCAresults()` allows
  you to filter only to requested results from a PKNCAresults object.
* `pknca_units_table()` now has four new arguments to allow for simplified
  automatic conversion from source units to desired reporting units,
  `concu_pref`, `doseu_pref`, `amountu_pref`, and `timeu_pref` (#197)
* Extraction of PKNCA objects from within other PKNCA objects is now supported
  by various `as_PKNCA*` functions like `as_PKNCAconc()` which can be used to
  extract the concentration data from within a PKNCAdata or PKNCAresults object
  (#278)
* A new "totdose" parameter gives the total dose administered during an interval
* You may exclude parameters from a summary with the new `drop_param` argument
  to `summary()` for PKNCAresults objects.
* The `as.data.frame()` method for `PKNCAresults` objects has a new
  `filter_excluded` argument to remove excluded results from the extracted
  data.frame.  The default behavior is to keep the excluded results with the
  exclude column indicating the reason they were excluded.

## Bugs fixed

* `superpostion()` and the `interp.extrap.conc()` family of functions now
  respect the interpolation and extrapolation types requested rather than using
  default.
* Concentration extrapolation with `extrapolate.conc()` using the "AUCall"
  method now has decreasing instead of increasing concentrations (#249).
* The aucint.inf.obs parameter when calculated with all zero concentrations
  returns zero and aucint.inf.pred returns `NA_real_` (#253)

## Breaking changes

* The arguments `interp.method` and `extrap.method` have been replaced with
  `method` and `auc.type` in the `interp.extrap.conc()` family of functions for
  consistency with the rest of PKNCA (fix #244)
* The AIC.list() function is no longer exported (it was never intended to be an
  external function).
* The `depends` argument to `add.interval.col()` must either be NULL or a
  character vector.
* The names of the `fun.linear`, `fun.log`, and `fun.inf` arguments to
  `pk.calc.auxc` were changed to use underscores.  (If you were using those
  directly, please reach out as they were intended to be internal arguments, and
  I would like to know your use case for changing them.)
* `check.conc.time()` is defunct (it was never intended to be an external
  function).  It has been replaced by `assert_conc()`, `assert_time()` and
  `assert_conc_time()`.
* The clast.obs parameter is now zero when all concentrations are zero (see #253
  for part of the reason).
* (This is not likely to be important for most users.)  The `business...`
  functions (e.g. `business.geomean()`) now include an attribute in non-`NA`
  results with `n`, the number of values included in the statistic.

## Changes under the hood

* Multiple changes were made to speed up calculations.  These will mainly be
  noticed when performing NCA on many subjects (for instance, following
  simulations).  None of these should have external effects that users will
  notice:
  * Adding in dependent parameters required for requested parameters is now more
    efficient (approx 40% time savings)
  * Sorting interval dependencies happens less often (approx 5% time savings)
  * Determining if a parameter is needed for calculation when looking across all
    parameters is more efficient (negligible time savings)
* An internal change was made to make AUC integration and concentration
  interpolation simpler and simplify the ability to create new AUC integration
  or concentration interpolation methods

# PKNCA 0.10.2

* A minor change to `pk.calc.aucpext()` was made so that it now returns
  `NA_real_` instead of `NaN`.
* A minor change was made so that AUC and amount excreted (ae) calculations will
  provide an exclusion reason the result is `NA`.
* A minor new feature makes the specification of imputation easier.  You can
  give the imputation with or without the "PKNCA_impute_method_" prefix.  So,
  "PKNCA_impute_method_start_predose" and "start_predose" are equivalent.

# PKNCA 0.10.1

* A new parameter `aucabove.trough.all` was added to calculate the NCA above the
  trough concentration.
* Testing updates were made to work with dplyr version 1.1.0 (fix #198)
* Internal changes to how columns are identified were made, and the parseFormula
  function was subsequently removed (parseFormula was never intended for
  external use).

# PKNCA 0.10.0

## Bugs Fixed

* When calculating AUC with only a single concentration measurement, NA is now
  returned instead of 0. (fix #176)

## New Features

* Initial support for unit assignment and conversion has been added.  See the
  `units` argument to the `PKNCAdata()` function and the function
  `pknca_units_table()`.
* Initial support for imputation has been added.  See the `impute` argument to
  the `PKNCAdata()` function and the Data Imputation vignette.
* With the addition of units, several outputs now will differ, if units are
  used:
    * `summary()` on a PKNCAresults object shows the units in the column
      heading.
    * When running `as.data.frame()` on a PKNCAresults object with the argument
      `out.format="wide"`, if standardized units values are available, they will
      be used.  And if any unit are available, they will be in the column names.
* Summary tables with units use the "pretty_name" for a parameter which is
  intended for clearer representation in reports.  "pretty_name" use can be
  controlled with the "pretty_names" argument to `summary()`.
    * Note that the pretty names themselves may be modified to help clarify and/or
      shorten the names to make the table heading more useful.  If you intend to
      modify column headers programmatically, set `pretty_names=FALSE` when
      calling the `summary()` function.
* New, IV AUC calculation methods have been added.
* `pk.calc.time_above()` now uses the default AUC calculation method for
  interpolation of time above.  And, it can use 'lin up/log down' interpolation.
* PKNCA can now calculate parameters that require extra information by adding
  the extra information to the intervals data.frame.  For example, add
  `conc_above` as a column to the intervals to allow calculation of
  `time_above`.  With this change, the "conc_above" `PKNCA.options()` value has
  been removed.
* Added dplyr joins, filter, mutate, group_by, and ungroup to allow modification
  of PKNCA objects after creation.  (Note that these functions will make the
  provenance no longer match for PKNCAresults objects.)

## Breaking Changes

* Some functions that were intended to be internal were removed:
    * All `getData()` functions were removed.
    * The `getDataName()` function for PKNCAdata objects was removed.
* `interpolate.conc()` and `interp.extrap.conc()` now give more errors with
  missing (NA) input.  This should not affect typical NCA (where NA values are
  dropped), but it may affect direct calls to the functions themselves.

## Internal Breaking Changes (these should not affect PKNCA users)

* print.parseFormula() was removed from the package.

# PKNCA 0.9.5

* The internals of how PKNCA performs calculations had a significant update. The
  only user-visible change should be that PKNCA does not perform parallel
  computations as of this version. Parallel computation is planned to return in
  the near future.
  * Breaking change:  As part of this change, the split methods for PKNCAconc
    and PKNCAdose objects were removed along with the merge.splitList function.
* Single-subject (ungrouped) analysis works without creating a dummy group (#74)
* PKNCAconc objects are checked earlier for valid data (#154)
* Add time_above parameter to calculate time above a given concentration.
* Fix numeric BLQ replacement when the value is a number and different values
  are given for first, middle, and last (related to #145).  This only affects
  datasets where BLQ is being replaced with a nonzero value (not a common
  scenario).
* Fix issue where intervals could not be tibbles (#141)
* Fix minor issue where only the first exclusion reason would show in the
  exclusion column and other reasons would be ignored (#113). Note that the
  impact of this bug is minimal as the result would have been excluded from
  summaries for the first reason found, but if there were multiple reasons for
  exclusion the subsequent reasons would not be recorded.

# PKNCA 0.9.4

* Additional changes required for compatibility dplyr version 1.0 and CRAN
  checks.  No functionality changed.
* Minor typographical and documentation consistency cleanups throughout.

# PKNCA 0.9.3

* Changes required for compatibility dplyr version 1.0.  No functionality
  changed.

# PKNCA 0.9.2

* New feature: the `time_calc()` function will help convert time values to be
  relative to events (such as calculating time after and before doses)
* Fix issue summarizing results when "start" and "end" are dropped and there are
  multiple interval rows matched for a single group.
* Enable exclusions to be prevented when the input arguments suggest exclusion,
  but the parameter calculating function may be aware of better information about
  exclusion.
* Ensure that exclusions are maintained if an earlier parameter is excluded
  during the initial parameter calculations (Fix #112).
* Two-point half-life calculation works and adjusted r-squared gives a warning
  instead of an error with 2 points (Fix #114).
* Half-life calculation time was decreased by using `.lm.fit()` instead of
  `lm()` decreasing time for a full NCA run by ~30% (and half-life by ~50%).
* For R version 4.0, much more care was taken not to create factors from strings
  unless required (see
  https://developer.r-project.org/Blog/public/2020/02/16/stringsasfactors/index.html)

# PKNCA 0.9.1

* Correct vignette building.

# PKNCA 0.9.0

* Breaking Change: `plot.PKNCAconc()` was moved to the pknca.reporting package
  (https://github.com/humanpred/pknca.reporting)
* Breaking Change: `summary.PKNCAresults()` now provides a caption
  including the summary method for each parameter.  If you change
  summary functions using `PKNCA.set.summary()`, you must now use the
  `description` option to set the description of the summary.
* Breaking Change: ptr now accurately uses ctrough instead of cmin (fix #106)
* Issue fixed where aucint* calculations now respect BLQ and NA rules like other
  calculations. (#104)
* When half.life is not calculated due to insufficient number of points (default
  < 3), an exclusion reason is added. (#102)
* tibbles now work as the interval argument for `PKNCAdata()` (fix #72)
* Issue fixed with summarization of data that has exclusions.
  Exclusions are now correctly handled as missing instead of never
  calculated.
* parseFormula now internally uses NULL for no-group formula definitions.
* signifString and roundString now have sci_range (deprecating si_range) and
  sci_sep arguments.
* Documentation is improved, especially around the selection of
  parameters for intervals.
* Multiple dose data with a single concentration measurement no longer
  generates an error (fixes #84).
* The "start" and "end" columns may now be dropped from the summary of
  `PKNCAresults` objects.
* `PKNCAdata()` is more restrictive on unknown arguments issuing an error
  when unknown arguments are present.
* `intervals` argument to `PKNCAdata()` may now be a tibble (fixes #72).
* Documentation has been extensively updated (fixes #81).
* CRAN changes: Vignettes now better respect not loading suggested
  packages.  Tests are now more permissive in timing.

# PKNCA 0.8.5

* Cleaned AUCint names
* Added dose-count within interval (to warn of multiple doses within an
  interval)
* Various documentation updates
* signifString and roundString now by default use scientific notation
  for values >=1e6 and <=1e-6
* Fix bug in option handling within `pk.nca` (Fix #68)

# PKNCA 0.8.4

* Added AUCint flavors
* Parameter names for NCA parameters will likely be changing in the
  next version; code will still work, but some calculation methods and
  therefore results may be subtly different.  These changes will be
  fully documented.)

# PKNCA 0.8.2

* BACKWARD INCOMPATIBILITY: The function supplied to the exclude
  argument 'FUN' now requires two arguments and operates on the level
  of a single group rather than the full object.  The function can
  also return the reason as a character string instead of a logical
  mask of when to exclude data.
* BACKWARD INCOMPATIBILITY: Added back-end functionality to only
  require one function to handle many NCA parameters that are related
  (e.g. combine pk.calc.aucpext, pk.calc.aucpext.obs,
  pk.calc.aucpext.pred, etc.).  If your current code calls a specific
  function (like pk.calc.aucpext.pred), you must change to using the
  generic function (like pk.calc.aucpext)
* BACKWARD INCOMPATIBILITY: Functions that previously may have
  returned Infinity due to dividing by zero (e.g. when AUC=0
  calculating clearance) now return NA.

* Added Validation vignette.

* Corrected issue where time to steady-state with a single estimate
  may have given more than one estimated time to steady-state.
* Corrected issue with exclude handling where now a blank string is
  also accepted as included (not excluded).
* PKNCAconc now accepts a "volume" argument and pk.nca can now
  calculate urine/feces-related parameters (fe, ae, clr)
* exclude_nca* functions added (Fixes issue #20)
* Add manual half-life point selection (Fixes issue #18)
* Improved summary settings (Fixes issue #54)
* Add parameters for Ceoi and intravenous MRT
* Updated vignettes to improve clarity
* Added dose-normalized PK parameters (Fixes issue #41)
* Added checks to confirm that concentration and time are numeric
  (Fixes feature request #40)
* Improved test coverage

# PKNCA 0.8.1

* A PKNCAdose is no longer required for calculations.
* Data may now be excluded from calculations.

# PKNCA 0.8

This release is not backward compatible.  The switch to observed and
predicted-related NCA parameters (like aucinf.obs and aucinf.pred)
changed the format of the intervals specification.

* Remove dependency on doBy library
* Dose-aware interpolation and extrapolation was added with the interp.extrap.conc.dose function.
* Added Clast.pred related NCA calculations
* Added N to summary of PKNCAresults
* Added parameter selection between Clast,observed and Clast,predicted across all parameters
* Enabled PKNCAdose to be specified with one-sided formula
* Improved error reporting so that the group and time (interval specification) is reported in addition to the error.
* PKNCAdose now allows route of administration and IV infusion parameters of rate/duration to be specified

# PKNCA 0.7.1

* Updated vignettes
* Standardize rounding and significance with missing values in signifString and roundString
* Enable wide data output with as.data.frame(PKNCAresults, out.format="wide")
* Correct calculation of Vz
* Various CRAN-related cleanups

# PKNCA 0.7

* Features added
  * Additional PK parameters to support IV dosing added
  * Fix #11, Intervals can be specified manually, and will apply across appropriate parts of the grouping variables
  * Enable dose and dose.time as parameters to NCA calculations
  * More NCA parameters are calculated, especially related to IV dosing
  * Fix #8, Reporting times for time-based parameters are now within the current interval rather than since first dose (e.g. Tmax on day 14 should be between 0 and 24 not 2*7*24+c(0, 24))
  * Added several vignettes
* Bugs fixed
  * Dosing without concentration is probably placebo; warn and continue
  * Fix #6, make merge.splitByData work with more than one dosing level
  * Export some generic classes that were not previously exported to simplify their use
  * Superposition extensions when lambda.z cannot be calculated
  * Significance rounding into character strings works when the rounding moves up one order of magnitude.
  * Fix #9, summarization of parameters that are not calculated show not calculated instead of missing.

# PKNCA 0.6

First release targeting CRAN
