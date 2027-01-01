# Set default options for PKNCA functions

This function will set the default PKNCA options. If given no inputs, it
will provide the current option set. If given name/value pairs, it will
set the option (as in the
[`options()`](https://rdrr.io/r/base/options.html) function). If given a
name, it will return the value for the parameter. If given the `default`
option as true, it will provide the default options.

## Usage

``` r
PKNCA.options(..., default = FALSE, check = FALSE, name, value)
```

## Arguments

- ...:

  options to set or get the value for

- default:

  (re)sets all default options

- check:

  check a single option given, but do not set it (for validation of the
  values when used in another function)

- name:

  An option name to use with the `value`.

- value:

  An option value (paired with the `name`) to set or check (if `NULL`,
  the current value of the option is returned).

## Value

If...

- no arguments are given:

  returns the current options.

- a value is set (including the defaults):

  returns `NULL`

- a single value is requested:

  the current value of that option is returned as a scalar

- multiple values are requested:

  the current values of those options are returned as a list

## Details

Options are either for calculation or summary functions. Calculation
options are required for a calculation function to report a result
(otherwise the reported value will be `NA`). Summary options are used
during summarization and are used for assessing what values are included
in the summary.

See the vignette 'Options for Controlling PKNCA' for a current list of
options (`vignette("Options-for-Controlling-PKNCA", package="PKNCA")`).

## See also

[`PKNCA.options.describe()`](https://humanpred.github.io/pknca/reference/PKNCA.options.describe.md)

Other PKNCA calculation and summary settings:
[`PKNCA.choose.option()`](https://humanpred.github.io/pknca/reference/PKNCA.choose.option.md),
[`PKNCA.set.summary()`](https://humanpred.github.io/pknca/reference/PKNCA.set.summary.md),
[`PKNCA_options_defaults()`](https://humanpred.github.io/pknca/reference/PKNCA_options_defaults.md)

## Examples

``` r

PKNCA.options()
#> $adj.r.squared.factor
#> [1] 1e-04
#> 
#> $r.squared.factor
#> [1] NA
#> 
#> $max.missing
#> [1] 0.5
#> 
#> $auc.method
#> [1] "lin up/log down"
#> 
#> $conc.na
#> [1] "drop"
#> 
#> $conc.blq
#> $conc.blq$first
#> [1] "keep"
#> 
#> $conc.blq$middle
#> [1] "drop"
#> 
#> $conc.blq$last
#> [1] "keep"
#> 
#> 
#> $debug
#> [1] FALSE
#> 
#> $first.tmax
#> [1] TRUE
#> 
#> $first.tmin
#> [1] TRUE
#> 
#> $allow.tmax.in.half.life
#> [1] FALSE
#> 
#> $keep_interval_cols
#> NULL
#> 
#> $min.hl.points
#> [1] 3
#> 
#> $max.hl.points
#> [1] Inf
#> 
#> $min.hl.start.time
#> [1] 0
#> 
#> $min.span.ratio
#> [1] 2
#> 
#> $max.aucinf.pext
#> [1] 20
#> 
#> $min.hl.r.squared
#> [1] 0.9
#> 
#> $progress
#> [1] TRUE
#> 
#> $tau.choices
#> [1] NA
#> 
#> $auto.interval.method
#> [1] "builder"
#> 
#> $auto.interval.tolerance
#> [1] 0.05
#> 
#> $single.dose.aucs
#>   start end auclast auclast_se auclast_df aucall aucall_se aucall_df aumclast
#> 1     0  24    TRUE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#> 2     0 Inf   FALSE      FALSE      FALSE  FALSE     FALSE     FALSE    FALSE
#>   aumclast_se aumclast_df aumcall aumcall_se aumcall_df aucint.last aucint.all
#> 1       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#> 2       FALSE       FALSE   FALSE      FALSE      FALSE       FALSE      FALSE
#>   aumcint.last aumcint.all aucivint.last aucivint.all aucivpbext.int.last
#> 1        FALSE       FALSE         FALSE        FALSE               FALSE
#> 2        FALSE       FALSE         FALSE        FALSE               FALSE
#>   aucivpbext.int.all aumcivint.last aumcivint.all    c0  cmax  cmin  tmax  tmin
#> 1              FALSE          FALSE         FALSE FALSE FALSE FALSE FALSE FALSE
#> 2              FALSE          FALSE         FALSE FALSE  TRUE FALSE  TRUE FALSE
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
#> 2         FALSE         FALSE     FALSE        FALSE        FALSE      TRUE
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
#>   vz.iv.pred vz.obs vz.pred
#> 1      FALSE  FALSE   FALSE
#> 2      FALSE  FALSE   FALSE
#> 
#> $allow_partial_missing_units
#> [1] FALSE
#> 
#> $auto_convert_units
#> [1] TRUE
#> 
#> $hl_method
#> [1] "log-linear"
#> 
#> $sparse_lambda_z_se
#> [1] "delta"
#> 
#> $adj.tobit.residual.factor
#> [1] 0
#> 
#> $tobit_n_points_penalty
#> [1] 0
#> 
#> $tobit_optim_control
#> list()
#> 
PKNCA.options(default=TRUE)
PKNCA.options("auc.method")
#> [1] "lin up/log down"
PKNCA.options(name="auc.method")
#> [1] "lin up/log down"
PKNCA.options(auc.method="lin up/log down", min.hl.points=3)
```
