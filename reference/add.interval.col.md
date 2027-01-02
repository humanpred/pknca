# Add columns for calculations within PKNCA intervals

Add columns for calculations within PKNCA intervals

## Usage

``` r
add.interval.col(
  name,
  FUN,
  values = c(FALSE, TRUE),
  unit_type,
  pretty_name,
  depends = NULL,
  desc = "",
  sparse = FALSE,
  formalsmap = list(),
  FUN_sparse = NA_character_,
  formalsmap_sparse = list(),
  datatype = c("interval", "individual", "population"),
  pptestcd_cdisc = NULL,
  pptest_cdisc = NULL,
  formula = NULL,
  formula_note = NULL,
  tier = "uncommon",
  selection = NULL,
  historical_names = NULL,
  by_route = list()
)
```

## Arguments

- name:

  The column name as a non-empty character string (length 1, may not be
  `NA` or `""`). Names ending in `_ref` or `_ref_vary` and the name
  `interval_id` are reserved for the reference-interval linkage columns
  of the interval specification and may not be used.

- FUN:

  The function to run (as a character string) or `NA` if the parameter
  is automatically calculated when calculating another parameter.

- values:

  Valid values for the column: either a function used to coerce/validate
  values (e.g. `as.numeric`) or a vector of allowed values (e.g.
  `c(FALSE, TRUE)`).

- unit_type:

  The type of units to use for assigning and converting units. Must be
  one of the pre-defined unit types: `"unitless"`, `"fraction"`, `"%"`,
  `"count"`, `"time"`, `"inverse_time"`, `"amount"`, `"amount_dose"`,
  `"amount_time"`, `"conc"`, `"conc_dosenorm"`, `"dose"`, `"volume"`,
  `"collected_volume"`, `"auc"`, `"aumc"`, `"auc_dosenorm"`,
  `"aumc_dosenorm"`, `"clearance"`, or `"renal_clearance"`. This
  argument is required and has no default; omitting it raises an error.

- pretty_name:

  The name of the parameter to use for printing in summary tables with
  units. (If an analysis does not include units, then the normal name is
  used.)

- depends:

  Character vector of columns that must be run before this column.
  Circular dependencies (including a parameter depending on itself)
  raise `pknca_error_interval_cols_dependency_cycle`.

- desc:

  A human-readable description of the parameter. SDTM requires \<=40
  characters; a longer description is accepted with a warning.

- sparse:

  Retired. `TRUE` is an error: register a sparse-only parameter with
  `FUN = NA` and a `FUN_sparse` (plus `formalsmap_sparse`) instead,
  which is now what makes a parameter sparse-only. `FALSE`, the default,
  is accepted and does nothing.

- formalsmap:

  A named list mapping parameter names in the function call to NCA
  parameter names. See the details for information on use of
  `formalsmap`.

- FUN_sparse:

  The function to run (as a character string) when the data are sparse
  PK, or `NA` (the default) when the parameter has no sparse-specific
  estimator. With sparse data, a parameter that has one uses it; a
  parameter that does not falls back to `FUN` applied to the
  arithmetic-mean profile. See the details.

- formalsmap_sparse:

  The `formalsmap` for `FUN_sparse`, which usually has a different
  calling convention than `FUN` (a sparse estimator needs `subject`, for
  example). May only be given when `FUN_sparse` is not `NA`.

- datatype:

  The data type used for the calculation. The default is `"interval"`,
  which is currently the only supported value. The `"individual"` and
  `"population"` data types are reserved for future use and will
  currently raise an error if selected.

- pptestcd_cdisc:

  The CDISC PPTESTCD code for this parameter. Can be a character string
  for simple mappings, a named list for route-dependent mappings with a
  `route` element whose value is itself a named list keyed by route
  (e.g.
  `list(route = list(extravascular = "CLF/FO", intravascular = "CLO"))`),
  or a named list with exactly the elements `dense` and `sparse`, for a
  parameter with a `FUN_sparse` whose sparse estimate has a code of its
  own (e.g. `list(dense = "AUCLST", sparse = "SPARSEAL")`). Defaults to
  `name` if not provided.

- pptest_cdisc:

  The CDISC PPTEST name for this parameter. Can be a character string or
  a named list (same structure as `pptestcd_cdisc`). Defaults to `desc`
  if not provided.

- formula:

  Character value providing a LaTeX expression for how the parameter is
  calculated. Optional and used only for documentation.

- formula_note:

  Character value providing additional context about the formula (e.g.
  assumptions or method details). Displayed alongside the formula in
  documentation tables.

- tier:

  How commonly the parameter is reported: `"common"` for one that
  belongs in a default report for at least one context, or `"uncommon"`
  (the default) for one that is calculated only when asked for by name.
  See
  [`pknca_tiers()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md).

- selection:

  A named list declaring what cannot be derived about where the
  parameter applies. Every element is optional, and the default of
  `NULL` derives everything:

  `concept`

  :   The kind of quantity the parameter is (see
      [`pknca_concepts()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md)).
      Needed only when the calculation function carries no
      [`pknca_concept()`](https://humanpred.github.io/pknca/reference/pknca_concept.md)
      and the concept cannot be taken from `depends`.

  `route`

  :   The routes of administration the parameter applies to (see
      [`pknca_routes()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md)).
      Derived as IV bolus for anything calculated from `c0` or from a
      parameter declared bolus-only (even when it also needs a dose
      duration), as intravenous for anything else needing a dose
      duration, and as any route otherwise.

  `dosing`

  :   The dosing patterns the parameter applies to (see
      [`pknca_dosing()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md)).
      Derived as single-dose for anything calculated from an
      extrapolation to infinity. By default (`dosing_propagates = TRUE`;
      see `dosing_propagates` below), a declared value propagates to
      every parameter calculated from this one; a parameter calculated
      from more than one parameter with a propagating declaration
      applies to the dosing patterns all of them apply to, and it is an
      error (`pknca_error_selection_dosing_disjoint`) when they have
      none in common.

  `dosing_propagates`

  :   Whether the declared `dosing` passes to what is calculated from
      the parameter (`TRUE`, the default) or not (`FALSE`). Passed on,
      it says where the parameter is valid: the interval clearances are
      not valid before steady state, so neither is a volume calculated
      from one. Not passed on, it says where the parameter is reported:
      a half-life fitted within the first dosing interval is usually of
      low quality (with a low span ratio, for example), so it is not
      reported for a first dose, but it is still calculated for what
      needs it, such as the extrapolation of `aucint.inf.obs` to the end
      of the interval. For a first dose, a half-life that cannot be
      estimated is visible only in
      [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
      (with its `exclude` reason) and in the warning from
      [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
      not in [`summary()`](https://rdrr.io/r/base/summary.html), and
      `aucint.inf.obs` then extrapolates with the `AUCall` tail. A
      declaration with `dosing_propagates = FALSE` covers: the declaring
      parameter itself; any other result of its calculation that has no
      calculation function of its own (`FUN` and `FUN_sparse` both `NA`)
      and depends on the declaring parameter alone (such as `lambda.z`
      for `half.life`); and any dose-normalized form whose function is
      `pk.calc.dn` and that depends on any of those results. A covered
      parameter with its own `dosing` declaration keeps its own
      declaration, and a non-propagating declaration takes no part in
      the intersection of propagating declarations above. Giving it
      without `dosing` is an error
      (`pknca_error_selection_dosing_propagates_without_dosing`).

  `secondary`

  :   `TRUE` for a parameter that needs inputs from more than one
      profile, such as bioavailability, which compares two
      administrations, or renal clearance, which needs an amount
      excreted and a plasma AUC. One interval cannot supply those, so a
      secondary parameter is never chosen automatically; it stays
      available by name. A declared value propagates to every parameter
      calculated from this one.

- historical_names:

  Earlier names of the parameter (a character vector): each is
  registered as an alias of the parameter, a copy that calculates the
  same value under the old name, and a request for one warns
  (`pknca_warning_deprecated_parameter`); the old name keeps working. A
  name may not be a parameter, an earlier name of another parameter, or
  given twice (`pknca_error_historical_name_conflict`), and the names
  must be non-empty and not `NA`
  (`pknca_error_historical_names_invalid`). `NULL` (the default) keeps
  the earlier names the parameter already has, so registering it again
  does not drop them. Registering a parameter under a name that is an
  earlier name of another parameter replaces the alias for the session,
  with a `pknca_message_historical_name_replaced` message. See
  [`pknca_parameter_renames()`](https://humanpred.github.io/pknca/reference/pknca_parameter_renames.md).

- by_route:

  A named list keyed by route classes from
  [`pknca_routes()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md)
  (`"extravascular"`, `"iv_bolus"`, `"iv_infusion"`,
  `"iv_continuous_infusion"`), each element a named list with
  `formalsmap` and/or `depends`. For an interval whose route class is
  named, the given `formalsmap` and/or `depends` replace the parameter's
  defaults (an element that gives only one keeps the other). Not
  supported when `FUN` is `NA` (including sparse-only parameters), and
  `by_route` formalsmaps may not contain
  [`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md).
  Defaults to [`list()`](https://rdrr.io/r/base/list.html).

## Value

NULL (Calling this function has a side effect of changing the available
intervals for calculations)

## Details

`FUN_sparse` gives a parameter a second calculation function for sparse
PK. With sparse data, a parameter that has one is calculated with it –
from the pooled individual samples, and with `formalsmap_sparse` in
place of `formalsmap` – and its result is reported as a sparse result. A
parameter with no `FUN_sparse` falls back to `FUN` applied to the
arithmetic-mean profile, which is what sparse data have always done. A
sparse estimator names its concentration inputs `conc`/`time` the way a
dense one does; those draw from the pooled samples rather than the mean
profile. The estimators PKNCA ships are linear-trapezoidal only, so
`auc.method` does not apply to them.

The `formalsmap` argument enables mapping some alternate formal argument
names to parameters. It is used to generalize functions that may use
multiple similar arguments (such as the variants of mean residence
time). The names of the list should correspond to function formal
parameter names and the values should be one of the following:

- For the current interval:

  - character strings of NCA parameter name:

    The value of the parameter calculated for the current interval.

  - "conc":

    Concentration measurements for the current interval.

  - "time":

    Times associated with concentration measurements for the current
    interval (values start at 0 at the beginning of the current
    interval).

  - "volume":

    Volume associated with concentration measurements for the current
    interval (typically applies for excretion parameters like urine).

  - "duration.conc":

    Durations associated with concentration measurements for the current
    interval.

  - "dose":

    Dose amounts associated with the current interval.

  - "time.dose":

    Time of dose start associated with the current interval (values
    start at 0 at the beginning of the current interval).

  - "duration.dose":

    Duration of dose (typically infusion duration) for doses in the
    current interval.

  - "route":

    Route of dosing for the current interval.

  - "start":

    Time of interval start, on the original time scale of the data.

  - "end":

    Time of interval end, on the original time scale of the data.

  - "time.start":

    Time of interval start on the scale of "time" (always 0).

  - "time.end":

    Time of interval end on the scale of "time" (the interval duration;
    may be `Inf`).

  - "options":

    PKNCA.options governing calculations.

- For the current group:

  - "conc.group":

    Concentration measurements for the current group. With imputation,
    those within the interval are the imputed ones, and when the
    imputation sets the concentration at the start of the interval,
    those before the start are left out.

  - "time.group":

    Times associated with concentration measurements for the current
    group (on the original time scale of the data, like "start" and
    "end"), imputed as "conc.group" is.

  - "conc.group.measured":

    Concentration measurements for the current group before any
    imputation.

  - "time.group.measured":

    Times associated with "conc.group.measured" (on the original time
    scale of the data).

  - "volume.group":

    Volume associated with concentration measurements for the current
    group (typically applies for excretion parameters like urine).

  - "duration.conc.group":

    Durations associated with concentration measurements for the current
    group.

  - "dose.group":

    Dose amounts associated with the current group.

  - "time.dose.group":

    Time of dose start associated with the current group (on the
    original time scale of the data, like "start" and "end").

  - "duration.dose.group":

    Duration of dose (typically infusion duration) for doses in the
    current group.

  - "route.group":

    Route of dosing for the current group.

- For sparse PK (`NULL` with dense PK, so a parameter naming one of
  these is only calculable with a sparse `PKNCAconc`):

  - "conc.sparse":

    The pooled individual concentration measurements for the current
    interval ("conc" is the arithmetic-mean profile built from them).

  - "time.sparse":

    Times associated with the pooled individual concentration
    measurements for the current interval (values start at 0 at the
    beginning of the current interval).

  - "conc.sparse.group":

    The pooled individual concentration measurements for the current
    group.

  - "time.sparse.group":

    Times associated with the pooled individual concentration
    measurements for the current group (on the original time scale of
    the data, like "start" and "end").

  - "subject":

    Subject identifiers for the pooled individual concentration
    measurements for the current interval.

- Constants:

  - a value wrapped in [`base::I()`](https://rdrr.io/r/base/AsIs.html):

    The value itself, passed to the function unchanged. Use this for an
    argument that selects a variant of a shared calculation function
    (for example, `auc.type = I("AUCall")`) rather than naming a data
    source or another parameter.

- For the reference interval:

  - a parameter name wrapped in
    [`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md):

    The value of that NCA parameter calculated in the reference
    interval, which is the interval named by the `<name>_ref` column of
    the interval specification. A parameter with any such argument is a
    secondary parameter; see the vignette "Secondary parameters".

## See also

Other Interval specifications:
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md),
[`get.parameter.deps()`](https://humanpred.github.io/pknca/reference/get.parameter.deps.md),
[`interval_add_impute()`](https://humanpred.github.io/pknca/reference/interval_add_impute.md),
[`interval_add_param()`](https://humanpred.github.io/pknca/reference/interval_add_param.md),
[`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md),
[`pknca_cdisc_codes()`](https://humanpred.github.io/pknca/reference/pknca_cdisc_codes.md),
[`pknca_check_parameter_classification()`](https://humanpred.github.io/pknca/reference/pknca_check_parameter_classification.md),
[`pknca_concepts()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md),
[`pknca_interval_table()`](https://humanpred.github.io/pknca/reference/pknca_interval_table.md),
[`pknca_match_route()`](https://humanpred.github.io/pknca/reference/pknca_match_route.md),
[`pknca_parameter_renames()`](https://humanpred.github.io/pknca/reference/pknca_parameter_renames.md),
[`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md),
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
if (FALSE) { # \dontrun{
add.interval.col("cmax",
                 FUN="pk.calc.cmax",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Cmax",
                 desc="Maximum observed concentration")
add.interval.col("cmax.dn",
                 FUN="pk.calc.dn",
                 values=c(FALSE, TRUE),
                 unit_type="conc_dosenorm",
                 pretty_name="Cmax (dose-normalized)",
                 desc="Maximum observed concentration, dose normalized",
                 formalsmap=list(parameter="cmax", dose="totdose"),
                 depends=c("cmax", "totdose"))
} # }
```
