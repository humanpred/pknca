# Build an interval specification from a description of the analysis

Chooses the NCA parameters to calculate for an interval, and the
imputation to calculate them from, given when the interval runs and how
the drug was given. The result is a data.frame suitable for the
`intervals` argument of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md).

## Usage

``` r
pknca_interval_table(
  start,
  end,
  dosing = "single",
  route = "extravascular",
  sample_type = "spot",
  sparse = FALSE,
  tier = "common",
  include = NULL,
  exclude = NULL,
  impute = NULL,
  preset = NULL,
  clast_type = "obs",
  auc_type = "last",
  ...
)
```

## Arguments

- start, end:

  The start and end time of the interval. Both may be vectors, giving
  one set of rows per interval.

- dosing:

  Was the drug given once (`"single"`), as the first dose of a
  repeated-dose regimen, up to the second dose (`"first_dose"`),
  repeatedly without assuming steady state (`"multiple"`), or repeatedly
  at steady state (`"steady_state"`)? A first dose is imputed as a
  single dose is, since nothing was given before it, and its parameters
  are those of a dosing interval except the half-life, the trough, and
  the steady-state measures. Although `half.life` is not requested for
  `"first_dose"`, `aucint.inf.obs` still calculates it as a dependency
  to extrapolate to the interval end; when the half-life cannot be
  estimated, that failure is visible only in
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) (with
  its `exclude` reason) and in the warning from
  [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
  not in [`summary()`](https://rdrr.io/r/base/summary.html), and
  `aucint.inf.obs` then extrapolates with the `AUCall` tail. Asking for
  `"steady_state"` also gives the parameters that apply to any repeated
  dose, and adds those that apply only at steady state, such as the
  interval clearances (`cl.int.*`), which before steady state would
  exceed the clearance. See
  [`pknca_dosing()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md).

- route:

  How the drug was given; see
  [`pknca_routes()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md).

- sample_type:

  Were concentrations measured in samples taken at a point in time
  (`"spot"`, the usual case for blood, plasma, and serum) or in a
  collection over an interval (`"interval"`, the usual case for urine
  and feces)? See
  [`pknca_sample_types()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md).

- sparse:

  Is this a sparse sampling design? The parameters chosen are the same
  either way – the AUCs and AUMCs with a sparse estimator are estimated
  with the sparse methods when the data are sparse, and the rest are
  calculated from the arithmetic-mean profile – but the imputation
  differs: the sparse estimators accept only an imputed zero, so a
  sparse single or first dose imputes zero at the start
  (`"start_conc0"`), and other sparse designs impute nothing.

- tier:

  `"common"` (the default) gives the parameters usually reported for the
  context; `"all"` gives every parameter it can calculate.

- include, exclude:

  NCA parameters or concepts (see
  [`pknca_concepts()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md))
  to add to or remove from what the context gives. A parameter name in
  `include` is calculated whenever the interval can give it (an interval
  ending at infinity cannot give a parameter that needs a finite end,
  which is dropped with a `pknca_warning_interval_include_finite_end`
  warning). A concept in `include` or `exclude` expands to the
  parameters of that concept that the context (`dosing`, `route`,
  `sample_type`, and AUC basis, across both tiers) offers – so
  `include = "half_life"` adds nothing for `dosing = "first_dose"` while
  `include = "half.life"` adds `half.life`, and a concept whose offered
  parameters need a finite end drops them with the same warning when
  `end = Inf`. A parameter or concept named in both is an error.

- impute:

  The imputation to use, as for
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md).
  The default of `NULL` chooses one from the context; `NA` or `""` uses
  none.

- preset:

  A named set of arguments to start from; see
  [`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md).
  Arguments given explicitly override the preset.

- clast_type:

  Should the extrapolation to infinity use the observed (`"obs"`) or
  predicted (`"pred"`) last concentration? With `"pred"`, each parameter
  extrapolated from the observed last concentration is replaced by its
  twin from the predicted one (`aucinf.pred` for `aucinf.obs`,
  `cl.inf.pred` for `cl.inf.obs`, and their `iv` counterparts for
  `route = "iv_bolus"`), in either tier.

- auc_type:

  Which AUC over the observations to build the interval on: the AUC to
  the last measurable concentration (`"last"`, the default) or AUCall
  (`"all"`). With `tier = "common"`, a single dose gets `auclast`
  (`aucivlast` for `route = "iv_bolus"`) for `"last"` and `aucall`
  (`aucivall` for `"iv_bolus"`) for `"all"`; a first, multiple, or
  steady-state dose gets only the extrapolated interval AUC
  (`aucint.inf.obs`, or `aucivint.inf.obs` for `"iv_bolus"`, and the
  `.pred` twin with `clast_type = "pred"`) for `"last"`, and adds
  `aucint.all` (`aucivint.all` for `"iv_bolus"`) beside it for `"all"`.
  With `tier = "all"`, `"last"` gives `auclast` (`aucivlast`) for a
  single dose or `aucint.last` (`aucivint.last`) for a repeated dose and
  what follows from it, and `"all"` gives `aucall` (`aucivall`) or
  `aucint.all` (`aucivint.all`) and what follows from it instead. Has no
  effect for interval collections (`sample_type = "interval"`).

- ...:

  Columns to add to every row, typically the groups the interval applies
  to.

## Value

A data.frame with one or more rows per interval: `start`, `end`, a
logical column per parameter, an `impute` column when any imputation
applies, and any columns given in `...`. An interval is split into more
than one row when some of its parameters must not be calculated from the
imputed data.

## Details

The interval is assumed to start at a dose, which is what makes an
imputation at the start meaningful. Pass `impute = NA` for an interval
that starts partway through a profile.

Which AUC the interval is built on follows from `dosing` and `route`: a
single dose uses AUClast and the extrapolation to infinity, and a first,
multiple, or steady-state dose uses the AUCint family, which
interpolates at both interval boundaries. An IV bolus
(`route = "iv_bolus"`) uses the C0-back-extrapolated family
(`aucivlast`, `aucivinf.obs`, `aucivint.*`, `cl.iv.*`, `cl.ivint.*`,
`aucivpext.*`, `aucivpbext.*`), while infusions and extravascular routes
use the plain family. The clearance, volume, and mean residence time
that follow from that AUC are chosen to match.

An interval that ends at infinity gets no parameter that needs a finite
end: no average concentration (which would be zero) or anything
calculated from one, no parameter that applies only to repeated dosing,
and no interval AUC (`aucint.*`, `aumcint.*`, `aucivint.*`,
`aumcivint.*`) or anything calculated from one, which there would equal
the non-interval parameter (`aucint.inf.obs` is `aucinf.obs`).

## See also

[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md)
for how each parameter is classified,
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md),
and the vignette "Selection of Calculation Intervals"

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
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
[`pknca_match_route()`](https://humanpred.github.io/pknca/reference/pknca_match_route.md),
[`pknca_parameter_renames()`](https://humanpred.github.io/pknca/reference/pknca_parameter_renames.md),
[`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md),
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
# A single oral dose
pknca_interval_table(0, 24, dosing = "single", route = "extravascular")
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1     0  24    TRUE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0 cmax  cmin tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE TRUE FALSE TRUE FALSE
#>   tlast tfirst clast.obs cl.last cl.all cl.int.last cl.int.all cl.ivint.last
#> 1 FALSE  FALSE     FALSE   FALSE  FALSE       FALSE      FALSE         FALSE
#>   cl.ivint.all mrt.last mrt.all mrt.int.last mrt.int.all mrt.ivint.last
#> 1        FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   mrt.ivint.all vss.last vss.all vss.int.last vss.int.all vss.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   vss.ivint.all cav.last cav.all cav.int.last cav.int.all cav.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   cav.ivint.all ctrough cstart   ptr  tlag deg.fluc swing  ceoi
#> 1         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#>   aucabove.predose.all aucabove.trough.all count.conc count.conc.measured
#> 1                FALSE               FALSE       TRUE               FALSE
#>   totdose volpk    ae clr.last clr.int.inf.pred clr.int.inf.obs clr.int.all
#> 1   FALSE FALSE FALSE    FALSE            FALSE           FALSE       FALSE
#>   clr.int.last clr.all clr.inf.obs clr.inf.pred    fe ertlst ermax ertmax erint
#> 1        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#>   erlst ratio.cmax ratio.auclast ratio.aucint.last ratio.aucint.all
#> 1 FALSE      FALSE         FALSE             FALSE            FALSE
#>   sparse_auclast sparse_auc_se sparse_auc_df sparse_aumclast sparse_aumc_se
#> 1          FALSE         FALSE         FALSE           FALSE          FALSE
#>   sparse_aumc_df time.above aucivlast aucivlast_se aucivlast_df aucivall
#> 1          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#>   aucivall_se aucivall_df aucivpbext.last aucivpbext.all aumcivlast
#> 1       FALSE       FALSE           FALSE          FALSE      FALSE
#>   aumcivlast_se aumcivlast_df aumcivall aumcivall_se aumcivall_df half.life
#> 1         FALSE         FALSE     FALSE        FALSE        FALSE      TRUE
#>   r.squared adj.r.squared lambda.z.corrxy lambda.z lambda.z.time.first
#> 1     FALSE         FALSE           FALSE    FALSE               FALSE
#>   lambda.z.time.last lambda.z.n.points clast.pred span.ratio tobit.residual
#> 1              FALSE             FALSE      FALSE      FALSE          FALSE
#>   adj.tobit.residual lambda.z.n.points.blq thalf.eff.last thalf.eff.all
#> 1              FALSE                 FALSE          FALSE         FALSE
#>   thalf.eff.int.last thalf.eff.int.all thalf.eff.ivint.last thalf.eff.ivint.all
#> 1              FALSE             FALSE                FALSE               FALSE
#>   kel.last kel.all kel.int.last kel.int.all kel.ivint.last kel.ivint.all
#> 1    FALSE   FALSE        FALSE       FALSE          FALSE         FALSE
#>   cl.iv.last cl.iv.all cl.sparse.last f.last f.all f.int.last f.int.all
#> 1      FALSE     FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#>   mrt.iv.last mrt.iv.all mrt.sparse.last vz.last vz.all vz.int.last vz.int.all
#> 1       FALSE      FALSE           FALSE   FALSE  FALSE       FALSE      FALSE
#>   vz.iv.last vz.iv.all vz.ivint.last vz.ivint.all vz.sparse.last vss.iv.last
#> 1      FALSE     FALSE         FALSE        FALSE          FALSE       FALSE
#>   vss.iv.all vss.sparse.last cav.iv.last cav.iv.all aucinf.obs aucinf.obs_se
#> 1      FALSE           FALSE       FALSE      FALSE       TRUE         FALSE
#>   aucinf.obs_df aucinf.pred aumcinf.obs aumcinf.obs_se aumcinf.obs_df
#> 1         FALSE       FALSE       FALSE          FALSE          FALSE
#>   aumcinf.pred aucint.inf.obs aucint.inf.pred aumcint.inf.obs aumcint.inf.pred
#> 1        FALSE          FALSE           FALSE           FALSE            FALSE
#>   aucivint.inf.obs aucivint.inf.pred aucivinf.obs aucivinf.obs_se
#> 1            FALSE             FALSE        FALSE           FALSE
#>   aucivinf.obs_df aucivinf.pred aucivpbext.inf.obs aucivpbext.inf.pred
#> 1           FALSE         FALSE              FALSE               FALSE
#>   aumcivint.inf.pred aumcivint.inf.obs aumcivinf.obs aumcivinf.obs_se
#> 1              FALSE             FALSE         FALSE            FALSE
#>   aumcivinf.obs_df aumcivinf.pred thalf.eff.iv.last thalf.eff.iv.all
#> 1            FALSE          FALSE             FALSE            FALSE
#>   aucpext.inf.obs aucpext.inf.pred aucivpext.inf.obs aucivpext.inf.pred
#> 1            TRUE            FALSE             FALSE              FALSE
#>   kel.iv.last kel.iv.all kel.sparse.last cl.inf.obs cl.inf.pred cl.int.inf.obs
#> 1       FALSE      FALSE           FALSE       TRUE       FALSE          FALSE
#>   cl.int.inf.pred cl.iv.inf.obs cl.iv.inf.pred cl.ivint.inf.obs
#> 1           FALSE         FALSE          FALSE            FALSE
#>   cl.ivint.inf.pred f.inf.obs f.inf.pred f.int.inf.obs f.int.inf.pred
#> 1             FALSE     FALSE      FALSE         FALSE          FALSE
#>   mrt.inf.obs mrt.inf.pred mrt.int.inf.obs mrt.int.inf.pred mrt.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   mrt.iv.inf.pred mrt.ivint.inf.obs mrt.ivint.inf.pred mrt.md.inf.obs
#> 1           FALSE             FALSE              FALSE          FALSE
#>   mrt.md.inf.pred mrt.ivmd.inf.obs mrt.ivmd.inf.pred vz.inf.obs vz.inf.pred
#> 1           FALSE            FALSE             FALSE      FALSE       FALSE
#>   vz.int.inf.obs vz.int.inf.pred vz.iv.inf.obs vz.iv.inf.pred vz.ivint.inf.obs
#> 1          FALSE           FALSE         FALSE          FALSE            FALSE
#>   vz.ivint.inf.pred vss.inf.obs vss.inf.pred vss.int.inf.obs vss.int.inf.pred
#> 1             FALSE       FALSE        FALSE           FALSE            FALSE
#>   vss.iv.inf.obs vss.iv.inf.pred vss.ivint.inf.obs vss.ivint.inf.pred
#> 1          FALSE           FALSE             FALSE              FALSE
#>   vss.md.inf.obs vss.md.inf.pred vss.ivmd.inf.obs vss.ivmd.inf.pred
#> 1          FALSE           FALSE            FALSE             FALSE
#>   cav.int.inf.obs cav.int.inf.pred cav.ivint.inf.obs cav.ivint.inf.pred
#> 1           FALSE            FALSE             FALSE              FALSE
#>   ratio.aucinf.obs ratio.aucinf.pred thalf.eff.inf.obs thalf.eff.inf.pred
#> 1            FALSE             FALSE             FALSE              FALSE
#>   thalf.eff.int.inf.obs thalf.eff.int.inf.pred thalf.eff.iv.inf.obs
#> 1                 FALSE                  FALSE                FALSE
#>   thalf.eff.iv.inf.pred thalf.eff.ivint.inf.obs thalf.eff.ivint.inf.pred
#> 1                 FALSE                   FALSE                    FALSE
#>   kel.inf.obs kel.inf.pred kel.int.inf.obs kel.int.inf.pred kel.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   kel.iv.inf.pred kel.ivint.inf.obs kel.ivint.inf.pred auclast.dn aucall.dn
#> 1           FALSE             FALSE              FALSE      FALSE     FALSE
#>   aucinf.obs.dn aucinf.pred.dn aumclast.dn aumcall.dn aumcinf.obs.dn
#> 1         FALSE          FALSE       FALSE      FALSE          FALSE
#>   aumcinf.pred.dn cmax.dn cmin.dn clast.obs.dn clast.pred.dn cav.last.dn
#> 1           FALSE   FALSE   FALSE        FALSE         FALSE       FALSE
#>   ctrough.dn ratio.aucall ratio.aucivint.last ratio.aucivint.all ratio.c0
#> 1      FALSE        FALSE               FALSE              FALSE    FALSE
#>   ratio.cmin ratio.clast.obs ratio.cav.last ratio.cav.all ratio.cav.int.last
#> 1      FALSE           FALSE          FALSE         FALSE              FALSE
#>   ratio.cav.int.all ratio.cav.ivint.last ratio.cav.ivint.all ratio.ctrough
#> 1             FALSE                FALSE               FALSE         FALSE
#>   ratio.cstart ratio.ceoi ratio.aucabove.predose.all ratio.aucabove.trough.all
#> 1        FALSE      FALSE                      FALSE                     FALSE
#>   ratio.ae ratio.aucivlast ratio.aucivall ratio.cav.iv.last ratio.cav.iv.all
#> 1    FALSE           FALSE          FALSE             FALSE            FALSE
#>   ratio.aucint.inf.obs ratio.aucint.inf.pred ratio.aucivint.inf.obs
#> 1                FALSE                 FALSE                  FALSE
#>   ratio.aucivint.inf.pred ratio.aucivinf.obs ratio.aucivinf.pred
#> 1                   FALSE              FALSE               FALSE
#>   ratio.cav.int.inf.obs ratio.cav.int.inf.pred ratio.cav.ivint.inf.obs
#> 1                 FALSE                  FALSE                   FALSE
#>   ratio.cav.ivint.inf.pred mr.auclast mr.aucall mr.aucint.last mr.aucint.all
#> 1                    FALSE      FALSE     FALSE          FALSE         FALSE
#>   mr.aucivint.last mr.aucivint.all mr.c0 mr.cmax mr.cmin mr.clast.obs
#> 1            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#>   mr.cav.last mr.cav.all mr.cav.int.last mr.cav.int.all mr.cav.ivint.last
#> 1       FALSE      FALSE           FALSE          FALSE             FALSE
#>   mr.cav.ivint.all mr.ctrough mr.cstart mr.ceoi mr.aucabove.predose.all
#> 1            FALSE      FALSE     FALSE   FALSE                   FALSE
#>   mr.aucabove.trough.all mr.ae mr.aucivlast mr.aucivall mr.cav.iv.last
#> 1                  FALSE FALSE        FALSE       FALSE          FALSE
#>   mr.cav.iv.all mr.aucinf.obs mr.aucinf.pred mr.aucint.inf.obs
#> 1         FALSE         FALSE          FALSE             FALSE
#>   mr.aucint.inf.pred mr.aucivint.inf.obs mr.aucivint.inf.pred mr.aucivinf.obs
#> 1              FALSE               FALSE                FALSE           FALSE
#>   mr.aucivinf.pred mr.cav.int.inf.obs mr.cav.int.inf.pred mr.cav.ivint.inf.obs
#> 1            FALSE              FALSE               FALSE                FALSE
#>   mr.cav.ivint.inf.pred adj_tobit_residual aucint.all.dose aucint.inf.obs.dose
#> 1                 FALSE              FALSE           FALSE               FALSE
#>   aucint.inf.pred.dose aucint.last.dose aucivpbextall aucivpbextinf.obs
#> 1                FALSE            FALSE         FALSE             FALSE
#>   aucivpbextinf.pred aucivpbextint.all aucivpbextint.last aucivpbextlast
#> 1              FALSE             FALSE              FALSE          FALSE
#>   aucpext.obs aucpext.pred aumcint.all.dose aumcint.inf.obs.dose
#> 1       FALSE        FALSE            FALSE                FALSE
#>   aumcint.inf.pred.dose aumcint.last.dose   cav cav.dn cl.iv.obs cl.iv.pred
#> 1                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#>   cl.obs cl.pred clr.obs clr.pred count_conc count_conc_measured f.int.obs
#> 1  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#>   f.int.pred f.obs f.pred kel.iv.obs kel.iv.pred kel.obs kel.pred
#> 1      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#>   lambda.z.n.points_blq mrt.iv.obs mrt.iv.pred mrt.ivmd.obs mrt.ivmd.pred
#> 1                 FALSE      FALSE       FALSE        FALSE         FALSE
#>   mrt.md.obs mrt.md.pred mrt.obs mrt.pred thalf.eff.iv.obs thalf.eff.iv.pred
#> 1      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#>   thalf.eff.obs thalf.eff.pred time_above tobit_residual vss.iv.obs vss.iv.pred
#> 1         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#>   vss.ivmd.obs vss.ivmd.pred vss.md.obs vss.md.pred vss.obs vss.pred vz.iv.obs
#> 1        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#>   vz.iv.pred vz.obs vz.pred              impute
#> 1      FALSE  FALSE   FALSE start_predose_conc0

# At steady state, with the fluctuation parameters added
pknca_interval_table(
  144, 168,
  dosing = "steady_state", route = "extravascular",
  include = "fluctuation"
)
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1   144 168   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0 cmax  cmin tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE TRUE FALSE TRUE FALSE
#>   tlast tfirst clast.obs cl.last cl.all cl.int.last cl.int.all cl.ivint.last
#> 1 FALSE  FALSE     FALSE   FALSE  FALSE       FALSE      FALSE         FALSE
#>   cl.ivint.all mrt.last mrt.all mrt.int.last mrt.int.all mrt.ivint.last
#> 1        FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   mrt.ivint.all vss.last vss.all vss.int.last vss.int.all vss.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   vss.ivint.all cav.last cav.all cav.int.last cav.int.all cav.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   cav.ivint.all ctrough cstart  ptr  tlag deg.fluc swing  ceoi
#> 1         FALSE    TRUE  FALSE TRUE FALSE     TRUE  TRUE FALSE
#>   aucabove.predose.all aucabove.trough.all count.conc count.conc.measured
#> 1                FALSE               FALSE       TRUE               FALSE
#>   totdose volpk    ae clr.last clr.int.inf.pred clr.int.inf.obs clr.int.all
#> 1   FALSE FALSE FALSE    FALSE            FALSE           FALSE       FALSE
#>   clr.int.last clr.all clr.inf.obs clr.inf.pred    fe ertlst ermax ertmax erint
#> 1        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#>   erlst ratio.cmax ratio.auclast ratio.aucint.last ratio.aucint.all
#> 1 FALSE      FALSE         FALSE             FALSE            FALSE
#>   sparse_auclast sparse_auc_se sparse_auc_df sparse_aumclast sparse_aumc_se
#> 1          FALSE         FALSE         FALSE           FALSE          FALSE
#>   sparse_aumc_df time.above aucivlast aucivlast_se aucivlast_df aucivall
#> 1          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#>   aucivall_se aucivall_df aucivpbext.last aucivpbext.all aumcivlast
#> 1       FALSE       FALSE           FALSE          FALSE      FALSE
#>   aumcivlast_se aumcivlast_df aumcivall aumcivall_se aumcivall_df half.life
#> 1         FALSE         FALSE     FALSE        FALSE        FALSE      TRUE
#>   r.squared adj.r.squared lambda.z.corrxy lambda.z lambda.z.time.first
#> 1     FALSE         FALSE           FALSE    FALSE               FALSE
#>   lambda.z.time.last lambda.z.n.points clast.pred span.ratio tobit.residual
#> 1              FALSE             FALSE      FALSE      FALSE          FALSE
#>   adj.tobit.residual lambda.z.n.points.blq thalf.eff.last thalf.eff.all
#> 1              FALSE                 FALSE          FALSE         FALSE
#>   thalf.eff.int.last thalf.eff.int.all thalf.eff.ivint.last thalf.eff.ivint.all
#> 1              FALSE             FALSE                FALSE               FALSE
#>   kel.last kel.all kel.int.last kel.int.all kel.ivint.last kel.ivint.all
#> 1    FALSE   FALSE        FALSE       FALSE          FALSE         FALSE
#>   cl.iv.last cl.iv.all cl.sparse.last f.last f.all f.int.last f.int.all
#> 1      FALSE     FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#>   mrt.iv.last mrt.iv.all mrt.sparse.last vz.last vz.all vz.int.last vz.int.all
#> 1       FALSE      FALSE           FALSE   FALSE  FALSE       FALSE      FALSE
#>   vz.iv.last vz.iv.all vz.ivint.last vz.ivint.all vz.sparse.last vss.iv.last
#> 1      FALSE     FALSE         FALSE        FALSE          FALSE       FALSE
#>   vss.iv.all vss.sparse.last cav.iv.last cav.iv.all aucinf.obs aucinf.obs_se
#> 1      FALSE           FALSE       FALSE      FALSE      FALSE         FALSE
#>   aucinf.obs_df aucinf.pred aumcinf.obs aumcinf.obs_se aumcinf.obs_df
#> 1         FALSE       FALSE       FALSE          FALSE          FALSE
#>   aumcinf.pred aucint.inf.obs aucint.inf.pred aumcint.inf.obs aumcint.inf.pred
#> 1        FALSE           TRUE           FALSE           FALSE            FALSE
#>   aucivint.inf.obs aucivint.inf.pred aucivinf.obs aucivinf.obs_se
#> 1            FALSE             FALSE        FALSE           FALSE
#>   aucivinf.obs_df aucivinf.pred aucivpbext.inf.obs aucivpbext.inf.pred
#> 1           FALSE         FALSE              FALSE               FALSE
#>   aumcivint.inf.pred aumcivint.inf.obs aumcivinf.obs aumcivinf.obs_se
#> 1              FALSE             FALSE         FALSE            FALSE
#>   aumcivinf.obs_df aumcivinf.pred thalf.eff.iv.last thalf.eff.iv.all
#> 1            FALSE          FALSE             FALSE            FALSE
#>   aucpext.inf.obs aucpext.inf.pred aucivpext.inf.obs aucivpext.inf.pred
#> 1           FALSE            FALSE             FALSE              FALSE
#>   kel.iv.last kel.iv.all kel.sparse.last cl.inf.obs cl.inf.pred cl.int.inf.obs
#> 1       FALSE      FALSE           FALSE      FALSE       FALSE           TRUE
#>   cl.int.inf.pred cl.iv.inf.obs cl.iv.inf.pred cl.ivint.inf.obs
#> 1           FALSE         FALSE          FALSE            FALSE
#>   cl.ivint.inf.pred f.inf.obs f.inf.pred f.int.inf.obs f.int.inf.pred
#> 1             FALSE     FALSE      FALSE         FALSE          FALSE
#>   mrt.inf.obs mrt.inf.pred mrt.int.inf.obs mrt.int.inf.pred mrt.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   mrt.iv.inf.pred mrt.ivint.inf.obs mrt.ivint.inf.pred mrt.md.inf.obs
#> 1           FALSE             FALSE              FALSE          FALSE
#>   mrt.md.inf.pred mrt.ivmd.inf.obs mrt.ivmd.inf.pred vz.inf.obs vz.inf.pred
#> 1           FALSE            FALSE             FALSE      FALSE       FALSE
#>   vz.int.inf.obs vz.int.inf.pred vz.iv.inf.obs vz.iv.inf.pred vz.ivint.inf.obs
#> 1          FALSE           FALSE         FALSE          FALSE            FALSE
#>   vz.ivint.inf.pred vss.inf.obs vss.inf.pred vss.int.inf.obs vss.int.inf.pred
#> 1             FALSE       FALSE        FALSE           FALSE            FALSE
#>   vss.iv.inf.obs vss.iv.inf.pred vss.ivint.inf.obs vss.ivint.inf.pred
#> 1          FALSE           FALSE             FALSE              FALSE
#>   vss.md.inf.obs vss.md.inf.pred vss.ivmd.inf.obs vss.ivmd.inf.pred
#> 1          FALSE           FALSE            FALSE             FALSE
#>   cav.int.inf.obs cav.int.inf.pred cav.ivint.inf.obs cav.ivint.inf.pred
#> 1           FALSE            FALSE             FALSE              FALSE
#>   ratio.aucinf.obs ratio.aucinf.pred thalf.eff.inf.obs thalf.eff.inf.pred
#> 1            FALSE             FALSE             FALSE              FALSE
#>   thalf.eff.int.inf.obs thalf.eff.int.inf.pred thalf.eff.iv.inf.obs
#> 1                 FALSE                  FALSE                FALSE
#>   thalf.eff.iv.inf.pred thalf.eff.ivint.inf.obs thalf.eff.ivint.inf.pred
#> 1                 FALSE                   FALSE                    FALSE
#>   kel.inf.obs kel.inf.pred kel.int.inf.obs kel.int.inf.pred kel.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   kel.iv.inf.pred kel.ivint.inf.obs kel.ivint.inf.pred auclast.dn aucall.dn
#> 1           FALSE             FALSE              FALSE      FALSE     FALSE
#>   aucinf.obs.dn aucinf.pred.dn aumclast.dn aumcall.dn aumcinf.obs.dn
#> 1         FALSE          FALSE       FALSE      FALSE          FALSE
#>   aumcinf.pred.dn cmax.dn cmin.dn clast.obs.dn clast.pred.dn cav.last.dn
#> 1           FALSE   FALSE   FALSE        FALSE         FALSE       FALSE
#>   ctrough.dn ratio.aucall ratio.aucivint.last ratio.aucivint.all ratio.c0
#> 1      FALSE        FALSE               FALSE              FALSE    FALSE
#>   ratio.cmin ratio.clast.obs ratio.cav.last ratio.cav.all ratio.cav.int.last
#> 1      FALSE           FALSE          FALSE         FALSE              FALSE
#>   ratio.cav.int.all ratio.cav.ivint.last ratio.cav.ivint.all ratio.ctrough
#> 1             FALSE                FALSE               FALSE         FALSE
#>   ratio.cstart ratio.ceoi ratio.aucabove.predose.all ratio.aucabove.trough.all
#> 1        FALSE      FALSE                      FALSE                     FALSE
#>   ratio.ae ratio.aucivlast ratio.aucivall ratio.cav.iv.last ratio.cav.iv.all
#> 1    FALSE           FALSE          FALSE             FALSE            FALSE
#>   ratio.aucint.inf.obs ratio.aucint.inf.pred ratio.aucivint.inf.obs
#> 1                FALSE                 FALSE                  FALSE
#>   ratio.aucivint.inf.pred ratio.aucivinf.obs ratio.aucivinf.pred
#> 1                   FALSE              FALSE               FALSE
#>   ratio.cav.int.inf.obs ratio.cav.int.inf.pred ratio.cav.ivint.inf.obs
#> 1                 FALSE                  FALSE                   FALSE
#>   ratio.cav.ivint.inf.pred mr.auclast mr.aucall mr.aucint.last mr.aucint.all
#> 1                    FALSE      FALSE     FALSE          FALSE         FALSE
#>   mr.aucivint.last mr.aucivint.all mr.c0 mr.cmax mr.cmin mr.clast.obs
#> 1            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#>   mr.cav.last mr.cav.all mr.cav.int.last mr.cav.int.all mr.cav.ivint.last
#> 1       FALSE      FALSE           FALSE          FALSE             FALSE
#>   mr.cav.ivint.all mr.ctrough mr.cstart mr.ceoi mr.aucabove.predose.all
#> 1            FALSE      FALSE     FALSE   FALSE                   FALSE
#>   mr.aucabove.trough.all mr.ae mr.aucivlast mr.aucivall mr.cav.iv.last
#> 1                  FALSE FALSE        FALSE       FALSE          FALSE
#>   mr.cav.iv.all mr.aucinf.obs mr.aucinf.pred mr.aucint.inf.obs
#> 1         FALSE         FALSE          FALSE             FALSE
#>   mr.aucint.inf.pred mr.aucivint.inf.obs mr.aucivint.inf.pred mr.aucivinf.obs
#> 1              FALSE               FALSE                FALSE           FALSE
#>   mr.aucivinf.pred mr.cav.int.inf.obs mr.cav.int.inf.pred mr.cav.ivint.inf.obs
#> 1            FALSE              FALSE               FALSE                FALSE
#>   mr.cav.ivint.inf.pred adj_tobit_residual aucint.all.dose aucint.inf.obs.dose
#> 1                 FALSE              FALSE           FALSE               FALSE
#>   aucint.inf.pred.dose aucint.last.dose aucivpbextall aucivpbextinf.obs
#> 1                FALSE            FALSE         FALSE             FALSE
#>   aucivpbextinf.pred aucivpbextint.all aucivpbextint.last aucivpbextlast
#> 1              FALSE             FALSE              FALSE          FALSE
#>   aucpext.obs aucpext.pred aumcint.all.dose aumcint.inf.obs.dose
#> 1       FALSE        FALSE            FALSE                FALSE
#>   aumcint.inf.pred.dose aumcint.last.dose   cav cav.dn cl.iv.obs cl.iv.pred
#> 1                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#>   cl.obs cl.pred clr.obs clr.pred count_conc count_conc_measured f.int.obs
#> 1  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#>   f.int.pred f.obs f.pred kel.iv.obs kel.iv.pred kel.obs kel.pred
#> 1      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#>   lambda.z.n.points_blq mrt.iv.obs mrt.iv.pred mrt.ivmd.obs mrt.ivmd.pred
#> 1                 FALSE      FALSE       FALSE        FALSE         FALSE
#>   mrt.md.obs mrt.md.pred mrt.obs mrt.pred thalf.eff.iv.obs thalf.eff.iv.pred
#> 1      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#>   thalf.eff.obs thalf.eff.pred time_above tobit_residual vss.iv.obs vss.iv.pred
#> 1         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#>   vss.ivmd.obs vss.ivmd.pred vss.md.obs vss.md.pred vss.obs vss.pred vz.iv.obs
#> 1        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#>   vz.iv.pred vz.obs vz.pred        impute
#> 1      FALSE  FALSE   FALSE start_predose

# A urine collection
pknca_interval_table(0, 24, dosing = "single", route = "extravascular",
                     sample_type = "interval")
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1     0  24   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0  cmax  cmin  tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#>   tlast tfirst clast.obs cl.last cl.all cl.int.last cl.int.all cl.ivint.last
#> 1 FALSE  FALSE     FALSE   FALSE  FALSE       FALSE      FALSE         FALSE
#>   cl.ivint.all mrt.last mrt.all mrt.int.last mrt.int.all mrt.ivint.last
#> 1        FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   mrt.ivint.all vss.last vss.all vss.int.last vss.int.all vss.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   vss.ivint.all cav.last cav.all cav.int.last cav.int.all cav.ivint.last
#> 1         FALSE    FALSE   FALSE        FALSE       FALSE          FALSE
#>   cav.ivint.all ctrough cstart   ptr  tlag deg.fluc swing  ceoi
#> 1         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#>   aucabove.predose.all aucabove.trough.all count.conc count.conc.measured
#> 1                FALSE               FALSE      FALSE               FALSE
#>   totdose volpk   ae clr.last clr.int.inf.pred clr.int.inf.obs clr.int.all
#> 1   FALSE  TRUE TRUE    FALSE            FALSE           FALSE       FALSE
#>   clr.int.last clr.all clr.inf.obs clr.inf.pred   fe ertlst ermax ertmax erint
#> 1        FALSE   FALSE       FALSE        FALSE TRUE  FALSE FALSE  FALSE FALSE
#>   erlst ratio.cmax ratio.auclast ratio.aucint.last ratio.aucint.all
#> 1 FALSE      FALSE         FALSE             FALSE            FALSE
#>   sparse_auclast sparse_auc_se sparse_auc_df sparse_aumclast sparse_aumc_se
#> 1          FALSE         FALSE         FALSE           FALSE          FALSE
#>   sparse_aumc_df time.above aucivlast aucivlast_se aucivlast_df aucivall
#> 1          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#>   aucivall_se aucivall_df aucivpbext.last aucivpbext.all aumcivlast
#> 1       FALSE       FALSE           FALSE          FALSE      FALSE
#>   aumcivlast_se aumcivlast_df aumcivall aumcivall_se aumcivall_df half.life
#> 1         FALSE         FALSE     FALSE        FALSE        FALSE     FALSE
#>   r.squared adj.r.squared lambda.z.corrxy lambda.z lambda.z.time.first
#> 1     FALSE         FALSE           FALSE    FALSE               FALSE
#>   lambda.z.time.last lambda.z.n.points clast.pred span.ratio tobit.residual
#> 1              FALSE             FALSE      FALSE      FALSE          FALSE
#>   adj.tobit.residual lambda.z.n.points.blq thalf.eff.last thalf.eff.all
#> 1              FALSE                 FALSE          FALSE         FALSE
#>   thalf.eff.int.last thalf.eff.int.all thalf.eff.ivint.last thalf.eff.ivint.all
#> 1              FALSE             FALSE                FALSE               FALSE
#>   kel.last kel.all kel.int.last kel.int.all kel.ivint.last kel.ivint.all
#> 1    FALSE   FALSE        FALSE       FALSE          FALSE         FALSE
#>   cl.iv.last cl.iv.all cl.sparse.last f.last f.all f.int.last f.int.all
#> 1      FALSE     FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#>   mrt.iv.last mrt.iv.all mrt.sparse.last vz.last vz.all vz.int.last vz.int.all
#> 1       FALSE      FALSE           FALSE   FALSE  FALSE       FALSE      FALSE
#>   vz.iv.last vz.iv.all vz.ivint.last vz.ivint.all vz.sparse.last vss.iv.last
#> 1      FALSE     FALSE         FALSE        FALSE          FALSE       FALSE
#>   vss.iv.all vss.sparse.last cav.iv.last cav.iv.all aucinf.obs aucinf.obs_se
#> 1      FALSE           FALSE       FALSE      FALSE      FALSE         FALSE
#>   aucinf.obs_df aucinf.pred aumcinf.obs aumcinf.obs_se aumcinf.obs_df
#> 1         FALSE       FALSE       FALSE          FALSE          FALSE
#>   aumcinf.pred aucint.inf.obs aucint.inf.pred aumcint.inf.obs aumcint.inf.pred
#> 1        FALSE          FALSE           FALSE           FALSE            FALSE
#>   aucivint.inf.obs aucivint.inf.pred aucivinf.obs aucivinf.obs_se
#> 1            FALSE             FALSE        FALSE           FALSE
#>   aucivinf.obs_df aucivinf.pred aucivpbext.inf.obs aucivpbext.inf.pred
#> 1           FALSE         FALSE              FALSE               FALSE
#>   aumcivint.inf.pred aumcivint.inf.obs aumcivinf.obs aumcivinf.obs_se
#> 1              FALSE             FALSE         FALSE            FALSE
#>   aumcivinf.obs_df aumcivinf.pred thalf.eff.iv.last thalf.eff.iv.all
#> 1            FALSE          FALSE             FALSE            FALSE
#>   aucpext.inf.obs aucpext.inf.pred aucivpext.inf.obs aucivpext.inf.pred
#> 1           FALSE            FALSE             FALSE              FALSE
#>   kel.iv.last kel.iv.all kel.sparse.last cl.inf.obs cl.inf.pred cl.int.inf.obs
#> 1       FALSE      FALSE           FALSE      FALSE       FALSE          FALSE
#>   cl.int.inf.pred cl.iv.inf.obs cl.iv.inf.pred cl.ivint.inf.obs
#> 1           FALSE         FALSE          FALSE            FALSE
#>   cl.ivint.inf.pred f.inf.obs f.inf.pred f.int.inf.obs f.int.inf.pred
#> 1             FALSE     FALSE      FALSE         FALSE          FALSE
#>   mrt.inf.obs mrt.inf.pred mrt.int.inf.obs mrt.int.inf.pred mrt.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   mrt.iv.inf.pred mrt.ivint.inf.obs mrt.ivint.inf.pred mrt.md.inf.obs
#> 1           FALSE             FALSE              FALSE          FALSE
#>   mrt.md.inf.pred mrt.ivmd.inf.obs mrt.ivmd.inf.pred vz.inf.obs vz.inf.pred
#> 1           FALSE            FALSE             FALSE      FALSE       FALSE
#>   vz.int.inf.obs vz.int.inf.pred vz.iv.inf.obs vz.iv.inf.pred vz.ivint.inf.obs
#> 1          FALSE           FALSE         FALSE          FALSE            FALSE
#>   vz.ivint.inf.pred vss.inf.obs vss.inf.pred vss.int.inf.obs vss.int.inf.pred
#> 1             FALSE       FALSE        FALSE           FALSE            FALSE
#>   vss.iv.inf.obs vss.iv.inf.pred vss.ivint.inf.obs vss.ivint.inf.pred
#> 1          FALSE           FALSE             FALSE              FALSE
#>   vss.md.inf.obs vss.md.inf.pred vss.ivmd.inf.obs vss.ivmd.inf.pred
#> 1          FALSE           FALSE            FALSE             FALSE
#>   cav.int.inf.obs cav.int.inf.pred cav.ivint.inf.obs cav.ivint.inf.pred
#> 1           FALSE            FALSE             FALSE              FALSE
#>   ratio.aucinf.obs ratio.aucinf.pred thalf.eff.inf.obs thalf.eff.inf.pred
#> 1            FALSE             FALSE             FALSE              FALSE
#>   thalf.eff.int.inf.obs thalf.eff.int.inf.pred thalf.eff.iv.inf.obs
#> 1                 FALSE                  FALSE                FALSE
#>   thalf.eff.iv.inf.pred thalf.eff.ivint.inf.obs thalf.eff.ivint.inf.pred
#> 1                 FALSE                   FALSE                    FALSE
#>   kel.inf.obs kel.inf.pred kel.int.inf.obs kel.int.inf.pred kel.iv.inf.obs
#> 1       FALSE        FALSE           FALSE            FALSE          FALSE
#>   kel.iv.inf.pred kel.ivint.inf.obs kel.ivint.inf.pred auclast.dn aucall.dn
#> 1           FALSE             FALSE              FALSE      FALSE     FALSE
#>   aucinf.obs.dn aucinf.pred.dn aumclast.dn aumcall.dn aumcinf.obs.dn
#> 1         FALSE          FALSE       FALSE      FALSE          FALSE
#>   aumcinf.pred.dn cmax.dn cmin.dn clast.obs.dn clast.pred.dn cav.last.dn
#> 1           FALSE   FALSE   FALSE        FALSE         FALSE       FALSE
#>   ctrough.dn ratio.aucall ratio.aucivint.last ratio.aucivint.all ratio.c0
#> 1      FALSE        FALSE               FALSE              FALSE    FALSE
#>   ratio.cmin ratio.clast.obs ratio.cav.last ratio.cav.all ratio.cav.int.last
#> 1      FALSE           FALSE          FALSE         FALSE              FALSE
#>   ratio.cav.int.all ratio.cav.ivint.last ratio.cav.ivint.all ratio.ctrough
#> 1             FALSE                FALSE               FALSE         FALSE
#>   ratio.cstart ratio.ceoi ratio.aucabove.predose.all ratio.aucabove.trough.all
#> 1        FALSE      FALSE                      FALSE                     FALSE
#>   ratio.ae ratio.aucivlast ratio.aucivall ratio.cav.iv.last ratio.cav.iv.all
#> 1    FALSE           FALSE          FALSE             FALSE            FALSE
#>   ratio.aucint.inf.obs ratio.aucint.inf.pred ratio.aucivint.inf.obs
#> 1                FALSE                 FALSE                  FALSE
#>   ratio.aucivint.inf.pred ratio.aucivinf.obs ratio.aucivinf.pred
#> 1                   FALSE              FALSE               FALSE
#>   ratio.cav.int.inf.obs ratio.cav.int.inf.pred ratio.cav.ivint.inf.obs
#> 1                 FALSE                  FALSE                   FALSE
#>   ratio.cav.ivint.inf.pred mr.auclast mr.aucall mr.aucint.last mr.aucint.all
#> 1                    FALSE      FALSE     FALSE          FALSE         FALSE
#>   mr.aucivint.last mr.aucivint.all mr.c0 mr.cmax mr.cmin mr.clast.obs
#> 1            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#>   mr.cav.last mr.cav.all mr.cav.int.last mr.cav.int.all mr.cav.ivint.last
#> 1       FALSE      FALSE           FALSE          FALSE             FALSE
#>   mr.cav.ivint.all mr.ctrough mr.cstart mr.ceoi mr.aucabove.predose.all
#> 1            FALSE      FALSE     FALSE   FALSE                   FALSE
#>   mr.aucabove.trough.all mr.ae mr.aucivlast mr.aucivall mr.cav.iv.last
#> 1                  FALSE FALSE        FALSE       FALSE          FALSE
#>   mr.cav.iv.all mr.aucinf.obs mr.aucinf.pred mr.aucint.inf.obs
#> 1         FALSE         FALSE          FALSE             FALSE
#>   mr.aucint.inf.pred mr.aucivint.inf.obs mr.aucivint.inf.pred mr.aucivinf.obs
#> 1              FALSE               FALSE                FALSE           FALSE
#>   mr.aucivinf.pred mr.cav.int.inf.obs mr.cav.int.inf.pred mr.cav.ivint.inf.obs
#> 1            FALSE              FALSE               FALSE                FALSE
#>   mr.cav.ivint.inf.pred adj_tobit_residual aucint.all.dose aucint.inf.obs.dose
#> 1                 FALSE              FALSE           FALSE               FALSE
#>   aucint.inf.pred.dose aucint.last.dose aucivpbextall aucivpbextinf.obs
#> 1                FALSE            FALSE         FALSE             FALSE
#>   aucivpbextinf.pred aucivpbextint.all aucivpbextint.last aucivpbextlast
#> 1              FALSE             FALSE              FALSE          FALSE
#>   aucpext.obs aucpext.pred aumcint.all.dose aumcint.inf.obs.dose
#> 1       FALSE        FALSE            FALSE                FALSE
#>   aumcint.inf.pred.dose aumcint.last.dose   cav cav.dn cl.iv.obs cl.iv.pred
#> 1                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#>   cl.obs cl.pred clr.obs clr.pred count_conc count_conc_measured f.int.obs
#> 1  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#>   f.int.pred f.obs f.pred kel.iv.obs kel.iv.pred kel.obs kel.pred
#> 1      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#>   lambda.z.n.points_blq mrt.iv.obs mrt.iv.pred mrt.ivmd.obs mrt.ivmd.pred
#> 1                 FALSE      FALSE       FALSE        FALSE         FALSE
#>   mrt.md.obs mrt.md.pred mrt.obs mrt.pred thalf.eff.iv.obs thalf.eff.iv.pred
#> 1      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#>   thalf.eff.obs thalf.eff.pred time_above tobit_residual vss.iv.obs vss.iv.pred
#> 1         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#>   vss.ivmd.obs vss.ivmd.pred vss.md.obs vss.md.pred vss.obs vss.pred vz.iv.obs
#> 1        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#>   vz.iv.pred vz.obs vz.pred
#> 1      FALSE  FALSE   FALSE
```
