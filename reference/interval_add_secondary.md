# Link a secondary parameter to the interval it is calculated against

A secondary parameter needs a result from a second profile: renal
clearance divides an amount excreted in urine by a plasma AUC, an
accumulation ratio compares one dosing interval with another, and a
metabolite ratio compares two analytes. This adds the request and the
linkage columns (`interval_id` on the reference interval and
`<param>_ref` on the intervals calculating the parameter) that
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reads.

## Usage

``` r
interval_add_secondary(
  data,
  param,
  reference = NULL,
  target_groups = NULL,
  ref_id = NULL,
  ref_vary = NULL,
  ...
)
```

## Arguments

- data:

  A `PKNCAdata` object or a data.frame of intervals.

- param:

  The name of one secondary NCA parameter (see
  [`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md)
  for which parameters are secondary).

- reference:

  A data.frame describing the reference interval: its columns are
  `start`, `end`, and/or group columns of the intervals, every column
  must match (and) for at least one of its rows (or). A named list is
  accepted and coerced. When no interval matches, one is created and the
  creation is reported with a `pknca_message_secondary_created_interval`
  message. `NULL` (the default) takes the `group_ref` given to
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
  (resolved for `param` when it is parameter-specific), or derives the
  reference from the data (see Details).

- target_groups:

  A data.frame of group values restricting the parameter request to
  matching intervals, with the same matching rules as `reference`.
  `NULL` (the default) requests it on every interval that is not a
  reference interval.

- ref_id:

  The `interval_id` to give the reference interval. The default of
  `NULL` keeps an identifier the reference rows already have and
  otherwise generates one matching the class of the `interval_id`
  column. A `ref_id` that differs from the identifier the reference rows
  already have renames that interval, which is an error when another
  interval points at the old identifier or already has `ref_id`.
  Reference rows that already carry more than one `interval_id` are an
  error (`pknca_error_secondary_ref_ambiguous_spec`) when `ref_id` is
  given, as it cannot name more than one interval.

- ref_vary:

  The group columns in which the reference may differ from the interval
  calculating `param`, such as `"period"` in a crossover (see "Group
  columns that may differ"). They are written into the
  `<param>_ref_vary` column of the linked intervals, so the names may
  not contain spaces or commas (per-link declarations need group column
  names without spaces or commas; give such a column to
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
  instead). The default of `NULL` writes nothing, so the `ref_vary`
  given to
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
  applies, and `character(0)` declares that no column may differ
  (overriding that default).

- ...:

  Not used; giving any argument here is an error
  (`pknca_error_unknown_argument`).

## Value

The input with the parameter requested and the linkage columns set,
after
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md).

## Details

The reference interval gains whatever the linked calculation reads from
it (the plasma AUC for a renal clearance, for example) without being
announced, as calculating any dependency is.

An interval that already names a different reference for `param` is left
alone with a `pknca_warning_secondary_ref_exists` warning, so that the
helper never silently re-points an analysis.

With `reference = NULL` the reference is derived from the data, which
needs a `PKNCAdata` object (a bare intervals data.frame carries no
concentrations to derive it from). The `group_ref` given to
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
is used when it is set. Otherwise the derivation applies where the
parameter is measured on an interval collection while everything it
references is a spot sample (renal clearance) and the concentration data
declare a collection `volume`: each interval takes the profile with no
collection volume that differs from its own in the fewest group columns.
This is the same derivation
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
makes on its own, written out into the returned intervals instead of
being ephemeral. Anything the derivation cannot resolve is an error here
(`pknca_error_secondary_needs_ref`) rather than the `NA` result the
automatic path gives, so narrow the request with `target_groups` when
some intervals are not meant to calculate `param`.

When the parameter pairs an interval collection with spot-sample
references (renal clearance: an amount excreted against a plasma AUC)
and the reference interval is created by the `PKNCAdata` method, the
created interval spans the collections whole: a collection that begins
inside the interval contributes its full amount (see
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)), so
a collection running past the interval's `end` extends the created
reference's `end` to `time + duration` of the latest collection. An
explicit `end` in `reference` overrides the extension, and the
data.frame method (which has no concentration data) copies the test
interval's times unchanged.

## Group columns that may differ

A reference is matched on the requesting group's own values in every
group column except the ones the reference interval names: with groups
`treatment+subject` and `reference = data.frame(treatment = "iv")`, each
subject's oral profile uses that subject's IV profile. When the
concentration data are also grouped by a column that the reference
treatment does not share, such as the period of a crossover, the IV
profile is in a different period than the oral one and is not found
(`pknca_error_secondary_ref_value_missing`).

`ref_vary` names such columns. The reference is then matched on every
other group column and on the reference interval's own columns, and
takes whichever value of the varying columns has the reference
interval's results. Exactly one may: more than one (a replicate design
giving the reference twice) is an error
(`pknca_error_secondary_ref_vary_ambiguous`) naming the requesting group
and the candidates. A candidate counts when the reference interval has a
result row for it, even an `NA` one, so a replicate design with one
administration that could not be fitted is still ambiguous rather than
silently using the other. It is resolved by adding a group column that
tells them apart to the intervals and naming it in `reference`. A
varying column that the reference interval names is pinned by it. The
subject column cannot vary, as a reference is always the subject's own
profile.

The declaration is stored per link as column names separated by commas
in the `<param>_ref_vary` column of the intervals, so it can also be
written by hand. `NA` there takes the `ref_vary` of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
(which declares the varying columns once for every link of the data),
and `""` declares that no column varies. The result names the
reference's group in its `<group column>_ref` columns and in `PPANMETH`
(`"Reference interval: treatment=iv, period=1, 0-Inf"`).

## See also

[`interval_add_param()`](https://humanpred.github.io/pknca/reference/interval_add_param.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md),
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md),
[`get.parameter.deps()`](https://humanpred.github.io/pknca/reference/get.parameter.deps.md),
[`interval_add_impute()`](https://humanpred.github.io/pknca/reference/interval_add_impute.md),
[`interval_add_param()`](https://humanpred.github.io/pknca/reference/interval_add_param.md),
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
intervals <-
  data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 24,
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE)
  )
interval_add_secondary(
  intervals,
  param = "clr.last",
  reference = data.frame(PCSPEC = "plasma")
)
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1     0  24    TRUE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#> 2     0  24   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#> 2       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#> 2        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0  cmax  cmin  tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#> 2              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#>   tlast tfirst clast.obs cl.last cl.all cl.int.all cl.int.last cl.ivint.all
#> 1 FALSE  FALSE     FALSE   FALSE  FALSE      FALSE       FALSE        FALSE
#> 2 FALSE  FALSE     FALSE   FALSE  FALSE      FALSE       FALSE        FALSE
#>   cl.ivint.last mrt.last mrt.all mrt.int.all mrt.int.last mrt.ivint.all
#> 1         FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#> 2         FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#>   mrt.ivint.last vss.last vss.all vss.int.all vss.int.last vss.ivint.all
#> 1          FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#> 2          FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#>   vss.ivint.last cav.last cav.int.last cav.int.all cav.all cav.ivint.last
#> 1          FALSE    FALSE        FALSE       FALSE   FALSE          FALSE
#> 2          FALSE    FALSE        FALSE       FALSE   FALSE          FALSE
#>   cav.ivint.all ctrough cstart   ptr  tlag deg.fluc swing  ceoi
#> 1         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#> 2         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#>   aucabove.predose.all aucabove.trough.all count.conc count.conc.measured
#> 1                FALSE               FALSE      FALSE               FALSE
#> 2                FALSE               FALSE      FALSE               FALSE
#>   totdose volpk    ae clr.last clr.int.inf.pred clr.int.inf.obs clr.int.all
#> 1   FALSE FALSE FALSE    FALSE            FALSE           FALSE       FALSE
#> 2   FALSE FALSE  TRUE     TRUE            FALSE           FALSE       FALSE
#>   clr.int.last clr.all clr.inf.obs clr.inf.pred    fe ertlst ermax ertmax erint
#> 1        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#> 2        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#>   erlst ratio.cmax ratio.auclast ratio.aucint.last ratio.aucint.all
#> 1 FALSE      FALSE         FALSE             FALSE            FALSE
#> 2 FALSE      FALSE         FALSE             FALSE            FALSE
#>   sparse_auclast sparse_auc_se sparse_auc_df sparse_aumclast sparse_aumc_se
#> 1          FALSE         FALSE         FALSE           FALSE          FALSE
#> 2          FALSE         FALSE         FALSE           FALSE          FALSE
#>   sparse_aumc_df time.above aucivlast aucivlast_se aucivlast_df aucivall
#> 1          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#> 2          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#>   aucivall_se aucivall_df aucivpbext.last aucivpbext.all aumcivlast
#> 1       FALSE       FALSE           FALSE          FALSE      FALSE
#> 2       FALSE       FALSE           FALSE          FALSE      FALSE
#>   aumcivlast_se aumcivlast_df aumcivall aumcivall_se aumcivall_df half.life
#> 1         FALSE         FALSE     FALSE        FALSE        FALSE     FALSE
#> 2         FALSE         FALSE     FALSE        FALSE        FALSE     FALSE
#>   r.squared adj.r.squared lambda.z.corrxy lambda.z lambda.z.time.first
#> 1     FALSE         FALSE           FALSE    FALSE               FALSE
#> 2     FALSE         FALSE           FALSE    FALSE               FALSE
#>   lambda.z.time.last lambda.z.n.points clast.pred span.ratio tobit.residual
#> 1              FALSE             FALSE      FALSE      FALSE          FALSE
#> 2              FALSE             FALSE      FALSE      FALSE          FALSE
#>   adj.tobit.residual lambda.z.n.points.blq thalf.eff.last thalf.eff.int.all
#> 1              FALSE                 FALSE          FALSE             FALSE
#> 2              FALSE                 FALSE          FALSE             FALSE
#>   thalf.eff.int.last thalf.eff.all thalf.eff.ivint.all thalf.eff.ivint.last
#> 1              FALSE         FALSE               FALSE                FALSE
#> 2              FALSE         FALSE               FALSE                FALSE
#>   kel.last kel.all kel.int.all kel.int.last kel.ivint.all kel.ivint.last
#> 1    FALSE   FALSE       FALSE        FALSE         FALSE          FALSE
#> 2    FALSE   FALSE       FALSE        FALSE         FALSE          FALSE
#>   cl.iv.all cl.iv.last cl.sparse.last f.last f.all f.int.last f.int.all
#> 1     FALSE      FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#> 2     FALSE      FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#>   mrt.sparse.last mrt.iv.last mrt.iv.all vz.all vz.int.all vz.int.last
#> 1           FALSE       FALSE      FALSE  FALSE      FALSE       FALSE
#> 2           FALSE       FALSE      FALSE  FALSE      FALSE       FALSE
#>   vz.iv.all vz.iv.last vz.ivint.all vz.ivint.last vz.last vz.sparse.last
#> 1     FALSE      FALSE        FALSE         FALSE   FALSE          FALSE
#> 2     FALSE      FALSE        FALSE         FALSE   FALSE          FALSE
#>   vss.iv.last vss.iv.all vss.sparse.last cav.iv.last cav.iv.all aucinf.obs
#> 1       FALSE      FALSE           FALSE       FALSE      FALSE      FALSE
#> 2       FALSE      FALSE           FALSE       FALSE      FALSE      FALSE
#>   aucinf.obs_se aucinf.obs_df aucinf.pred aumcinf.obs aumcinf.obs_se
#> 1         FALSE         FALSE       FALSE       FALSE          FALSE
#> 2         FALSE         FALSE       FALSE       FALSE          FALSE
#>   aumcinf.obs_df aumcinf.pred aucint.inf.obs aucint.inf.pred aumcint.inf.obs
#> 1          FALSE        FALSE          FALSE           FALSE           FALSE
#> 2          FALSE        FALSE          FALSE           FALSE           FALSE
#>   aumcint.inf.pred aucivint.inf.obs aucivint.inf.pred aucivinf.obs
#> 1            FALSE            FALSE             FALSE        FALSE
#> 2            FALSE            FALSE             FALSE        FALSE
#>   aucivinf.obs_se aucivinf.obs_df aucivinf.pred aucivpbext.inf.obs
#> 1           FALSE           FALSE         FALSE              FALSE
#> 2           FALSE           FALSE         FALSE              FALSE
#>   aucivpbext.inf.pred aumcivint.inf.pred aumcivint.inf.obs aumcivinf.obs
#> 1               FALSE              FALSE             FALSE         FALSE
#> 2               FALSE              FALSE             FALSE         FALSE
#>   aumcivinf.obs_se aumcivinf.obs_df aumcivinf.pred thalf.eff.iv.last
#> 1            FALSE            FALSE          FALSE             FALSE
#> 2            FALSE            FALSE          FALSE             FALSE
#>   thalf.eff.iv.all aucpext.inf.obs aucpext.inf.pred aucivpext.inf.obs
#> 1            FALSE           FALSE            FALSE             FALSE
#> 2            FALSE           FALSE            FALSE             FALSE
#>   aucivpext.inf.pred kel.iv.last kel.iv.all kel.sparse.last cl.inf.obs
#> 1              FALSE       FALSE      FALSE           FALSE      FALSE
#> 2              FALSE       FALSE      FALSE           FALSE      FALSE
#>   cl.inf.pred cl.int.inf.obs cl.int.inf.pred cl.iv.inf.obs cl.iv.inf.pred
#> 1       FALSE          FALSE           FALSE         FALSE          FALSE
#> 2       FALSE          FALSE           FALSE         FALSE          FALSE
#>   cl.ivint.inf.pred cl.ivint.inf.obs f.inf.obs f.inf.pred f.int.inf.obs
#> 1             FALSE            FALSE     FALSE      FALSE         FALSE
#> 2             FALSE            FALSE     FALSE      FALSE         FALSE
#>   f.int.inf.pred mrt.inf.obs mrt.inf.pred mrt.int.inf.obs mrt.int.inf.pred
#> 1          FALSE       FALSE        FALSE           FALSE            FALSE
#> 2          FALSE       FALSE        FALSE           FALSE            FALSE
#>   mrt.iv.inf.obs mrt.iv.inf.pred mrt.ivint.inf.pred mrt.ivint.inf.obs
#> 1          FALSE           FALSE              FALSE             FALSE
#> 2          FALSE           FALSE              FALSE             FALSE
#>   mrt.md.inf.obs mrt.md.inf.pred mrt.ivmd.inf.obs mrt.ivmd.inf.pred vz.inf.obs
#> 1          FALSE           FALSE            FALSE             FALSE      FALSE
#> 2          FALSE           FALSE            FALSE             FALSE      FALSE
#>   vz.inf.pred vz.int.inf.obs vz.int.inf.pred vz.iv.inf.obs vz.iv.inf.pred
#> 1       FALSE          FALSE           FALSE         FALSE          FALSE
#> 2       FALSE          FALSE           FALSE         FALSE          FALSE
#>   vz.ivint.inf.pred vz.ivint.inf.obs vss.inf.obs vss.inf.pred vss.iv.inf.obs
#> 1             FALSE            FALSE       FALSE        FALSE          FALSE
#> 2             FALSE            FALSE       FALSE        FALSE          FALSE
#>   vss.iv.inf.pred vss.md.inf.obs vss.md.inf.pred vss.ivmd.inf.obs
#> 1           FALSE          FALSE           FALSE            FALSE
#> 2           FALSE          FALSE           FALSE            FALSE
#>   vss.ivmd.inf.pred vss.int.inf.obs vss.int.inf.pred vss.ivint.inf.pred
#> 1             FALSE           FALSE            FALSE              FALSE
#> 2             FALSE           FALSE            FALSE              FALSE
#>   vss.ivint.inf.obs cav.int.inf.obs cav.int.inf.pred cav.ivint.inf.obs
#> 1             FALSE           FALSE            FALSE             FALSE
#> 2             FALSE           FALSE            FALSE             FALSE
#>   cav.ivint.inf.pred ratio.aucinf.obs ratio.aucinf.pred thalf.eff.inf.obs
#> 1              FALSE            FALSE             FALSE             FALSE
#> 2              FALSE            FALSE             FALSE             FALSE
#>   thalf.eff.inf.pred thalf.eff.int.inf.pred thalf.eff.int.inf.obs
#> 1              FALSE                  FALSE                 FALSE
#> 2              FALSE                  FALSE                 FALSE
#>   thalf.eff.iv.inf.obs thalf.eff.iv.inf.pred thalf.eff.ivint.inf.pred
#> 1                FALSE                 FALSE                    FALSE
#> 2                FALSE                 FALSE                    FALSE
#>   thalf.eff.ivint.inf.obs kel.inf.obs kel.inf.pred kel.iv.inf.obs
#> 1                   FALSE       FALSE        FALSE          FALSE
#> 2                   FALSE       FALSE        FALSE          FALSE
#>   kel.iv.inf.pred kel.int.inf.obs kel.int.inf.pred kel.ivint.inf.pred
#> 1           FALSE           FALSE            FALSE              FALSE
#> 2           FALSE           FALSE            FALSE              FALSE
#>   kel.ivint.inf.obs auclast.dn aucall.dn aucinf.obs.dn aucinf.pred.dn
#> 1             FALSE      FALSE     FALSE         FALSE          FALSE
#> 2             FALSE      FALSE     FALSE         FALSE          FALSE
#>   aumclast.dn aumcall.dn aumcinf.obs.dn aumcinf.pred.dn cmax.dn cmin.dn
#> 1       FALSE      FALSE          FALSE           FALSE   FALSE   FALSE
#> 2       FALSE      FALSE          FALSE           FALSE   FALSE   FALSE
#>   clast.obs.dn clast.pred.dn cav.last.dn ctrough.dn ratio.aucall
#> 1        FALSE         FALSE       FALSE      FALSE        FALSE
#> 2        FALSE         FALSE       FALSE      FALSE        FALSE
#>   ratio.aucivint.last ratio.aucivint.all ratio.c0 ratio.cmin ratio.clast.obs
#> 1               FALSE              FALSE    FALSE      FALSE           FALSE
#> 2               FALSE              FALSE    FALSE      FALSE           FALSE
#>   ratio.cav.last ratio.cav.int.last ratio.cav.int.all ratio.cav.all
#> 1          FALSE              FALSE             FALSE         FALSE
#> 2          FALSE              FALSE             FALSE         FALSE
#>   ratio.cav.ivint.last ratio.cav.ivint.all ratio.ctrough ratio.cstart
#> 1                FALSE               FALSE         FALSE        FALSE
#> 2                FALSE               FALSE         FALSE        FALSE
#>   ratio.ceoi ratio.aucabove.predose.all ratio.aucabove.trough.all ratio.ae
#> 1      FALSE                      FALSE                     FALSE    FALSE
#> 2      FALSE                      FALSE                     FALSE    FALSE
#>   ratio.aucivlast ratio.aucivall ratio.cav.iv.last ratio.cav.iv.all
#> 1           FALSE          FALSE             FALSE            FALSE
#> 2           FALSE          FALSE             FALSE            FALSE
#>   ratio.aucint.inf.obs ratio.aucint.inf.pred ratio.aucivint.inf.obs
#> 1                FALSE                 FALSE                  FALSE
#> 2                FALSE                 FALSE                  FALSE
#>   ratio.aucivint.inf.pred ratio.aucivinf.obs ratio.aucivinf.pred
#> 1                   FALSE              FALSE               FALSE
#> 2                   FALSE              FALSE               FALSE
#>   ratio.cav.int.inf.obs ratio.cav.int.inf.pred ratio.cav.ivint.inf.obs
#> 1                 FALSE                  FALSE                   FALSE
#> 2                 FALSE                  FALSE                   FALSE
#>   ratio.cav.ivint.inf.pred mr.auclast mr.aucall mr.aucint.last mr.aucint.all
#> 1                    FALSE      FALSE     FALSE          FALSE         FALSE
#> 2                    FALSE      FALSE     FALSE          FALSE         FALSE
#>   mr.aucivint.last mr.aucivint.all mr.c0 mr.cmax mr.cmin mr.clast.obs
#> 1            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#> 2            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#>   mr.cav.last mr.cav.int.last mr.cav.int.all mr.cav.all mr.cav.ivint.last
#> 1       FALSE           FALSE          FALSE      FALSE             FALSE
#> 2       FALSE           FALSE          FALSE      FALSE             FALSE
#>   mr.cav.ivint.all mr.ctrough mr.cstart mr.ceoi mr.aucabove.predose.all
#> 1            FALSE      FALSE     FALSE   FALSE                   FALSE
#> 2            FALSE      FALSE     FALSE   FALSE                   FALSE
#>   mr.aucabove.trough.all mr.ae mr.aucivlast mr.aucivall mr.cav.iv.last
#> 1                  FALSE FALSE        FALSE       FALSE          FALSE
#> 2                  FALSE FALSE        FALSE       FALSE          FALSE
#>   mr.cav.iv.all mr.aucinf.obs mr.aucinf.pred mr.aucint.inf.obs
#> 1         FALSE         FALSE          FALSE             FALSE
#> 2         FALSE         FALSE          FALSE             FALSE
#>   mr.aucint.inf.pred mr.aucivint.inf.obs mr.aucivint.inf.pred mr.aucivinf.obs
#> 1              FALSE               FALSE                FALSE           FALSE
#> 2              FALSE               FALSE                FALSE           FALSE
#>   mr.aucivinf.pred mr.cav.int.inf.obs mr.cav.int.inf.pred mr.cav.ivint.inf.obs
#> 1            FALSE              FALSE               FALSE                FALSE
#> 2            FALSE              FALSE               FALSE                FALSE
#>   mr.cav.ivint.inf.pred adj_tobit_residual aucint.all.dose aucint.inf.obs.dose
#> 1                 FALSE              FALSE           FALSE               FALSE
#> 2                 FALSE              FALSE           FALSE               FALSE
#>   aucint.inf.pred.dose aucint.last.dose aucivpbextall aucivpbextinf.obs
#> 1                FALSE            FALSE         FALSE             FALSE
#> 2                FALSE            FALSE         FALSE             FALSE
#>   aucivpbextinf.pred aucivpbextint.all aucivpbextint.last aucivpbextlast
#> 1              FALSE             FALSE              FALSE          FALSE
#> 2              FALSE             FALSE              FALSE          FALSE
#>   aucpext.obs aucpext.pred aumcint.all.dose aumcint.inf.obs.dose
#> 1       FALSE        FALSE            FALSE                FALSE
#> 2       FALSE        FALSE            FALSE                FALSE
#>   aumcint.inf.pred.dose aumcint.last.dose   cav cav.dn cl.iv.obs cl.iv.pred
#> 1                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#> 2                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#>   cl.obs cl.pred clr.obs clr.pred count_conc count_conc_measured f.int.obs
#> 1  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#> 2  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#>   f.int.pred f.obs f.pred kel.iv.obs kel.iv.pred kel.obs kel.pred
#> 1      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#> 2      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#>   lambda.z.n.points_blq mrt.iv.obs mrt.iv.pred mrt.ivmd.obs mrt.ivmd.pred
#> 1                 FALSE      FALSE       FALSE        FALSE         FALSE
#> 2                 FALSE      FALSE       FALSE        FALSE         FALSE
#>   mrt.md.obs mrt.md.pred mrt.obs mrt.pred thalf.eff.iv.obs thalf.eff.iv.pred
#> 1      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#> 2      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#>   thalf.eff.obs thalf.eff.pred time_above tobit_residual vss.iv.obs vss.iv.pred
#> 1         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#> 2         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#>   vss.ivmd.obs vss.ivmd.pred vss.md.obs vss.md.pred vss.obs vss.pred vz.iv.obs
#> 1        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#> 2        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#>   vz.iv.pred vz.obs vz.pred PCSPEC interval_id clr.last_ref
#> 1      FALSE  FALSE   FALSE plasma        ref1         <NA>
#> 2      FALSE  FALSE   FALSE  urine        <NA>         ref1

# A crossover where each subject received the IV reference in a different
# period than the oral treatment
intervals_crossover <-
  data.frame(treatment = c("iv", "oral"), start = 0, end = Inf, aucinf.obs = TRUE)
interval_add_secondary(
  intervals_crossover,
  param = "f.inf.obs",
  reference = data.frame(treatment = "iv"),
  ref_vary = "period"
)
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1     0 Inf   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#> 2     0 Inf   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#> 2       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#> 2        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0  cmax  cmin  tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#> 2              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#>   tlast tfirst clast.obs cl.last cl.all cl.int.all cl.int.last cl.ivint.all
#> 1 FALSE  FALSE     FALSE   FALSE  FALSE      FALSE       FALSE        FALSE
#> 2 FALSE  FALSE     FALSE   FALSE  FALSE      FALSE       FALSE        FALSE
#>   cl.ivint.last mrt.last mrt.all mrt.int.all mrt.int.last mrt.ivint.all
#> 1         FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#> 2         FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#>   mrt.ivint.last vss.last vss.all vss.int.all vss.int.last vss.ivint.all
#> 1          FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#> 2          FALSE    FALSE   FALSE       FALSE        FALSE         FALSE
#>   vss.ivint.last cav.last cav.int.last cav.int.all cav.all cav.ivint.last
#> 1          FALSE    FALSE        FALSE       FALSE   FALSE          FALSE
#> 2          FALSE    FALSE        FALSE       FALSE   FALSE          FALSE
#>   cav.ivint.all ctrough cstart   ptr  tlag deg.fluc swing  ceoi
#> 1         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#> 2         FALSE   FALSE  FALSE FALSE FALSE    FALSE FALSE FALSE
#>   aucabove.predose.all aucabove.trough.all count.conc count.conc.measured
#> 1                FALSE               FALSE      FALSE               FALSE
#> 2                FALSE               FALSE      FALSE               FALSE
#>   totdose volpk    ae clr.last clr.int.inf.pred clr.int.inf.obs clr.int.all
#> 1    TRUE FALSE FALSE    FALSE            FALSE           FALSE       FALSE
#> 2   FALSE FALSE FALSE    FALSE            FALSE           FALSE       FALSE
#>   clr.int.last clr.all clr.inf.obs clr.inf.pred    fe ertlst ermax ertmax erint
#> 1        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#> 2        FALSE   FALSE       FALSE        FALSE FALSE  FALSE FALSE  FALSE FALSE
#>   erlst ratio.cmax ratio.auclast ratio.aucint.last ratio.aucint.all
#> 1 FALSE      FALSE         FALSE             FALSE            FALSE
#> 2 FALSE      FALSE         FALSE             FALSE            FALSE
#>   sparse_auclast sparse_auc_se sparse_auc_df sparse_aumclast sparse_aumc_se
#> 1          FALSE         FALSE         FALSE           FALSE          FALSE
#> 2          FALSE         FALSE         FALSE           FALSE          FALSE
#>   sparse_aumc_df time.above aucivlast aucivlast_se aucivlast_df aucivall
#> 1          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#> 2          FALSE      FALSE     FALSE        FALSE        FALSE    FALSE
#>   aucivall_se aucivall_df aucivpbext.last aucivpbext.all aumcivlast
#> 1       FALSE       FALSE           FALSE          FALSE      FALSE
#> 2       FALSE       FALSE           FALSE          FALSE      FALSE
#>   aumcivlast_se aumcivlast_df aumcivall aumcivall_se aumcivall_df half.life
#> 1         FALSE         FALSE     FALSE        FALSE        FALSE     FALSE
#> 2         FALSE         FALSE     FALSE        FALSE        FALSE     FALSE
#>   r.squared adj.r.squared lambda.z.corrxy lambda.z lambda.z.time.first
#> 1     FALSE         FALSE           FALSE    FALSE               FALSE
#> 2     FALSE         FALSE           FALSE    FALSE               FALSE
#>   lambda.z.time.last lambda.z.n.points clast.pred span.ratio tobit.residual
#> 1              FALSE             FALSE      FALSE      FALSE          FALSE
#> 2              FALSE             FALSE      FALSE      FALSE          FALSE
#>   adj.tobit.residual lambda.z.n.points.blq thalf.eff.last thalf.eff.int.all
#> 1              FALSE                 FALSE          FALSE             FALSE
#> 2              FALSE                 FALSE          FALSE             FALSE
#>   thalf.eff.int.last thalf.eff.all thalf.eff.ivint.all thalf.eff.ivint.last
#> 1              FALSE         FALSE               FALSE                FALSE
#> 2              FALSE         FALSE               FALSE                FALSE
#>   kel.last kel.all kel.int.all kel.int.last kel.ivint.all kel.ivint.last
#> 1    FALSE   FALSE       FALSE        FALSE         FALSE          FALSE
#> 2    FALSE   FALSE       FALSE        FALSE         FALSE          FALSE
#>   cl.iv.all cl.iv.last cl.sparse.last f.last f.all f.int.last f.int.all
#> 1     FALSE      FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#> 2     FALSE      FALSE          FALSE  FALSE FALSE      FALSE     FALSE
#>   mrt.sparse.last mrt.iv.last mrt.iv.all vz.all vz.int.all vz.int.last
#> 1           FALSE       FALSE      FALSE  FALSE      FALSE       FALSE
#> 2           FALSE       FALSE      FALSE  FALSE      FALSE       FALSE
#>   vz.iv.all vz.iv.last vz.ivint.all vz.ivint.last vz.last vz.sparse.last
#> 1     FALSE      FALSE        FALSE         FALSE   FALSE          FALSE
#> 2     FALSE      FALSE        FALSE         FALSE   FALSE          FALSE
#>   vss.iv.last vss.iv.all vss.sparse.last cav.iv.last cav.iv.all aucinf.obs
#> 1       FALSE      FALSE           FALSE       FALSE      FALSE       TRUE
#> 2       FALSE      FALSE           FALSE       FALSE      FALSE       TRUE
#>   aucinf.obs_se aucinf.obs_df aucinf.pred aumcinf.obs aumcinf.obs_se
#> 1         FALSE         FALSE       FALSE       FALSE          FALSE
#> 2         FALSE         FALSE       FALSE       FALSE          FALSE
#>   aumcinf.obs_df aumcinf.pred aucint.inf.obs aucint.inf.pred aumcint.inf.obs
#> 1          FALSE        FALSE          FALSE           FALSE           FALSE
#> 2          FALSE        FALSE          FALSE           FALSE           FALSE
#>   aumcint.inf.pred aucivint.inf.obs aucivint.inf.pred aucivinf.obs
#> 1            FALSE            FALSE             FALSE        FALSE
#> 2            FALSE            FALSE             FALSE        FALSE
#>   aucivinf.obs_se aucivinf.obs_df aucivinf.pred aucivpbext.inf.obs
#> 1           FALSE           FALSE         FALSE              FALSE
#> 2           FALSE           FALSE         FALSE              FALSE
#>   aucivpbext.inf.pred aumcivint.inf.pred aumcivint.inf.obs aumcivinf.obs
#> 1               FALSE              FALSE             FALSE         FALSE
#> 2               FALSE              FALSE             FALSE         FALSE
#>   aumcivinf.obs_se aumcivinf.obs_df aumcivinf.pred thalf.eff.iv.last
#> 1            FALSE            FALSE          FALSE             FALSE
#> 2            FALSE            FALSE          FALSE             FALSE
#>   thalf.eff.iv.all aucpext.inf.obs aucpext.inf.pred aucivpext.inf.obs
#> 1            FALSE           FALSE            FALSE             FALSE
#> 2            FALSE           FALSE            FALSE             FALSE
#>   aucivpext.inf.pred kel.iv.last kel.iv.all kel.sparse.last cl.inf.obs
#> 1              FALSE       FALSE      FALSE           FALSE      FALSE
#> 2              FALSE       FALSE      FALSE           FALSE      FALSE
#>   cl.inf.pred cl.int.inf.obs cl.int.inf.pred cl.iv.inf.obs cl.iv.inf.pred
#> 1       FALSE          FALSE           FALSE         FALSE          FALSE
#> 2       FALSE          FALSE           FALSE         FALSE          FALSE
#>   cl.ivint.inf.pred cl.ivint.inf.obs f.inf.obs f.inf.pred f.int.inf.obs
#> 1             FALSE            FALSE     FALSE      FALSE         FALSE
#> 2             FALSE            FALSE      TRUE      FALSE         FALSE
#>   f.int.inf.pred mrt.inf.obs mrt.inf.pred mrt.int.inf.obs mrt.int.inf.pred
#> 1          FALSE       FALSE        FALSE           FALSE            FALSE
#> 2          FALSE       FALSE        FALSE           FALSE            FALSE
#>   mrt.iv.inf.obs mrt.iv.inf.pred mrt.ivint.inf.pred mrt.ivint.inf.obs
#> 1          FALSE           FALSE              FALSE             FALSE
#> 2          FALSE           FALSE              FALSE             FALSE
#>   mrt.md.inf.obs mrt.md.inf.pred mrt.ivmd.inf.obs mrt.ivmd.inf.pred vz.inf.obs
#> 1          FALSE           FALSE            FALSE             FALSE      FALSE
#> 2          FALSE           FALSE            FALSE             FALSE      FALSE
#>   vz.inf.pred vz.int.inf.obs vz.int.inf.pred vz.iv.inf.obs vz.iv.inf.pred
#> 1       FALSE          FALSE           FALSE         FALSE          FALSE
#> 2       FALSE          FALSE           FALSE         FALSE          FALSE
#>   vz.ivint.inf.pred vz.ivint.inf.obs vss.inf.obs vss.inf.pred vss.iv.inf.obs
#> 1             FALSE            FALSE       FALSE        FALSE          FALSE
#> 2             FALSE            FALSE       FALSE        FALSE          FALSE
#>   vss.iv.inf.pred vss.md.inf.obs vss.md.inf.pred vss.ivmd.inf.obs
#> 1           FALSE          FALSE           FALSE            FALSE
#> 2           FALSE          FALSE           FALSE            FALSE
#>   vss.ivmd.inf.pred vss.int.inf.obs vss.int.inf.pred vss.ivint.inf.pred
#> 1             FALSE           FALSE            FALSE              FALSE
#> 2             FALSE           FALSE            FALSE              FALSE
#>   vss.ivint.inf.obs cav.int.inf.obs cav.int.inf.pred cav.ivint.inf.obs
#> 1             FALSE           FALSE            FALSE             FALSE
#> 2             FALSE           FALSE            FALSE             FALSE
#>   cav.ivint.inf.pred ratio.aucinf.obs ratio.aucinf.pred thalf.eff.inf.obs
#> 1              FALSE            FALSE             FALSE             FALSE
#> 2              FALSE            FALSE             FALSE             FALSE
#>   thalf.eff.inf.pred thalf.eff.int.inf.pred thalf.eff.int.inf.obs
#> 1              FALSE                  FALSE                 FALSE
#> 2              FALSE                  FALSE                 FALSE
#>   thalf.eff.iv.inf.obs thalf.eff.iv.inf.pred thalf.eff.ivint.inf.pred
#> 1                FALSE                 FALSE                    FALSE
#> 2                FALSE                 FALSE                    FALSE
#>   thalf.eff.ivint.inf.obs kel.inf.obs kel.inf.pred kel.iv.inf.obs
#> 1                   FALSE       FALSE        FALSE          FALSE
#> 2                   FALSE       FALSE        FALSE          FALSE
#>   kel.iv.inf.pred kel.int.inf.obs kel.int.inf.pred kel.ivint.inf.pred
#> 1           FALSE           FALSE            FALSE              FALSE
#> 2           FALSE           FALSE            FALSE              FALSE
#>   kel.ivint.inf.obs auclast.dn aucall.dn aucinf.obs.dn aucinf.pred.dn
#> 1             FALSE      FALSE     FALSE         FALSE          FALSE
#> 2             FALSE      FALSE     FALSE         FALSE          FALSE
#>   aumclast.dn aumcall.dn aumcinf.obs.dn aumcinf.pred.dn cmax.dn cmin.dn
#> 1       FALSE      FALSE          FALSE           FALSE   FALSE   FALSE
#> 2       FALSE      FALSE          FALSE           FALSE   FALSE   FALSE
#>   clast.obs.dn clast.pred.dn cav.last.dn ctrough.dn ratio.aucall
#> 1        FALSE         FALSE       FALSE      FALSE        FALSE
#> 2        FALSE         FALSE       FALSE      FALSE        FALSE
#>   ratio.aucivint.last ratio.aucivint.all ratio.c0 ratio.cmin ratio.clast.obs
#> 1               FALSE              FALSE    FALSE      FALSE           FALSE
#> 2               FALSE              FALSE    FALSE      FALSE           FALSE
#>   ratio.cav.last ratio.cav.int.last ratio.cav.int.all ratio.cav.all
#> 1          FALSE              FALSE             FALSE         FALSE
#> 2          FALSE              FALSE             FALSE         FALSE
#>   ratio.cav.ivint.last ratio.cav.ivint.all ratio.ctrough ratio.cstart
#> 1                FALSE               FALSE         FALSE        FALSE
#> 2                FALSE               FALSE         FALSE        FALSE
#>   ratio.ceoi ratio.aucabove.predose.all ratio.aucabove.trough.all ratio.ae
#> 1      FALSE                      FALSE                     FALSE    FALSE
#> 2      FALSE                      FALSE                     FALSE    FALSE
#>   ratio.aucivlast ratio.aucivall ratio.cav.iv.last ratio.cav.iv.all
#> 1           FALSE          FALSE             FALSE            FALSE
#> 2           FALSE          FALSE             FALSE            FALSE
#>   ratio.aucint.inf.obs ratio.aucint.inf.pred ratio.aucivint.inf.obs
#> 1                FALSE                 FALSE                  FALSE
#> 2                FALSE                 FALSE                  FALSE
#>   ratio.aucivint.inf.pred ratio.aucivinf.obs ratio.aucivinf.pred
#> 1                   FALSE              FALSE               FALSE
#> 2                   FALSE              FALSE               FALSE
#>   ratio.cav.int.inf.obs ratio.cav.int.inf.pred ratio.cav.ivint.inf.obs
#> 1                 FALSE                  FALSE                   FALSE
#> 2                 FALSE                  FALSE                   FALSE
#>   ratio.cav.ivint.inf.pred mr.auclast mr.aucall mr.aucint.last mr.aucint.all
#> 1                    FALSE      FALSE     FALSE          FALSE         FALSE
#> 2                    FALSE      FALSE     FALSE          FALSE         FALSE
#>   mr.aucivint.last mr.aucivint.all mr.c0 mr.cmax mr.cmin mr.clast.obs
#> 1            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#> 2            FALSE           FALSE FALSE   FALSE   FALSE        FALSE
#>   mr.cav.last mr.cav.int.last mr.cav.int.all mr.cav.all mr.cav.ivint.last
#> 1       FALSE           FALSE          FALSE      FALSE             FALSE
#> 2       FALSE           FALSE          FALSE      FALSE             FALSE
#>   mr.cav.ivint.all mr.ctrough mr.cstart mr.ceoi mr.aucabove.predose.all
#> 1            FALSE      FALSE     FALSE   FALSE                   FALSE
#> 2            FALSE      FALSE     FALSE   FALSE                   FALSE
#>   mr.aucabove.trough.all mr.ae mr.aucivlast mr.aucivall mr.cav.iv.last
#> 1                  FALSE FALSE        FALSE       FALSE          FALSE
#> 2                  FALSE FALSE        FALSE       FALSE          FALSE
#>   mr.cav.iv.all mr.aucinf.obs mr.aucinf.pred mr.aucint.inf.obs
#> 1         FALSE         FALSE          FALSE             FALSE
#> 2         FALSE         FALSE          FALSE             FALSE
#>   mr.aucint.inf.pred mr.aucivint.inf.obs mr.aucivint.inf.pred mr.aucivinf.obs
#> 1              FALSE               FALSE                FALSE           FALSE
#> 2              FALSE               FALSE                FALSE           FALSE
#>   mr.aucivinf.pred mr.cav.int.inf.obs mr.cav.int.inf.pred mr.cav.ivint.inf.obs
#> 1            FALSE              FALSE               FALSE                FALSE
#> 2            FALSE              FALSE               FALSE                FALSE
#>   mr.cav.ivint.inf.pred adj_tobit_residual aucint.all.dose aucint.inf.obs.dose
#> 1                 FALSE              FALSE           FALSE               FALSE
#> 2                 FALSE              FALSE           FALSE               FALSE
#>   aucint.inf.pred.dose aucint.last.dose aucivpbextall aucivpbextinf.obs
#> 1                FALSE            FALSE         FALSE             FALSE
#> 2                FALSE            FALSE         FALSE             FALSE
#>   aucivpbextinf.pred aucivpbextint.all aucivpbextint.last aucivpbextlast
#> 1              FALSE             FALSE              FALSE          FALSE
#> 2              FALSE             FALSE              FALSE          FALSE
#>   aucpext.obs aucpext.pred aumcint.all.dose aumcint.inf.obs.dose
#> 1       FALSE        FALSE            FALSE                FALSE
#> 2       FALSE        FALSE            FALSE                FALSE
#>   aumcint.inf.pred.dose aumcint.last.dose   cav cav.dn cl.iv.obs cl.iv.pred
#> 1                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#> 2                 FALSE             FALSE FALSE  FALSE     FALSE      FALSE
#>   cl.obs cl.pred clr.obs clr.pred count_conc count_conc_measured f.int.obs
#> 1  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#> 2  FALSE   FALSE   FALSE    FALSE      FALSE               FALSE     FALSE
#>   f.int.pred f.obs f.pred kel.iv.obs kel.iv.pred kel.obs kel.pred
#> 1      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#> 2      FALSE FALSE  FALSE      FALSE       FALSE   FALSE    FALSE
#>   lambda.z.n.points_blq mrt.iv.obs mrt.iv.pred mrt.ivmd.obs mrt.ivmd.pred
#> 1                 FALSE      FALSE       FALSE        FALSE         FALSE
#> 2                 FALSE      FALSE       FALSE        FALSE         FALSE
#>   mrt.md.obs mrt.md.pred mrt.obs mrt.pred thalf.eff.iv.obs thalf.eff.iv.pred
#> 1      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#> 2      FALSE       FALSE   FALSE    FALSE            FALSE             FALSE
#>   thalf.eff.obs thalf.eff.pred time_above tobit_residual vss.iv.obs vss.iv.pred
#> 1         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#> 2         FALSE          FALSE      FALSE          FALSE      FALSE       FALSE
#>   vss.ivmd.obs vss.ivmd.pred vss.md.obs vss.md.pred vss.obs vss.pred vz.iv.obs
#> 1        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#> 2        FALSE         FALSE      FALSE       FALSE   FALSE    FALSE     FALSE
#>   vz.iv.pred vz.obs vz.pred treatment interval_id f.inf.obs_ref
#> 1      FALSE  FALSE   FALSE        iv        ref1          <NA>
#> 2      FALSE  FALSE   FALSE      oral        <NA>          ref1
#>   f.inf.obs_ref_vary
#> 1               <NA>
#> 2             period
```
