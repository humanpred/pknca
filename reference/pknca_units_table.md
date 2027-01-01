# Create a unit assignment and conversion table

This data.frame is typically used for the `units` argument for
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md).
If a unit is not given, then all of the units derived from that unit
will be `NA`.

## Usage

``` r
pknca_units_table(concu, ...)

# Default S3 method
pknca_units_table(
  concu,
  doseu,
  amountu,
  timeu,
  concu_pref = NULL,
  doseu_pref = NULL,
  amountu_pref = NULL,
  timeu_pref = NULL,
  conversions = data.frame(),
  volumeu_pref = NULL,
  auto_convert = PKNCA.choose.option(name = "auto_convert_units"),
  ...
)

# S3 method for class 'PKNCAdata'
pknca_units_table(
  concu,
  ...,
  conversions = data.frame(),
  auto_convert = PKNCA.choose.option(name = "auto_convert_units", options =
    concu$options)
)
```

## Arguments

- concu, doseu, amountu, timeu:

  Units for concentration, dose, amount, and time in the source data

- ...:

  Additional arguments (not used)

- concu_pref, doseu_pref, amountu_pref, timeu_pref:

  Preferred units for reporting; `conversions` will be automatically.

- conversions:

  An optional data.frame with columns of c("PPORRESU", "PPSTRESU",
  "conversion_factor") for the original calculation units, the
  standardized units, and a conversion factor to multiply the initial
  value by to get a standardized value. This argument overrides any
  preferred unit conversions from `concu_pref`, `doseu_pref`,
  `amountu_pref`, or `timeu_pref`.

- volumeu_pref:

  Preferred volume units: with automatic conversion, the volume part of
  the volume, clearance, and collected volume units (see the "Automatic
  conversions" section). It must be a volume, and it has no effect with
  `auto_convert = FALSE`.

- auto_convert:

  Convert volumes, clearances, and the fraction excreted to conventional
  units (see the "Automatic conversions" section)? The default is the
  `auto_convert_units` option of
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md),
  `TRUE` unless it is changed; for the `PKNCAdata` method, the `options`
  given to
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
  are used first.

## Value

A unit conversion table with columns for "PPTESTCD" and "PPORRESU" if
`conversions` is not given, and adding "PPSTRESU" and
"conversion_factor" if `conversions` is given.

## Automatic conversions

With `auto_convert = TRUE`, the units of these parameters are converted
to conventional units:

- Volumes (`vz.*`, `vss.*`): `"L"`, or `"mL/kg"` when the dose is per
  kg.

- Clearances (`cl.*`): `"L/<time>"`, or `"mL/kg/<time>"` when the dose
  is per kg.

- Renal clearances (`clr.*`): `"L/<time>"`. The amount excreted is not
  per kg.

- Collected volumes (`volpk`): `"L"`. The collected volume is not per
  kg.

- The fraction excreted (`fe`): `"fraction"`.

The dose is per kg when its units (`doseu_pref`, or `doseu` when there
is no `doseu_pref`) have `"kg"` in the denominator (such as `"mg/kg"` or
`"mg kg-1"`). `<time>` is `timeu_pref`, or `timeu` when there is no
`timeu_pref`. `volumeu_pref` replaces `"L"` and `"mL"` in all of these:
with `volumeu_pref = "mL"`, volumes and collected volumes are in `"mL"`,
and clearances and renal clearances in `"mL/<time>"`. The other
preferred units (`concu_pref`, `amountu_pref`) do not change these
targets. `volumeu_pref` is used only by automatic conversion; with
`auto_convert = FALSE`, it is ignored with a warning
(`pknca_warning_volumeu_pref_without_auto_convert`).

A unit is converted only when the `units` package can convert it to the
target, so a dose per m^2 or a concentration in `"IU/mL"` keeps its
units. A unit that another parameter also has (other than one converted
to the same target) is not converted. Without the `units` package
installed, nothing is converted automatically.

An automatic conversion replaces the units built from preferred units
(`concu_pref` and the others) for these parameters. A row of
`conversions` for the same original units replaces the automatic
conversion.

## Secondary parameters and reference groups

A secondary parameter (renal clearance, bioavailability, a ratio; see
[`vignette("v09-secondary-parameters")`](https://humanpred.github.io/pknca/articles/v09-secondary-parameters.md))
takes one value from the interval requesting it and another from a
reference interval, so its units are a quotient of the two groups'
units. When the `PKNCAdata` method finds more than one set of units
among the groups, the table therefore gains a `<group column>_ref`
column for each of its group columns and, for each secondary parameter,
one row per pair of (own group, reference group) with "PPORRESU"
composed from the correct side of each. Rows describing a result that
names no reference – every primary parameter, and a secondary parameter
calculated without a reference – hold `NA` in the `_ref` columns, and
results carrying no reference group join to them. A quotient whose two
sides are convertible into one another is dimensionless, and such a row
also gets "PPSTRESU" of "fraction" (for bioavailability `f.*`) or
"unitless" (for `ratio.*`, and for `mr.*` when the units are neither
mass nor molar) with the "conversion_factor" that turns the raw quotient
into that number.

With one set of units for every group there is no reference side to name
and no `_ref` column is added.

The standardized value of a secondary result is the quotient of its two
sides' standardized values, each converted with its own group's
"conversion_factor". A table given to
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
with group columns (a table per analyte, each from `pknca_units_table()`
with the analyte column added, bound together) is treated in the same
way: it is stored as given, and the rows for each pair of its groups are
built when
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports the results.

A conversion on a secondary parameter's own row of a given table (a
renal clearance to "L/hr", or "fraction" to "%") is applied to the
composed units.

In a table without group columns, a secondary result linked to a
reference interval is composed from its two sides in the same way, so
one table and a table per group give the same units. A renal clearance
calculated within one interval names no reference and keeps the row the
table gives it, as in PKNCA 0.12.1. The two can therefore show different
units when only one side is converted: with the AUC alone converted from
`"hr*ng/mL"` to `"hr*ug/mL"`, a linked `clr.last` is standardized to
`"mg/(hr*ug/mL)"`, while one within one interval stays in
`"mg/(hr*ng/mL)"`.

A metabolite ratio (`mr.<parameter>`) is a ratio of masses, `"g/g"`, or
of amounts of substance, `"mol/mol"`, as its parameter's units say. The
kind of amount is read from the numerator of the unit (what it
measures): a mass such as `"ng/mL"` or `"hr*ng/mL"`, or an amount of
substance such as `"nmol/L"` or `"nM"`. Any other unit (an activity or a
count such as `"IU/mL"` or `"cpm/g"`, an equivalent such as
`"ng eq/mL"`, or a unit written in capitals) leaves the ratio
`"unitless"`. When the units of one analyte are a mass and of the other
an amount of substance, the ratio is an error
(`pknca_error_mr_units_mixed`), and so is one whose two analytes a given
table does not both describe (`pknca_error_units_secondary_missing`,
also a `pknca_error_units_partial_missing`, which
`PKNCA.options(allow_partial_missing_units = TRUE)` turns into `NA`
units and a warning). With each analyte converted to moles with its own
molecular weight, the standardized metabolite ratio is the molar ratio;
a table that converts only the concentration gives a molar `mr.cmax` and
a mass `mr.auclast`, since each ratio is in the units the table gives
its parameter. See
[`vignette("v09-secondary-parameters")`](https://humanpred.github.io/pknca/articles/v09-secondary-parameters.md).

## See also

The `units` argument for
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)

## Examples

``` r
pknca_units_table() # only parameters that are unitless
#>     PPORRESU                   PPTESTCD
#> 1   unitless                        ptr
#> 2   unitless                 ratio.cmax
#> 3   unitless              ratio.auclast
#> 4   unitless          ratio.aucint.last
#> 5   unitless           ratio.aucint.all
#> 6   unitless                  r.squared
#> 7   unitless              adj.r.squared
#> 8   unitless            lambda.z.corrxy
#> 9   unitless                 span.ratio
#> 10  unitless             tobit.residual
#> 11  unitless         adj.tobit.residual
#> 12  unitless           ratio.aucinf.obs
#> 13  unitless          ratio.aucinf.pred
#> 14  unitless               ratio.aucall
#> 15  unitless        ratio.aucivint.last
#> 16  unitless         ratio.aucivint.all
#> 17  unitless                   ratio.c0
#> 18  unitless                 ratio.cmin
#> 19  unitless            ratio.clast.obs
#> 20  unitless             ratio.cav.last
#> 21  unitless         ratio.cav.int.last
#> 22  unitless          ratio.cav.int.all
#> 23  unitless              ratio.cav.all
#> 24  unitless       ratio.cav.ivint.last
#> 25  unitless        ratio.cav.ivint.all
#> 26  unitless              ratio.ctrough
#> 27  unitless               ratio.cstart
#> 28  unitless                 ratio.ceoi
#> 29  unitless ratio.aucabove.predose.all
#> 30  unitless  ratio.aucabove.trough.all
#> 31  unitless                   ratio.ae
#> 32  unitless            ratio.aucivlast
#> 33  unitless             ratio.aucivall
#> 34  unitless          ratio.cav.iv.last
#> 35  unitless           ratio.cav.iv.all
#> 36  unitless       ratio.aucint.inf.obs
#> 37  unitless      ratio.aucint.inf.pred
#> 38  unitless     ratio.aucivint.inf.obs
#> 39  unitless    ratio.aucivint.inf.pred
#> 40  unitless         ratio.aucivinf.obs
#> 41  unitless        ratio.aucivinf.pred
#> 42  unitless      ratio.cav.int.inf.obs
#> 43  unitless     ratio.cav.int.inf.pred
#> 44  unitless    ratio.cav.ivint.inf.obs
#> 45  unitless   ratio.cav.ivint.inf.pred
#> 46  unitless                 mr.auclast
#> 47  unitless                  mr.aucall
#> 48  unitless             mr.aucint.last
#> 49  unitless              mr.aucint.all
#> 50  unitless           mr.aucivint.last
#> 51  unitless            mr.aucivint.all
#> 52  unitless                      mr.c0
#> 53  unitless                    mr.cmax
#> 54  unitless                    mr.cmin
#> 55  unitless               mr.clast.obs
#> 56  unitless                mr.cav.last
#> 57  unitless            mr.cav.int.last
#> 58  unitless             mr.cav.int.all
#> 59  unitless                 mr.cav.all
#> 60  unitless          mr.cav.ivint.last
#> 61  unitless           mr.cav.ivint.all
#> 62  unitless                 mr.ctrough
#> 63  unitless                  mr.cstart
#> 64  unitless                    mr.ceoi
#> 65  unitless    mr.aucabove.predose.all
#> 66  unitless     mr.aucabove.trough.all
#> 67  unitless                      mr.ae
#> 68  unitless               mr.aucivlast
#> 69  unitless                mr.aucivall
#> 70  unitless             mr.cav.iv.last
#> 71  unitless              mr.cav.iv.all
#> 72  unitless              mr.aucinf.obs
#> 73  unitless             mr.aucinf.pred
#> 74  unitless          mr.aucint.inf.obs
#> 75  unitless         mr.aucint.inf.pred
#> 76  unitless        mr.aucivint.inf.obs
#> 77  unitless       mr.aucivint.inf.pred
#> 78  unitless            mr.aucivinf.obs
#> 79  unitless           mr.aucivinf.pred
#> 80  unitless         mr.cav.int.inf.obs
#> 81  unitless        mr.cav.int.inf.pred
#> 82  unitless       mr.cav.ivint.inf.obs
#> 83  unitless      mr.cav.ivint.inf.pred
#> 84  unitless         adj_tobit_residual
#> 85  unitless             tobit_residual
#> 86  fraction                     f.last
#> 87  fraction                      f.all
#> 88  fraction                 f.int.last
#> 89  fraction                  f.int.all
#> 90  fraction                  f.inf.obs
#> 91  fraction                 f.inf.pred
#> 92  fraction              f.int.inf.obs
#> 93  fraction             f.int.inf.pred
#> 94  fraction                  f.int.obs
#> 95  fraction                 f.int.pred
#> 96  fraction                      f.obs
#> 97  fraction                     f.pred
#> 98         %        aucivpbext.int.last
#> 99         %         aucivpbext.int.all
#> 100        %                   deg.fluc
#> 101        %                      swing
#> 102        %            aucivpbext.last
#> 103        %             aucivpbext.all
#> 104        %         aucivpbext.inf.obs
#> 105        %        aucivpbext.inf.pred
#> 106        %            aucpext.inf.obs
#> 107        %           aucpext.inf.pred
#> 108        %          aucivpext.inf.obs
#> 109        %         aucivpext.inf.pred
#> 110        %              aucivpbextall
#> 111        %          aucivpbextinf.obs
#> 112        %         aucivpbextinf.pred
#> 113        %          aucivpbextint.all
#> 114        %         aucivpbextint.last
#> 115        %             aucivpbextlast
#> 116        %                aucpext.obs
#> 117        %               aucpext.pred
#> 118    count                 auclast_df
#> 119    count                  aucall_df
#> 120    count                aumclast_df
#> 121    count                 aumcall_df
#> 122    count                 count.conc
#> 123    count        count.conc.measured
#> 124    count              sparse_auc_df
#> 125    count             sparse_aumc_df
#> 126    count               aucivlast_df
#> 127    count                aucivall_df
#> 128    count              aumcivlast_df
#> 129    count               aumcivall_df
#> 130    count          lambda.z.n.points
#> 131    count      lambda.z.n.points.blq
#> 132    count              aucinf.obs_df
#> 133    count             aumcinf.obs_df
#> 134    count            aucivinf.obs_df
#> 135    count           aumcivinf.obs_df
#> 136    count                 count_conc
#> 137    count        count_conc_measured
#> 138    count      lambda.z.n.points_blq
#> 139     <NA>                      start
#> 140     <NA>                        end
#> 141     <NA>                       tmax
#> 142     <NA>                       tmin
#> 143     <NA>                      tlast
#> 144     <NA>                     tfirst
#> 145     <NA>                   mrt.last
#> 146     <NA>                    mrt.all
#> 147     <NA>                mrt.int.all
#> 148     <NA>               mrt.int.last
#> 149     <NA>              mrt.ivint.all
#> 150     <NA>             mrt.ivint.last
#> 151     <NA>                       tlag
#> 152     <NA>                     ertlst
#> 153     <NA>                     ertmax
#> 154     <NA>                 time.above
#> 155     <NA>                  half.life
#> 156     <NA>        lambda.z.time.first
#> 157     <NA>         lambda.z.time.last
#> 158     <NA>             thalf.eff.last
#> 159     <NA>          thalf.eff.int.all
#> 160     <NA>         thalf.eff.int.last
#> 161     <NA>              thalf.eff.all
#> 162     <NA>        thalf.eff.ivint.all
#> 163     <NA>       thalf.eff.ivint.last
#> 164     <NA>            mrt.sparse.last
#> 165     <NA>                mrt.iv.last
#> 166     <NA>                 mrt.iv.all
#> 167     <NA>          thalf.eff.iv.last
#> 168     <NA>           thalf.eff.iv.all
#> 169     <NA>                mrt.inf.obs
#> 170     <NA>               mrt.inf.pred
#> 171     <NA>            mrt.int.inf.obs
#> 172     <NA>           mrt.int.inf.pred
#> 173     <NA>             mrt.iv.inf.obs
#> 174     <NA>            mrt.iv.inf.pred
#> 175     <NA>         mrt.ivint.inf.pred
#> 176     <NA>          mrt.ivint.inf.obs
#> 177     <NA>             mrt.md.inf.obs
#> 178     <NA>            mrt.md.inf.pred
#> 179     <NA>           mrt.ivmd.inf.obs
#> 180     <NA>          mrt.ivmd.inf.pred
#> 181     <NA>          thalf.eff.inf.obs
#> 182     <NA>         thalf.eff.inf.pred
#> 183     <NA>     thalf.eff.int.inf.pred
#> 184     <NA>      thalf.eff.int.inf.obs
#> 185     <NA>       thalf.eff.iv.inf.obs
#> 186     <NA>      thalf.eff.iv.inf.pred
#> 187     <NA>   thalf.eff.ivint.inf.pred
#> 188     <NA>    thalf.eff.ivint.inf.obs
#> 189     <NA>                 mrt.iv.obs
#> 190     <NA>                mrt.iv.pred
#> 191     <NA>               mrt.ivmd.obs
#> 192     <NA>              mrt.ivmd.pred
#> 193     <NA>                 mrt.md.obs
#> 194     <NA>                mrt.md.pred
#> 195     <NA>                    mrt.obs
#> 196     <NA>                   mrt.pred
#> 197     <NA>           thalf.eff.iv.obs
#> 198     <NA>          thalf.eff.iv.pred
#> 199     <NA>              thalf.eff.obs
#> 200     <NA>             thalf.eff.pred
#> 201     <NA>                 time_above
#> 202     <NA>                   lambda.z
#> 203     <NA>                   kel.last
#> 204     <NA>                    kel.all
#> 205     <NA>                kel.int.all
#> 206     <NA>               kel.int.last
#> 207     <NA>              kel.ivint.all
#> 208     <NA>             kel.ivint.last
#> 209     <NA>                kel.iv.last
#> 210     <NA>                 kel.iv.all
#> 211     <NA>            kel.sparse.last
#> 212     <NA>                kel.inf.obs
#> 213     <NA>               kel.inf.pred
#> 214     <NA>             kel.iv.inf.obs
#> 215     <NA>            kel.iv.inf.pred
#> 216     <NA>            kel.int.inf.obs
#> 217     <NA>           kel.int.inf.pred
#> 218     <NA>         kel.ivint.inf.pred
#> 219     <NA>          kel.ivint.inf.obs
#> 220     <NA>                 kel.iv.obs
#> 221     <NA>                kel.iv.pred
#> 222     <NA>                    kel.obs
#> 223     <NA>                   kel.pred
#> 224     <NA>                         c0
#> 225     <NA>                       cmax
#> 226     <NA>                       cmin
#> 227     <NA>                  clast.obs
#> 228     <NA>                   cav.last
#> 229     <NA>               cav.int.last
#> 230     <NA>                cav.int.all
#> 231     <NA>                    cav.all
#> 232     <NA>             cav.ivint.last
#> 233     <NA>              cav.ivint.all
#> 234     <NA>                    ctrough
#> 235     <NA>                     cstart
#> 236     <NA>                       ceoi
#> 237     <NA>                 clast.pred
#> 238     <NA>                cav.iv.last
#> 239     <NA>                 cav.iv.all
#> 240     <NA>            cav.int.inf.obs
#> 241     <NA>           cav.int.inf.pred
#> 242     <NA>          cav.ivint.inf.obs
#> 243     <NA>         cav.ivint.inf.pred
#> 244     <NA>                        cav
#> 245     <NA>                         ae
#> 246     <NA>                         fe
#> 247     <NA>                    totdose
#> 248     <NA>                    cmax.dn
#> 249     <NA>                    cmin.dn
#> 250     <NA>               clast.obs.dn
#> 251     <NA>              clast.pred.dn
#> 252     <NA>                cav.last.dn
#> 253     <NA>                 ctrough.dn
#> 254     <NA>                     cav.dn
#> 255     <NA>                   vss.last
#> 256     <NA>                    vss.all
#> 257     <NA>                vss.int.all
#> 258     <NA>               vss.int.last
#> 259     <NA>              vss.ivint.all
#> 260     <NA>             vss.ivint.last
#> 261     <NA>                     vz.all
#> 262     <NA>                 vz.int.all
#> 263     <NA>                vz.int.last
#> 264     <NA>                  vz.iv.all
#> 265     <NA>                 vz.iv.last
#> 266     <NA>               vz.ivint.all
#> 267     <NA>              vz.ivint.last
#> 268     <NA>                    vz.last
#> 269     <NA>             vz.sparse.last
#> 270     <NA>                vss.iv.last
#> 271     <NA>                 vss.iv.all
#> 272     <NA>            vss.sparse.last
#> 273     <NA>                 vz.inf.obs
#> 274     <NA>                vz.inf.pred
#> 275     <NA>             vz.int.inf.obs
#> 276     <NA>            vz.int.inf.pred
#> 277     <NA>              vz.iv.inf.obs
#> 278     <NA>             vz.iv.inf.pred
#> 279     <NA>          vz.ivint.inf.pred
#> 280     <NA>           vz.ivint.inf.obs
#> 281     <NA>                vss.inf.obs
#> 282     <NA>               vss.inf.pred
#> 283     <NA>             vss.iv.inf.obs
#> 284     <NA>            vss.iv.inf.pred
#> 285     <NA>             vss.md.inf.obs
#> 286     <NA>            vss.md.inf.pred
#> 287     <NA>           vss.ivmd.inf.obs
#> 288     <NA>          vss.ivmd.inf.pred
#> 289     <NA>            vss.int.inf.obs
#> 290     <NA>           vss.int.inf.pred
#> 291     <NA>         vss.ivint.inf.pred
#> 292     <NA>          vss.ivint.inf.obs
#> 293     <NA>                 vss.iv.obs
#> 294     <NA>                vss.iv.pred
#> 295     <NA>               vss.ivmd.obs
#> 296     <NA>              vss.ivmd.pred
#> 297     <NA>                 vss.md.obs
#> 298     <NA>                vss.md.pred
#> 299     <NA>                    vss.obs
#> 300     <NA>                   vss.pred
#> 301     <NA>                  vz.iv.obs
#> 302     <NA>                 vz.iv.pred
#> 303     <NA>                     vz.obs
#> 304     <NA>                    vz.pred
#> 305     <NA>                      volpk
#> 306     <NA>                    auclast
#> 307     <NA>                 auclast_se
#> 308     <NA>                     aucall
#> 309     <NA>                  aucall_se
#> 310     <NA>                aucint.last
#> 311     <NA>                 aucint.all
#> 312     <NA>              aucivint.last
#> 313     <NA>               aucivint.all
#> 314     <NA>       aucabove.predose.all
#> 315     <NA>        aucabove.trough.all
#> 316     <NA>             sparse_auclast
#> 317     <NA>              sparse_auc_se
#> 318     <NA>                  aucivlast
#> 319     <NA>               aucivlast_se
#> 320     <NA>                   aucivall
#> 321     <NA>                aucivall_se
#> 322     <NA>                 aucinf.obs
#> 323     <NA>              aucinf.obs_se
#> 324     <NA>                aucinf.pred
#> 325     <NA>             aucint.inf.obs
#> 326     <NA>            aucint.inf.pred
#> 327     <NA>           aucivint.inf.obs
#> 328     <NA>          aucivint.inf.pred
#> 329     <NA>               aucivinf.obs
#> 330     <NA>            aucivinf.obs_se
#> 331     <NA>              aucivinf.pred
#> 332     <NA>            aucint.all.dose
#> 333     <NA>        aucint.inf.obs.dose
#> 334     <NA>       aucint.inf.pred.dose
#> 335     <NA>           aucint.last.dose
#> 336     <NA>                   aumclast
#> 337     <NA>                aumclast_se
#> 338     <NA>                    aumcall
#> 339     <NA>                 aumcall_se
#> 340     <NA>               aumcint.last
#> 341     <NA>                aumcint.all
#> 342     <NA>             aumcivint.last
#> 343     <NA>              aumcivint.all
#> 344     <NA>            sparse_aumclast
#> 345     <NA>             sparse_aumc_se
#> 346     <NA>                 aumcivlast
#> 347     <NA>              aumcivlast_se
#> 348     <NA>                  aumcivall
#> 349     <NA>               aumcivall_se
#> 350     <NA>                aumcinf.obs
#> 351     <NA>             aumcinf.obs_se
#> 352     <NA>               aumcinf.pred
#> 353     <NA>            aumcint.inf.obs
#> 354     <NA>           aumcint.inf.pred
#> 355     <NA>         aumcivint.inf.pred
#> 356     <NA>          aumcivint.inf.obs
#> 357     <NA>              aumcivinf.obs
#> 358     <NA>           aumcivinf.obs_se
#> 359     <NA>             aumcivinf.pred
#> 360     <NA>           aumcint.all.dose
#> 361     <NA>       aumcint.inf.obs.dose
#> 362     <NA>      aumcint.inf.pred.dose
#> 363     <NA>          aumcint.last.dose
#> 364     <NA>                      ermax
#> 365     <NA>                      erint
#> 366     <NA>                      erlst
#> 367     <NA>                 auclast.dn
#> 368     <NA>                  aucall.dn
#> 369     <NA>              aucinf.obs.dn
#> 370     <NA>             aucinf.pred.dn
#> 371     <NA>                aumclast.dn
#> 372     <NA>                 aumcall.dn
#> 373     <NA>             aumcinf.obs.dn
#> 374     <NA>            aumcinf.pred.dn
#> 375     <NA>                    cl.last
#> 376     <NA>                     cl.all
#> 377     <NA>                 cl.int.all
#> 378     <NA>                cl.int.last
#> 379     <NA>               cl.ivint.all
#> 380     <NA>              cl.ivint.last
#> 381     <NA>                  cl.iv.all
#> 382     <NA>                 cl.iv.last
#> 383     <NA>             cl.sparse.last
#> 384     <NA>                 cl.inf.obs
#> 385     <NA>                cl.inf.pred
#> 386     <NA>             cl.int.inf.obs
#> 387     <NA>            cl.int.inf.pred
#> 388     <NA>              cl.iv.inf.obs
#> 389     <NA>             cl.iv.inf.pred
#> 390     <NA>          cl.ivint.inf.pred
#> 391     <NA>           cl.ivint.inf.obs
#> 392     <NA>                  cl.iv.obs
#> 393     <NA>                 cl.iv.pred
#> 394     <NA>                     cl.obs
#> 395     <NA>                    cl.pred
#> 396     <NA>                   clr.last
#> 397     <NA>           clr.int.inf.pred
#> 398     <NA>            clr.int.inf.obs
#> 399     <NA>                clr.int.all
#> 400     <NA>               clr.int.last
#> 401     <NA>                    clr.all
#> 402     <NA>                clr.inf.obs
#> 403     <NA>               clr.inf.pred
#> 404     <NA>                    clr.obs
#> 405     <NA>                   clr.pred
pknca_units_table(
  concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr"
)
#>                 PPORRESU                   PPTESTCD             PPSTRESU
#> 1               unitless                        ptr             unitless
#> 2               unitless                 ratio.cmax             unitless
#> 3               unitless              ratio.auclast             unitless
#> 4               unitless          ratio.aucint.last             unitless
#> 5               unitless           ratio.aucint.all             unitless
#> 6               unitless                  r.squared             unitless
#> 7               unitless              adj.r.squared             unitless
#> 8               unitless            lambda.z.corrxy             unitless
#> 9               unitless                 span.ratio             unitless
#> 10              unitless             tobit.residual             unitless
#> 11              unitless         adj.tobit.residual             unitless
#> 12              unitless           ratio.aucinf.obs             unitless
#> 13              unitless          ratio.aucinf.pred             unitless
#> 14              unitless               ratio.aucall             unitless
#> 15              unitless        ratio.aucivint.last             unitless
#> 16              unitless         ratio.aucivint.all             unitless
#> 17              unitless                   ratio.c0             unitless
#> 18              unitless                 ratio.cmin             unitless
#> 19              unitless            ratio.clast.obs             unitless
#> 20              unitless             ratio.cav.last             unitless
#> 21              unitless         ratio.cav.int.last             unitless
#> 22              unitless          ratio.cav.int.all             unitless
#> 23              unitless              ratio.cav.all             unitless
#> 24              unitless       ratio.cav.ivint.last             unitless
#> 25              unitless        ratio.cav.ivint.all             unitless
#> 26              unitless              ratio.ctrough             unitless
#> 27              unitless               ratio.cstart             unitless
#> 28              unitless                 ratio.ceoi             unitless
#> 29              unitless ratio.aucabove.predose.all             unitless
#> 30              unitless  ratio.aucabove.trough.all             unitless
#> 31              unitless                   ratio.ae             unitless
#> 32              unitless            ratio.aucivlast             unitless
#> 33              unitless             ratio.aucivall             unitless
#> 34              unitless          ratio.cav.iv.last             unitless
#> 35              unitless           ratio.cav.iv.all             unitless
#> 36              unitless       ratio.aucint.inf.obs             unitless
#> 37              unitless      ratio.aucint.inf.pred             unitless
#> 38              unitless     ratio.aucivint.inf.obs             unitless
#> 39              unitless    ratio.aucivint.inf.pred             unitless
#> 40              unitless         ratio.aucivinf.obs             unitless
#> 41              unitless        ratio.aucivinf.pred             unitless
#> 42              unitless      ratio.cav.int.inf.obs             unitless
#> 43              unitless     ratio.cav.int.inf.pred             unitless
#> 44              unitless    ratio.cav.ivint.inf.obs             unitless
#> 45              unitless   ratio.cav.ivint.inf.pred             unitless
#> 46                   g/g                 mr.auclast                  g/g
#> 47                   g/g                  mr.aucall                  g/g
#> 48                   g/g             mr.aucint.last                  g/g
#> 49                   g/g              mr.aucint.all                  g/g
#> 50                   g/g           mr.aucivint.last                  g/g
#> 51                   g/g            mr.aucivint.all                  g/g
#> 52                   g/g                      mr.c0                  g/g
#> 53                   g/g                    mr.cmax                  g/g
#> 54                   g/g                    mr.cmin                  g/g
#> 55                   g/g               mr.clast.obs                  g/g
#> 56                   g/g                mr.cav.last                  g/g
#> 57                   g/g            mr.cav.int.last                  g/g
#> 58                   g/g             mr.cav.int.all                  g/g
#> 59                   g/g                 mr.cav.all                  g/g
#> 60                   g/g          mr.cav.ivint.last                  g/g
#> 61                   g/g           mr.cav.ivint.all                  g/g
#> 62                   g/g                 mr.ctrough                  g/g
#> 63                   g/g                  mr.cstart                  g/g
#> 64                   g/g                    mr.ceoi                  g/g
#> 65                   g/g    mr.aucabove.predose.all                  g/g
#> 66                   g/g     mr.aucabove.trough.all                  g/g
#> 67                   g/g                      mr.ae                  g/g
#> 68                   g/g               mr.aucivlast                  g/g
#> 69                   g/g                mr.aucivall                  g/g
#> 70                   g/g             mr.cav.iv.last                  g/g
#> 71                   g/g              mr.cav.iv.all                  g/g
#> 72                   g/g              mr.aucinf.obs                  g/g
#> 73                   g/g             mr.aucinf.pred                  g/g
#> 74                   g/g          mr.aucint.inf.obs                  g/g
#> 75                   g/g         mr.aucint.inf.pred                  g/g
#> 76                   g/g        mr.aucivint.inf.obs                  g/g
#> 77                   g/g       mr.aucivint.inf.pred                  g/g
#> 78                   g/g            mr.aucivinf.obs                  g/g
#> 79                   g/g           mr.aucivinf.pred                  g/g
#> 80                   g/g         mr.cav.int.inf.obs                  g/g
#> 81                   g/g        mr.cav.int.inf.pred                  g/g
#> 82                   g/g       mr.cav.ivint.inf.obs                  g/g
#> 83                   g/g      mr.cav.ivint.inf.pred                  g/g
#> 84              unitless         adj_tobit_residual             unitless
#> 85              unitless             tobit_residual             unitless
#> 86              fraction                     f.last             fraction
#> 87              fraction                      f.all             fraction
#> 88              fraction                 f.int.last             fraction
#> 89              fraction                  f.int.all             fraction
#> 90              fraction                  f.inf.obs             fraction
#> 91              fraction                 f.inf.pred             fraction
#> 92              fraction              f.int.inf.obs             fraction
#> 93              fraction             f.int.inf.pred             fraction
#> 94              fraction                  f.int.obs             fraction
#> 95              fraction                 f.int.pred             fraction
#> 96              fraction                      f.obs             fraction
#> 97              fraction                     f.pred             fraction
#> 98                     %        aucivpbext.int.last                    %
#> 99                     %         aucivpbext.int.all                    %
#> 100                    %                   deg.fluc                    %
#> 101                    %                      swing                    %
#> 102                    %            aucivpbext.last                    %
#> 103                    %             aucivpbext.all                    %
#> 104                    %         aucivpbext.inf.obs                    %
#> 105                    %        aucivpbext.inf.pred                    %
#> 106                    %            aucpext.inf.obs                    %
#> 107                    %           aucpext.inf.pred                    %
#> 108                    %          aucivpext.inf.obs                    %
#> 109                    %         aucivpext.inf.pred                    %
#> 110                    %              aucivpbextall                    %
#> 111                    %          aucivpbextinf.obs                    %
#> 112                    %         aucivpbextinf.pred                    %
#> 113                    %          aucivpbextint.all                    %
#> 114                    %         aucivpbextint.last                    %
#> 115                    %             aucivpbextlast                    %
#> 116                    %                aucpext.obs                    %
#> 117                    %               aucpext.pred                    %
#> 118                count                 auclast_df                count
#> 119                count                  aucall_df                count
#> 120                count                aumclast_df                count
#> 121                count                 aumcall_df                count
#> 122                count                 count.conc                count
#> 123                count        count.conc.measured                count
#> 124                count              sparse_auc_df                count
#> 125                count             sparse_aumc_df                count
#> 126                count               aucivlast_df                count
#> 127                count                aucivall_df                count
#> 128                count              aumcivlast_df                count
#> 129                count               aumcivall_df                count
#> 130                count          lambda.z.n.points                count
#> 131                count      lambda.z.n.points.blq                count
#> 132                count              aucinf.obs_df                count
#> 133                count             aumcinf.obs_df                count
#> 134                count            aucivinf.obs_df                count
#> 135                count           aumcivinf.obs_df                count
#> 136                count                 count_conc                count
#> 137                count        count_conc_measured                count
#> 138                count      lambda.z.n.points_blq                count
#> 139                   hr                      start                   hr
#> 140                   hr                        end                   hr
#> 141                   hr                       tmax                   hr
#> 142                   hr                       tmin                   hr
#> 143                   hr                      tlast                   hr
#> 144                   hr                     tfirst                   hr
#> 145                   hr                   mrt.last                   hr
#> 146                   hr                    mrt.all                   hr
#> 147                   hr                mrt.int.all                   hr
#> 148                   hr               mrt.int.last                   hr
#> 149                   hr              mrt.ivint.all                   hr
#> 150                   hr             mrt.ivint.last                   hr
#> 151                   hr                       tlag                   hr
#> 152                   hr                     ertlst                   hr
#> 153                   hr                     ertmax                   hr
#> 154                   hr                 time.above                   hr
#> 155                   hr                  half.life                   hr
#> 156                   hr        lambda.z.time.first                   hr
#> 157                   hr         lambda.z.time.last                   hr
#> 158                   hr             thalf.eff.last                   hr
#> 159                   hr          thalf.eff.int.all                   hr
#> 160                   hr         thalf.eff.int.last                   hr
#> 161                   hr              thalf.eff.all                   hr
#> 162                   hr        thalf.eff.ivint.all                   hr
#> 163                   hr       thalf.eff.ivint.last                   hr
#> 164                   hr            mrt.sparse.last                   hr
#> 165                   hr                mrt.iv.last                   hr
#> 166                   hr                 mrt.iv.all                   hr
#> 167                   hr          thalf.eff.iv.last                   hr
#> 168                   hr           thalf.eff.iv.all                   hr
#> 169                   hr                mrt.inf.obs                   hr
#> 170                   hr               mrt.inf.pred                   hr
#> 171                   hr            mrt.int.inf.obs                   hr
#> 172                   hr           mrt.int.inf.pred                   hr
#> 173                   hr             mrt.iv.inf.obs                   hr
#> 174                   hr            mrt.iv.inf.pred                   hr
#> 175                   hr         mrt.ivint.inf.pred                   hr
#> 176                   hr          mrt.ivint.inf.obs                   hr
#> 177                   hr             mrt.md.inf.obs                   hr
#> 178                   hr            mrt.md.inf.pred                   hr
#> 179                   hr           mrt.ivmd.inf.obs                   hr
#> 180                   hr          mrt.ivmd.inf.pred                   hr
#> 181                   hr          thalf.eff.inf.obs                   hr
#> 182                   hr         thalf.eff.inf.pred                   hr
#> 183                   hr     thalf.eff.int.inf.pred                   hr
#> 184                   hr      thalf.eff.int.inf.obs                   hr
#> 185                   hr       thalf.eff.iv.inf.obs                   hr
#> 186                   hr      thalf.eff.iv.inf.pred                   hr
#> 187                   hr   thalf.eff.ivint.inf.pred                   hr
#> 188                   hr    thalf.eff.ivint.inf.obs                   hr
#> 189                   hr                 mrt.iv.obs                   hr
#> 190                   hr                mrt.iv.pred                   hr
#> 191                   hr               mrt.ivmd.obs                   hr
#> 192                   hr              mrt.ivmd.pred                   hr
#> 193                   hr                 mrt.md.obs                   hr
#> 194                   hr                mrt.md.pred                   hr
#> 195                   hr                    mrt.obs                   hr
#> 196                   hr                   mrt.pred                   hr
#> 197                   hr           thalf.eff.iv.obs                   hr
#> 198                   hr          thalf.eff.iv.pred                   hr
#> 199                   hr              thalf.eff.obs                   hr
#> 200                   hr             thalf.eff.pred                   hr
#> 201                   hr                 time_above                   hr
#> 202                 1/hr                   lambda.z                 1/hr
#> 203                 1/hr                   kel.last                 1/hr
#> 204                 1/hr                    kel.all                 1/hr
#> 205                 1/hr                kel.int.all                 1/hr
#> 206                 1/hr               kel.int.last                 1/hr
#> 207                 1/hr              kel.ivint.all                 1/hr
#> 208                 1/hr             kel.ivint.last                 1/hr
#> 209                 1/hr                kel.iv.last                 1/hr
#> 210                 1/hr                 kel.iv.all                 1/hr
#> 211                 1/hr            kel.sparse.last                 1/hr
#> 212                 1/hr                kel.inf.obs                 1/hr
#> 213                 1/hr               kel.inf.pred                 1/hr
#> 214                 1/hr             kel.iv.inf.obs                 1/hr
#> 215                 1/hr            kel.iv.inf.pred                 1/hr
#> 216                 1/hr            kel.int.inf.obs                 1/hr
#> 217                 1/hr           kel.int.inf.pred                 1/hr
#> 218                 1/hr         kel.ivint.inf.pred                 1/hr
#> 219                 1/hr          kel.ivint.inf.obs                 1/hr
#> 220                 1/hr                 kel.iv.obs                 1/hr
#> 221                 1/hr                kel.iv.pred                 1/hr
#> 222                 1/hr                    kel.obs                 1/hr
#> 223                 1/hr                   kel.pred                 1/hr
#> 224                ng/mL                         c0                ng/mL
#> 225                ng/mL                       cmax                ng/mL
#> 226                ng/mL                       cmin                ng/mL
#> 227                ng/mL                  clast.obs                ng/mL
#> 228                ng/mL                   cav.last                ng/mL
#> 229                ng/mL               cav.int.last                ng/mL
#> 230                ng/mL                cav.int.all                ng/mL
#> 231                ng/mL                    cav.all                ng/mL
#> 232                ng/mL             cav.ivint.last                ng/mL
#> 233                ng/mL              cav.ivint.all                ng/mL
#> 234                ng/mL                    ctrough                ng/mL
#> 235                ng/mL                     cstart                ng/mL
#> 236                ng/mL                       ceoi                ng/mL
#> 237                ng/mL                 clast.pred                ng/mL
#> 238                ng/mL                cav.iv.last                ng/mL
#> 239                ng/mL                 cav.iv.all                ng/mL
#> 240                ng/mL            cav.int.inf.obs                ng/mL
#> 241                ng/mL           cav.int.inf.pred                ng/mL
#> 242                ng/mL          cav.ivint.inf.obs                ng/mL
#> 243                ng/mL         cav.ivint.inf.pred                ng/mL
#> 244                ng/mL                        cav                ng/mL
#> 245                   mg                         ae                   mg
#> 246           mg/(mg/kg)                         fe           mg/(mg/kg)
#> 247                mg/kg                    totdose                mg/kg
#> 248      (ng/mL)/(mg/kg)                    cmax.dn      (ng/mL)/(mg/kg)
#> 249      (ng/mL)/(mg/kg)                    cmin.dn      (ng/mL)/(mg/kg)
#> 250      (ng/mL)/(mg/kg)               clast.obs.dn      (ng/mL)/(mg/kg)
#> 251      (ng/mL)/(mg/kg)              clast.pred.dn      (ng/mL)/(mg/kg)
#> 252      (ng/mL)/(mg/kg)                cav.last.dn      (ng/mL)/(mg/kg)
#> 253      (ng/mL)/(mg/kg)                 ctrough.dn      (ng/mL)/(mg/kg)
#> 254      (ng/mL)/(mg/kg)                     cav.dn      (ng/mL)/(mg/kg)
#> 255      (mg/kg)/(ng/mL)                   vss.last                mL/kg
#> 256      (mg/kg)/(ng/mL)                    vss.all                mL/kg
#> 257      (mg/kg)/(ng/mL)                vss.int.all                mL/kg
#> 258      (mg/kg)/(ng/mL)               vss.int.last                mL/kg
#> 259      (mg/kg)/(ng/mL)              vss.ivint.all                mL/kg
#> 260      (mg/kg)/(ng/mL)             vss.ivint.last                mL/kg
#> 261      (mg/kg)/(ng/mL)                     vz.all                mL/kg
#> 262      (mg/kg)/(ng/mL)                 vz.int.all                mL/kg
#> 263      (mg/kg)/(ng/mL)                vz.int.last                mL/kg
#> 264      (mg/kg)/(ng/mL)                  vz.iv.all                mL/kg
#> 265      (mg/kg)/(ng/mL)                 vz.iv.last                mL/kg
#> 266      (mg/kg)/(ng/mL)               vz.ivint.all                mL/kg
#> 267      (mg/kg)/(ng/mL)              vz.ivint.last                mL/kg
#> 268      (mg/kg)/(ng/mL)                    vz.last                mL/kg
#> 269      (mg/kg)/(ng/mL)             vz.sparse.last                mL/kg
#> 270      (mg/kg)/(ng/mL)                vss.iv.last                mL/kg
#> 271      (mg/kg)/(ng/mL)                 vss.iv.all                mL/kg
#> 272      (mg/kg)/(ng/mL)            vss.sparse.last                mL/kg
#> 273      (mg/kg)/(ng/mL)                 vz.inf.obs                mL/kg
#> 274      (mg/kg)/(ng/mL)                vz.inf.pred                mL/kg
#> 275      (mg/kg)/(ng/mL)             vz.int.inf.obs                mL/kg
#> 276      (mg/kg)/(ng/mL)            vz.int.inf.pred                mL/kg
#> 277      (mg/kg)/(ng/mL)              vz.iv.inf.obs                mL/kg
#> 278      (mg/kg)/(ng/mL)             vz.iv.inf.pred                mL/kg
#> 279      (mg/kg)/(ng/mL)          vz.ivint.inf.pred                mL/kg
#> 280      (mg/kg)/(ng/mL)           vz.ivint.inf.obs                mL/kg
#> 281      (mg/kg)/(ng/mL)                vss.inf.obs                mL/kg
#> 282      (mg/kg)/(ng/mL)               vss.inf.pred                mL/kg
#> 283      (mg/kg)/(ng/mL)             vss.iv.inf.obs                mL/kg
#> 284      (mg/kg)/(ng/mL)            vss.iv.inf.pred                mL/kg
#> 285      (mg/kg)/(ng/mL)             vss.md.inf.obs                mL/kg
#> 286      (mg/kg)/(ng/mL)            vss.md.inf.pred                mL/kg
#> 287      (mg/kg)/(ng/mL)           vss.ivmd.inf.obs                mL/kg
#> 288      (mg/kg)/(ng/mL)          vss.ivmd.inf.pred                mL/kg
#> 289      (mg/kg)/(ng/mL)            vss.int.inf.obs                mL/kg
#> 290      (mg/kg)/(ng/mL)           vss.int.inf.pred                mL/kg
#> 291      (mg/kg)/(ng/mL)         vss.ivint.inf.pred                mL/kg
#> 292      (mg/kg)/(ng/mL)          vss.ivint.inf.obs                mL/kg
#> 293      (mg/kg)/(ng/mL)                 vss.iv.obs                mL/kg
#> 294      (mg/kg)/(ng/mL)                vss.iv.pred                mL/kg
#> 295      (mg/kg)/(ng/mL)               vss.ivmd.obs                mL/kg
#> 296      (mg/kg)/(ng/mL)              vss.ivmd.pred                mL/kg
#> 297      (mg/kg)/(ng/mL)                 vss.md.obs                mL/kg
#> 298      (mg/kg)/(ng/mL)                vss.md.pred                mL/kg
#> 299      (mg/kg)/(ng/mL)                    vss.obs                mL/kg
#> 300      (mg/kg)/(ng/mL)                   vss.pred                mL/kg
#> 301      (mg/kg)/(ng/mL)                  vz.iv.obs                mL/kg
#> 302      (mg/kg)/(ng/mL)                 vz.iv.pred                mL/kg
#> 303      (mg/kg)/(ng/mL)                     vz.obs                mL/kg
#> 304      (mg/kg)/(ng/mL)                    vz.pred                mL/kg
#> 305           mg/(ng/mL)                      volpk                    L
#> 306             hr*ng/mL                    auclast             hr*ng/mL
#> 307             hr*ng/mL                 auclast_se             hr*ng/mL
#> 308             hr*ng/mL                     aucall             hr*ng/mL
#> 309             hr*ng/mL                  aucall_se             hr*ng/mL
#> 310             hr*ng/mL                aucint.last             hr*ng/mL
#> 311             hr*ng/mL                 aucint.all             hr*ng/mL
#> 312             hr*ng/mL              aucivint.last             hr*ng/mL
#> 313             hr*ng/mL               aucivint.all             hr*ng/mL
#> 314             hr*ng/mL       aucabove.predose.all             hr*ng/mL
#> 315             hr*ng/mL        aucabove.trough.all             hr*ng/mL
#> 316             hr*ng/mL             sparse_auclast             hr*ng/mL
#> 317             hr*ng/mL              sparse_auc_se             hr*ng/mL
#> 318             hr*ng/mL                  aucivlast             hr*ng/mL
#> 319             hr*ng/mL               aucivlast_se             hr*ng/mL
#> 320             hr*ng/mL                   aucivall             hr*ng/mL
#> 321             hr*ng/mL                aucivall_se             hr*ng/mL
#> 322             hr*ng/mL                 aucinf.obs             hr*ng/mL
#> 323             hr*ng/mL              aucinf.obs_se             hr*ng/mL
#> 324             hr*ng/mL                aucinf.pred             hr*ng/mL
#> 325             hr*ng/mL             aucint.inf.obs             hr*ng/mL
#> 326             hr*ng/mL            aucint.inf.pred             hr*ng/mL
#> 327             hr*ng/mL           aucivint.inf.obs             hr*ng/mL
#> 328             hr*ng/mL          aucivint.inf.pred             hr*ng/mL
#> 329             hr*ng/mL               aucivinf.obs             hr*ng/mL
#> 330             hr*ng/mL            aucivinf.obs_se             hr*ng/mL
#> 331             hr*ng/mL              aucivinf.pred             hr*ng/mL
#> 332             hr*ng/mL            aucint.all.dose             hr*ng/mL
#> 333             hr*ng/mL        aucint.inf.obs.dose             hr*ng/mL
#> 334             hr*ng/mL       aucint.inf.pred.dose             hr*ng/mL
#> 335             hr*ng/mL           aucint.last.dose             hr*ng/mL
#> 336           hr^2*ng/mL                   aumclast           hr^2*ng/mL
#> 337           hr^2*ng/mL                aumclast_se           hr^2*ng/mL
#> 338           hr^2*ng/mL                    aumcall           hr^2*ng/mL
#> 339           hr^2*ng/mL                 aumcall_se           hr^2*ng/mL
#> 340           hr^2*ng/mL               aumcint.last           hr^2*ng/mL
#> 341           hr^2*ng/mL                aumcint.all           hr^2*ng/mL
#> 342           hr^2*ng/mL             aumcivint.last           hr^2*ng/mL
#> 343           hr^2*ng/mL              aumcivint.all           hr^2*ng/mL
#> 344           hr^2*ng/mL            sparse_aumclast           hr^2*ng/mL
#> 345           hr^2*ng/mL             sparse_aumc_se           hr^2*ng/mL
#> 346           hr^2*ng/mL                 aumcivlast           hr^2*ng/mL
#> 347           hr^2*ng/mL              aumcivlast_se           hr^2*ng/mL
#> 348           hr^2*ng/mL                  aumcivall           hr^2*ng/mL
#> 349           hr^2*ng/mL               aumcivall_se           hr^2*ng/mL
#> 350           hr^2*ng/mL                aumcinf.obs           hr^2*ng/mL
#> 351           hr^2*ng/mL             aumcinf.obs_se           hr^2*ng/mL
#> 352           hr^2*ng/mL               aumcinf.pred           hr^2*ng/mL
#> 353           hr^2*ng/mL            aumcint.inf.obs           hr^2*ng/mL
#> 354           hr^2*ng/mL           aumcint.inf.pred           hr^2*ng/mL
#> 355           hr^2*ng/mL         aumcivint.inf.pred           hr^2*ng/mL
#> 356           hr^2*ng/mL          aumcivint.inf.obs           hr^2*ng/mL
#> 357           hr^2*ng/mL              aumcivinf.obs           hr^2*ng/mL
#> 358           hr^2*ng/mL           aumcivinf.obs_se           hr^2*ng/mL
#> 359           hr^2*ng/mL             aumcivinf.pred           hr^2*ng/mL
#> 360           hr^2*ng/mL           aumcint.all.dose           hr^2*ng/mL
#> 361           hr^2*ng/mL       aumcint.inf.obs.dose           hr^2*ng/mL
#> 362           hr^2*ng/mL      aumcint.inf.pred.dose           hr^2*ng/mL
#> 363           hr^2*ng/mL          aumcint.last.dose           hr^2*ng/mL
#> 364                mg/hr                      ermax                mg/hr
#> 365                mg/hr                      erint                mg/hr
#> 366                mg/hr                      erlst                mg/hr
#> 367   (hr*ng/mL)/(mg/kg)                 auclast.dn   (hr*ng/mL)/(mg/kg)
#> 368   (hr*ng/mL)/(mg/kg)                  aucall.dn   (hr*ng/mL)/(mg/kg)
#> 369   (hr*ng/mL)/(mg/kg)              aucinf.obs.dn   (hr*ng/mL)/(mg/kg)
#> 370   (hr*ng/mL)/(mg/kg)             aucinf.pred.dn   (hr*ng/mL)/(mg/kg)
#> 371 (hr^2*ng/mL)/(mg/kg)                aumclast.dn (hr^2*ng/mL)/(mg/kg)
#> 372 (hr^2*ng/mL)/(mg/kg)                 aumcall.dn (hr^2*ng/mL)/(mg/kg)
#> 373 (hr^2*ng/mL)/(mg/kg)             aumcinf.obs.dn (hr^2*ng/mL)/(mg/kg)
#> 374 (hr^2*ng/mL)/(mg/kg)            aumcinf.pred.dn (hr^2*ng/mL)/(mg/kg)
#> 375   (mg/kg)/(hr*ng/mL)                    cl.last             mL/kg/hr
#> 376   (mg/kg)/(hr*ng/mL)                     cl.all             mL/kg/hr
#> 377   (mg/kg)/(hr*ng/mL)                 cl.int.all             mL/kg/hr
#> 378   (mg/kg)/(hr*ng/mL)                cl.int.last             mL/kg/hr
#> 379   (mg/kg)/(hr*ng/mL)               cl.ivint.all             mL/kg/hr
#> 380   (mg/kg)/(hr*ng/mL)              cl.ivint.last             mL/kg/hr
#> 381   (mg/kg)/(hr*ng/mL)                  cl.iv.all             mL/kg/hr
#> 382   (mg/kg)/(hr*ng/mL)                 cl.iv.last             mL/kg/hr
#> 383   (mg/kg)/(hr*ng/mL)             cl.sparse.last             mL/kg/hr
#> 384   (mg/kg)/(hr*ng/mL)                 cl.inf.obs             mL/kg/hr
#> 385   (mg/kg)/(hr*ng/mL)                cl.inf.pred             mL/kg/hr
#> 386   (mg/kg)/(hr*ng/mL)             cl.int.inf.obs             mL/kg/hr
#> 387   (mg/kg)/(hr*ng/mL)            cl.int.inf.pred             mL/kg/hr
#> 388   (mg/kg)/(hr*ng/mL)              cl.iv.inf.obs             mL/kg/hr
#> 389   (mg/kg)/(hr*ng/mL)             cl.iv.inf.pred             mL/kg/hr
#> 390   (mg/kg)/(hr*ng/mL)          cl.ivint.inf.pred             mL/kg/hr
#> 391   (mg/kg)/(hr*ng/mL)           cl.ivint.inf.obs             mL/kg/hr
#> 392   (mg/kg)/(hr*ng/mL)                  cl.iv.obs             mL/kg/hr
#> 393   (mg/kg)/(hr*ng/mL)                 cl.iv.pred             mL/kg/hr
#> 394   (mg/kg)/(hr*ng/mL)                     cl.obs             mL/kg/hr
#> 395   (mg/kg)/(hr*ng/mL)                    cl.pred             mL/kg/hr
#> 396        mg/(hr*ng/mL)                   clr.last                 L/hr
#> 397        mg/(hr*ng/mL)           clr.int.inf.pred                 L/hr
#> 398        mg/(hr*ng/mL)            clr.int.inf.obs                 L/hr
#> 399        mg/(hr*ng/mL)                clr.int.all                 L/hr
#> 400        mg/(hr*ng/mL)               clr.int.last                 L/hr
#> 401        mg/(hr*ng/mL)                    clr.all                 L/hr
#> 402        mg/(hr*ng/mL)                clr.inf.obs                 L/hr
#> 403        mg/(hr*ng/mL)               clr.inf.pred                 L/hr
#> 404        mg/(hr*ng/mL)                    clr.obs                 L/hr
#> 405        mg/(hr*ng/mL)                   clr.pred                 L/hr
#>     conversion_factor
#> 1               1e+00
#> 2               1e+00
#> 3               1e+00
#> 4               1e+00
#> 5               1e+00
#> 6               1e+00
#> 7               1e+00
#> 8               1e+00
#> 9               1e+00
#> 10              1e+00
#> 11              1e+00
#> 12              1e+00
#> 13              1e+00
#> 14              1e+00
#> 15              1e+00
#> 16              1e+00
#> 17              1e+00
#> 18              1e+00
#> 19              1e+00
#> 20              1e+00
#> 21              1e+00
#> 22              1e+00
#> 23              1e+00
#> 24              1e+00
#> 25              1e+00
#> 26              1e+00
#> 27              1e+00
#> 28              1e+00
#> 29              1e+00
#> 30              1e+00
#> 31              1e+00
#> 32              1e+00
#> 33              1e+00
#> 34              1e+00
#> 35              1e+00
#> 36              1e+00
#> 37              1e+00
#> 38              1e+00
#> 39              1e+00
#> 40              1e+00
#> 41              1e+00
#> 42              1e+00
#> 43              1e+00
#> 44              1e+00
#> 45              1e+00
#> 46              1e+00
#> 47              1e+00
#> 48              1e+00
#> 49              1e+00
#> 50              1e+00
#> 51              1e+00
#> 52              1e+00
#> 53              1e+00
#> 54              1e+00
#> 55              1e+00
#> 56              1e+00
#> 57              1e+00
#> 58              1e+00
#> 59              1e+00
#> 60              1e+00
#> 61              1e+00
#> 62              1e+00
#> 63              1e+00
#> 64              1e+00
#> 65              1e+00
#> 66              1e+00
#> 67              1e+00
#> 68              1e+00
#> 69              1e+00
#> 70              1e+00
#> 71              1e+00
#> 72              1e+00
#> 73              1e+00
#> 74              1e+00
#> 75              1e+00
#> 76              1e+00
#> 77              1e+00
#> 78              1e+00
#> 79              1e+00
#> 80              1e+00
#> 81              1e+00
#> 82              1e+00
#> 83              1e+00
#> 84              1e+00
#> 85              1e+00
#> 86              1e+00
#> 87              1e+00
#> 88              1e+00
#> 89              1e+00
#> 90              1e+00
#> 91              1e+00
#> 92              1e+00
#> 93              1e+00
#> 94              1e+00
#> 95              1e+00
#> 96              1e+00
#> 97              1e+00
#> 98              1e+00
#> 99              1e+00
#> 100             1e+00
#> 101             1e+00
#> 102             1e+00
#> 103             1e+00
#> 104             1e+00
#> 105             1e+00
#> 106             1e+00
#> 107             1e+00
#> 108             1e+00
#> 109             1e+00
#> 110             1e+00
#> 111             1e+00
#> 112             1e+00
#> 113             1e+00
#> 114             1e+00
#> 115             1e+00
#> 116             1e+00
#> 117             1e+00
#> 118             1e+00
#> 119             1e+00
#> 120             1e+00
#> 121             1e+00
#> 122             1e+00
#> 123             1e+00
#> 124             1e+00
#> 125             1e+00
#> 126             1e+00
#> 127             1e+00
#> 128             1e+00
#> 129             1e+00
#> 130             1e+00
#> 131             1e+00
#> 132             1e+00
#> 133             1e+00
#> 134             1e+00
#> 135             1e+00
#> 136             1e+00
#> 137             1e+00
#> 138             1e+00
#> 139             1e+00
#> 140             1e+00
#> 141             1e+00
#> 142             1e+00
#> 143             1e+00
#> 144             1e+00
#> 145             1e+00
#> 146             1e+00
#> 147             1e+00
#> 148             1e+00
#> 149             1e+00
#> 150             1e+00
#> 151             1e+00
#> 152             1e+00
#> 153             1e+00
#> 154             1e+00
#> 155             1e+00
#> 156             1e+00
#> 157             1e+00
#> 158             1e+00
#> 159             1e+00
#> 160             1e+00
#> 161             1e+00
#> 162             1e+00
#> 163             1e+00
#> 164             1e+00
#> 165             1e+00
#> 166             1e+00
#> 167             1e+00
#> 168             1e+00
#> 169             1e+00
#> 170             1e+00
#> 171             1e+00
#> 172             1e+00
#> 173             1e+00
#> 174             1e+00
#> 175             1e+00
#> 176             1e+00
#> 177             1e+00
#> 178             1e+00
#> 179             1e+00
#> 180             1e+00
#> 181             1e+00
#> 182             1e+00
#> 183             1e+00
#> 184             1e+00
#> 185             1e+00
#> 186             1e+00
#> 187             1e+00
#> 188             1e+00
#> 189             1e+00
#> 190             1e+00
#> 191             1e+00
#> 192             1e+00
#> 193             1e+00
#> 194             1e+00
#> 195             1e+00
#> 196             1e+00
#> 197             1e+00
#> 198             1e+00
#> 199             1e+00
#> 200             1e+00
#> 201             1e+00
#> 202             1e+00
#> 203             1e+00
#> 204             1e+00
#> 205             1e+00
#> 206             1e+00
#> 207             1e+00
#> 208             1e+00
#> 209             1e+00
#> 210             1e+00
#> 211             1e+00
#> 212             1e+00
#> 213             1e+00
#> 214             1e+00
#> 215             1e+00
#> 216             1e+00
#> 217             1e+00
#> 218             1e+00
#> 219             1e+00
#> 220             1e+00
#> 221             1e+00
#> 222             1e+00
#> 223             1e+00
#> 224             1e+00
#> 225             1e+00
#> 226             1e+00
#> 227             1e+00
#> 228             1e+00
#> 229             1e+00
#> 230             1e+00
#> 231             1e+00
#> 232             1e+00
#> 233             1e+00
#> 234             1e+00
#> 235             1e+00
#> 236             1e+00
#> 237             1e+00
#> 238             1e+00
#> 239             1e+00
#> 240             1e+00
#> 241             1e+00
#> 242             1e+00
#> 243             1e+00
#> 244             1e+00
#> 245             1e+00
#> 246             1e+00
#> 247             1e+00
#> 248             1e+00
#> 249             1e+00
#> 250             1e+00
#> 251             1e+00
#> 252             1e+00
#> 253             1e+00
#> 254             1e+00
#> 255             1e+06
#> 256             1e+06
#> 257             1e+06
#> 258             1e+06
#> 259             1e+06
#> 260             1e+06
#> 261             1e+06
#> 262             1e+06
#> 263             1e+06
#> 264             1e+06
#> 265             1e+06
#> 266             1e+06
#> 267             1e+06
#> 268             1e+06
#> 269             1e+06
#> 270             1e+06
#> 271             1e+06
#> 272             1e+06
#> 273             1e+06
#> 274             1e+06
#> 275             1e+06
#> 276             1e+06
#> 277             1e+06
#> 278             1e+06
#> 279             1e+06
#> 280             1e+06
#> 281             1e+06
#> 282             1e+06
#> 283             1e+06
#> 284             1e+06
#> 285             1e+06
#> 286             1e+06
#> 287             1e+06
#> 288             1e+06
#> 289             1e+06
#> 290             1e+06
#> 291             1e+06
#> 292             1e+06
#> 293             1e+06
#> 294             1e+06
#> 295             1e+06
#> 296             1e+06
#> 297             1e+06
#> 298             1e+06
#> 299             1e+06
#> 300             1e+06
#> 301             1e+06
#> 302             1e+06
#> 303             1e+06
#> 304             1e+06
#> 305             1e+03
#> 306             1e+00
#> 307             1e+00
#> 308             1e+00
#> 309             1e+00
#> 310             1e+00
#> 311             1e+00
#> 312             1e+00
#> 313             1e+00
#> 314             1e+00
#> 315             1e+00
#> 316             1e+00
#> 317             1e+00
#> 318             1e+00
#> 319             1e+00
#> 320             1e+00
#> 321             1e+00
#> 322             1e+00
#> 323             1e+00
#> 324             1e+00
#> 325             1e+00
#> 326             1e+00
#> 327             1e+00
#> 328             1e+00
#> 329             1e+00
#> 330             1e+00
#> 331             1e+00
#> 332             1e+00
#> 333             1e+00
#> 334             1e+00
#> 335             1e+00
#> 336             1e+00
#> 337             1e+00
#> 338             1e+00
#> 339             1e+00
#> 340             1e+00
#> 341             1e+00
#> 342             1e+00
#> 343             1e+00
#> 344             1e+00
#> 345             1e+00
#> 346             1e+00
#> 347             1e+00
#> 348             1e+00
#> 349             1e+00
#> 350             1e+00
#> 351             1e+00
#> 352             1e+00
#> 353             1e+00
#> 354             1e+00
#> 355             1e+00
#> 356             1e+00
#> 357             1e+00
#> 358             1e+00
#> 359             1e+00
#> 360             1e+00
#> 361             1e+00
#> 362             1e+00
#> 363             1e+00
#> 364             1e+00
#> 365             1e+00
#> 366             1e+00
#> 367             1e+00
#> 368             1e+00
#> 369             1e+00
#> 370             1e+00
#> 371             1e+00
#> 372             1e+00
#> 373             1e+00
#> 374             1e+00
#> 375             1e+06
#> 376             1e+06
#> 377             1e+06
#> 378             1e+06
#> 379             1e+06
#> 380             1e+06
#> 381             1e+06
#> 382             1e+06
#> 383             1e+06
#> 384             1e+06
#> 385             1e+06
#> 386             1e+06
#> 387             1e+06
#> 388             1e+06
#> 389             1e+06
#> 390             1e+06
#> 391             1e+06
#> 392             1e+06
#> 393             1e+06
#> 394             1e+06
#> 395             1e+06
#> 396             1e+03
#> 397             1e+03
#> 398             1e+03
#> 399             1e+03
#> 400             1e+03
#> 401             1e+03
#> 402             1e+03
#> 403             1e+03
#> 404             1e+03
#> 405             1e+03
# Automatic unit conversion needs the units package
pknca_units_table(
  concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr",
  # Convert clearance and volume units to more understandable units with
  # automatic unit conversion
  conversions=data.frame(
    PPORRESU=c("(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)"),
    PPSTRESU=c("mL/kg/hr", "mL/kg")
  )
)
#>                 PPORRESU                   PPTESTCD             PPSTRESU
#> 1               unitless                        ptr             unitless
#> 2               unitless                 ratio.cmax             unitless
#> 3               unitless              ratio.auclast             unitless
#> 4               unitless          ratio.aucint.last             unitless
#> 5               unitless           ratio.aucint.all             unitless
#> 6               unitless                  r.squared             unitless
#> 7               unitless              adj.r.squared             unitless
#> 8               unitless            lambda.z.corrxy             unitless
#> 9               unitless                 span.ratio             unitless
#> 10              unitless             tobit.residual             unitless
#> 11              unitless         adj.tobit.residual             unitless
#> 12              unitless           ratio.aucinf.obs             unitless
#> 13              unitless          ratio.aucinf.pred             unitless
#> 14              unitless               ratio.aucall             unitless
#> 15              unitless        ratio.aucivint.last             unitless
#> 16              unitless         ratio.aucivint.all             unitless
#> 17              unitless                   ratio.c0             unitless
#> 18              unitless                 ratio.cmin             unitless
#> 19              unitless            ratio.clast.obs             unitless
#> 20              unitless             ratio.cav.last             unitless
#> 21              unitless         ratio.cav.int.last             unitless
#> 22              unitless          ratio.cav.int.all             unitless
#> 23              unitless              ratio.cav.all             unitless
#> 24              unitless       ratio.cav.ivint.last             unitless
#> 25              unitless        ratio.cav.ivint.all             unitless
#> 26              unitless              ratio.ctrough             unitless
#> 27              unitless               ratio.cstart             unitless
#> 28              unitless                 ratio.ceoi             unitless
#> 29              unitless ratio.aucabove.predose.all             unitless
#> 30              unitless  ratio.aucabove.trough.all             unitless
#> 31              unitless                   ratio.ae             unitless
#> 32              unitless            ratio.aucivlast             unitless
#> 33              unitless             ratio.aucivall             unitless
#> 34              unitless          ratio.cav.iv.last             unitless
#> 35              unitless           ratio.cav.iv.all             unitless
#> 36              unitless       ratio.aucint.inf.obs             unitless
#> 37              unitless      ratio.aucint.inf.pred             unitless
#> 38              unitless     ratio.aucivint.inf.obs             unitless
#> 39              unitless    ratio.aucivint.inf.pred             unitless
#> 40              unitless         ratio.aucivinf.obs             unitless
#> 41              unitless        ratio.aucivinf.pred             unitless
#> 42              unitless      ratio.cav.int.inf.obs             unitless
#> 43              unitless     ratio.cav.int.inf.pred             unitless
#> 44              unitless    ratio.cav.ivint.inf.obs             unitless
#> 45              unitless   ratio.cav.ivint.inf.pred             unitless
#> 46                   g/g                 mr.auclast                  g/g
#> 47                   g/g                  mr.aucall                  g/g
#> 48                   g/g             mr.aucint.last                  g/g
#> 49                   g/g              mr.aucint.all                  g/g
#> 50                   g/g           mr.aucivint.last                  g/g
#> 51                   g/g            mr.aucivint.all                  g/g
#> 52                   g/g                      mr.c0                  g/g
#> 53                   g/g                    mr.cmax                  g/g
#> 54                   g/g                    mr.cmin                  g/g
#> 55                   g/g               mr.clast.obs                  g/g
#> 56                   g/g                mr.cav.last                  g/g
#> 57                   g/g            mr.cav.int.last                  g/g
#> 58                   g/g             mr.cav.int.all                  g/g
#> 59                   g/g                 mr.cav.all                  g/g
#> 60                   g/g          mr.cav.ivint.last                  g/g
#> 61                   g/g           mr.cav.ivint.all                  g/g
#> 62                   g/g                 mr.ctrough                  g/g
#> 63                   g/g                  mr.cstart                  g/g
#> 64                   g/g                    mr.ceoi                  g/g
#> 65                   g/g    mr.aucabove.predose.all                  g/g
#> 66                   g/g     mr.aucabove.trough.all                  g/g
#> 67                   g/g                      mr.ae                  g/g
#> 68                   g/g               mr.aucivlast                  g/g
#> 69                   g/g                mr.aucivall                  g/g
#> 70                   g/g             mr.cav.iv.last                  g/g
#> 71                   g/g              mr.cav.iv.all                  g/g
#> 72                   g/g              mr.aucinf.obs                  g/g
#> 73                   g/g             mr.aucinf.pred                  g/g
#> 74                   g/g          mr.aucint.inf.obs                  g/g
#> 75                   g/g         mr.aucint.inf.pred                  g/g
#> 76                   g/g        mr.aucivint.inf.obs                  g/g
#> 77                   g/g       mr.aucivint.inf.pred                  g/g
#> 78                   g/g            mr.aucivinf.obs                  g/g
#> 79                   g/g           mr.aucivinf.pred                  g/g
#> 80                   g/g         mr.cav.int.inf.obs                  g/g
#> 81                   g/g        mr.cav.int.inf.pred                  g/g
#> 82                   g/g       mr.cav.ivint.inf.obs                  g/g
#> 83                   g/g      mr.cav.ivint.inf.pred                  g/g
#> 84              unitless         adj_tobit_residual             unitless
#> 85              unitless             tobit_residual             unitless
#> 86              fraction                     f.last             fraction
#> 87              fraction                      f.all             fraction
#> 88              fraction                 f.int.last             fraction
#> 89              fraction                  f.int.all             fraction
#> 90              fraction                  f.inf.obs             fraction
#> 91              fraction                 f.inf.pred             fraction
#> 92              fraction              f.int.inf.obs             fraction
#> 93              fraction             f.int.inf.pred             fraction
#> 94              fraction                  f.int.obs             fraction
#> 95              fraction                 f.int.pred             fraction
#> 96              fraction                      f.obs             fraction
#> 97              fraction                     f.pred             fraction
#> 98                     %        aucivpbext.int.last                    %
#> 99                     %         aucivpbext.int.all                    %
#> 100                    %                   deg.fluc                    %
#> 101                    %                      swing                    %
#> 102                    %            aucivpbext.last                    %
#> 103                    %             aucivpbext.all                    %
#> 104                    %         aucivpbext.inf.obs                    %
#> 105                    %        aucivpbext.inf.pred                    %
#> 106                    %            aucpext.inf.obs                    %
#> 107                    %           aucpext.inf.pred                    %
#> 108                    %          aucivpext.inf.obs                    %
#> 109                    %         aucivpext.inf.pred                    %
#> 110                    %              aucivpbextall                    %
#> 111                    %          aucivpbextinf.obs                    %
#> 112                    %         aucivpbextinf.pred                    %
#> 113                    %          aucivpbextint.all                    %
#> 114                    %         aucivpbextint.last                    %
#> 115                    %             aucivpbextlast                    %
#> 116                    %                aucpext.obs                    %
#> 117                    %               aucpext.pred                    %
#> 118                count                 auclast_df                count
#> 119                count                  aucall_df                count
#> 120                count                aumclast_df                count
#> 121                count                 aumcall_df                count
#> 122                count                 count.conc                count
#> 123                count        count.conc.measured                count
#> 124                count              sparse_auc_df                count
#> 125                count             sparse_aumc_df                count
#> 126                count               aucivlast_df                count
#> 127                count                aucivall_df                count
#> 128                count              aumcivlast_df                count
#> 129                count               aumcivall_df                count
#> 130                count          lambda.z.n.points                count
#> 131                count      lambda.z.n.points.blq                count
#> 132                count              aucinf.obs_df                count
#> 133                count             aumcinf.obs_df                count
#> 134                count            aucivinf.obs_df                count
#> 135                count           aumcivinf.obs_df                count
#> 136                count                 count_conc                count
#> 137                count        count_conc_measured                count
#> 138                count      lambda.z.n.points_blq                count
#> 139                   hr                      start                   hr
#> 140                   hr                        end                   hr
#> 141                   hr                       tmax                   hr
#> 142                   hr                       tmin                   hr
#> 143                   hr                      tlast                   hr
#> 144                   hr                     tfirst                   hr
#> 145                   hr                   mrt.last                   hr
#> 146                   hr                    mrt.all                   hr
#> 147                   hr                mrt.int.all                   hr
#> 148                   hr               mrt.int.last                   hr
#> 149                   hr              mrt.ivint.all                   hr
#> 150                   hr             mrt.ivint.last                   hr
#> 151                   hr                       tlag                   hr
#> 152                   hr                     ertlst                   hr
#> 153                   hr                     ertmax                   hr
#> 154                   hr                 time.above                   hr
#> 155                   hr                  half.life                   hr
#> 156                   hr        lambda.z.time.first                   hr
#> 157                   hr         lambda.z.time.last                   hr
#> 158                   hr             thalf.eff.last                   hr
#> 159                   hr          thalf.eff.int.all                   hr
#> 160                   hr         thalf.eff.int.last                   hr
#> 161                   hr              thalf.eff.all                   hr
#> 162                   hr        thalf.eff.ivint.all                   hr
#> 163                   hr       thalf.eff.ivint.last                   hr
#> 164                   hr            mrt.sparse.last                   hr
#> 165                   hr                mrt.iv.last                   hr
#> 166                   hr                 mrt.iv.all                   hr
#> 167                   hr          thalf.eff.iv.last                   hr
#> 168                   hr           thalf.eff.iv.all                   hr
#> 169                   hr                mrt.inf.obs                   hr
#> 170                   hr               mrt.inf.pred                   hr
#> 171                   hr            mrt.int.inf.obs                   hr
#> 172                   hr           mrt.int.inf.pred                   hr
#> 173                   hr             mrt.iv.inf.obs                   hr
#> 174                   hr            mrt.iv.inf.pred                   hr
#> 175                   hr         mrt.ivint.inf.pred                   hr
#> 176                   hr          mrt.ivint.inf.obs                   hr
#> 177                   hr             mrt.md.inf.obs                   hr
#> 178                   hr            mrt.md.inf.pred                   hr
#> 179                   hr           mrt.ivmd.inf.obs                   hr
#> 180                   hr          mrt.ivmd.inf.pred                   hr
#> 181                   hr          thalf.eff.inf.obs                   hr
#> 182                   hr         thalf.eff.inf.pred                   hr
#> 183                   hr     thalf.eff.int.inf.pred                   hr
#> 184                   hr      thalf.eff.int.inf.obs                   hr
#> 185                   hr       thalf.eff.iv.inf.obs                   hr
#> 186                   hr      thalf.eff.iv.inf.pred                   hr
#> 187                   hr   thalf.eff.ivint.inf.pred                   hr
#> 188                   hr    thalf.eff.ivint.inf.obs                   hr
#> 189                   hr                 mrt.iv.obs                   hr
#> 190                   hr                mrt.iv.pred                   hr
#> 191                   hr               mrt.ivmd.obs                   hr
#> 192                   hr              mrt.ivmd.pred                   hr
#> 193                   hr                 mrt.md.obs                   hr
#> 194                   hr                mrt.md.pred                   hr
#> 195                   hr                    mrt.obs                   hr
#> 196                   hr                   mrt.pred                   hr
#> 197                   hr           thalf.eff.iv.obs                   hr
#> 198                   hr          thalf.eff.iv.pred                   hr
#> 199                   hr              thalf.eff.obs                   hr
#> 200                   hr             thalf.eff.pred                   hr
#> 201                   hr                 time_above                   hr
#> 202                 1/hr                   lambda.z                 1/hr
#> 203                 1/hr                   kel.last                 1/hr
#> 204                 1/hr                    kel.all                 1/hr
#> 205                 1/hr                kel.int.all                 1/hr
#> 206                 1/hr               kel.int.last                 1/hr
#> 207                 1/hr              kel.ivint.all                 1/hr
#> 208                 1/hr             kel.ivint.last                 1/hr
#> 209                 1/hr                kel.iv.last                 1/hr
#> 210                 1/hr                 kel.iv.all                 1/hr
#> 211                 1/hr            kel.sparse.last                 1/hr
#> 212                 1/hr                kel.inf.obs                 1/hr
#> 213                 1/hr               kel.inf.pred                 1/hr
#> 214                 1/hr             kel.iv.inf.obs                 1/hr
#> 215                 1/hr            kel.iv.inf.pred                 1/hr
#> 216                 1/hr            kel.int.inf.obs                 1/hr
#> 217                 1/hr           kel.int.inf.pred                 1/hr
#> 218                 1/hr         kel.ivint.inf.pred                 1/hr
#> 219                 1/hr          kel.ivint.inf.obs                 1/hr
#> 220                 1/hr                 kel.iv.obs                 1/hr
#> 221                 1/hr                kel.iv.pred                 1/hr
#> 222                 1/hr                    kel.obs                 1/hr
#> 223                 1/hr                   kel.pred                 1/hr
#> 224                ng/mL                         c0                ng/mL
#> 225                ng/mL                       cmax                ng/mL
#> 226                ng/mL                       cmin                ng/mL
#> 227                ng/mL                  clast.obs                ng/mL
#> 228                ng/mL                   cav.last                ng/mL
#> 229                ng/mL               cav.int.last                ng/mL
#> 230                ng/mL                cav.int.all                ng/mL
#> 231                ng/mL                    cav.all                ng/mL
#> 232                ng/mL             cav.ivint.last                ng/mL
#> 233                ng/mL              cav.ivint.all                ng/mL
#> 234                ng/mL                    ctrough                ng/mL
#> 235                ng/mL                     cstart                ng/mL
#> 236                ng/mL                       ceoi                ng/mL
#> 237                ng/mL                 clast.pred                ng/mL
#> 238                ng/mL                cav.iv.last                ng/mL
#> 239                ng/mL                 cav.iv.all                ng/mL
#> 240                ng/mL            cav.int.inf.obs                ng/mL
#> 241                ng/mL           cav.int.inf.pred                ng/mL
#> 242                ng/mL          cav.ivint.inf.obs                ng/mL
#> 243                ng/mL         cav.ivint.inf.pred                ng/mL
#> 244                ng/mL                        cav                ng/mL
#> 245                   mg                         ae                   mg
#> 246           mg/(mg/kg)                         fe           mg/(mg/kg)
#> 247                mg/kg                    totdose                mg/kg
#> 248      (ng/mL)/(mg/kg)                    cmax.dn      (ng/mL)/(mg/kg)
#> 249      (ng/mL)/(mg/kg)                    cmin.dn      (ng/mL)/(mg/kg)
#> 250      (ng/mL)/(mg/kg)               clast.obs.dn      (ng/mL)/(mg/kg)
#> 251      (ng/mL)/(mg/kg)              clast.pred.dn      (ng/mL)/(mg/kg)
#> 252      (ng/mL)/(mg/kg)                cav.last.dn      (ng/mL)/(mg/kg)
#> 253      (ng/mL)/(mg/kg)                 ctrough.dn      (ng/mL)/(mg/kg)
#> 254      (ng/mL)/(mg/kg)                     cav.dn      (ng/mL)/(mg/kg)
#> 255      (mg/kg)/(ng/mL)                   vss.last                mL/kg
#> 256      (mg/kg)/(ng/mL)                    vss.all                mL/kg
#> 257      (mg/kg)/(ng/mL)                vss.int.all                mL/kg
#> 258      (mg/kg)/(ng/mL)               vss.int.last                mL/kg
#> 259      (mg/kg)/(ng/mL)              vss.ivint.all                mL/kg
#> 260      (mg/kg)/(ng/mL)             vss.ivint.last                mL/kg
#> 261      (mg/kg)/(ng/mL)                     vz.all                mL/kg
#> 262      (mg/kg)/(ng/mL)                 vz.int.all                mL/kg
#> 263      (mg/kg)/(ng/mL)                vz.int.last                mL/kg
#> 264      (mg/kg)/(ng/mL)                  vz.iv.all                mL/kg
#> 265      (mg/kg)/(ng/mL)                 vz.iv.last                mL/kg
#> 266      (mg/kg)/(ng/mL)               vz.ivint.all                mL/kg
#> 267      (mg/kg)/(ng/mL)              vz.ivint.last                mL/kg
#> 268      (mg/kg)/(ng/mL)                    vz.last                mL/kg
#> 269      (mg/kg)/(ng/mL)             vz.sparse.last                mL/kg
#> 270      (mg/kg)/(ng/mL)                vss.iv.last                mL/kg
#> 271      (mg/kg)/(ng/mL)                 vss.iv.all                mL/kg
#> 272      (mg/kg)/(ng/mL)            vss.sparse.last                mL/kg
#> 273      (mg/kg)/(ng/mL)                 vz.inf.obs                mL/kg
#> 274      (mg/kg)/(ng/mL)                vz.inf.pred                mL/kg
#> 275      (mg/kg)/(ng/mL)             vz.int.inf.obs                mL/kg
#> 276      (mg/kg)/(ng/mL)            vz.int.inf.pred                mL/kg
#> 277      (mg/kg)/(ng/mL)              vz.iv.inf.obs                mL/kg
#> 278      (mg/kg)/(ng/mL)             vz.iv.inf.pred                mL/kg
#> 279      (mg/kg)/(ng/mL)          vz.ivint.inf.pred                mL/kg
#> 280      (mg/kg)/(ng/mL)           vz.ivint.inf.obs                mL/kg
#> 281      (mg/kg)/(ng/mL)                vss.inf.obs                mL/kg
#> 282      (mg/kg)/(ng/mL)               vss.inf.pred                mL/kg
#> 283      (mg/kg)/(ng/mL)             vss.iv.inf.obs                mL/kg
#> 284      (mg/kg)/(ng/mL)            vss.iv.inf.pred                mL/kg
#> 285      (mg/kg)/(ng/mL)             vss.md.inf.obs                mL/kg
#> 286      (mg/kg)/(ng/mL)            vss.md.inf.pred                mL/kg
#> 287      (mg/kg)/(ng/mL)           vss.ivmd.inf.obs                mL/kg
#> 288      (mg/kg)/(ng/mL)          vss.ivmd.inf.pred                mL/kg
#> 289      (mg/kg)/(ng/mL)            vss.int.inf.obs                mL/kg
#> 290      (mg/kg)/(ng/mL)           vss.int.inf.pred                mL/kg
#> 291      (mg/kg)/(ng/mL)         vss.ivint.inf.pred                mL/kg
#> 292      (mg/kg)/(ng/mL)          vss.ivint.inf.obs                mL/kg
#> 293      (mg/kg)/(ng/mL)                 vss.iv.obs                mL/kg
#> 294      (mg/kg)/(ng/mL)                vss.iv.pred                mL/kg
#> 295      (mg/kg)/(ng/mL)               vss.ivmd.obs                mL/kg
#> 296      (mg/kg)/(ng/mL)              vss.ivmd.pred                mL/kg
#> 297      (mg/kg)/(ng/mL)                 vss.md.obs                mL/kg
#> 298      (mg/kg)/(ng/mL)                vss.md.pred                mL/kg
#> 299      (mg/kg)/(ng/mL)                    vss.obs                mL/kg
#> 300      (mg/kg)/(ng/mL)                   vss.pred                mL/kg
#> 301      (mg/kg)/(ng/mL)                  vz.iv.obs                mL/kg
#> 302      (mg/kg)/(ng/mL)                 vz.iv.pred                mL/kg
#> 303      (mg/kg)/(ng/mL)                     vz.obs                mL/kg
#> 304      (mg/kg)/(ng/mL)                    vz.pred                mL/kg
#> 305           mg/(ng/mL)                      volpk                    L
#> 306             hr*ng/mL                    auclast             hr*ng/mL
#> 307             hr*ng/mL                 auclast_se             hr*ng/mL
#> 308             hr*ng/mL                     aucall             hr*ng/mL
#> 309             hr*ng/mL                  aucall_se             hr*ng/mL
#> 310             hr*ng/mL                aucint.last             hr*ng/mL
#> 311             hr*ng/mL                 aucint.all             hr*ng/mL
#> 312             hr*ng/mL              aucivint.last             hr*ng/mL
#> 313             hr*ng/mL               aucivint.all             hr*ng/mL
#> 314             hr*ng/mL       aucabove.predose.all             hr*ng/mL
#> 315             hr*ng/mL        aucabove.trough.all             hr*ng/mL
#> 316             hr*ng/mL             sparse_auclast             hr*ng/mL
#> 317             hr*ng/mL              sparse_auc_se             hr*ng/mL
#> 318             hr*ng/mL                  aucivlast             hr*ng/mL
#> 319             hr*ng/mL               aucivlast_se             hr*ng/mL
#> 320             hr*ng/mL                   aucivall             hr*ng/mL
#> 321             hr*ng/mL                aucivall_se             hr*ng/mL
#> 322             hr*ng/mL                 aucinf.obs             hr*ng/mL
#> 323             hr*ng/mL              aucinf.obs_se             hr*ng/mL
#> 324             hr*ng/mL                aucinf.pred             hr*ng/mL
#> 325             hr*ng/mL             aucint.inf.obs             hr*ng/mL
#> 326             hr*ng/mL            aucint.inf.pred             hr*ng/mL
#> 327             hr*ng/mL           aucivint.inf.obs             hr*ng/mL
#> 328             hr*ng/mL          aucivint.inf.pred             hr*ng/mL
#> 329             hr*ng/mL               aucivinf.obs             hr*ng/mL
#> 330             hr*ng/mL            aucivinf.obs_se             hr*ng/mL
#> 331             hr*ng/mL              aucivinf.pred             hr*ng/mL
#> 332             hr*ng/mL            aucint.all.dose             hr*ng/mL
#> 333             hr*ng/mL        aucint.inf.obs.dose             hr*ng/mL
#> 334             hr*ng/mL       aucint.inf.pred.dose             hr*ng/mL
#> 335             hr*ng/mL           aucint.last.dose             hr*ng/mL
#> 336           hr^2*ng/mL                   aumclast           hr^2*ng/mL
#> 337           hr^2*ng/mL                aumclast_se           hr^2*ng/mL
#> 338           hr^2*ng/mL                    aumcall           hr^2*ng/mL
#> 339           hr^2*ng/mL                 aumcall_se           hr^2*ng/mL
#> 340           hr^2*ng/mL               aumcint.last           hr^2*ng/mL
#> 341           hr^2*ng/mL                aumcint.all           hr^2*ng/mL
#> 342           hr^2*ng/mL             aumcivint.last           hr^2*ng/mL
#> 343           hr^2*ng/mL              aumcivint.all           hr^2*ng/mL
#> 344           hr^2*ng/mL            sparse_aumclast           hr^2*ng/mL
#> 345           hr^2*ng/mL             sparse_aumc_se           hr^2*ng/mL
#> 346           hr^2*ng/mL                 aumcivlast           hr^2*ng/mL
#> 347           hr^2*ng/mL              aumcivlast_se           hr^2*ng/mL
#> 348           hr^2*ng/mL                  aumcivall           hr^2*ng/mL
#> 349           hr^2*ng/mL               aumcivall_se           hr^2*ng/mL
#> 350           hr^2*ng/mL                aumcinf.obs           hr^2*ng/mL
#> 351           hr^2*ng/mL             aumcinf.obs_se           hr^2*ng/mL
#> 352           hr^2*ng/mL               aumcinf.pred           hr^2*ng/mL
#> 353           hr^2*ng/mL            aumcint.inf.obs           hr^2*ng/mL
#> 354           hr^2*ng/mL           aumcint.inf.pred           hr^2*ng/mL
#> 355           hr^2*ng/mL         aumcivint.inf.pred           hr^2*ng/mL
#> 356           hr^2*ng/mL          aumcivint.inf.obs           hr^2*ng/mL
#> 357           hr^2*ng/mL              aumcivinf.obs           hr^2*ng/mL
#> 358           hr^2*ng/mL           aumcivinf.obs_se           hr^2*ng/mL
#> 359           hr^2*ng/mL             aumcivinf.pred           hr^2*ng/mL
#> 360           hr^2*ng/mL           aumcint.all.dose           hr^2*ng/mL
#> 361           hr^2*ng/mL       aumcint.inf.obs.dose           hr^2*ng/mL
#> 362           hr^2*ng/mL      aumcint.inf.pred.dose           hr^2*ng/mL
#> 363           hr^2*ng/mL          aumcint.last.dose           hr^2*ng/mL
#> 364                mg/hr                      ermax                mg/hr
#> 365                mg/hr                      erint                mg/hr
#> 366                mg/hr                      erlst                mg/hr
#> 367   (hr*ng/mL)/(mg/kg)                 auclast.dn   (hr*ng/mL)/(mg/kg)
#> 368   (hr*ng/mL)/(mg/kg)                  aucall.dn   (hr*ng/mL)/(mg/kg)
#> 369   (hr*ng/mL)/(mg/kg)              aucinf.obs.dn   (hr*ng/mL)/(mg/kg)
#> 370   (hr*ng/mL)/(mg/kg)             aucinf.pred.dn   (hr*ng/mL)/(mg/kg)
#> 371 (hr^2*ng/mL)/(mg/kg)                aumclast.dn (hr^2*ng/mL)/(mg/kg)
#> 372 (hr^2*ng/mL)/(mg/kg)                 aumcall.dn (hr^2*ng/mL)/(mg/kg)
#> 373 (hr^2*ng/mL)/(mg/kg)             aumcinf.obs.dn (hr^2*ng/mL)/(mg/kg)
#> 374 (hr^2*ng/mL)/(mg/kg)            aumcinf.pred.dn (hr^2*ng/mL)/(mg/kg)
#> 375   (mg/kg)/(hr*ng/mL)                    cl.last             mL/kg/hr
#> 376   (mg/kg)/(hr*ng/mL)                     cl.all             mL/kg/hr
#> 377   (mg/kg)/(hr*ng/mL)                 cl.int.all             mL/kg/hr
#> 378   (mg/kg)/(hr*ng/mL)                cl.int.last             mL/kg/hr
#> 379   (mg/kg)/(hr*ng/mL)               cl.ivint.all             mL/kg/hr
#> 380   (mg/kg)/(hr*ng/mL)              cl.ivint.last             mL/kg/hr
#> 381   (mg/kg)/(hr*ng/mL)                  cl.iv.all             mL/kg/hr
#> 382   (mg/kg)/(hr*ng/mL)                 cl.iv.last             mL/kg/hr
#> 383   (mg/kg)/(hr*ng/mL)             cl.sparse.last             mL/kg/hr
#> 384   (mg/kg)/(hr*ng/mL)                 cl.inf.obs             mL/kg/hr
#> 385   (mg/kg)/(hr*ng/mL)                cl.inf.pred             mL/kg/hr
#> 386   (mg/kg)/(hr*ng/mL)             cl.int.inf.obs             mL/kg/hr
#> 387   (mg/kg)/(hr*ng/mL)            cl.int.inf.pred             mL/kg/hr
#> 388   (mg/kg)/(hr*ng/mL)              cl.iv.inf.obs             mL/kg/hr
#> 389   (mg/kg)/(hr*ng/mL)             cl.iv.inf.pred             mL/kg/hr
#> 390   (mg/kg)/(hr*ng/mL)          cl.ivint.inf.pred             mL/kg/hr
#> 391   (mg/kg)/(hr*ng/mL)           cl.ivint.inf.obs             mL/kg/hr
#> 392   (mg/kg)/(hr*ng/mL)                  cl.iv.obs             mL/kg/hr
#> 393   (mg/kg)/(hr*ng/mL)                 cl.iv.pred             mL/kg/hr
#> 394   (mg/kg)/(hr*ng/mL)                     cl.obs             mL/kg/hr
#> 395   (mg/kg)/(hr*ng/mL)                    cl.pred             mL/kg/hr
#> 396        mg/(hr*ng/mL)                   clr.last                 L/hr
#> 397        mg/(hr*ng/mL)           clr.int.inf.pred                 L/hr
#> 398        mg/(hr*ng/mL)            clr.int.inf.obs                 L/hr
#> 399        mg/(hr*ng/mL)                clr.int.all                 L/hr
#> 400        mg/(hr*ng/mL)               clr.int.last                 L/hr
#> 401        mg/(hr*ng/mL)                    clr.all                 L/hr
#> 402        mg/(hr*ng/mL)                clr.inf.obs                 L/hr
#> 403        mg/(hr*ng/mL)               clr.inf.pred                 L/hr
#> 404        mg/(hr*ng/mL)                    clr.obs                 L/hr
#> 405        mg/(hr*ng/mL)                   clr.pred                 L/hr
#>     conversion_factor
#> 1               1e+00
#> 2               1e+00
#> 3               1e+00
#> 4               1e+00
#> 5               1e+00
#> 6               1e+00
#> 7               1e+00
#> 8               1e+00
#> 9               1e+00
#> 10              1e+00
#> 11              1e+00
#> 12              1e+00
#> 13              1e+00
#> 14              1e+00
#> 15              1e+00
#> 16              1e+00
#> 17              1e+00
#> 18              1e+00
#> 19              1e+00
#> 20              1e+00
#> 21              1e+00
#> 22              1e+00
#> 23              1e+00
#> 24              1e+00
#> 25              1e+00
#> 26              1e+00
#> 27              1e+00
#> 28              1e+00
#> 29              1e+00
#> 30              1e+00
#> 31              1e+00
#> 32              1e+00
#> 33              1e+00
#> 34              1e+00
#> 35              1e+00
#> 36              1e+00
#> 37              1e+00
#> 38              1e+00
#> 39              1e+00
#> 40              1e+00
#> 41              1e+00
#> 42              1e+00
#> 43              1e+00
#> 44              1e+00
#> 45              1e+00
#> 46              1e+00
#> 47              1e+00
#> 48              1e+00
#> 49              1e+00
#> 50              1e+00
#> 51              1e+00
#> 52              1e+00
#> 53              1e+00
#> 54              1e+00
#> 55              1e+00
#> 56              1e+00
#> 57              1e+00
#> 58              1e+00
#> 59              1e+00
#> 60              1e+00
#> 61              1e+00
#> 62              1e+00
#> 63              1e+00
#> 64              1e+00
#> 65              1e+00
#> 66              1e+00
#> 67              1e+00
#> 68              1e+00
#> 69              1e+00
#> 70              1e+00
#> 71              1e+00
#> 72              1e+00
#> 73              1e+00
#> 74              1e+00
#> 75              1e+00
#> 76              1e+00
#> 77              1e+00
#> 78              1e+00
#> 79              1e+00
#> 80              1e+00
#> 81              1e+00
#> 82              1e+00
#> 83              1e+00
#> 84              1e+00
#> 85              1e+00
#> 86              1e+00
#> 87              1e+00
#> 88              1e+00
#> 89              1e+00
#> 90              1e+00
#> 91              1e+00
#> 92              1e+00
#> 93              1e+00
#> 94              1e+00
#> 95              1e+00
#> 96              1e+00
#> 97              1e+00
#> 98              1e+00
#> 99              1e+00
#> 100             1e+00
#> 101             1e+00
#> 102             1e+00
#> 103             1e+00
#> 104             1e+00
#> 105             1e+00
#> 106             1e+00
#> 107             1e+00
#> 108             1e+00
#> 109             1e+00
#> 110             1e+00
#> 111             1e+00
#> 112             1e+00
#> 113             1e+00
#> 114             1e+00
#> 115             1e+00
#> 116             1e+00
#> 117             1e+00
#> 118             1e+00
#> 119             1e+00
#> 120             1e+00
#> 121             1e+00
#> 122             1e+00
#> 123             1e+00
#> 124             1e+00
#> 125             1e+00
#> 126             1e+00
#> 127             1e+00
#> 128             1e+00
#> 129             1e+00
#> 130             1e+00
#> 131             1e+00
#> 132             1e+00
#> 133             1e+00
#> 134             1e+00
#> 135             1e+00
#> 136             1e+00
#> 137             1e+00
#> 138             1e+00
#> 139             1e+00
#> 140             1e+00
#> 141             1e+00
#> 142             1e+00
#> 143             1e+00
#> 144             1e+00
#> 145             1e+00
#> 146             1e+00
#> 147             1e+00
#> 148             1e+00
#> 149             1e+00
#> 150             1e+00
#> 151             1e+00
#> 152             1e+00
#> 153             1e+00
#> 154             1e+00
#> 155             1e+00
#> 156             1e+00
#> 157             1e+00
#> 158             1e+00
#> 159             1e+00
#> 160             1e+00
#> 161             1e+00
#> 162             1e+00
#> 163             1e+00
#> 164             1e+00
#> 165             1e+00
#> 166             1e+00
#> 167             1e+00
#> 168             1e+00
#> 169             1e+00
#> 170             1e+00
#> 171             1e+00
#> 172             1e+00
#> 173             1e+00
#> 174             1e+00
#> 175             1e+00
#> 176             1e+00
#> 177             1e+00
#> 178             1e+00
#> 179             1e+00
#> 180             1e+00
#> 181             1e+00
#> 182             1e+00
#> 183             1e+00
#> 184             1e+00
#> 185             1e+00
#> 186             1e+00
#> 187             1e+00
#> 188             1e+00
#> 189             1e+00
#> 190             1e+00
#> 191             1e+00
#> 192             1e+00
#> 193             1e+00
#> 194             1e+00
#> 195             1e+00
#> 196             1e+00
#> 197             1e+00
#> 198             1e+00
#> 199             1e+00
#> 200             1e+00
#> 201             1e+00
#> 202             1e+00
#> 203             1e+00
#> 204             1e+00
#> 205             1e+00
#> 206             1e+00
#> 207             1e+00
#> 208             1e+00
#> 209             1e+00
#> 210             1e+00
#> 211             1e+00
#> 212             1e+00
#> 213             1e+00
#> 214             1e+00
#> 215             1e+00
#> 216             1e+00
#> 217             1e+00
#> 218             1e+00
#> 219             1e+00
#> 220             1e+00
#> 221             1e+00
#> 222             1e+00
#> 223             1e+00
#> 224             1e+00
#> 225             1e+00
#> 226             1e+00
#> 227             1e+00
#> 228             1e+00
#> 229             1e+00
#> 230             1e+00
#> 231             1e+00
#> 232             1e+00
#> 233             1e+00
#> 234             1e+00
#> 235             1e+00
#> 236             1e+00
#> 237             1e+00
#> 238             1e+00
#> 239             1e+00
#> 240             1e+00
#> 241             1e+00
#> 242             1e+00
#> 243             1e+00
#> 244             1e+00
#> 245             1e+00
#> 246             1e+00
#> 247             1e+00
#> 248             1e+00
#> 249             1e+00
#> 250             1e+00
#> 251             1e+00
#> 252             1e+00
#> 253             1e+00
#> 254             1e+00
#> 255             1e+06
#> 256             1e+06
#> 257             1e+06
#> 258             1e+06
#> 259             1e+06
#> 260             1e+06
#> 261             1e+06
#> 262             1e+06
#> 263             1e+06
#> 264             1e+06
#> 265             1e+06
#> 266             1e+06
#> 267             1e+06
#> 268             1e+06
#> 269             1e+06
#> 270             1e+06
#> 271             1e+06
#> 272             1e+06
#> 273             1e+06
#> 274             1e+06
#> 275             1e+06
#> 276             1e+06
#> 277             1e+06
#> 278             1e+06
#> 279             1e+06
#> 280             1e+06
#> 281             1e+06
#> 282             1e+06
#> 283             1e+06
#> 284             1e+06
#> 285             1e+06
#> 286             1e+06
#> 287             1e+06
#> 288             1e+06
#> 289             1e+06
#> 290             1e+06
#> 291             1e+06
#> 292             1e+06
#> 293             1e+06
#> 294             1e+06
#> 295             1e+06
#> 296             1e+06
#> 297             1e+06
#> 298             1e+06
#> 299             1e+06
#> 300             1e+06
#> 301             1e+06
#> 302             1e+06
#> 303             1e+06
#> 304             1e+06
#> 305             1e+03
#> 306             1e+00
#> 307             1e+00
#> 308             1e+00
#> 309             1e+00
#> 310             1e+00
#> 311             1e+00
#> 312             1e+00
#> 313             1e+00
#> 314             1e+00
#> 315             1e+00
#> 316             1e+00
#> 317             1e+00
#> 318             1e+00
#> 319             1e+00
#> 320             1e+00
#> 321             1e+00
#> 322             1e+00
#> 323             1e+00
#> 324             1e+00
#> 325             1e+00
#> 326             1e+00
#> 327             1e+00
#> 328             1e+00
#> 329             1e+00
#> 330             1e+00
#> 331             1e+00
#> 332             1e+00
#> 333             1e+00
#> 334             1e+00
#> 335             1e+00
#> 336             1e+00
#> 337             1e+00
#> 338             1e+00
#> 339             1e+00
#> 340             1e+00
#> 341             1e+00
#> 342             1e+00
#> 343             1e+00
#> 344             1e+00
#> 345             1e+00
#> 346             1e+00
#> 347             1e+00
#> 348             1e+00
#> 349             1e+00
#> 350             1e+00
#> 351             1e+00
#> 352             1e+00
#> 353             1e+00
#> 354             1e+00
#> 355             1e+00
#> 356             1e+00
#> 357             1e+00
#> 358             1e+00
#> 359             1e+00
#> 360             1e+00
#> 361             1e+00
#> 362             1e+00
#> 363             1e+00
#> 364             1e+00
#> 365             1e+00
#> 366             1e+00
#> 367             1e+00
#> 368             1e+00
#> 369             1e+00
#> 370             1e+00
#> 371             1e+00
#> 372             1e+00
#> 373             1e+00
#> 374             1e+00
#> 375             1e+06
#> 376             1e+06
#> 377             1e+06
#> 378             1e+06
#> 379             1e+06
#> 380             1e+06
#> 381             1e+06
#> 382             1e+06
#> 383             1e+06
#> 384             1e+06
#> 385             1e+06
#> 386             1e+06
#> 387             1e+06
#> 388             1e+06
#> 389             1e+06
#> 390             1e+06
#> 391             1e+06
#> 392             1e+06
#> 393             1e+06
#> 394             1e+06
#> 395             1e+06
#> 396             1e+03
#> 397             1e+03
#> 398             1e+03
#> 399             1e+03
#> 400             1e+03
#> 401             1e+03
#> 402             1e+03
#> 403             1e+03
#> 404             1e+03
#> 405             1e+03
pknca_units_table(
  concu="mg/L", doseu="mg/kg", amountu="mg", timeu="hr",
  # Convert clearance and volume units to molar units (assuming
  conversions=data.frame(
    PPORRESU=c("mg/L", "(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)"),
    PPSTRESU=c("mmol/L", "mL/kg/hr", "mL/kg"),
    # Manual conversion of concentration units from ng/mL to mmol/L (assuming
    # a molecular weight of 138.121 g/mol)
    conversion_factor=c(1/138.121, NA, NA)
  )
)
#> Warning: The following unit conversions were supplied but do not match any units to convert: '(mg/kg)/(hr*ng/mL)', '(mg/kg)/(ng/mL)'
#>                PPORRESU                   PPTESTCD            PPSTRESU
#> 1              unitless                        ptr            unitless
#> 2              unitless                 ratio.cmax            unitless
#> 3              unitless              ratio.auclast            unitless
#> 4              unitless          ratio.aucint.last            unitless
#> 5              unitless           ratio.aucint.all            unitless
#> 6              unitless                  r.squared            unitless
#> 7              unitless              adj.r.squared            unitless
#> 8              unitless            lambda.z.corrxy            unitless
#> 9              unitless                 span.ratio            unitless
#> 10             unitless             tobit.residual            unitless
#> 11             unitless         adj.tobit.residual            unitless
#> 12             unitless           ratio.aucinf.obs            unitless
#> 13             unitless          ratio.aucinf.pred            unitless
#> 14             unitless               ratio.aucall            unitless
#> 15             unitless        ratio.aucivint.last            unitless
#> 16             unitless         ratio.aucivint.all            unitless
#> 17             unitless                   ratio.c0            unitless
#> 18             unitless                 ratio.cmin            unitless
#> 19             unitless            ratio.clast.obs            unitless
#> 20             unitless             ratio.cav.last            unitless
#> 21             unitless         ratio.cav.int.last            unitless
#> 22             unitless          ratio.cav.int.all            unitless
#> 23             unitless              ratio.cav.all            unitless
#> 24             unitless       ratio.cav.ivint.last            unitless
#> 25             unitless        ratio.cav.ivint.all            unitless
#> 26             unitless              ratio.ctrough            unitless
#> 27             unitless               ratio.cstart            unitless
#> 28             unitless                 ratio.ceoi            unitless
#> 29             unitless ratio.aucabove.predose.all            unitless
#> 30             unitless  ratio.aucabove.trough.all            unitless
#> 31             unitless                   ratio.ae            unitless
#> 32             unitless            ratio.aucivlast            unitless
#> 33             unitless             ratio.aucivall            unitless
#> 34             unitless          ratio.cav.iv.last            unitless
#> 35             unitless           ratio.cav.iv.all            unitless
#> 36             unitless       ratio.aucint.inf.obs            unitless
#> 37             unitless      ratio.aucint.inf.pred            unitless
#> 38             unitless     ratio.aucivint.inf.obs            unitless
#> 39             unitless    ratio.aucivint.inf.pred            unitless
#> 40             unitless         ratio.aucivinf.obs            unitless
#> 41             unitless        ratio.aucivinf.pred            unitless
#> 42             unitless      ratio.cav.int.inf.obs            unitless
#> 43             unitless     ratio.cav.int.inf.pred            unitless
#> 44             unitless    ratio.cav.ivint.inf.obs            unitless
#> 45             unitless   ratio.cav.ivint.inf.pred            unitless
#> 46                  g/g                 mr.auclast                 g/g
#> 47                  g/g                  mr.aucall                 g/g
#> 48                  g/g             mr.aucint.last                 g/g
#> 49                  g/g              mr.aucint.all                 g/g
#> 50                  g/g           mr.aucivint.last                 g/g
#> 51                  g/g            mr.aucivint.all                 g/g
#> 52                  g/g                      mr.c0             mol/mol
#> 53                  g/g                    mr.cmax             mol/mol
#> 54                  g/g                    mr.cmin             mol/mol
#> 55                  g/g               mr.clast.obs             mol/mol
#> 56                  g/g                mr.cav.last             mol/mol
#> 57                  g/g            mr.cav.int.last             mol/mol
#> 58                  g/g             mr.cav.int.all             mol/mol
#> 59                  g/g                 mr.cav.all             mol/mol
#> 60                  g/g          mr.cav.ivint.last             mol/mol
#> 61                  g/g           mr.cav.ivint.all             mol/mol
#> 62                  g/g                 mr.ctrough             mol/mol
#> 63                  g/g                  mr.cstart             mol/mol
#> 64                  g/g                    mr.ceoi             mol/mol
#> 65                  g/g    mr.aucabove.predose.all                 g/g
#> 66                  g/g     mr.aucabove.trough.all                 g/g
#> 67                  g/g                      mr.ae                 g/g
#> 68                  g/g               mr.aucivlast                 g/g
#> 69                  g/g                mr.aucivall                 g/g
#> 70                  g/g             mr.cav.iv.last             mol/mol
#> 71                  g/g              mr.cav.iv.all             mol/mol
#> 72                  g/g              mr.aucinf.obs                 g/g
#> 73                  g/g             mr.aucinf.pred                 g/g
#> 74                  g/g          mr.aucint.inf.obs                 g/g
#> 75                  g/g         mr.aucint.inf.pred                 g/g
#> 76                  g/g        mr.aucivint.inf.obs                 g/g
#> 77                  g/g       mr.aucivint.inf.pred                 g/g
#> 78                  g/g            mr.aucivinf.obs                 g/g
#> 79                  g/g           mr.aucivinf.pred                 g/g
#> 80                  g/g         mr.cav.int.inf.obs             mol/mol
#> 81                  g/g        mr.cav.int.inf.pred             mol/mol
#> 82                  g/g       mr.cav.ivint.inf.obs             mol/mol
#> 83                  g/g      mr.cav.ivint.inf.pred             mol/mol
#> 84             unitless         adj_tobit_residual            unitless
#> 85             unitless             tobit_residual            unitless
#> 86             fraction                     f.last            fraction
#> 87             fraction                      f.all            fraction
#> 88             fraction                 f.int.last            fraction
#> 89             fraction                  f.int.all            fraction
#> 90             fraction                  f.inf.obs            fraction
#> 91             fraction                 f.inf.pred            fraction
#> 92             fraction              f.int.inf.obs            fraction
#> 93             fraction             f.int.inf.pred            fraction
#> 94             fraction                  f.int.obs            fraction
#> 95             fraction                 f.int.pred            fraction
#> 96             fraction                      f.obs            fraction
#> 97             fraction                     f.pred            fraction
#> 98                    %        aucivpbext.int.last                   %
#> 99                    %         aucivpbext.int.all                   %
#> 100                   %                   deg.fluc                   %
#> 101                   %                      swing                   %
#> 102                   %            aucivpbext.last                   %
#> 103                   %             aucivpbext.all                   %
#> 104                   %         aucivpbext.inf.obs                   %
#> 105                   %        aucivpbext.inf.pred                   %
#> 106                   %            aucpext.inf.obs                   %
#> 107                   %           aucpext.inf.pred                   %
#> 108                   %          aucivpext.inf.obs                   %
#> 109                   %         aucivpext.inf.pred                   %
#> 110                   %              aucivpbextall                   %
#> 111                   %          aucivpbextinf.obs                   %
#> 112                   %         aucivpbextinf.pred                   %
#> 113                   %          aucivpbextint.all                   %
#> 114                   %         aucivpbextint.last                   %
#> 115                   %             aucivpbextlast                   %
#> 116                   %                aucpext.obs                   %
#> 117                   %               aucpext.pred                   %
#> 118               count                 auclast_df               count
#> 119               count                  aucall_df               count
#> 120               count                aumclast_df               count
#> 121               count                 aumcall_df               count
#> 122               count                 count.conc               count
#> 123               count        count.conc.measured               count
#> 124               count              sparse_auc_df               count
#> 125               count             sparse_aumc_df               count
#> 126               count               aucivlast_df               count
#> 127               count                aucivall_df               count
#> 128               count              aumcivlast_df               count
#> 129               count               aumcivall_df               count
#> 130               count          lambda.z.n.points               count
#> 131               count      lambda.z.n.points.blq               count
#> 132               count              aucinf.obs_df               count
#> 133               count             aumcinf.obs_df               count
#> 134               count            aucivinf.obs_df               count
#> 135               count           aumcivinf.obs_df               count
#> 136               count                 count_conc               count
#> 137               count        count_conc_measured               count
#> 138               count      lambda.z.n.points_blq               count
#> 139                  hr                      start                  hr
#> 140                  hr                        end                  hr
#> 141                  hr                       tmax                  hr
#> 142                  hr                       tmin                  hr
#> 143                  hr                      tlast                  hr
#> 144                  hr                     tfirst                  hr
#> 145                  hr                   mrt.last                  hr
#> 146                  hr                    mrt.all                  hr
#> 147                  hr                mrt.int.all                  hr
#> 148                  hr               mrt.int.last                  hr
#> 149                  hr              mrt.ivint.all                  hr
#> 150                  hr             mrt.ivint.last                  hr
#> 151                  hr                       tlag                  hr
#> 152                  hr                     ertlst                  hr
#> 153                  hr                     ertmax                  hr
#> 154                  hr                 time.above                  hr
#> 155                  hr                  half.life                  hr
#> 156                  hr        lambda.z.time.first                  hr
#> 157                  hr         lambda.z.time.last                  hr
#> 158                  hr             thalf.eff.last                  hr
#> 159                  hr          thalf.eff.int.all                  hr
#> 160                  hr         thalf.eff.int.last                  hr
#> 161                  hr              thalf.eff.all                  hr
#> 162                  hr        thalf.eff.ivint.all                  hr
#> 163                  hr       thalf.eff.ivint.last                  hr
#> 164                  hr            mrt.sparse.last                  hr
#> 165                  hr                mrt.iv.last                  hr
#> 166                  hr                 mrt.iv.all                  hr
#> 167                  hr          thalf.eff.iv.last                  hr
#> 168                  hr           thalf.eff.iv.all                  hr
#> 169                  hr                mrt.inf.obs                  hr
#> 170                  hr               mrt.inf.pred                  hr
#> 171                  hr            mrt.int.inf.obs                  hr
#> 172                  hr           mrt.int.inf.pred                  hr
#> 173                  hr             mrt.iv.inf.obs                  hr
#> 174                  hr            mrt.iv.inf.pred                  hr
#> 175                  hr         mrt.ivint.inf.pred                  hr
#> 176                  hr          mrt.ivint.inf.obs                  hr
#> 177                  hr             mrt.md.inf.obs                  hr
#> 178                  hr            mrt.md.inf.pred                  hr
#> 179                  hr           mrt.ivmd.inf.obs                  hr
#> 180                  hr          mrt.ivmd.inf.pred                  hr
#> 181                  hr          thalf.eff.inf.obs                  hr
#> 182                  hr         thalf.eff.inf.pred                  hr
#> 183                  hr     thalf.eff.int.inf.pred                  hr
#> 184                  hr      thalf.eff.int.inf.obs                  hr
#> 185                  hr       thalf.eff.iv.inf.obs                  hr
#> 186                  hr      thalf.eff.iv.inf.pred                  hr
#> 187                  hr   thalf.eff.ivint.inf.pred                  hr
#> 188                  hr    thalf.eff.ivint.inf.obs                  hr
#> 189                  hr                 mrt.iv.obs                  hr
#> 190                  hr                mrt.iv.pred                  hr
#> 191                  hr               mrt.ivmd.obs                  hr
#> 192                  hr              mrt.ivmd.pred                  hr
#> 193                  hr                 mrt.md.obs                  hr
#> 194                  hr                mrt.md.pred                  hr
#> 195                  hr                    mrt.obs                  hr
#> 196                  hr                   mrt.pred                  hr
#> 197                  hr           thalf.eff.iv.obs                  hr
#> 198                  hr          thalf.eff.iv.pred                  hr
#> 199                  hr              thalf.eff.obs                  hr
#> 200                  hr             thalf.eff.pred                  hr
#> 201                  hr                 time_above                  hr
#> 202                1/hr                   lambda.z                1/hr
#> 203                1/hr                   kel.last                1/hr
#> 204                1/hr                    kel.all                1/hr
#> 205                1/hr                kel.int.all                1/hr
#> 206                1/hr               kel.int.last                1/hr
#> 207                1/hr              kel.ivint.all                1/hr
#> 208                1/hr             kel.ivint.last                1/hr
#> 209                1/hr                kel.iv.last                1/hr
#> 210                1/hr                 kel.iv.all                1/hr
#> 211                1/hr            kel.sparse.last                1/hr
#> 212                1/hr                kel.inf.obs                1/hr
#> 213                1/hr               kel.inf.pred                1/hr
#> 214                1/hr             kel.iv.inf.obs                1/hr
#> 215                1/hr            kel.iv.inf.pred                1/hr
#> 216                1/hr            kel.int.inf.obs                1/hr
#> 217                1/hr           kel.int.inf.pred                1/hr
#> 218                1/hr         kel.ivint.inf.pred                1/hr
#> 219                1/hr          kel.ivint.inf.obs                1/hr
#> 220                1/hr                 kel.iv.obs                1/hr
#> 221                1/hr                kel.iv.pred                1/hr
#> 222                1/hr                    kel.obs                1/hr
#> 223                1/hr                   kel.pred                1/hr
#> 224                mg/L                         c0              mmol/L
#> 225                mg/L                       cmax              mmol/L
#> 226                mg/L                       cmin              mmol/L
#> 227                mg/L                  clast.obs              mmol/L
#> 228                mg/L                   cav.last              mmol/L
#> 229                mg/L               cav.int.last              mmol/L
#> 230                mg/L                cav.int.all              mmol/L
#> 231                mg/L                    cav.all              mmol/L
#> 232                mg/L             cav.ivint.last              mmol/L
#> 233                mg/L              cav.ivint.all              mmol/L
#> 234                mg/L                    ctrough              mmol/L
#> 235                mg/L                     cstart              mmol/L
#> 236                mg/L                       ceoi              mmol/L
#> 237                mg/L                 clast.pred              mmol/L
#> 238                mg/L                cav.iv.last              mmol/L
#> 239                mg/L                 cav.iv.all              mmol/L
#> 240                mg/L            cav.int.inf.obs              mmol/L
#> 241                mg/L           cav.int.inf.pred              mmol/L
#> 242                mg/L          cav.ivint.inf.obs              mmol/L
#> 243                mg/L         cav.ivint.inf.pred              mmol/L
#> 244                mg/L                        cav              mmol/L
#> 245                  mg                         ae                  mg
#> 246          mg/(mg/kg)                         fe          mg/(mg/kg)
#> 247               mg/kg                    totdose               mg/kg
#> 248      (mg/L)/(mg/kg)                    cmax.dn      (mg/L)/(mg/kg)
#> 249      (mg/L)/(mg/kg)                    cmin.dn      (mg/L)/(mg/kg)
#> 250      (mg/L)/(mg/kg)               clast.obs.dn      (mg/L)/(mg/kg)
#> 251      (mg/L)/(mg/kg)              clast.pred.dn      (mg/L)/(mg/kg)
#> 252      (mg/L)/(mg/kg)                cav.last.dn      (mg/L)/(mg/kg)
#> 253      (mg/L)/(mg/kg)                 ctrough.dn      (mg/L)/(mg/kg)
#> 254      (mg/L)/(mg/kg)                     cav.dn      (mg/L)/(mg/kg)
#> 255      (mg/kg)/(mg/L)                   vss.last               mL/kg
#> 256      (mg/kg)/(mg/L)                    vss.all               mL/kg
#> 257      (mg/kg)/(mg/L)                vss.int.all               mL/kg
#> 258      (mg/kg)/(mg/L)               vss.int.last               mL/kg
#> 259      (mg/kg)/(mg/L)              vss.ivint.all               mL/kg
#> 260      (mg/kg)/(mg/L)             vss.ivint.last               mL/kg
#> 261      (mg/kg)/(mg/L)                     vz.all               mL/kg
#> 262      (mg/kg)/(mg/L)                 vz.int.all               mL/kg
#> 263      (mg/kg)/(mg/L)                vz.int.last               mL/kg
#> 264      (mg/kg)/(mg/L)                  vz.iv.all               mL/kg
#> 265      (mg/kg)/(mg/L)                 vz.iv.last               mL/kg
#> 266      (mg/kg)/(mg/L)               vz.ivint.all               mL/kg
#> 267      (mg/kg)/(mg/L)              vz.ivint.last               mL/kg
#> 268      (mg/kg)/(mg/L)                    vz.last               mL/kg
#> 269      (mg/kg)/(mg/L)             vz.sparse.last               mL/kg
#> 270      (mg/kg)/(mg/L)                vss.iv.last               mL/kg
#> 271      (mg/kg)/(mg/L)                 vss.iv.all               mL/kg
#> 272      (mg/kg)/(mg/L)            vss.sparse.last               mL/kg
#> 273      (mg/kg)/(mg/L)                 vz.inf.obs               mL/kg
#> 274      (mg/kg)/(mg/L)                vz.inf.pred               mL/kg
#> 275      (mg/kg)/(mg/L)             vz.int.inf.obs               mL/kg
#> 276      (mg/kg)/(mg/L)            vz.int.inf.pred               mL/kg
#> 277      (mg/kg)/(mg/L)              vz.iv.inf.obs               mL/kg
#> 278      (mg/kg)/(mg/L)             vz.iv.inf.pred               mL/kg
#> 279      (mg/kg)/(mg/L)          vz.ivint.inf.pred               mL/kg
#> 280      (mg/kg)/(mg/L)           vz.ivint.inf.obs               mL/kg
#> 281      (mg/kg)/(mg/L)                vss.inf.obs               mL/kg
#> 282      (mg/kg)/(mg/L)               vss.inf.pred               mL/kg
#> 283      (mg/kg)/(mg/L)             vss.iv.inf.obs               mL/kg
#> 284      (mg/kg)/(mg/L)            vss.iv.inf.pred               mL/kg
#> 285      (mg/kg)/(mg/L)             vss.md.inf.obs               mL/kg
#> 286      (mg/kg)/(mg/L)            vss.md.inf.pred               mL/kg
#> 287      (mg/kg)/(mg/L)           vss.ivmd.inf.obs               mL/kg
#> 288      (mg/kg)/(mg/L)          vss.ivmd.inf.pred               mL/kg
#> 289      (mg/kg)/(mg/L)            vss.int.inf.obs               mL/kg
#> 290      (mg/kg)/(mg/L)           vss.int.inf.pred               mL/kg
#> 291      (mg/kg)/(mg/L)         vss.ivint.inf.pred               mL/kg
#> 292      (mg/kg)/(mg/L)          vss.ivint.inf.obs               mL/kg
#> 293      (mg/kg)/(mg/L)                 vss.iv.obs               mL/kg
#> 294      (mg/kg)/(mg/L)                vss.iv.pred               mL/kg
#> 295      (mg/kg)/(mg/L)               vss.ivmd.obs               mL/kg
#> 296      (mg/kg)/(mg/L)              vss.ivmd.pred               mL/kg
#> 297      (mg/kg)/(mg/L)                 vss.md.obs               mL/kg
#> 298      (mg/kg)/(mg/L)                vss.md.pred               mL/kg
#> 299      (mg/kg)/(mg/L)                    vss.obs               mL/kg
#> 300      (mg/kg)/(mg/L)                   vss.pred               mL/kg
#> 301      (mg/kg)/(mg/L)                  vz.iv.obs               mL/kg
#> 302      (mg/kg)/(mg/L)                 vz.iv.pred               mL/kg
#> 303      (mg/kg)/(mg/L)                     vz.obs               mL/kg
#> 304      (mg/kg)/(mg/L)                    vz.pred               mL/kg
#> 305           mg/(mg/L)                      volpk                   L
#> 306             hr*mg/L                    auclast             hr*mg/L
#> 307             hr*mg/L                 auclast_se             hr*mg/L
#> 308             hr*mg/L                     aucall             hr*mg/L
#> 309             hr*mg/L                  aucall_se             hr*mg/L
#> 310             hr*mg/L                aucint.last             hr*mg/L
#> 311             hr*mg/L                 aucint.all             hr*mg/L
#> 312             hr*mg/L              aucivint.last             hr*mg/L
#> 313             hr*mg/L               aucivint.all             hr*mg/L
#> 314             hr*mg/L       aucabove.predose.all             hr*mg/L
#> 315             hr*mg/L        aucabove.trough.all             hr*mg/L
#> 316             hr*mg/L             sparse_auclast             hr*mg/L
#> 317             hr*mg/L              sparse_auc_se             hr*mg/L
#> 318             hr*mg/L                  aucivlast             hr*mg/L
#> 319             hr*mg/L               aucivlast_se             hr*mg/L
#> 320             hr*mg/L                   aucivall             hr*mg/L
#> 321             hr*mg/L                aucivall_se             hr*mg/L
#> 322             hr*mg/L                 aucinf.obs             hr*mg/L
#> 323             hr*mg/L              aucinf.obs_se             hr*mg/L
#> 324             hr*mg/L                aucinf.pred             hr*mg/L
#> 325             hr*mg/L             aucint.inf.obs             hr*mg/L
#> 326             hr*mg/L            aucint.inf.pred             hr*mg/L
#> 327             hr*mg/L           aucivint.inf.obs             hr*mg/L
#> 328             hr*mg/L          aucivint.inf.pred             hr*mg/L
#> 329             hr*mg/L               aucivinf.obs             hr*mg/L
#> 330             hr*mg/L            aucivinf.obs_se             hr*mg/L
#> 331             hr*mg/L              aucivinf.pred             hr*mg/L
#> 332             hr*mg/L            aucint.all.dose             hr*mg/L
#> 333             hr*mg/L        aucint.inf.obs.dose             hr*mg/L
#> 334             hr*mg/L       aucint.inf.pred.dose             hr*mg/L
#> 335             hr*mg/L           aucint.last.dose             hr*mg/L
#> 336           hr^2*mg/L                   aumclast           hr^2*mg/L
#> 337           hr^2*mg/L                aumclast_se           hr^2*mg/L
#> 338           hr^2*mg/L                    aumcall           hr^2*mg/L
#> 339           hr^2*mg/L                 aumcall_se           hr^2*mg/L
#> 340           hr^2*mg/L               aumcint.last           hr^2*mg/L
#> 341           hr^2*mg/L                aumcint.all           hr^2*mg/L
#> 342           hr^2*mg/L             aumcivint.last           hr^2*mg/L
#> 343           hr^2*mg/L              aumcivint.all           hr^2*mg/L
#> 344           hr^2*mg/L            sparse_aumclast           hr^2*mg/L
#> 345           hr^2*mg/L             sparse_aumc_se           hr^2*mg/L
#> 346           hr^2*mg/L                 aumcivlast           hr^2*mg/L
#> 347           hr^2*mg/L              aumcivlast_se           hr^2*mg/L
#> 348           hr^2*mg/L                  aumcivall           hr^2*mg/L
#> 349           hr^2*mg/L               aumcivall_se           hr^2*mg/L
#> 350           hr^2*mg/L                aumcinf.obs           hr^2*mg/L
#> 351           hr^2*mg/L             aumcinf.obs_se           hr^2*mg/L
#> 352           hr^2*mg/L               aumcinf.pred           hr^2*mg/L
#> 353           hr^2*mg/L            aumcint.inf.obs           hr^2*mg/L
#> 354           hr^2*mg/L           aumcint.inf.pred           hr^2*mg/L
#> 355           hr^2*mg/L         aumcivint.inf.pred           hr^2*mg/L
#> 356           hr^2*mg/L          aumcivint.inf.obs           hr^2*mg/L
#> 357           hr^2*mg/L              aumcivinf.obs           hr^2*mg/L
#> 358           hr^2*mg/L           aumcivinf.obs_se           hr^2*mg/L
#> 359           hr^2*mg/L             aumcivinf.pred           hr^2*mg/L
#> 360           hr^2*mg/L           aumcint.all.dose           hr^2*mg/L
#> 361           hr^2*mg/L       aumcint.inf.obs.dose           hr^2*mg/L
#> 362           hr^2*mg/L      aumcint.inf.pred.dose           hr^2*mg/L
#> 363           hr^2*mg/L          aumcint.last.dose           hr^2*mg/L
#> 364               mg/hr                      ermax               mg/hr
#> 365               mg/hr                      erint               mg/hr
#> 366               mg/hr                      erlst               mg/hr
#> 367   (hr*mg/L)/(mg/kg)                 auclast.dn   (hr*mg/L)/(mg/kg)
#> 368   (hr*mg/L)/(mg/kg)                  aucall.dn   (hr*mg/L)/(mg/kg)
#> 369   (hr*mg/L)/(mg/kg)              aucinf.obs.dn   (hr*mg/L)/(mg/kg)
#> 370   (hr*mg/L)/(mg/kg)             aucinf.pred.dn   (hr*mg/L)/(mg/kg)
#> 371 (hr^2*mg/L)/(mg/kg)                aumclast.dn (hr^2*mg/L)/(mg/kg)
#> 372 (hr^2*mg/L)/(mg/kg)                 aumcall.dn (hr^2*mg/L)/(mg/kg)
#> 373 (hr^2*mg/L)/(mg/kg)             aumcinf.obs.dn (hr^2*mg/L)/(mg/kg)
#> 374 (hr^2*mg/L)/(mg/kg)            aumcinf.pred.dn (hr^2*mg/L)/(mg/kg)
#> 375   (mg/kg)/(hr*mg/L)                    cl.last            mL/kg/hr
#> 376   (mg/kg)/(hr*mg/L)                     cl.all            mL/kg/hr
#> 377   (mg/kg)/(hr*mg/L)                 cl.int.all            mL/kg/hr
#> 378   (mg/kg)/(hr*mg/L)                cl.int.last            mL/kg/hr
#> 379   (mg/kg)/(hr*mg/L)               cl.ivint.all            mL/kg/hr
#> 380   (mg/kg)/(hr*mg/L)              cl.ivint.last            mL/kg/hr
#> 381   (mg/kg)/(hr*mg/L)                  cl.iv.all            mL/kg/hr
#> 382   (mg/kg)/(hr*mg/L)                 cl.iv.last            mL/kg/hr
#> 383   (mg/kg)/(hr*mg/L)             cl.sparse.last            mL/kg/hr
#> 384   (mg/kg)/(hr*mg/L)                 cl.inf.obs            mL/kg/hr
#> 385   (mg/kg)/(hr*mg/L)                cl.inf.pred            mL/kg/hr
#> 386   (mg/kg)/(hr*mg/L)             cl.int.inf.obs            mL/kg/hr
#> 387   (mg/kg)/(hr*mg/L)            cl.int.inf.pred            mL/kg/hr
#> 388   (mg/kg)/(hr*mg/L)              cl.iv.inf.obs            mL/kg/hr
#> 389   (mg/kg)/(hr*mg/L)             cl.iv.inf.pred            mL/kg/hr
#> 390   (mg/kg)/(hr*mg/L)          cl.ivint.inf.pred            mL/kg/hr
#> 391   (mg/kg)/(hr*mg/L)           cl.ivint.inf.obs            mL/kg/hr
#> 392   (mg/kg)/(hr*mg/L)                  cl.iv.obs            mL/kg/hr
#> 393   (mg/kg)/(hr*mg/L)                 cl.iv.pred            mL/kg/hr
#> 394   (mg/kg)/(hr*mg/L)                     cl.obs            mL/kg/hr
#> 395   (mg/kg)/(hr*mg/L)                    cl.pred            mL/kg/hr
#> 396        mg/(hr*mg/L)                   clr.last                L/hr
#> 397        mg/(hr*mg/L)           clr.int.inf.pred                L/hr
#> 398        mg/(hr*mg/L)            clr.int.inf.obs                L/hr
#> 399        mg/(hr*mg/L)                clr.int.all                L/hr
#> 400        mg/(hr*mg/L)               clr.int.last                L/hr
#> 401        mg/(hr*mg/L)                    clr.all                L/hr
#> 402        mg/(hr*mg/L)                clr.inf.obs                L/hr
#> 403        mg/(hr*mg/L)               clr.inf.pred                L/hr
#> 404        mg/(hr*mg/L)                    clr.obs                L/hr
#> 405        mg/(hr*mg/L)                   clr.pred                L/hr
#>     conversion_factor
#> 1        1.000000e+00
#> 2        1.000000e+00
#> 3        1.000000e+00
#> 4        1.000000e+00
#> 5        1.000000e+00
#> 6        1.000000e+00
#> 7        1.000000e+00
#> 8        1.000000e+00
#> 9        1.000000e+00
#> 10       1.000000e+00
#> 11       1.000000e+00
#> 12       1.000000e+00
#> 13       1.000000e+00
#> 14       1.000000e+00
#> 15       1.000000e+00
#> 16       1.000000e+00
#> 17       1.000000e+00
#> 18       1.000000e+00
#> 19       1.000000e+00
#> 20       1.000000e+00
#> 21       1.000000e+00
#> 22       1.000000e+00
#> 23       1.000000e+00
#> 24       1.000000e+00
#> 25       1.000000e+00
#> 26       1.000000e+00
#> 27       1.000000e+00
#> 28       1.000000e+00
#> 29       1.000000e+00
#> 30       1.000000e+00
#> 31       1.000000e+00
#> 32       1.000000e+00
#> 33       1.000000e+00
#> 34       1.000000e+00
#> 35       1.000000e+00
#> 36       1.000000e+00
#> 37       1.000000e+00
#> 38       1.000000e+00
#> 39       1.000000e+00
#> 40       1.000000e+00
#> 41       1.000000e+00
#> 42       1.000000e+00
#> 43       1.000000e+00
#> 44       1.000000e+00
#> 45       1.000000e+00
#> 46       1.000000e+00
#> 47       1.000000e+00
#> 48       1.000000e+00
#> 49       1.000000e+00
#> 50       1.000000e+00
#> 51       1.000000e+00
#> 52       1.000000e+00
#> 53       1.000000e+00
#> 54       1.000000e+00
#> 55       1.000000e+00
#> 56       1.000000e+00
#> 57       1.000000e+00
#> 58       1.000000e+00
#> 59       1.000000e+00
#> 60       1.000000e+00
#> 61       1.000000e+00
#> 62       1.000000e+00
#> 63       1.000000e+00
#> 64       1.000000e+00
#> 65       1.000000e+00
#> 66       1.000000e+00
#> 67       1.000000e+00
#> 68       1.000000e+00
#> 69       1.000000e+00
#> 70       1.000000e+00
#> 71       1.000000e+00
#> 72       1.000000e+00
#> 73       1.000000e+00
#> 74       1.000000e+00
#> 75       1.000000e+00
#> 76       1.000000e+00
#> 77       1.000000e+00
#> 78       1.000000e+00
#> 79       1.000000e+00
#> 80       1.000000e+00
#> 81       1.000000e+00
#> 82       1.000000e+00
#> 83       1.000000e+00
#> 84       1.000000e+00
#> 85       1.000000e+00
#> 86       1.000000e+00
#> 87       1.000000e+00
#> 88       1.000000e+00
#> 89       1.000000e+00
#> 90       1.000000e+00
#> 91       1.000000e+00
#> 92       1.000000e+00
#> 93       1.000000e+00
#> 94       1.000000e+00
#> 95       1.000000e+00
#> 96       1.000000e+00
#> 97       1.000000e+00
#> 98       1.000000e+00
#> 99       1.000000e+00
#> 100      1.000000e+00
#> 101      1.000000e+00
#> 102      1.000000e+00
#> 103      1.000000e+00
#> 104      1.000000e+00
#> 105      1.000000e+00
#> 106      1.000000e+00
#> 107      1.000000e+00
#> 108      1.000000e+00
#> 109      1.000000e+00
#> 110      1.000000e+00
#> 111      1.000000e+00
#> 112      1.000000e+00
#> 113      1.000000e+00
#> 114      1.000000e+00
#> 115      1.000000e+00
#> 116      1.000000e+00
#> 117      1.000000e+00
#> 118      1.000000e+00
#> 119      1.000000e+00
#> 120      1.000000e+00
#> 121      1.000000e+00
#> 122      1.000000e+00
#> 123      1.000000e+00
#> 124      1.000000e+00
#> 125      1.000000e+00
#> 126      1.000000e+00
#> 127      1.000000e+00
#> 128      1.000000e+00
#> 129      1.000000e+00
#> 130      1.000000e+00
#> 131      1.000000e+00
#> 132      1.000000e+00
#> 133      1.000000e+00
#> 134      1.000000e+00
#> 135      1.000000e+00
#> 136      1.000000e+00
#> 137      1.000000e+00
#> 138      1.000000e+00
#> 139      1.000000e+00
#> 140      1.000000e+00
#> 141      1.000000e+00
#> 142      1.000000e+00
#> 143      1.000000e+00
#> 144      1.000000e+00
#> 145      1.000000e+00
#> 146      1.000000e+00
#> 147      1.000000e+00
#> 148      1.000000e+00
#> 149      1.000000e+00
#> 150      1.000000e+00
#> 151      1.000000e+00
#> 152      1.000000e+00
#> 153      1.000000e+00
#> 154      1.000000e+00
#> 155      1.000000e+00
#> 156      1.000000e+00
#> 157      1.000000e+00
#> 158      1.000000e+00
#> 159      1.000000e+00
#> 160      1.000000e+00
#> 161      1.000000e+00
#> 162      1.000000e+00
#> 163      1.000000e+00
#> 164      1.000000e+00
#> 165      1.000000e+00
#> 166      1.000000e+00
#> 167      1.000000e+00
#> 168      1.000000e+00
#> 169      1.000000e+00
#> 170      1.000000e+00
#> 171      1.000000e+00
#> 172      1.000000e+00
#> 173      1.000000e+00
#> 174      1.000000e+00
#> 175      1.000000e+00
#> 176      1.000000e+00
#> 177      1.000000e+00
#> 178      1.000000e+00
#> 179      1.000000e+00
#> 180      1.000000e+00
#> 181      1.000000e+00
#> 182      1.000000e+00
#> 183      1.000000e+00
#> 184      1.000000e+00
#> 185      1.000000e+00
#> 186      1.000000e+00
#> 187      1.000000e+00
#> 188      1.000000e+00
#> 189      1.000000e+00
#> 190      1.000000e+00
#> 191      1.000000e+00
#> 192      1.000000e+00
#> 193      1.000000e+00
#> 194      1.000000e+00
#> 195      1.000000e+00
#> 196      1.000000e+00
#> 197      1.000000e+00
#> 198      1.000000e+00
#> 199      1.000000e+00
#> 200      1.000000e+00
#> 201      1.000000e+00
#> 202      1.000000e+00
#> 203      1.000000e+00
#> 204      1.000000e+00
#> 205      1.000000e+00
#> 206      1.000000e+00
#> 207      1.000000e+00
#> 208      1.000000e+00
#> 209      1.000000e+00
#> 210      1.000000e+00
#> 211      1.000000e+00
#> 212      1.000000e+00
#> 213      1.000000e+00
#> 214      1.000000e+00
#> 215      1.000000e+00
#> 216      1.000000e+00
#> 217      1.000000e+00
#> 218      1.000000e+00
#> 219      1.000000e+00
#> 220      1.000000e+00
#> 221      1.000000e+00
#> 222      1.000000e+00
#> 223      1.000000e+00
#> 224      7.240029e-03
#> 225      7.240029e-03
#> 226      7.240029e-03
#> 227      7.240029e-03
#> 228      7.240029e-03
#> 229      7.240029e-03
#> 230      7.240029e-03
#> 231      7.240029e-03
#> 232      7.240029e-03
#> 233      7.240029e-03
#> 234      7.240029e-03
#> 235      7.240029e-03
#> 236      7.240029e-03
#> 237      7.240029e-03
#> 238      7.240029e-03
#> 239      7.240029e-03
#> 240      7.240029e-03
#> 241      7.240029e-03
#> 242      7.240029e-03
#> 243      7.240029e-03
#> 244      7.240029e-03
#> 245      1.000000e+00
#> 246      1.000000e+00
#> 247      1.000000e+00
#> 248      1.000000e+00
#> 249      1.000000e+00
#> 250      1.000000e+00
#> 251      1.000000e+00
#> 252      1.000000e+00
#> 253      1.000000e+00
#> 254      1.000000e+00
#> 255      1.000000e+03
#> 256      1.000000e+03
#> 257      1.000000e+03
#> 258      1.000000e+03
#> 259      1.000000e+03
#> 260      1.000000e+03
#> 261      1.000000e+03
#> 262      1.000000e+03
#> 263      1.000000e+03
#> 264      1.000000e+03
#> 265      1.000000e+03
#> 266      1.000000e+03
#> 267      1.000000e+03
#> 268      1.000000e+03
#> 269      1.000000e+03
#> 270      1.000000e+03
#> 271      1.000000e+03
#> 272      1.000000e+03
#> 273      1.000000e+03
#> 274      1.000000e+03
#> 275      1.000000e+03
#> 276      1.000000e+03
#> 277      1.000000e+03
#> 278      1.000000e+03
#> 279      1.000000e+03
#> 280      1.000000e+03
#> 281      1.000000e+03
#> 282      1.000000e+03
#> 283      1.000000e+03
#> 284      1.000000e+03
#> 285      1.000000e+03
#> 286      1.000000e+03
#> 287      1.000000e+03
#> 288      1.000000e+03
#> 289      1.000000e+03
#> 290      1.000000e+03
#> 291      1.000000e+03
#> 292      1.000000e+03
#> 293      1.000000e+03
#> 294      1.000000e+03
#> 295      1.000000e+03
#> 296      1.000000e+03
#> 297      1.000000e+03
#> 298      1.000000e+03
#> 299      1.000000e+03
#> 300      1.000000e+03
#> 301      1.000000e+03
#> 302      1.000000e+03
#> 303      1.000000e+03
#> 304      1.000000e+03
#> 305      1.000000e+00
#> 306      1.000000e+00
#> 307      1.000000e+00
#> 308      1.000000e+00
#> 309      1.000000e+00
#> 310      1.000000e+00
#> 311      1.000000e+00
#> 312      1.000000e+00
#> 313      1.000000e+00
#> 314      1.000000e+00
#> 315      1.000000e+00
#> 316      1.000000e+00
#> 317      1.000000e+00
#> 318      1.000000e+00
#> 319      1.000000e+00
#> 320      1.000000e+00
#> 321      1.000000e+00
#> 322      1.000000e+00
#> 323      1.000000e+00
#> 324      1.000000e+00
#> 325      1.000000e+00
#> 326      1.000000e+00
#> 327      1.000000e+00
#> 328      1.000000e+00
#> 329      1.000000e+00
#> 330      1.000000e+00
#> 331      1.000000e+00
#> 332      1.000000e+00
#> 333      1.000000e+00
#> 334      1.000000e+00
#> 335      1.000000e+00
#> 336      1.000000e+00
#> 337      1.000000e+00
#> 338      1.000000e+00
#> 339      1.000000e+00
#> 340      1.000000e+00
#> 341      1.000000e+00
#> 342      1.000000e+00
#> 343      1.000000e+00
#> 344      1.000000e+00
#> 345      1.000000e+00
#> 346      1.000000e+00
#> 347      1.000000e+00
#> 348      1.000000e+00
#> 349      1.000000e+00
#> 350      1.000000e+00
#> 351      1.000000e+00
#> 352      1.000000e+00
#> 353      1.000000e+00
#> 354      1.000000e+00
#> 355      1.000000e+00
#> 356      1.000000e+00
#> 357      1.000000e+00
#> 358      1.000000e+00
#> 359      1.000000e+00
#> 360      1.000000e+00
#> 361      1.000000e+00
#> 362      1.000000e+00
#> 363      1.000000e+00
#> 364      1.000000e+00
#> 365      1.000000e+00
#> 366      1.000000e+00
#> 367      1.000000e+00
#> 368      1.000000e+00
#> 369      1.000000e+00
#> 370      1.000000e+00
#> 371      1.000000e+00
#> 372      1.000000e+00
#> 373      1.000000e+00
#> 374      1.000000e+00
#> 375      1.000000e+03
#> 376      1.000000e+03
#> 377      1.000000e+03
#> 378      1.000000e+03
#> 379      1.000000e+03
#> 380      1.000000e+03
#> 381      1.000000e+03
#> 382      1.000000e+03
#> 383      1.000000e+03
#> 384      1.000000e+03
#> 385      1.000000e+03
#> 386      1.000000e+03
#> 387      1.000000e+03
#> 388      1.000000e+03
#> 389      1.000000e+03
#> 390      1.000000e+03
#> 391      1.000000e+03
#> 392      1.000000e+03
#> 393      1.000000e+03
#> 394      1.000000e+03
#> 395      1.000000e+03
#> 396      1.000000e+00
#> 397      1.000000e+00
#> 398      1.000000e+00
#> 399      1.000000e+00
#> 400      1.000000e+00
#> 401      1.000000e+00
#> 402      1.000000e+00
#> 403      1.000000e+00
#> 404      1.000000e+00
#> 405      1.000000e+00

# This will make all time-related parameters use "day" even though the
# original units are "hr"
pknca_units_table(
  concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
  timeu_pref = "day"
)
#>                 PPORRESU                   PPTESTCD              PPSTRESU
#> 1               unitless                        ptr              unitless
#> 2               unitless                 ratio.cmax              unitless
#> 3               unitless              ratio.auclast              unitless
#> 4               unitless          ratio.aucint.last              unitless
#> 5               unitless           ratio.aucint.all              unitless
#> 6               unitless                  r.squared              unitless
#> 7               unitless              adj.r.squared              unitless
#> 8               unitless            lambda.z.corrxy              unitless
#> 9               unitless                 span.ratio              unitless
#> 10              unitless             tobit.residual              unitless
#> 11              unitless         adj.tobit.residual              unitless
#> 12              unitless           ratio.aucinf.obs              unitless
#> 13              unitless          ratio.aucinf.pred              unitless
#> 14              unitless               ratio.aucall              unitless
#> 15              unitless        ratio.aucivint.last              unitless
#> 16              unitless         ratio.aucivint.all              unitless
#> 17              unitless                   ratio.c0              unitless
#> 18              unitless                 ratio.cmin              unitless
#> 19              unitless            ratio.clast.obs              unitless
#> 20              unitless             ratio.cav.last              unitless
#> 21              unitless         ratio.cav.int.last              unitless
#> 22              unitless          ratio.cav.int.all              unitless
#> 23              unitless              ratio.cav.all              unitless
#> 24              unitless       ratio.cav.ivint.last              unitless
#> 25              unitless        ratio.cav.ivint.all              unitless
#> 26              unitless              ratio.ctrough              unitless
#> 27              unitless               ratio.cstart              unitless
#> 28              unitless                 ratio.ceoi              unitless
#> 29              unitless ratio.aucabove.predose.all              unitless
#> 30              unitless  ratio.aucabove.trough.all              unitless
#> 31              unitless                   ratio.ae              unitless
#> 32              unitless            ratio.aucivlast              unitless
#> 33              unitless             ratio.aucivall              unitless
#> 34              unitless          ratio.cav.iv.last              unitless
#> 35              unitless           ratio.cav.iv.all              unitless
#> 36              unitless       ratio.aucint.inf.obs              unitless
#> 37              unitless      ratio.aucint.inf.pred              unitless
#> 38              unitless     ratio.aucivint.inf.obs              unitless
#> 39              unitless    ratio.aucivint.inf.pred              unitless
#> 40              unitless         ratio.aucivinf.obs              unitless
#> 41              unitless        ratio.aucivinf.pred              unitless
#> 42              unitless      ratio.cav.int.inf.obs              unitless
#> 43              unitless     ratio.cav.int.inf.pred              unitless
#> 44              unitless    ratio.cav.ivint.inf.obs              unitless
#> 45              unitless   ratio.cav.ivint.inf.pred              unitless
#> 46                   g/g                 mr.auclast                   g/g
#> 47                   g/g                  mr.aucall                   g/g
#> 48                   g/g             mr.aucint.last                   g/g
#> 49                   g/g              mr.aucint.all                   g/g
#> 50                   g/g           mr.aucivint.last                   g/g
#> 51                   g/g            mr.aucivint.all                   g/g
#> 52                   g/g                      mr.c0                   g/g
#> 53                   g/g                    mr.cmax                   g/g
#> 54                   g/g                    mr.cmin                   g/g
#> 55                   g/g               mr.clast.obs                   g/g
#> 56                   g/g                mr.cav.last                   g/g
#> 57                   g/g            mr.cav.int.last                   g/g
#> 58                   g/g             mr.cav.int.all                   g/g
#> 59                   g/g                 mr.cav.all                   g/g
#> 60                   g/g          mr.cav.ivint.last                   g/g
#> 61                   g/g           mr.cav.ivint.all                   g/g
#> 62                   g/g                 mr.ctrough                   g/g
#> 63                   g/g                  mr.cstart                   g/g
#> 64                   g/g                    mr.ceoi                   g/g
#> 65                   g/g    mr.aucabove.predose.all                   g/g
#> 66                   g/g     mr.aucabove.trough.all                   g/g
#> 67                   g/g                      mr.ae                   g/g
#> 68                   g/g               mr.aucivlast                   g/g
#> 69                   g/g                mr.aucivall                   g/g
#> 70                   g/g             mr.cav.iv.last                   g/g
#> 71                   g/g              mr.cav.iv.all                   g/g
#> 72                   g/g              mr.aucinf.obs                   g/g
#> 73                   g/g             mr.aucinf.pred                   g/g
#> 74                   g/g          mr.aucint.inf.obs                   g/g
#> 75                   g/g         mr.aucint.inf.pred                   g/g
#> 76                   g/g        mr.aucivint.inf.obs                   g/g
#> 77                   g/g       mr.aucivint.inf.pred                   g/g
#> 78                   g/g            mr.aucivinf.obs                   g/g
#> 79                   g/g           mr.aucivinf.pred                   g/g
#> 80                   g/g         mr.cav.int.inf.obs                   g/g
#> 81                   g/g        mr.cav.int.inf.pred                   g/g
#> 82                   g/g       mr.cav.ivint.inf.obs                   g/g
#> 83                   g/g      mr.cav.ivint.inf.pred                   g/g
#> 84              unitless         adj_tobit_residual              unitless
#> 85              unitless             tobit_residual              unitless
#> 86              fraction                     f.last              fraction
#> 87              fraction                      f.all              fraction
#> 88              fraction                 f.int.last              fraction
#> 89              fraction                  f.int.all              fraction
#> 90              fraction                  f.inf.obs              fraction
#> 91              fraction                 f.inf.pred              fraction
#> 92              fraction              f.int.inf.obs              fraction
#> 93              fraction             f.int.inf.pred              fraction
#> 94              fraction                  f.int.obs              fraction
#> 95              fraction                 f.int.pred              fraction
#> 96              fraction                      f.obs              fraction
#> 97              fraction                     f.pred              fraction
#> 98                     %        aucivpbext.int.last                     %
#> 99                     %         aucivpbext.int.all                     %
#> 100                    %                   deg.fluc                     %
#> 101                    %                      swing                     %
#> 102                    %            aucivpbext.last                     %
#> 103                    %             aucivpbext.all                     %
#> 104                    %         aucivpbext.inf.obs                     %
#> 105                    %        aucivpbext.inf.pred                     %
#> 106                    %            aucpext.inf.obs                     %
#> 107                    %           aucpext.inf.pred                     %
#> 108                    %          aucivpext.inf.obs                     %
#> 109                    %         aucivpext.inf.pred                     %
#> 110                    %              aucivpbextall                     %
#> 111                    %          aucivpbextinf.obs                     %
#> 112                    %         aucivpbextinf.pred                     %
#> 113                    %          aucivpbextint.all                     %
#> 114                    %         aucivpbextint.last                     %
#> 115                    %             aucivpbextlast                     %
#> 116                    %                aucpext.obs                     %
#> 117                    %               aucpext.pred                     %
#> 118                count                 auclast_df                 count
#> 119                count                  aucall_df                 count
#> 120                count                aumclast_df                 count
#> 121                count                 aumcall_df                 count
#> 122                count                 count.conc                 count
#> 123                count        count.conc.measured                 count
#> 124                count              sparse_auc_df                 count
#> 125                count             sparse_aumc_df                 count
#> 126                count               aucivlast_df                 count
#> 127                count                aucivall_df                 count
#> 128                count              aumcivlast_df                 count
#> 129                count               aumcivall_df                 count
#> 130                count          lambda.z.n.points                 count
#> 131                count      lambda.z.n.points.blq                 count
#> 132                count              aucinf.obs_df                 count
#> 133                count             aumcinf.obs_df                 count
#> 134                count            aucivinf.obs_df                 count
#> 135                count           aumcivinf.obs_df                 count
#> 136                count                 count_conc                 count
#> 137                count        count_conc_measured                 count
#> 138                count      lambda.z.n.points_blq                 count
#> 139                   hr                      start                   day
#> 140                   hr                        end                   day
#> 141                   hr                       tmax                   day
#> 142                   hr                       tmin                   day
#> 143                   hr                      tlast                   day
#> 144                   hr                     tfirst                   day
#> 145                   hr                   mrt.last                   day
#> 146                   hr                    mrt.all                   day
#> 147                   hr                mrt.int.all                   day
#> 148                   hr               mrt.int.last                   day
#> 149                   hr              mrt.ivint.all                   day
#> 150                   hr             mrt.ivint.last                   day
#> 151                   hr                       tlag                   day
#> 152                   hr                     ertlst                   day
#> 153                   hr                     ertmax                   day
#> 154                   hr                 time.above                   day
#> 155                   hr                  half.life                   day
#> 156                   hr        lambda.z.time.first                   day
#> 157                   hr         lambda.z.time.last                   day
#> 158                   hr             thalf.eff.last                   day
#> 159                   hr          thalf.eff.int.all                   day
#> 160                   hr         thalf.eff.int.last                   day
#> 161                   hr              thalf.eff.all                   day
#> 162                   hr        thalf.eff.ivint.all                   day
#> 163                   hr       thalf.eff.ivint.last                   day
#> 164                   hr            mrt.sparse.last                   day
#> 165                   hr                mrt.iv.last                   day
#> 166                   hr                 mrt.iv.all                   day
#> 167                   hr          thalf.eff.iv.last                   day
#> 168                   hr           thalf.eff.iv.all                   day
#> 169                   hr                mrt.inf.obs                   day
#> 170                   hr               mrt.inf.pred                   day
#> 171                   hr            mrt.int.inf.obs                   day
#> 172                   hr           mrt.int.inf.pred                   day
#> 173                   hr             mrt.iv.inf.obs                   day
#> 174                   hr            mrt.iv.inf.pred                   day
#> 175                   hr         mrt.ivint.inf.pred                   day
#> 176                   hr          mrt.ivint.inf.obs                   day
#> 177                   hr             mrt.md.inf.obs                   day
#> 178                   hr            mrt.md.inf.pred                   day
#> 179                   hr           mrt.ivmd.inf.obs                   day
#> 180                   hr          mrt.ivmd.inf.pred                   day
#> 181                   hr          thalf.eff.inf.obs                   day
#> 182                   hr         thalf.eff.inf.pred                   day
#> 183                   hr     thalf.eff.int.inf.pred                   day
#> 184                   hr      thalf.eff.int.inf.obs                   day
#> 185                   hr       thalf.eff.iv.inf.obs                   day
#> 186                   hr      thalf.eff.iv.inf.pred                   day
#> 187                   hr   thalf.eff.ivint.inf.pred                   day
#> 188                   hr    thalf.eff.ivint.inf.obs                   day
#> 189                   hr                 mrt.iv.obs                   day
#> 190                   hr                mrt.iv.pred                   day
#> 191                   hr               mrt.ivmd.obs                   day
#> 192                   hr              mrt.ivmd.pred                   day
#> 193                   hr                 mrt.md.obs                   day
#> 194                   hr                mrt.md.pred                   day
#> 195                   hr                    mrt.obs                   day
#> 196                   hr                   mrt.pred                   day
#> 197                   hr           thalf.eff.iv.obs                   day
#> 198                   hr          thalf.eff.iv.pred                   day
#> 199                   hr              thalf.eff.obs                   day
#> 200                   hr             thalf.eff.pred                   day
#> 201                   hr                 time_above                   day
#> 202                 1/hr                   lambda.z                 1/day
#> 203                 1/hr                   kel.last                 1/day
#> 204                 1/hr                    kel.all                 1/day
#> 205                 1/hr                kel.int.all                 1/day
#> 206                 1/hr               kel.int.last                 1/day
#> 207                 1/hr              kel.ivint.all                 1/day
#> 208                 1/hr             kel.ivint.last                 1/day
#> 209                 1/hr                kel.iv.last                 1/day
#> 210                 1/hr                 kel.iv.all                 1/day
#> 211                 1/hr            kel.sparse.last                 1/day
#> 212                 1/hr                kel.inf.obs                 1/day
#> 213                 1/hr               kel.inf.pred                 1/day
#> 214                 1/hr             kel.iv.inf.obs                 1/day
#> 215                 1/hr            kel.iv.inf.pred                 1/day
#> 216                 1/hr            kel.int.inf.obs                 1/day
#> 217                 1/hr           kel.int.inf.pred                 1/day
#> 218                 1/hr         kel.ivint.inf.pred                 1/day
#> 219                 1/hr          kel.ivint.inf.obs                 1/day
#> 220                 1/hr                 kel.iv.obs                 1/day
#> 221                 1/hr                kel.iv.pred                 1/day
#> 222                 1/hr                    kel.obs                 1/day
#> 223                 1/hr                   kel.pred                 1/day
#> 224                ng/mL                         c0                 ng/mL
#> 225                ng/mL                       cmax                 ng/mL
#> 226                ng/mL                       cmin                 ng/mL
#> 227                ng/mL                  clast.obs                 ng/mL
#> 228                ng/mL                   cav.last                 ng/mL
#> 229                ng/mL               cav.int.last                 ng/mL
#> 230                ng/mL                cav.int.all                 ng/mL
#> 231                ng/mL                    cav.all                 ng/mL
#> 232                ng/mL             cav.ivint.last                 ng/mL
#> 233                ng/mL              cav.ivint.all                 ng/mL
#> 234                ng/mL                    ctrough                 ng/mL
#> 235                ng/mL                     cstart                 ng/mL
#> 236                ng/mL                       ceoi                 ng/mL
#> 237                ng/mL                 clast.pred                 ng/mL
#> 238                ng/mL                cav.iv.last                 ng/mL
#> 239                ng/mL                 cav.iv.all                 ng/mL
#> 240                ng/mL            cav.int.inf.obs                 ng/mL
#> 241                ng/mL           cav.int.inf.pred                 ng/mL
#> 242                ng/mL          cav.ivint.inf.obs                 ng/mL
#> 243                ng/mL         cav.ivint.inf.pred                 ng/mL
#> 244                ng/mL                        cav                 ng/mL
#> 245                   mg                         ae                    mg
#> 246           mg/(mg/kg)                         fe            mg/(mg/kg)
#> 247                mg/kg                    totdose                 mg/kg
#> 248      (ng/mL)/(mg/kg)                    cmax.dn       (ng/mL)/(mg/kg)
#> 249      (ng/mL)/(mg/kg)                    cmin.dn       (ng/mL)/(mg/kg)
#> 250      (ng/mL)/(mg/kg)               clast.obs.dn       (ng/mL)/(mg/kg)
#> 251      (ng/mL)/(mg/kg)              clast.pred.dn       (ng/mL)/(mg/kg)
#> 252      (ng/mL)/(mg/kg)                cav.last.dn       (ng/mL)/(mg/kg)
#> 253      (ng/mL)/(mg/kg)                 ctrough.dn       (ng/mL)/(mg/kg)
#> 254      (ng/mL)/(mg/kg)                     cav.dn       (ng/mL)/(mg/kg)
#> 255      (mg/kg)/(ng/mL)                   vss.last                 mL/kg
#> 256      (mg/kg)/(ng/mL)                    vss.all                 mL/kg
#> 257      (mg/kg)/(ng/mL)                vss.int.all                 mL/kg
#> 258      (mg/kg)/(ng/mL)               vss.int.last                 mL/kg
#> 259      (mg/kg)/(ng/mL)              vss.ivint.all                 mL/kg
#> 260      (mg/kg)/(ng/mL)             vss.ivint.last                 mL/kg
#> 261      (mg/kg)/(ng/mL)                     vz.all                 mL/kg
#> 262      (mg/kg)/(ng/mL)                 vz.int.all                 mL/kg
#> 263      (mg/kg)/(ng/mL)                vz.int.last                 mL/kg
#> 264      (mg/kg)/(ng/mL)                  vz.iv.all                 mL/kg
#> 265      (mg/kg)/(ng/mL)                 vz.iv.last                 mL/kg
#> 266      (mg/kg)/(ng/mL)               vz.ivint.all                 mL/kg
#> 267      (mg/kg)/(ng/mL)              vz.ivint.last                 mL/kg
#> 268      (mg/kg)/(ng/mL)                    vz.last                 mL/kg
#> 269      (mg/kg)/(ng/mL)             vz.sparse.last                 mL/kg
#> 270      (mg/kg)/(ng/mL)                vss.iv.last                 mL/kg
#> 271      (mg/kg)/(ng/mL)                 vss.iv.all                 mL/kg
#> 272      (mg/kg)/(ng/mL)            vss.sparse.last                 mL/kg
#> 273      (mg/kg)/(ng/mL)                 vz.inf.obs                 mL/kg
#> 274      (mg/kg)/(ng/mL)                vz.inf.pred                 mL/kg
#> 275      (mg/kg)/(ng/mL)             vz.int.inf.obs                 mL/kg
#> 276      (mg/kg)/(ng/mL)            vz.int.inf.pred                 mL/kg
#> 277      (mg/kg)/(ng/mL)              vz.iv.inf.obs                 mL/kg
#> 278      (mg/kg)/(ng/mL)             vz.iv.inf.pred                 mL/kg
#> 279      (mg/kg)/(ng/mL)          vz.ivint.inf.pred                 mL/kg
#> 280      (mg/kg)/(ng/mL)           vz.ivint.inf.obs                 mL/kg
#> 281      (mg/kg)/(ng/mL)                vss.inf.obs                 mL/kg
#> 282      (mg/kg)/(ng/mL)               vss.inf.pred                 mL/kg
#> 283      (mg/kg)/(ng/mL)             vss.iv.inf.obs                 mL/kg
#> 284      (mg/kg)/(ng/mL)            vss.iv.inf.pred                 mL/kg
#> 285      (mg/kg)/(ng/mL)             vss.md.inf.obs                 mL/kg
#> 286      (mg/kg)/(ng/mL)            vss.md.inf.pred                 mL/kg
#> 287      (mg/kg)/(ng/mL)           vss.ivmd.inf.obs                 mL/kg
#> 288      (mg/kg)/(ng/mL)          vss.ivmd.inf.pred                 mL/kg
#> 289      (mg/kg)/(ng/mL)            vss.int.inf.obs                 mL/kg
#> 290      (mg/kg)/(ng/mL)           vss.int.inf.pred                 mL/kg
#> 291      (mg/kg)/(ng/mL)         vss.ivint.inf.pred                 mL/kg
#> 292      (mg/kg)/(ng/mL)          vss.ivint.inf.obs                 mL/kg
#> 293      (mg/kg)/(ng/mL)                 vss.iv.obs                 mL/kg
#> 294      (mg/kg)/(ng/mL)                vss.iv.pred                 mL/kg
#> 295      (mg/kg)/(ng/mL)               vss.ivmd.obs                 mL/kg
#> 296      (mg/kg)/(ng/mL)              vss.ivmd.pred                 mL/kg
#> 297      (mg/kg)/(ng/mL)                 vss.md.obs                 mL/kg
#> 298      (mg/kg)/(ng/mL)                vss.md.pred                 mL/kg
#> 299      (mg/kg)/(ng/mL)                    vss.obs                 mL/kg
#> 300      (mg/kg)/(ng/mL)                   vss.pred                 mL/kg
#> 301      (mg/kg)/(ng/mL)                  vz.iv.obs                 mL/kg
#> 302      (mg/kg)/(ng/mL)                 vz.iv.pred                 mL/kg
#> 303      (mg/kg)/(ng/mL)                     vz.obs                 mL/kg
#> 304      (mg/kg)/(ng/mL)                    vz.pred                 mL/kg
#> 305           mg/(ng/mL)                      volpk                     L
#> 306             hr*ng/mL                    auclast             day*ng/mL
#> 307             hr*ng/mL                 auclast_se             day*ng/mL
#> 308             hr*ng/mL                     aucall             day*ng/mL
#> 309             hr*ng/mL                  aucall_se             day*ng/mL
#> 310             hr*ng/mL                aucint.last             day*ng/mL
#> 311             hr*ng/mL                 aucint.all             day*ng/mL
#> 312             hr*ng/mL              aucivint.last             day*ng/mL
#> 313             hr*ng/mL               aucivint.all             day*ng/mL
#> 314             hr*ng/mL       aucabove.predose.all             day*ng/mL
#> 315             hr*ng/mL        aucabove.trough.all             day*ng/mL
#> 316             hr*ng/mL             sparse_auclast             day*ng/mL
#> 317             hr*ng/mL              sparse_auc_se             day*ng/mL
#> 318             hr*ng/mL                  aucivlast             day*ng/mL
#> 319             hr*ng/mL               aucivlast_se             day*ng/mL
#> 320             hr*ng/mL                   aucivall             day*ng/mL
#> 321             hr*ng/mL                aucivall_se             day*ng/mL
#> 322             hr*ng/mL                 aucinf.obs             day*ng/mL
#> 323             hr*ng/mL              aucinf.obs_se             day*ng/mL
#> 324             hr*ng/mL                aucinf.pred             day*ng/mL
#> 325             hr*ng/mL             aucint.inf.obs             day*ng/mL
#> 326             hr*ng/mL            aucint.inf.pred             day*ng/mL
#> 327             hr*ng/mL           aucivint.inf.obs             day*ng/mL
#> 328             hr*ng/mL          aucivint.inf.pred             day*ng/mL
#> 329             hr*ng/mL               aucivinf.obs             day*ng/mL
#> 330             hr*ng/mL            aucivinf.obs_se             day*ng/mL
#> 331             hr*ng/mL              aucivinf.pred             day*ng/mL
#> 332             hr*ng/mL            aucint.all.dose             day*ng/mL
#> 333             hr*ng/mL        aucint.inf.obs.dose             day*ng/mL
#> 334             hr*ng/mL       aucint.inf.pred.dose             day*ng/mL
#> 335             hr*ng/mL           aucint.last.dose             day*ng/mL
#> 336           hr^2*ng/mL                   aumclast           day^2*ng/mL
#> 337           hr^2*ng/mL                aumclast_se           day^2*ng/mL
#> 338           hr^2*ng/mL                    aumcall           day^2*ng/mL
#> 339           hr^2*ng/mL                 aumcall_se           day^2*ng/mL
#> 340           hr^2*ng/mL               aumcint.last           day^2*ng/mL
#> 341           hr^2*ng/mL                aumcint.all           day^2*ng/mL
#> 342           hr^2*ng/mL             aumcivint.last           day^2*ng/mL
#> 343           hr^2*ng/mL              aumcivint.all           day^2*ng/mL
#> 344           hr^2*ng/mL            sparse_aumclast           day^2*ng/mL
#> 345           hr^2*ng/mL             sparse_aumc_se           day^2*ng/mL
#> 346           hr^2*ng/mL                 aumcivlast           day^2*ng/mL
#> 347           hr^2*ng/mL              aumcivlast_se           day^2*ng/mL
#> 348           hr^2*ng/mL                  aumcivall           day^2*ng/mL
#> 349           hr^2*ng/mL               aumcivall_se           day^2*ng/mL
#> 350           hr^2*ng/mL                aumcinf.obs           day^2*ng/mL
#> 351           hr^2*ng/mL             aumcinf.obs_se           day^2*ng/mL
#> 352           hr^2*ng/mL               aumcinf.pred           day^2*ng/mL
#> 353           hr^2*ng/mL            aumcint.inf.obs           day^2*ng/mL
#> 354           hr^2*ng/mL           aumcint.inf.pred           day^2*ng/mL
#> 355           hr^2*ng/mL         aumcivint.inf.pred           day^2*ng/mL
#> 356           hr^2*ng/mL          aumcivint.inf.obs           day^2*ng/mL
#> 357           hr^2*ng/mL              aumcivinf.obs           day^2*ng/mL
#> 358           hr^2*ng/mL           aumcivinf.obs_se           day^2*ng/mL
#> 359           hr^2*ng/mL             aumcivinf.pred           day^2*ng/mL
#> 360           hr^2*ng/mL           aumcint.all.dose           day^2*ng/mL
#> 361           hr^2*ng/mL       aumcint.inf.obs.dose           day^2*ng/mL
#> 362           hr^2*ng/mL      aumcint.inf.pred.dose           day^2*ng/mL
#> 363           hr^2*ng/mL          aumcint.last.dose           day^2*ng/mL
#> 364                mg/hr                      ermax                mg/day
#> 365                mg/hr                      erint                mg/day
#> 366                mg/hr                      erlst                mg/day
#> 367   (hr*ng/mL)/(mg/kg)                 auclast.dn   (day*ng/mL)/(mg/kg)
#> 368   (hr*ng/mL)/(mg/kg)                  aucall.dn   (day*ng/mL)/(mg/kg)
#> 369   (hr*ng/mL)/(mg/kg)              aucinf.obs.dn   (day*ng/mL)/(mg/kg)
#> 370   (hr*ng/mL)/(mg/kg)             aucinf.pred.dn   (day*ng/mL)/(mg/kg)
#> 371 (hr^2*ng/mL)/(mg/kg)                aumclast.dn (day^2*ng/mL)/(mg/kg)
#> 372 (hr^2*ng/mL)/(mg/kg)                 aumcall.dn (day^2*ng/mL)/(mg/kg)
#> 373 (hr^2*ng/mL)/(mg/kg)             aumcinf.obs.dn (day^2*ng/mL)/(mg/kg)
#> 374 (hr^2*ng/mL)/(mg/kg)            aumcinf.pred.dn (day^2*ng/mL)/(mg/kg)
#> 375   (mg/kg)/(hr*ng/mL)                    cl.last             mL/kg/day
#> 376   (mg/kg)/(hr*ng/mL)                     cl.all             mL/kg/day
#> 377   (mg/kg)/(hr*ng/mL)                 cl.int.all             mL/kg/day
#> 378   (mg/kg)/(hr*ng/mL)                cl.int.last             mL/kg/day
#> 379   (mg/kg)/(hr*ng/mL)               cl.ivint.all             mL/kg/day
#> 380   (mg/kg)/(hr*ng/mL)              cl.ivint.last             mL/kg/day
#> 381   (mg/kg)/(hr*ng/mL)                  cl.iv.all             mL/kg/day
#> 382   (mg/kg)/(hr*ng/mL)                 cl.iv.last             mL/kg/day
#> 383   (mg/kg)/(hr*ng/mL)             cl.sparse.last             mL/kg/day
#> 384   (mg/kg)/(hr*ng/mL)                 cl.inf.obs             mL/kg/day
#> 385   (mg/kg)/(hr*ng/mL)                cl.inf.pred             mL/kg/day
#> 386   (mg/kg)/(hr*ng/mL)             cl.int.inf.obs             mL/kg/day
#> 387   (mg/kg)/(hr*ng/mL)            cl.int.inf.pred             mL/kg/day
#> 388   (mg/kg)/(hr*ng/mL)              cl.iv.inf.obs             mL/kg/day
#> 389   (mg/kg)/(hr*ng/mL)             cl.iv.inf.pred             mL/kg/day
#> 390   (mg/kg)/(hr*ng/mL)          cl.ivint.inf.pred             mL/kg/day
#> 391   (mg/kg)/(hr*ng/mL)           cl.ivint.inf.obs             mL/kg/day
#> 392   (mg/kg)/(hr*ng/mL)                  cl.iv.obs             mL/kg/day
#> 393   (mg/kg)/(hr*ng/mL)                 cl.iv.pred             mL/kg/day
#> 394   (mg/kg)/(hr*ng/mL)                     cl.obs             mL/kg/day
#> 395   (mg/kg)/(hr*ng/mL)                    cl.pred             mL/kg/day
#> 396        mg/(hr*ng/mL)                   clr.last                 L/day
#> 397        mg/(hr*ng/mL)           clr.int.inf.pred                 L/day
#> 398        mg/(hr*ng/mL)            clr.int.inf.obs                 L/day
#> 399        mg/(hr*ng/mL)                clr.int.all                 L/day
#> 400        mg/(hr*ng/mL)               clr.int.last                 L/day
#> 401        mg/(hr*ng/mL)                    clr.all                 L/day
#> 402        mg/(hr*ng/mL)                clr.inf.obs                 L/day
#> 403        mg/(hr*ng/mL)               clr.inf.pred                 L/day
#> 404        mg/(hr*ng/mL)                    clr.obs                 L/day
#> 405        mg/(hr*ng/mL)                   clr.pred                 L/day
#>     conversion_factor
#> 1        1.000000e+00
#> 2        1.000000e+00
#> 3        1.000000e+00
#> 4        1.000000e+00
#> 5        1.000000e+00
#> 6        1.000000e+00
#> 7        1.000000e+00
#> 8        1.000000e+00
#> 9        1.000000e+00
#> 10       1.000000e+00
#> 11       1.000000e+00
#> 12       1.000000e+00
#> 13       1.000000e+00
#> 14       1.000000e+00
#> 15       1.000000e+00
#> 16       1.000000e+00
#> 17       1.000000e+00
#> 18       1.000000e+00
#> 19       1.000000e+00
#> 20       1.000000e+00
#> 21       1.000000e+00
#> 22       1.000000e+00
#> 23       1.000000e+00
#> 24       1.000000e+00
#> 25       1.000000e+00
#> 26       1.000000e+00
#> 27       1.000000e+00
#> 28       1.000000e+00
#> 29       1.000000e+00
#> 30       1.000000e+00
#> 31       1.000000e+00
#> 32       1.000000e+00
#> 33       1.000000e+00
#> 34       1.000000e+00
#> 35       1.000000e+00
#> 36       1.000000e+00
#> 37       1.000000e+00
#> 38       1.000000e+00
#> 39       1.000000e+00
#> 40       1.000000e+00
#> 41       1.000000e+00
#> 42       1.000000e+00
#> 43       1.000000e+00
#> 44       1.000000e+00
#> 45       1.000000e+00
#> 46       1.000000e+00
#> 47       1.000000e+00
#> 48       1.000000e+00
#> 49       1.000000e+00
#> 50       1.000000e+00
#> 51       1.000000e+00
#> 52       1.000000e+00
#> 53       1.000000e+00
#> 54       1.000000e+00
#> 55       1.000000e+00
#> 56       1.000000e+00
#> 57       1.000000e+00
#> 58       1.000000e+00
#> 59       1.000000e+00
#> 60       1.000000e+00
#> 61       1.000000e+00
#> 62       1.000000e+00
#> 63       1.000000e+00
#> 64       1.000000e+00
#> 65       1.000000e+00
#> 66       1.000000e+00
#> 67       1.000000e+00
#> 68       1.000000e+00
#> 69       1.000000e+00
#> 70       1.000000e+00
#> 71       1.000000e+00
#> 72       1.000000e+00
#> 73       1.000000e+00
#> 74       1.000000e+00
#> 75       1.000000e+00
#> 76       1.000000e+00
#> 77       1.000000e+00
#> 78       1.000000e+00
#> 79       1.000000e+00
#> 80       1.000000e+00
#> 81       1.000000e+00
#> 82       1.000000e+00
#> 83       1.000000e+00
#> 84       1.000000e+00
#> 85       1.000000e+00
#> 86       1.000000e+00
#> 87       1.000000e+00
#> 88       1.000000e+00
#> 89       1.000000e+00
#> 90       1.000000e+00
#> 91       1.000000e+00
#> 92       1.000000e+00
#> 93       1.000000e+00
#> 94       1.000000e+00
#> 95       1.000000e+00
#> 96       1.000000e+00
#> 97       1.000000e+00
#> 98       1.000000e+00
#> 99       1.000000e+00
#> 100      1.000000e+00
#> 101      1.000000e+00
#> 102      1.000000e+00
#> 103      1.000000e+00
#> 104      1.000000e+00
#> 105      1.000000e+00
#> 106      1.000000e+00
#> 107      1.000000e+00
#> 108      1.000000e+00
#> 109      1.000000e+00
#> 110      1.000000e+00
#> 111      1.000000e+00
#> 112      1.000000e+00
#> 113      1.000000e+00
#> 114      1.000000e+00
#> 115      1.000000e+00
#> 116      1.000000e+00
#> 117      1.000000e+00
#> 118      1.000000e+00
#> 119      1.000000e+00
#> 120      1.000000e+00
#> 121      1.000000e+00
#> 122      1.000000e+00
#> 123      1.000000e+00
#> 124      1.000000e+00
#> 125      1.000000e+00
#> 126      1.000000e+00
#> 127      1.000000e+00
#> 128      1.000000e+00
#> 129      1.000000e+00
#> 130      1.000000e+00
#> 131      1.000000e+00
#> 132      1.000000e+00
#> 133      1.000000e+00
#> 134      1.000000e+00
#> 135      1.000000e+00
#> 136      1.000000e+00
#> 137      1.000000e+00
#> 138      1.000000e+00
#> 139      4.166667e-02
#> 140      4.166667e-02
#> 141      4.166667e-02
#> 142      4.166667e-02
#> 143      4.166667e-02
#> 144      4.166667e-02
#> 145      4.166667e-02
#> 146      4.166667e-02
#> 147      4.166667e-02
#> 148      4.166667e-02
#> 149      4.166667e-02
#> 150      4.166667e-02
#> 151      4.166667e-02
#> 152      4.166667e-02
#> 153      4.166667e-02
#> 154      4.166667e-02
#> 155      4.166667e-02
#> 156      4.166667e-02
#> 157      4.166667e-02
#> 158      4.166667e-02
#> 159      4.166667e-02
#> 160      4.166667e-02
#> 161      4.166667e-02
#> 162      4.166667e-02
#> 163      4.166667e-02
#> 164      4.166667e-02
#> 165      4.166667e-02
#> 166      4.166667e-02
#> 167      4.166667e-02
#> 168      4.166667e-02
#> 169      4.166667e-02
#> 170      4.166667e-02
#> 171      4.166667e-02
#> 172      4.166667e-02
#> 173      4.166667e-02
#> 174      4.166667e-02
#> 175      4.166667e-02
#> 176      4.166667e-02
#> 177      4.166667e-02
#> 178      4.166667e-02
#> 179      4.166667e-02
#> 180      4.166667e-02
#> 181      4.166667e-02
#> 182      4.166667e-02
#> 183      4.166667e-02
#> 184      4.166667e-02
#> 185      4.166667e-02
#> 186      4.166667e-02
#> 187      4.166667e-02
#> 188      4.166667e-02
#> 189      4.166667e-02
#> 190      4.166667e-02
#> 191      4.166667e-02
#> 192      4.166667e-02
#> 193      4.166667e-02
#> 194      4.166667e-02
#> 195      4.166667e-02
#> 196      4.166667e-02
#> 197      4.166667e-02
#> 198      4.166667e-02
#> 199      4.166667e-02
#> 200      4.166667e-02
#> 201      4.166667e-02
#> 202      2.400000e+01
#> 203      2.400000e+01
#> 204      2.400000e+01
#> 205      2.400000e+01
#> 206      2.400000e+01
#> 207      2.400000e+01
#> 208      2.400000e+01
#> 209      2.400000e+01
#> 210      2.400000e+01
#> 211      2.400000e+01
#> 212      2.400000e+01
#> 213      2.400000e+01
#> 214      2.400000e+01
#> 215      2.400000e+01
#> 216      2.400000e+01
#> 217      2.400000e+01
#> 218      2.400000e+01
#> 219      2.400000e+01
#> 220      2.400000e+01
#> 221      2.400000e+01
#> 222      2.400000e+01
#> 223      2.400000e+01
#> 224      1.000000e+00
#> 225      1.000000e+00
#> 226      1.000000e+00
#> 227      1.000000e+00
#> 228      1.000000e+00
#> 229      1.000000e+00
#> 230      1.000000e+00
#> 231      1.000000e+00
#> 232      1.000000e+00
#> 233      1.000000e+00
#> 234      1.000000e+00
#> 235      1.000000e+00
#> 236      1.000000e+00
#> 237      1.000000e+00
#> 238      1.000000e+00
#> 239      1.000000e+00
#> 240      1.000000e+00
#> 241      1.000000e+00
#> 242      1.000000e+00
#> 243      1.000000e+00
#> 244      1.000000e+00
#> 245      1.000000e+00
#> 246      1.000000e+00
#> 247      1.000000e+00
#> 248      1.000000e+00
#> 249      1.000000e+00
#> 250      1.000000e+00
#> 251      1.000000e+00
#> 252      1.000000e+00
#> 253      1.000000e+00
#> 254      1.000000e+00
#> 255      1.000000e+06
#> 256      1.000000e+06
#> 257      1.000000e+06
#> 258      1.000000e+06
#> 259      1.000000e+06
#> 260      1.000000e+06
#> 261      1.000000e+06
#> 262      1.000000e+06
#> 263      1.000000e+06
#> 264      1.000000e+06
#> 265      1.000000e+06
#> 266      1.000000e+06
#> 267      1.000000e+06
#> 268      1.000000e+06
#> 269      1.000000e+06
#> 270      1.000000e+06
#> 271      1.000000e+06
#> 272      1.000000e+06
#> 273      1.000000e+06
#> 274      1.000000e+06
#> 275      1.000000e+06
#> 276      1.000000e+06
#> 277      1.000000e+06
#> 278      1.000000e+06
#> 279      1.000000e+06
#> 280      1.000000e+06
#> 281      1.000000e+06
#> 282      1.000000e+06
#> 283      1.000000e+06
#> 284      1.000000e+06
#> 285      1.000000e+06
#> 286      1.000000e+06
#> 287      1.000000e+06
#> 288      1.000000e+06
#> 289      1.000000e+06
#> 290      1.000000e+06
#> 291      1.000000e+06
#> 292      1.000000e+06
#> 293      1.000000e+06
#> 294      1.000000e+06
#> 295      1.000000e+06
#> 296      1.000000e+06
#> 297      1.000000e+06
#> 298      1.000000e+06
#> 299      1.000000e+06
#> 300      1.000000e+06
#> 301      1.000000e+06
#> 302      1.000000e+06
#> 303      1.000000e+06
#> 304      1.000000e+06
#> 305      1.000000e+03
#> 306      4.166667e-02
#> 307      4.166667e-02
#> 308      4.166667e-02
#> 309      4.166667e-02
#> 310      4.166667e-02
#> 311      4.166667e-02
#> 312      4.166667e-02
#> 313      4.166667e-02
#> 314      4.166667e-02
#> 315      4.166667e-02
#> 316      4.166667e-02
#> 317      4.166667e-02
#> 318      4.166667e-02
#> 319      4.166667e-02
#> 320      4.166667e-02
#> 321      4.166667e-02
#> 322      4.166667e-02
#> 323      4.166667e-02
#> 324      4.166667e-02
#> 325      4.166667e-02
#> 326      4.166667e-02
#> 327      4.166667e-02
#> 328      4.166667e-02
#> 329      4.166667e-02
#> 330      4.166667e-02
#> 331      4.166667e-02
#> 332      4.166667e-02
#> 333      4.166667e-02
#> 334      4.166667e-02
#> 335      4.166667e-02
#> 336      1.736111e-03
#> 337      1.736111e-03
#> 338      1.736111e-03
#> 339      1.736111e-03
#> 340      1.736111e-03
#> 341      1.736111e-03
#> 342      1.736111e-03
#> 343      1.736111e-03
#> 344      1.736111e-03
#> 345      1.736111e-03
#> 346      1.736111e-03
#> 347      1.736111e-03
#> 348      1.736111e-03
#> 349      1.736111e-03
#> 350      1.736111e-03
#> 351      1.736111e-03
#> 352      1.736111e-03
#> 353      1.736111e-03
#> 354      1.736111e-03
#> 355      1.736111e-03
#> 356      1.736111e-03
#> 357      1.736111e-03
#> 358      1.736111e-03
#> 359      1.736111e-03
#> 360      1.736111e-03
#> 361      1.736111e-03
#> 362      1.736111e-03
#> 363      1.736111e-03
#> 364      2.400000e+01
#> 365      2.400000e+01
#> 366      2.400000e+01
#> 367      4.166667e-02
#> 368      4.166667e-02
#> 369      4.166667e-02
#> 370      4.166667e-02
#> 371      1.736111e-03
#> 372      1.736111e-03
#> 373      1.736111e-03
#> 374      1.736111e-03
#> 375      2.400000e+07
#> 376      2.400000e+07
#> 377      2.400000e+07
#> 378      2.400000e+07
#> 379      2.400000e+07
#> 380      2.400000e+07
#> 381      2.400000e+07
#> 382      2.400000e+07
#> 383      2.400000e+07
#> 384      2.400000e+07
#> 385      2.400000e+07
#> 386      2.400000e+07
#> 387      2.400000e+07
#> 388      2.400000e+07
#> 389      2.400000e+07
#> 390      2.400000e+07
#> 391      2.400000e+07
#> 392      2.400000e+07
#> 393      2.400000e+07
#> 394      2.400000e+07
#> 395      2.400000e+07
#> 396      2.400000e+04
#> 397      2.400000e+04
#> 398      2.400000e+04
#> 399      2.400000e+04
#> 400      2.400000e+04
#> 401      2.400000e+04
#> 402      2.400000e+04
#> 403      2.400000e+04
#> 404      2.400000e+04
#> 405      2.400000e+04
```
