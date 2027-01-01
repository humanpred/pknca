# Secondary Parameters (Renal Clearance, Bioavailability, and Ratios)

``` r

library(PKNCA)
#> 
#> Attaching package: 'PKNCA'
#> The following object is masked from 'package:stats':
#> 
#>     filter
library(knitr)
```

## What a secondary parameter is

Almost every NCA parameter is calculated from the concentrations and
doses within one interval of one profile. A few cannot be:

- Renal clearance divides the amount excreted into a urine collection by
  the plasma AUC over the same times. The amount and the AUC are
  measured on different profiles.
- Bioavailability compares the dose-normalized exposure of one
  administration with a reference administration.
- A ratio (an accumulation ratio, a metabolite ratio) compares a
  parameter with the same parameter somewhere else.

PKNCA calls these **secondary parameters** and calculates them by
linking two intervals together.
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md)
says which parameters are secondary:

``` r

d_params <- pknca_parameter_table()
kable(
  d_params[d_params$secondary, c("parameter", "concept", "sample_type")],
  row.names = FALSE
)
```

| parameter                  | concept          | sample_type |
|:---------------------------|:-----------------|:------------|
| clr.last                   | renal_clearance  | interval    |
| clr.int.inf.pred           | renal_clearance  | interval    |
| clr.int.inf.obs            | renal_clearance  | interval    |
| clr.int.all                | renal_clearance  | interval    |
| clr.int.last               | renal_clearance  | interval    |
| clr.all                    | renal_clearance  | interval    |
| clr.inf.obs                | renal_clearance  | interval    |
| clr.inf.pred               | renal_clearance  | interval    |
| ratio.cmax                 | parameter_ratio  | spot        |
| ratio.auclast              | parameter_ratio  | spot        |
| ratio.aucint.last          | parameter_ratio  | spot        |
| ratio.aucint.all           | parameter_ratio  | spot        |
| f.last                     | bioavailability  | spot        |
| f.all                      | bioavailability  | spot        |
| f.int.last                 | bioavailability  | spot        |
| f.int.all                  | bioavailability  | spot        |
| f.inf.obs                  | bioavailability  | spot        |
| f.inf.pred                 | bioavailability  | spot        |
| f.int.inf.obs              | bioavailability  | spot        |
| f.int.inf.pred             | bioavailability  | spot        |
| ratio.aucinf.obs           | parameter_ratio  | spot        |
| ratio.aucinf.pred          | parameter_ratio  | spot        |
| ratio.aucall               | parameter_ratio  | spot        |
| ratio.aucivint.last        | parameter_ratio  | spot        |
| ratio.aucivint.all         | parameter_ratio  | spot        |
| ratio.c0                   | parameter_ratio  | spot        |
| ratio.cmin                 | parameter_ratio  | spot        |
| ratio.clast.obs            | parameter_ratio  | spot        |
| ratio.cav.last             | parameter_ratio  | spot        |
| ratio.cav.int.last         | parameter_ratio  | spot        |
| ratio.cav.int.all          | parameter_ratio  | spot        |
| ratio.cav.all              | parameter_ratio  | spot        |
| ratio.cav.ivint.last       | parameter_ratio  | spot        |
| ratio.cav.ivint.all        | parameter_ratio  | spot        |
| ratio.ctrough              | parameter_ratio  | spot        |
| ratio.cstart               | parameter_ratio  | spot        |
| ratio.ceoi                 | parameter_ratio  | spot        |
| ratio.aucabove.predose.all | parameter_ratio  | spot        |
| ratio.aucabove.trough.all  | parameter_ratio  | spot        |
| ratio.ae                   | parameter_ratio  | interval    |
| ratio.aucivlast            | parameter_ratio  | spot        |
| ratio.aucivall             | parameter_ratio  | spot        |
| ratio.cav.iv.last          | parameter_ratio  | spot        |
| ratio.cav.iv.all           | parameter_ratio  | spot        |
| ratio.aucint.inf.obs       | parameter_ratio  | spot        |
| ratio.aucint.inf.pred      | parameter_ratio  | spot        |
| ratio.aucivint.inf.obs     | parameter_ratio  | spot        |
| ratio.aucivint.inf.pred    | parameter_ratio  | spot        |
| ratio.aucivinf.obs         | parameter_ratio  | spot        |
| ratio.aucivinf.pred        | parameter_ratio  | spot        |
| ratio.cav.int.inf.obs      | parameter_ratio  | spot        |
| ratio.cav.int.inf.pred     | parameter_ratio  | spot        |
| ratio.cav.ivint.inf.obs    | parameter_ratio  | spot        |
| ratio.cav.ivint.inf.pred   | parameter_ratio  | spot        |
| mr.auclast                 | metabolite_ratio | spot        |
| mr.aucall                  | metabolite_ratio | spot        |
| mr.aucint.last             | metabolite_ratio | spot        |
| mr.aucint.all              | metabolite_ratio | spot        |
| mr.aucivint.last           | metabolite_ratio | spot        |
| mr.aucivint.all            | metabolite_ratio | spot        |
| mr.c0                      | metabolite_ratio | spot        |
| mr.cmax                    | metabolite_ratio | spot        |
| mr.cmin                    | metabolite_ratio | spot        |
| mr.clast.obs               | metabolite_ratio | spot        |
| mr.cav.last                | metabolite_ratio | spot        |
| mr.cav.int.last            | metabolite_ratio | spot        |
| mr.cav.int.all             | metabolite_ratio | spot        |
| mr.cav.all                 | metabolite_ratio | spot        |
| mr.cav.ivint.last          | metabolite_ratio | spot        |
| mr.cav.ivint.all           | metabolite_ratio | spot        |
| mr.ctrough                 | metabolite_ratio | spot        |
| mr.cstart                  | metabolite_ratio | spot        |
| mr.ceoi                    | metabolite_ratio | spot        |
| mr.aucabove.predose.all    | metabolite_ratio | spot        |
| mr.aucabove.trough.all     | metabolite_ratio | spot        |
| mr.ae                      | metabolite_ratio | interval    |
| mr.aucivlast               | metabolite_ratio | spot        |
| mr.aucivall                | metabolite_ratio | spot        |
| mr.cav.iv.last             | metabolite_ratio | spot        |
| mr.cav.iv.all              | metabolite_ratio | spot        |
| mr.aucinf.obs              | metabolite_ratio | spot        |
| mr.aucinf.pred             | metabolite_ratio | spot        |
| mr.aucint.inf.obs          | metabolite_ratio | spot        |
| mr.aucint.inf.pred         | metabolite_ratio | spot        |
| mr.aucivint.inf.obs        | metabolite_ratio | spot        |
| mr.aucivint.inf.pred       | metabolite_ratio | spot        |
| mr.aucivinf.obs            | metabolite_ratio | spot        |
| mr.aucivinf.pred           | metabolite_ratio | spot        |
| mr.cav.int.inf.obs         | metabolite_ratio | spot        |
| mr.cav.int.inf.pred        | metabolite_ratio | spot        |
| mr.cav.ivint.inf.obs       | metabolite_ratio | spot        |
| mr.cav.ivint.inf.pred      | metabolite_ratio | spot        |
| clr.obs                    | renal_clearance  | interval    |
| clr.pred                   | renal_clearance  | interval    |
| f.int.obs                  | bioavailability  | spot        |
| f.int.pred                 | bioavailability  | spot        |
| f.obs                      | bioavailability  | spot        |
| f.pred                     | bioavailability  | spot        |

A ratio is made by a rule from its base parameter: `ratio.<base>` is
registered, when PKNCA is loaded, for every concentration, AUC, or
amount that is calculated directly (not dose-normalized and not itself
secondary).
[`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md)
lists the bases:

``` r

strsplit(pknca_parameter_rules()$bases, split = ", ")[[1]]
#>  [1] "auclast"              "aucall"               "aucint.last"         
#>  [4] "aucint.all"           "aucivint.last"        "aucivint.all"        
#>  [7] "c0"                   "cmax"                 "cmin"                
#> [10] "clast.obs"            "cav.last"             "cav.int.last"        
#> [13] "cav.int.all"          "cav.all"              "cav.ivint.last"      
#> [16] "cav.ivint.all"        "ctrough"              "cstart"              
#> [19] "ceoi"                 "aucabove.predose.all" "aucabove.trough.all" 
#> [22] "ae"                   "aucivlast"            "aucivall"            
#> [25] "cav.iv.last"          "cav.iv.all"           "aucinf.obs"          
#> [28] "aucinf.pred"          "aucint.inf.obs"       "aucint.inf.pred"     
#> [31] "aucivint.inf.obs"     "aucivint.inf.pred"    "aucivinf.obs"        
#> [34] "aucivinf.pred"        "cav.int.inf.obs"      "cav.int.inf.pred"    
#> [37] "cav.ivint.inf.obs"    "cav.ivint.inf.pred"
```

Two words are used throughout:

- The **requesting interval** is the intervals row that asks for the
  parameter. The result is reported there: on that row’s group and that
  row’s times.
- The **reference interval** is the row that supplies the value from the
  other profile.

Secondary parameters are never selected automatically by
[`pknca_interval_table()`](https://humanpred.github.io/pknca/reference/pknca_interval_table.md)
or the default interval specification, because one interval cannot say
what the other profile is. They are requested by name, like any other
parameter.

## Linking two intervals by hand

Two columns of the interval specification make the link:

| Column | Meaning |
|----|----|
| `interval_id` | A name for this row, so that another row can point at it. `NA` on rows nothing points at. |
| `<parameter>_ref` | The `interval_id` of the interval supplying the cross-profile value for `<parameter>`. |

The identifiers may be character names, factors, or numbers such as row
indices. Whatever they are, `interval_id` and the pointer columns must
be comparable with each other, so that a pointer can be matched to an
identifier.

### Renal clearance, start to finish

These data have one subject with a plasma profile and a urine
collection. For the urine rows, `conc` is the concentration measured in
the collection and `vol` is the collection volume:

``` r

d_conc <- data.frame(
  subject = 1,
  PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
  time = c(0, 12, 24, 0, 12),
  conc = c(10, 6, 2, 2, 1),
  vol  = c(NA, NA, NA, 100, 150)
)
o_conc <- PKNCAconc(d_conc, conc~time|PCSPEC+subject, volume = "vol")
```

The plasma row is given an `interval_id`, and the urine row requests
`clr.last` pointing at it:

``` r

intervals_linked <-
  data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 24,
    interval_id = c("plasma024", NA),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = c(NA, "plasma024")
  )
kable(intervals_linked)
```

| PCSPEC | start | end | interval_id | auclast | ae    | clr.last | clr.last_ref |
|:-------|------:|----:|:------------|:--------|:------|:---------|:-------------|
| plasma |     0 |  24 | plasma024   | TRUE    | FALSE | FALSE    | NA           |
| urine  |     0 |  24 | NA          | FALSE   | TRUE  | TRUE     | plasma024    |

``` r

o_data <-
  PKNCAdata(
    o_conc, intervals = intervals_linked,
    options = list(auc.method = "linear")
  )
results_linked <- pk.nca(o_data)
kable(as.data.frame(results_linked))
```

| PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | PCSPEC_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| plasma | 1 | 0 | 24 | auclast | 144.000000 | AUC: linear | NA | NA | NA |
| urine | 1 | 0 | 24 | ae | 350.000000 |  | NA | NA | NA |
| urine | 1 | 0 | 24 | clr.last | 2.430556 | Reference interval: PCSPEC=plasma, 0-24 | NA | plasma | 1 |

Every number can be checked by hand. With linear trapezoids the plasma
AUC is $`(10+6)/2 \times 12 + (6+2)/2 \times 12 = 144`$, the amount
excreted is $`2 \times 100 + 1 \times 150 = 350`$, and the renal
clearance is $`350/144 = 2.431`$.

Note where the result is reported: on the urine row, which requested it,
and not on the plasma row that supplied the AUC.

### The reference interval gains what the link needs

`auclast` was requested explicitly above to make the arithmetic visible,
but it did not have to be. A reference interval gains whatever the link
reads from it, the same way any parameter’s dependencies are calculated,
and without announcement:

``` r

intervals_implicit <- intervals_linked
intervals_implicit$auclast <- c(FALSE, FALSE)
intervals_implicit$cmax <- c(TRUE, FALSE)
o_data_implicit <-
  PKNCAdata(
    o_conc, intervals = intervals_implicit,
    options = list(auc.method = "linear")
  )
results_implicit <- pk.nca(o_data_implicit)
kable(as.data.frame(results_implicit))
```

| PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | PCSPEC_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| plasma | 1 | 0 | 24 | auclast | 144.000000 | AUC: linear | NA | NA | NA |
| plasma | 1 | 0 | 24 | cmax | 10.000000 |  | NA | NA | NA |
| urine | 1 | 0 | 24 | ae | 350.000000 |  | NA | NA | NA |
| urine | 1 | 0 | 24 | clr.last | 2.430556 | Reference interval: PCSPEC=plasma, 0-24 | NA | plasma | 1 |

The `auclast` row is in the results because it was calculated, but it
was not one of the parameters asked for. `filter_requested = TRUE`
reports only the requests:

``` r

d_requested <- as.data.frame(results_implicit, filter_requested = TRUE)
kable(d_requested[, c("PCSPEC", "subject", "start", "end", "PPTESTCD", "PPORRES")])
```

| PCSPEC | subject | start | end | PPTESTCD |    PPORRES |
|:-------|--------:|------:|----:|:---------|-----------:|
| plasma |       1 |     0 |  24 | cmax     |  10.000000 |
| urine  |       1 |     0 |  24 | ae       | 350.000000 |
| urine  |       1 |     0 |  24 | clr.last |   2.430556 |

## Letting PKNCA find the reference interval

Naming the reference by hand is not usually necessary. When a secondary
parameter is requested with no pointer and no way to calculate it within
its own interval, PKNCA derives the reference from the data. Here the
specification asks only about the urine collection:

``` r

intervals_urine <-
  data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE)
o_data_auto <-
  PKNCAdata(
    o_conc, intervals = intervals_urine,
    options = list(auc.method = "linear")
  )
results_auto <- pk.nca(o_data_auto)
#> Secondary parameter 'clr.last': created reference interval 'autoref1'
#> (PCSPEC=plasma, 0-24).
kable(as.data.frame(results_auto))
```

| PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | PCSPEC_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| plasma | 1 | 0 | 24 | auclast | 144.000000 | AUC: linear | NA | NA | NA |
| urine | 1 | 0 | 24 | ae | 350.000000 |  | NA | NA | NA |
| urine | 1 | 0 | 24 | clr.last | 2.430556 | Reference interval: PCSPEC=plasma, 0-24 | NA | plasma | 1 |

The message reports the interval that was derived, and the answer is the
one the hand-written linkage gives. The derivation is mechanical rather
than a list of special cases: the parameter is measured over an interval
collection while everything it references is a spot sample (this is what
renal clearance is), the concentration data declare a collection
`volume`, and so the reference is looked for among the profiles that
have no collection volume. Of those, each interval takes the one
differing from its own group in the fewest columns.

Derived intervals are used for the calculation only. The intervals that
come back with the results are the ones that went in:

``` r

identical(results_auto$data$intervals, check.interval.specification(intervals_urine))
#> [1] TRUE
```

### When more than one profile could be the reference

Adding a second spot-sample profile leaves no single nearest reference.
Rather than guessing or stopping the analysis, PKNCA reports `NA` with
the reason:

``` r

d_conc_serum <-
  rbind(
    d_conc,
    data.frame(
      subject = 1, PCSPEC = "serum", time = c(0, 12, 24), conc = c(9, 5, 2),
      vol = NA_real_
    )
  )
o_conc_serum <-
  PKNCAconc(d_conc_serum, conc~time|PCSPEC+subject, volume = "vol")
intervals_three <-
  data.frame(
    PCSPEC = c("urine", "plasma", "serum"),
    start = 0, end = 24,
    ae = c(TRUE, FALSE, FALSE),
    auclast = c(FALSE, TRUE, TRUE),
    clr.last = c(TRUE, FALSE, FALSE)
  )
o_data_ambiguous <-
  PKNCAdata(
    o_conc_serum, intervals = intervals_three,
    options = list(auc.method = "linear")
  )
d_ambiguous <- as.data.frame(pk.nca(o_data_ambiguous))
#> Warning: Secondary parameter 'clr.last': no reference value could be determined
#> for 1 interval(s), so the results are NA (see the exclude column).  More than
#> one reference profile is equally close ((PCSPEC=plasma), (PCSPEC=serum)).  Set
#> 'clr.last_ref' in the interval specification, give `group_ref` to PKNCAdata(),
#> or use interval_add_secondary().
kable(d_ambiguous[d_ambiguous$PPTESTCD %in% "clr.last", ])
```

| PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | PCSPEC_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| urine | 1 | 0 | 24 | clr.last | NA | NA | More than one reference profile is equally close ((PCSPEC=plasma), (PCSPEC=serum)) | NA | NA |

Everything else in the analysis is still calculated. One warning is
raised per parameter, however many intervals it affected, and the reason
for each result is in its `exclude` column.

### Steering the choice with `group_ref`

`PKNCAdata(group_ref = )` says which profiles may be references. It
settles the ambiguity above:

``` r

o_data_steered <-
  PKNCAdata(
    o_conc_serum, intervals = intervals_three,
    options = list(auc.method = "linear"),
    group_ref = data.frame(PCSPEC = "plasma")
  )
d_steered <- as.data.frame(pk.nca(o_data_steered))
#> Secondary parameter 'clr.last': using (PCSPEC=plasma, 0-24) as the reference
#> interval 'autoref1'.
kable(d_steered[d_steered$PPTESTCD %in% "clr.last", ])
```

| PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | PCSPEC_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| urine | 1 | 0 | 24 | clr.last | 2.430556 | Reference interval: PCSPEC=plasma, 0-24 | NA | plasma | 1 |

`group_ref` also directs comparisons that the data cannot tell apart at
all. Nothing in a data set says which analyte is the parent and which
the metabolite, so a metabolite ratio has to be told. The metabolite to
parent ratio of a parameter is `mr.<parameter>` (for example,
`mr.aucinf.obs`), and requesting one without `group_ref` (or a
`mr.<parameter>_ref` pointer) is an error
(`pknca_error_mr_needs_parent`). An intervals row is judged group by
group, so a row without the analyte column, covering every analyte,
gives each metabolite its ratio to the parent within the same row, and
the parent’s own result is `NA` because “The profile is the reference
itself (it matches `group_ref`)”. The intervals below name the analyte,
because renal clearance and the metabolite ratio are requested on
different rows:

``` r

d_conc_two <-
  rbind(
    data.frame(
      Analyte = rep(c("parent", "metabolite"), each = 5),
      PCSPEC = "plasma", subject = 1,
      time = rep(c(0, 1, 2, 4, 8), 2),
      conc = c(0, 10, 8, 5, 2, 0, 4, 3.5, 2, 0.8),
      vol = NA_real_, dur = 0
    ),
    data.frame(
      Analyte = rep(c("parent", "metabolite"), each = 2),
      PCSPEC = "urine", subject = 1,
      time = rep(c(0, 12), 2),
      conc = c(2, 1, 1, 0.5),
      vol = rep(c(100, 150), 2), dur = 12
    )
  )
o_conc_two <-
  PKNCAconc(
    d_conc_two, conc~time|Analyte+PCSPEC+subject,
    volume = "vol", duration = "dur"
  )
intervals_two <-
  data.frame(
    Analyte = c("parent", "metabolite", "parent", "metabolite"),
    PCSPEC = c("urine", "urine", "plasma", "plasma"),
    start = 0,
    end = c(24, 24, Inf, Inf),
    ae = c(TRUE, TRUE, FALSE, FALSE),
    clr.last = c(TRUE, TRUE, FALSE, FALSE),
    aucinf.obs = c(FALSE, FALSE, TRUE, FALSE),
    mr.aucinf.obs = c(FALSE, FALSE, FALSE, TRUE)
  )
```

Renal clearance and the metabolite ratio need to be steered by different
columns: the renal clearance of each analyte belongs with the plasma
profile of the same analyte, while the ratio compares one analyte with
the other. A `parameter` column says which rows apply to which
parameter, and the columns a parameter’s row leaves `NA` do not
constrain it:

``` r

group_ref_by_param <-
  data.frame(
    parameter = c("clr.last", "mr.aucinf.obs"),
    PCSPEC = c("plasma", NA),
    Analyte = c(NA, "parent")
  )
kable(group_ref_by_param)
```

| parameter     | PCSPEC | Analyte |
|:--------------|:-------|:--------|
| clr.last      | plasma | NA      |
| mr.aucinf.obs | NA     | parent  |

``` r

o_data_two <-
  PKNCAdata(
    o_conc_two, intervals = intervals_two,
    options = list(auc.method = "linear"),
    group_ref = group_ref_by_param
  )
d_two <- as.data.frame(pk.nca(o_data_two))
#> Secondary parameter 'clr.last': created reference interval 'autoref1' (PCSPEC=plasma, 0-24).
#> Secondary parameter 'clr.last': created reference interval 'autoref2' (PCSPEC=plasma, 0-24).
#> Secondary parameter 'mr.aucinf.obs': using (Analyte=parent, 0-Inf) as the reference interval 'autoref3'.
kable(d_two[d_two$PPTESTCD %in% c("clr.last", "mr.aucinf.obs"), ])
```

| Analyte | PCSPEC | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | Analyte_ref | PCSPEC_ref | subject_ref |
|:---|:---|---:|---:|---:|:---|---:|:---|:---|:---|:---|---:|
| parent | urine | 1 | 0 | 24 | clr.last | 8.5365854 | Reference interval: PCSPEC=plasma, 0-24 | NA | parent | plasma | 1 |
| metabolite | urine | 1 | 0 | 24 | clr.last | 10.3857567 | Reference interval: PCSPEC=plasma, 0-24 | NA | metabolite | plasma | 1 |
| metabolite | plasma | 1 | 0 | Inf | mr.aucinf.obs | 0.4053918 | Reference interval: Analyte=parent, 0-Inf | NA | parent | plasma | 1 |

A named list of data.frames, one per parameter, says the same thing:

``` r

PKNCAdata(
  o_conc_two, intervals = intervals_two,
  options = list(auc.method = "linear"),
  group_ref =
    list(
      clr.last = data.frame(PCSPEC = "plasma"),
      mr.aucinf.obs = data.frame(Analyte = "parent")
    )
)
```

A plain data.frame with no `parameter` column applies to every secondary
parameter.

### Metabolite ratios in a study: enrofloxacin in horseshoe crabs

The `horseshoe_crab_enrofloxacin` data set, contributed by Mark Papich,
holds the hemolymph concentrations of enrofloxacin and of its metabolite
ciprofloxacin after a single 5 mg/kg injection of enrofloxacin into
twelve Atlantic horseshoe crabs (Kirby et al. 2018; see
[`?horseshoe_crab_enrofloxacin`](https://humanpred.github.io/pknca/reference/horseshoe_crab_enrofloxacin.md)).
Both analytes are in one data set, told apart by the `analyte` column,
and the units are columns of the data:

``` r

head(horseshoe_crab_enrofloxacin)
#>   subject      analyte time      conc concu timeu dose doseu         route
#> 1       2 enrofloxacin  0.5 10.230418 ug/mL    hr    5 mg/kg intravascular
#> 2       2 enrofloxacin  1.5 11.004863 ug/mL    hr    5 mg/kg intravascular
#> 3       2 enrofloxacin  4.0  9.176163 ug/mL    hr    5 mg/kg intravascular
#> 4       2 enrofloxacin 10.0  7.600195 ug/mL    hr    5 mg/kg intravascular
#> 5       2 enrofloxacin 24.0  6.045890 ug/mL    hr    5 mg/kg intravascular
#> 6       2 enrofloxacin 48.0  3.726167 ug/mL    hr    5 mg/kg intravascular
```

The analyte goes into the grouping of the concentrations, after the
subject. The dose is of the parent only, and it is the same for both
analytes of a crab, so the dosing data are one row per crab with no
analyte. The formula `dose~.|subject` gives no time column, which places
the dose at time 0:

``` r

o_conc_crab <-
  PKNCAconc(
    horseshoe_crab_enrofloxacin, conc~time|subject/analyte,
    concu = "concu", timeu = "timeu"
  )
d_dose_crab <-
  unique(
    horseshoe_crab_enrofloxacin[
      horseshoe_crab_enrofloxacin$analyte == "enrofloxacin",
      c("subject", "dose", "doseu", "route")
    ]
  )
o_dose_crab <-
  PKNCAdose(d_dose_crab, dose~.|subject, doseu = "doseu", route = "route")
```

Each analyte is given its own intervals row: `cmax` and `aucinf.obs` for
both, and the metabolite ratios `mr.cmax` and `mr.aucinf.obs` for the
metabolite. The first sample is at 0.5 hours, so the AUC from time 0
needs a concentration at the time of the dose. The `start_conc0`
imputation supplies zero (see
[`vignette("v08-data-imputation", package = "PKNCA")`](https://humanpred.github.io/pknca/articles/v08-data-imputation.md)).
Zero is right for the metabolite, which is not present until it is
formed. For the intravascular parent it is low: the imputed AUC from 0
to 0.5 hours is 0.4% to 1.6% of the parent’s `aucinf.obs` here, and a
back-extrapolated starting concentration would add about as much again.
The parent’s `aucinf.obs` is low by that difference, so `mr.aucinf.obs`
is overstated by up to roughly 2%.

``` r

intervals_crab <-
  data.frame(
    analyte = c("enrofloxacin", "ciprofloxacin"),
    start = 0,
    end = Inf,
    cmax = TRUE,
    aucinf.obs = TRUE,
    mr.cmax = c(FALSE, TRUE),
    mr.aucinf.obs = c(FALSE, TRUE),
    impute = "start_conc0"
  )
kable(intervals_crab)
```

| analyte       | start | end | cmax | aucinf.obs | mr.cmax | mr.aucinf.obs | impute      |
|:--------------|------:|----:|:-----|:-----------|:--------|:--------------|:------------|
| enrofloxacin  |     0 | Inf | TRUE | TRUE       | FALSE   | FALSE         | start_conc0 |
| ciprofloxacin |     0 | Inf | TRUE | TRUE       | TRUE    | TRUE          | start_conc0 |

`group_ref` names the parent:

``` r

o_data_crab <-
  PKNCAdata(
    o_conc_crab, o_dose_crab,
    intervals = intervals_crab,
    group_ref = data.frame(analyte = "enrofloxacin")
  )
o_nca_crab <- pk.nca(o_data_crab)
#> Secondary parameter 'mr.cmax': using (analyte=enrofloxacin, 0-Inf) as the reference interval 'autoref1'.
#> Secondary parameter 'mr.aucinf.obs': using (analyte=enrofloxacin, 0-Inf) as the reference interval 'autoref1'.
#> Warning: Too few points for half-life calculation (min.hl.points=3 with only 2
#> points)
#> Warning: Too few points for half-life calculation (min.hl.points=3 with only 0
#> points)
#> Warning: Too few points for half-life calculation (min.hl.points=3 with only 2
#> points)
```

The ratios are reported on the metabolite’s rows, with the parent’s
group in the `_ref` columns (`analyte_ref` and `subject_ref`):

``` r

d_crab <- as.data.frame(o_nca_crab)
kable(
  d_crab[
    d_crab$PPTESTCD %in% c("mr.cmax", "mr.aucinf.obs"),
    c("subject", "analyte", "PPTESTCD", "PPORRES", "PPORRESU",
      "analyte_ref", "exclude")
  ],
  digits = 3, row.names = FALSE
)
```

| subject | analyte | PPTESTCD | PPORRES | PPORRESU | analyte_ref | exclude |
|---:|:---|:---|---:|:---|:---|:---|
| 2 | ciprofloxacin | mr.cmax | 0.233 | g/g | enrofloxacin | NA |
| 3 | ciprofloxacin | mr.cmax | 0.079 | g/g | enrofloxacin | NA |
| 5 | ciprofloxacin | mr.cmax | 0.214 | g/g | enrofloxacin | NA |
| 7 | ciprofloxacin | mr.cmax | 0.243 | g/g | enrofloxacin | NA |
| 8 | ciprofloxacin | mr.cmax | 0.273 | g/g | enrofloxacin | NA |
| 9 | ciprofloxacin | mr.cmax | 0.373 | g/g | enrofloxacin | NA |
| 11 | ciprofloxacin | mr.cmax | 0.299 | g/g | enrofloxacin | NA |
| 12 | ciprofloxacin | mr.cmax | 0.177 | g/g | enrofloxacin | NA |
| 13 | ciprofloxacin | mr.cmax | 0.226 | g/g | enrofloxacin | NA |
| 14 | ciprofloxacin | mr.cmax | 0.176 | g/g | enrofloxacin | NA |
| 15 | ciprofloxacin | mr.cmax | 0.148 | g/g | enrofloxacin | NA |
| 16 | ciprofloxacin | mr.cmax | 0.357 | g/g | enrofloxacin | NA |
| 2 | ciprofloxacin | mr.aucinf.obs | 0.815 | g/g | enrofloxacin | NA |
| 3 | ciprofloxacin | mr.aucinf.obs | NA | g/g | enrofloxacin | Too few points for half-life calculation (min.hl.points=3 with only 0 points); Reference aucinf.obs (analyte=enrofloxacin, 0-Inf): Too few points for half-life calculation (min.hl.points=3 with only 2 points) |
| 5 | ciprofloxacin | mr.aucinf.obs | 0.604 | g/g | enrofloxacin | NA |
| 7 | ciprofloxacin | mr.aucinf.obs | 0.906 | g/g | enrofloxacin | NA |
| 8 | ciprofloxacin | mr.aucinf.obs | 1.189 | g/g | enrofloxacin | NA |
| 9 | ciprofloxacin | mr.aucinf.obs | 1.483 | g/g | enrofloxacin | NA |
| 11 | ciprofloxacin | mr.aucinf.obs | 1.306 | g/g | enrofloxacin | NA |
| 12 | ciprofloxacin | mr.aucinf.obs | 0.804 | g/g | enrofloxacin | NA |
| 13 | ciprofloxacin | mr.aucinf.obs | 0.651 | g/g | enrofloxacin | NA |
| 14 | ciprofloxacin | mr.aucinf.obs | NA | g/g | enrofloxacin | Too few points for half-life calculation (min.hl.points=3 with only 2 points) |
| 15 | ciprofloxacin | mr.aucinf.obs | 0.436 | g/g | enrofloxacin | NA |
| 16 | ciprofloxacin | mr.aucinf.obs | 1.590 | g/g | enrofloxacin | NA |

A ratio is missing when either of its parts is. Crab 3 has no samples
from 10 hours on, so neither analyte has a half-life and neither has
`aucinf.obs`. Ciprofloxacin in crab 14 peaks at 72 hours, which leaves
two samples after the peak, too few for a half-life. The `exclude`
column carries the reason from whichever part was missing. The summary
gives the geometric mean ratio of each:

``` r

summary(o_nca_crab)
#>  Interval start Interval end       analyte  N Cmax (ug/mL)
#>               0          Inf  enrofloxacin 12  9.75 [20.9]
#>               0          Inf ciprofloxacin 12  2.12 [43.9]
#>  AUCinf,obs (hr*ug/mL) Metabolite to parent ratio of Cmax (g/g)
#>       342 [47.0], n=11                                        .
#>       296 [34.8], n=10                             0.217 [44.2]
#>  Metabolite to parent ratio of AUCinf,obs (g/g)
#>                                               .
#>                              0.906 [44.1], n=10
#> 
#> Caption: Cmax, AUCinf,obs, Metabolite to parent ratio of Cmax, Metabolite to parent ratio of AUCinf,obs: geometric mean and geometric coefficient of variation; N: number of subjects; n: number of measurements included in summary
```

Ciprofloxacin is eliminated more slowly than enrofloxacin, and its
`aucinf.obs` is extrapolated by a larger share past the last sample;
check `aucpext.inf.obs` and the half-life fit before relying on an
`mr.aucinf.obs` from such a profile. Both concentrations are in `ug/mL`,
so the ratios are of masses (`g/g`); [A molar metabolite
ratio](#a-molar-metabolite-ratio) below shows how to report them in
moles.

## Writing the linkage into the intervals

[`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md)
writes the same linkage the engine derives, but visibly, into the
intervals it returns. Use it to see the linkage, to edit it, or to link
something the derivation cannot reach.

What it returns has been through
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
which fills in every registered parameter, so it is a few hundred
columns wide. These examples show only the columns that say something:

``` r

kable_intervals <- function(intervals) {
  says_something <-
    vapply(
      X = intervals,
      FUN = function(x) !is.logical(x) || any(x, na.rm = TRUE),
      FUN.VALUE = TRUE
    )
  kable(intervals[, says_something, drop = FALSE])
}
```

``` r

intervals_plain <-
  data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 24,
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE)
  )
kable_intervals(
  interval_add_secondary(
    intervals_plain,
    param = "clr.last",
    reference = data.frame(PCSPEC = "plasma")
  )
)
```

| start | end | auclast | ae    | clr.last | PCSPEC | interval_id | clr.last_ref |
|------:|----:|:--------|:------|:---------|:-------|:------------|:-------------|
|     0 |  24 | TRUE    | FALSE | FALSE    | plasma | ref1        | NA           |
|     0 |  24 | FALSE   | TRUE  | TRUE     | urine  | NA          | ref1         |

The plasma row was given an identifier, the urine row was given the
request and the pointer, and nothing else changed.

`reference` is a data.frame describing the reference interval: each of
its columns must match (and), and any of its rows may match (or). When
nothing matches, the reference interval is created and the creation is
reported:

``` r

intervals_urine_only <-
  data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE)
kable_intervals(
  interval_add_secondary(
    intervals_urine_only,
    param = "clr.last",
    reference = data.frame(PCSPEC = "plasma")
  )
)
#> Created reference interval(s) for 'clr.last': PCSPEC=plasma, start=0, end=24
```

| start | end | auclast | ae    | clr.last | PCSPEC | interval_id | clr.last_ref |
|------:|----:|:--------|:------|:---------|:-------|:------------|:-------------|
|     0 |  24 | FALSE   | TRUE  | TRUE     | urine  | NA          | ref1         |
|     0 |  24 | TRUE    | FALSE | FALSE    | plasma | ref1        | NA           |

The created plasma row requests `auclast`, which is what the link reads
from it.

Because `reference` can name `start` and `end`, the same call links
intervals in time rather than across groups. An accumulation ratio
compares a dosing interval with the first one:

``` r

d_conc_acc <-
  data.frame(
    subject = 1,
    time = c(0, 6, 12, 24, 30, 36, 48),
    conc = c(0, 8, 5, 2, 12, 8, 3)
  )
d_dose_acc <- data.frame(subject = 1, time = c(0, 24), dose = 100)
intervals_acc <-
  interval_add_secondary(
    data.frame(start = c(0, 24), end = c(24, 48), aucint.last = TRUE),
    param = "ratio.aucint.last",
    reference = data.frame(start = 0, end = 24)
  )
kable_intervals(intervals_acc)
```

| start | end | aucint.last | ratio.aucint.last | interval_id | ratio.aucint.last_ref |
|------:|----:|:------------|:------------------|:------------|:----------------------|
|     0 |  24 | TRUE        | FALSE             | ref1        | NA                    |
|    24 |  48 | TRUE        | TRUE              | NA          | ref1                  |

``` r

o_data_acc <-
  PKNCAdata(
    PKNCAconc(d_conc_acc, conc~time|subject),
    PKNCAdose(d_dose_acc, dose~time|subject),
    intervals = intervals_acc,
    options = list(auc.method = "linear")
  )
kable(as.data.frame(pk.nca(o_data_acc)))
```

| subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | subject_ref |
|---:|---:|---:|:---|---:|:---|:---|---:|
| 1 | 0 | 24 | aucint.last | 105.0 | AUC: linear. Interpolation: dose-aware. Extrapolation: none | NA | NA |
| 1 | 24 | 48 | aucint.last | 168.0 | AUC: linear. Interpolation: dose-aware. Extrapolation: none | NA | NA |
| 1 | 24 | 48 | ratio.aucint.last | 1.6 | Reference interval: 0-24 | NA | 1 |

An interval that already names a different reference is left alone with
a warning, so the helper never silently re-points an analysis.

## Bioavailability

Bioavailability compares two administrations, so its reference is the
other treatment rather than another specimen. Both the dose and the AUC
come from the reference interval:

``` r

d_conc_f <-
  data.frame(
    treatment = rep(c("ref", "test"), each = 5),
    subject = 1,
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 5, 2, 0, 4, 3.5, 2, 0.8)
  )
d_dose_f <-
  data.frame(treatment = c("ref", "test"), subject = 1, time = 0, dose = c(100, 50))
intervals_f <-
  data.frame(
    treatment = c("ref", "test"),
    start = 0, end = Inf,
    interval_id = c("refprofile", NA),
    aucinf.obs = TRUE,
    totdose = TRUE,
    f.inf.obs = c(FALSE, TRUE),
    f.inf.obs_ref = c(NA, "refprofile")
  )
o_data_f <-
  PKNCAdata(
    PKNCAconc(d_conc_f, conc~time|treatment+subject),
    PKNCAdose(d_dose_f, dose~time|treatment+subject),
    intervals = intervals_f
  )
d_f <- as.data.frame(pk.nca(o_data_f))
kable(d_f[d_f$PPTESTCD %in% c("totdose", "aucinf.obs", "f.inf.obs"), ])
```

| treatment | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude | treatment_ref | subject_ref |
|:---|---:|---:|---:|:---|---:|:---|:---|:---|---:|
| ref | 1 | 0 | Inf | totdose | 100.000000 |  | NA | NA | NA |
| ref | 1 | 0 | Inf | aucinf.obs | 48.491740 | AUC: lin up/log down | NA | NA | NA |
| test | 1 | 0 | Inf | totdose | 50.000000 |  | NA | NA | NA |
| test | 1 | 0 | Inf | aucinf.obs | 19.628268 | AUC: lin up/log down | NA | NA | NA |
| test | 1 | 0 | Inf | f.inf.obs | 0.809551 | Reference interval: treatment=ref, 0-Inf | NA | ref | 1 |

The result is the ratio of the dose-normalized exposures:

``` r

value_of <- function(param, trt) {
  d_f$PPORRES[d_f$PPTESTCD %in% param & d_f$treatment %in% trt]
}
(value_of("aucinf.obs", "test")/value_of("totdose", "test")) /
  (value_of("aucinf.obs", "ref")/value_of("totdose", "ref"))
#> [1] 0.809551
```

Bioavailability names the AUC it is built on, because which AUC was used
changes the answer and is not recoverable from the number:

``` r

f_params <-
  c("f.inf.obs", "f.inf.pred", "f.last", "f.int.inf.obs", "f.int.inf.pred",
    "f.int.last", "f.int.all")
kable(
  data.frame(
    parameter = f_params,
    `AUC basis` =
      vapply(
        X = f_params,
        FUN = function(x) get.interval.cols()[[x]]$formalsmap$auc2,
        FUN.VALUE = ""
      ),
    check.names = FALSE
  ),
  row.names = FALSE
)
```

| parameter      | AUC basis       |
|:---------------|:----------------|
| f.inf.obs      | aucinf.obs      |
| f.inf.pred     | aucinf.pred     |
| f.last         | auclast         |
| f.int.inf.obs  | aucint.inf.obs  |
| f.int.inf.pred | aucint.inf.pred |
| f.int.last     | aucint.last     |
| f.int.all      | aucint.all      |

The `ratio.*` parameters are named the same way: `ratio.cmax`,
`ratio.auclast`, `ratio.aucinf.obs`, `ratio.aucinf.pred`,
`ratio.aucint.last`, and `ratio.aucint.all` each compare the parameter
they are named for.

### A crossover grouped by period

A reference is matched on the requesting profile’s own values in every
group column the reference interval does not name. A crossover is
usually grouped by period as well, and the reference treatment was given
in a different period than the test treatment, so the IV profile for an
oral profile in period 2 is not in period 2. `ref_vary` names the group
columns in which the reference may differ:

``` r

d_conc_period <-
  data.frame(
    subject = rep(1:2, each = 10),
    period = rep(rep(1:2, each = 5), 2),
    treatment = rep(c("iv", "oral", "oral", "iv"), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 4),
    conc =
      c(32, 16, 8, 2, 0.5, 0, 8, 5, 2, 0.4,
        0, 6, 4, 1.5, 0.3, 30, 15, 7, 2, 0.4)
  )
d_dose_period <-
  data.frame(
    subject = c(1, 1, 2, 2), period = c(1, 2, 1, 2),
    treatment = c("iv", "oral", "oral", "iv"),
    time = 0, dose = c(10, 20, 20, 10),
    route = c("intravascular", "extravascular", "extravascular", "intravascular")
  )
intervals_period <-
  interval_add_secondary(
    data.frame(treatment = c("iv", "oral"), start = 0, end = Inf, aucinf.obs = TRUE),
    param = "f.inf.obs",
    reference = data.frame(treatment = "iv"),
    ref_vary = "period"
  )
kable(intervals_period[, c("treatment", "interval_id", "f.inf.obs", "f.inf.obs_ref", "f.inf.obs_ref_vary")])
```

| treatment | interval_id | f.inf.obs | f.inf.obs_ref | f.inf.obs_ref_vary |
|:----------|:------------|:----------|:--------------|:-------------------|
| iv        | ref1        | FALSE     | NA            | NA                 |
| oral      | NA          | TRUE      | ref1          | period             |

``` r

o_data_period <-
  PKNCAdata(
    PKNCAconc(d_conc_period, conc~time|treatment+period+subject),
    PKNCAdose(d_dose_period, dose~time|treatment+period+subject, route = "route"),
    intervals = intervals_period
  )
d_period <- as.data.frame(pk.nca(o_data_period))
kable(
  d_period[
    d_period$PPTESTCD %in% "f.inf.obs",
    c("subject", "period", "treatment", "PPORRES", "period_ref", "PPANMETH")
  ]
)
```

| subject | period | treatment | PPORRES | period_ref | PPANMETH |
|---:|---:|:---|---:|---:|:---|
| 1 | 2 | oral | 0.2247840 | 1 | Reference interval: treatment=iv, period=1, 0-Inf |
| 2 | 1 | oral | 0.1859072 | 2 | Reference interval: treatment=iv, period=2, 0-Inf |

Each oral profile uses its own subject’s IV profile, from whichever
period has it, and `period_ref` and `PPANMETH` say which. The subject is
never a varying column: a reference is always the subject’s own profile.
When more than one profile qualifies (a replicate design giving the
reference twice), the result is a
`pknca_error_secondary_ref_vary_ambiguous` error naming the candidates;
a group column that tells the administrations apart, named in
`reference`, resolves it.

`PKNCAdata(ref_vary = "period")` declares the varying columns once for
every link of the data, including the links PKNCA derives with
`group_ref`. A link’s own declaration, the `<parameter>_ref_vary` column
of the intervals, takes precedence, and an empty one
(`ref_vary = character(0)`) declares that nothing varies.

## Exclusions cross the link

An exclusion on a value that feeds a secondary parameter reaches the
result. Here the plasma profile has too few points for a half-life, so
the `aucinf.obs` that extrapolates with it is excluded, and the renal
clearance built on that AUC inherits the reason:

``` r

d_conc_x <-
  data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
    time = c(0, 2, 4, 0, 6),
    conc = c(10, 8, 7, 2, 1),
    vol  = c(NA, NA, NA, 100, 150)
  )
intervals_x <-
  data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 6,
    interval_id = c("plasma06", NA),
    aucinf.obs = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.inf.obs = c(FALSE, TRUE),
    clr.inf.obs_ref = c(NA, "plasma06")
  )
o_data_x <-
  PKNCAdata(
    PKNCAconc(d_conc_x, conc~time|PCSPEC+subject, volume = "vol"),
    intervals = intervals_x,
    options = list(auc.method = "linear")
  )
d_x <- as.data.frame(pk.nca(o_data_x))
#> Warning: Too few points for half-life calculation (min.hl.points=3 with only 2
#> points)
kable(
  d_x[
    d_x$PPTESTCD %in% c("half.life", "aucinf.obs", "ae", "clr.inf.obs"),
    c("PCSPEC", "PPTESTCD", "PPORRES", "exclude")
  ]
)
```

| PCSPEC | PPTESTCD | PPORRES | exclude |
|:---|:---|---:|:---|
| plasma | half.life | NA | Too few points for half-life calculation (min.hl.points=3 with only 2 points) |
| plasma | aucinf.obs | NA | Too few points for half-life calculation (min.hl.points=3 with only 2 points) |
| urine | ae | 350 | NA |
| urine | clr.inf.obs | NA | Reference aucinf.obs (PCSPEC=plasma, 0-6): Too few points for half-life calculation (min.hl.points=3 with only 2 points) |

This is the property that post-hoc division of a results table does not
have: an excluded input cannot quietly become a reported clearance.
Exclusions applied afterward with
[`exclude()`](https://humanpred.github.io/pknca/reference/exclude.md)
(such as
[`exclude_nca_span.ratio()`](https://humanpred.github.io/pknca/reference/exclude_nca.md)
or
[`exclude_nca_max.aucinf.pext()`](https://humanpred.github.io/pknca/reference/exclude_nca.md))
propagate across links the same way, adding a reason that names the
reference parameter and interval.

## Units that differ between the two profiles

A secondary parameter takes one value from the interval requesting it
and another from the reference interval, so when units are given per
group its units are a quotient of the two groups’ units. The urine
collection below is reported in mg/L and the plasma profile in ng/mL:

``` r

d_conc_u <- d_conc
d_conc_u$cu <- ifelse(d_conc_u$PCSPEC %in% "plasma", "ng/mL", "mg/L")
d_conc_u$tu <- "hr"
d_conc_u$au <- "mg"
o_conc_u <-
  PKNCAconc(
    d_conc_u, conc~time|PCSPEC+subject, volume = "vol",
    concu = "cu", timeu = "tu", amountu = "au"
  )
o_data_u <-
  PKNCAdata(
    o_conc_u, intervals = intervals_linked,
    options = list(auc.method = "linear")
  )
d_u <- as.data.frame(pk.nca(o_data_u))
kable(d_u[, c("PCSPEC", "PCSPEC_ref", "PPTESTCD", "PPORRES", "PPORRESU")])
```

| PCSPEC | PCSPEC_ref | PPTESTCD |    PPORRES | PPORRESU       |
|:-------|:-----------|:---------|-----------:|:---------------|
| plasma | NA         | auclast  | 144.000000 | hr\*ng/mL      |
| urine  | NA         | ae       | 350.000000 | mg             |
| urine  | plasma     | clr.last |   2.430556 | mg/(hr\*ng/mL) |

The renal clearance is still $`350/144 = 2.431`$ – no value is converted
– and its units are `mg/(hr*ng/mL)`: the `mg` from the urine collection
that supplied the amount, and the `hr*ng/mL` from the plasma profile
that supplied the AUC. Reporting it as `mg/(hr*mg/L)`, the urine group’s
own units, would describe a different number.

Two things make that work. Each secondary result names the group its
reference came from in a `<group column>_ref` column (above,
`PCSPEC_ref` is `plasma` on the renal clearance and `NA` on everything
else), and the units table carries a row for each pair of groups:

``` r

u <- o_data_u$units
kable(u[u$PPTESTCD %in% c("auclast", "ae", "clr.last"), ], row.names = FALSE)
```

| PCSPEC | PPORRESU       | PPTESTCD | PPSTRESU  | conversion_factor | PCSPEC_ref |
|:-------|:---------------|:---------|:----------|------------------:|:-----------|
| plasma | mg             | ae       | mg        |                 1 | NA         |
| plasma | hr\*ng/mL      | auclast  | hr\*ng/mL |                 1 | NA         |
| plasma | mg/(hr\*ng/mL) | clr.last | L/hr      |              1000 | NA         |
| urine  | mg             | ae       | mg        |                 1 | NA         |
| urine  | hr\*mg/L       | auclast  | hr\*mg/L  |                 1 | NA         |
| urine  | mg/(hr\*mg/L)  | clr.last | L/hr      |                 1 | NA         |
| plasma | mg/(hr\*ng/mL) | clr.last | L/hr      |              1000 | plasma     |
| plasma | mg/(hr\*mg/L)  | clr.last | L/hr      |                 1 | urine      |
| urine  | mg/(hr\*ng/mL) | clr.last | L/hr      |              1000 | plasma     |
| urine  | mg/(hr\*mg/L)  | clr.last | L/hr      |                 1 | urine      |

The rows with `NA` in `PCSPEC_ref` describe results that took nothing
from another interval; the rest describe each pair. The table is an
ordinary `PKNCAdata(units = )` argument, so these rows can be edited or
replaced like any other unit assignment.

### A ratio standardizes to unitless

When both sides of the quotient are convertible into one another the
quotient is dimensionless, and the table also gives it a `PPSTRESU` of
`unitless` (for `ratio.*`) or `fraction` (for bioavailability `f.*`)
with the factor that turns the raw quotient into the number it stands
for. Here the metabolite is reported in ng/mL and the parent in mg/L:

``` r

d_conc_r <-
  data.frame(
    subject = 1,
    Analyte = rep(c("parent", "metabolite"), each = 3),
    time = rep(c(0, 12, 24), times = 2),
    conc = c(4, 10, 2, 8000, 20000, 4000),
    cu = rep(c("mg/L", "ng/mL"), each = 3),
    tu = "hr"
  )
intervals_r <-
  data.frame(
    Analyte = c("parent", "metabolite"),
    start = 0, end = 24,
    interval_id = c("parent024", NA),
    cmax = TRUE,
    ratio.cmax = c(FALSE, TRUE),
    ratio.cmax_ref = c(NA, "parent024")
  )
o_data_r <-
  PKNCAdata(
    PKNCAconc(d_conc_r, conc~time|Analyte+subject, concu = "cu", timeu = "tu"),
    intervals = intervals_r,
    options = list(auc.method = "linear")
  )
d_r <- as.data.frame(pk.nca(o_data_r))
kable(
  d_r[, c("Analyte", "Analyte_ref", "PPTESTCD", "PPORRES", "PPORRESU",
          "PPSTRES", "PPSTRESU")]
)
```

| Analyte    | Analyte_ref | PPTESTCD   | PPORRES | PPORRESU       | PPSTRES | PPSTRESU |
|:-----------|:------------|:-----------|--------:|:---------------|--------:|:---------|
| metabolite | NA          | cmax       |   20000 | ng/mL          |   20000 | ng/mL    |
| parent     | NA          | cmax       |      10 | mg/L           |      10 | mg/L     |
| metabolite | parent      | ratio.cmax |    2000 | (ng/mL)/(mg/L) |       2 | unitless |

`PPORRES` is 20000 divided by 10, in `(ng/mL)/(mg/L)`. One ng/mL is
0.001 mg/L, so the ratio those measurements stand for is
$`20000/10 \times 0.001 = 2`$, which is `PPSTRES`.

### A molar metabolite ratio

A metabolite ratio of two masses is in `g/g`. The ratio of the amounts
of substance needs the molecular weight of each analyte, which a units
table per analyte supplies: one
[`pknca_units_table()`](https://humanpred.github.io/pknca/reference/pknca_units_table.md)
for each analyte, converting its ng/mL to `nmol/L` with its own factor
(1 ng/mL is 1000/MW `nmol/L`), with the analyte column added and the
tables bound together. Here the parent is 325.8 `g/mol` and the
metabolite 341.8 `g/mol`:

``` r

units_analyte <- function(analyte, mw) {
  cbind(
    analyte = analyte,
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(
        PPORRESU = c("ng/mL", "hr*ng/mL"),
        PPSTRESU = c("nmol/L", "hr*nmol/L"),
        conversion_factor = 1000/mw
      )
    )
  )
}
d_conc_molar <-
  data.frame(
    subject = 1,
    analyte = rep(c("parent", "M1"), each = 5),
    time = rep(c(0, 1, 2, 4, 8), times = 2),
    conc = c(0, 100, 80, 40, 10, 0, 30, 40, 20, 5)
  )
o_data_molar <-
  PKNCAdata(
    PKNCAconc(d_conc_molar, conc~time|subject/analyte),
    intervals =
      data.frame(
        analyte = c("parent", "M1"), start = 0, end = 8,
        auclast = TRUE, mr.auclast = c(FALSE, TRUE)
      ),
    group_ref = data.frame(analyte = "parent"),
    units = rbind(units_analyte("parent", 325.8), units_analyte("M1", 341.8))
  )
d_molar <- as.data.frame(pk.nca(o_data_molar))
#> Secondary parameter 'mr.auclast': using (analyte=parent, 0-8) as the reference
#> interval 'autoref1'.
kable(d_molar[, c("analyte", "PPTESTCD", "PPORRES", "PPORRESU", "PPSTRES", "PPSTRESU")])
```

| analyte | PPTESTCD   |     PPORRES | PPORRESU  |      PPSTRES | PPSTRESU   |
|:--------|:-----------|------------:|:----------|-------------:|:-----------|
| M1      | auclast    | 150.9886529 | hr\*ng/mL |  441.7456198 | hr\*nmol/L |
| parent  | auclast    | 341.6057081 | hr\*ng/mL | 1048.5135300 | hr\*nmol/L |
| M1      | mr.auclast |   0.4419969 | g/g       |    0.4213066 | mol/mol    |

`PPORRES` of `mr.auclast` is the ratio of the two AUCs in ng/mL, in
`g/g`; `PPSTRES` is the ratio of the two AUCs in `nmol/L`, which is the
ratio of the masses times 325.8/341.8, in `mol/mol`. The units table
given to
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
is stored as it was given; the rows for the pair of analytes are built
when the results are reported. A metabolite ratio of a mass to an amount
of substance is an error (`pknca_error_mr_units_mixed`), as is one
between analytes the table does not both describe
(`pknca_error_units_secondary_missing`).

The table converts each parameter it names, so the AUC needs its own
conversion, as above: a table that converts only the concentration gives
a molar `mr.cmax` and a mass `mr.auclast`. The kind of amount is read
from what the unit measures (its numerator): a mass such as `ng/mL`, or
an amount of substance such as `nmol/L` or `nM`. A metabolite ratio of
anything else, such as an activity (`IU/mL`) or a count per gram of
tissue (`cpm/g`), stays `unitless`.

### A quotient that is not a fraction

Calling every ratio a fraction hides a real mistake. A bioavailability
between a dose in mg and a dose in mg/kg is not dimensionless, and the
units say so instead of reporting the number as a `fraction`:

``` r

d_conc_fu <- d_conc_f
d_conc_fu$cu <- "ng/mL"
d_conc_fu$tu <- "hr"
d_dose_fu <- d_dose_f
d_dose_fu$du <- c("mg", "mg/kg")
o_data_fu <-
  PKNCAdata(
    PKNCAconc(d_conc_fu, conc~time|treatment+subject, concu = "cu", timeu = "tu"),
    PKNCAdose(d_dose_fu, dose~time|treatment+subject, doseu = "du"),
    intervals = intervals_f
  )
d_fu <- as.data.frame(pk.nca(o_data_fu))
kable(d_fu[d_fu$PPTESTCD %in% "f.inf.obs", c("treatment", "treatment_ref", "PPORRES", "PPORRESU")])
```

| treatment | treatment_ref |  PPORRES | PPORRESU                             |
|:----------|:--------------|---------:|:-------------------------------------|
| test      | ref           | 0.809551 | ((hr*ng/mL)/(mg/kg))/((hr*ng/mL)/mg) |

The number is the same one
[`pk.calc.f()`](https://humanpred.github.io/pknca/reference/pk.calc.f.md)
has always computed; the units are now what it is a number of. Dividing
a mg/kg dose by a mg dose needs a body weight that PKNCA was never
given.

Units the `units` package cannot reconcile – `IU/mL` against `mg/L`, or
two units of different dimensions – behave the same way: the value is
reported and the composite units stand. Nothing is `NA` for unit
reasons.

## Reporting

`PPANMETH` discloses the reference interval on every linked result: how
it differs from the interval reporting the result, and its times.

``` r

d_linked <- as.data.frame(results_linked)
d_linked$PPANMETH[d_linked$PPTESTCD %in% "clr.last"]
#> [1] "Reference interval: PCSPEC=plasma, 0-24"
```

Secondary parameters are summarized like any other parameter, on the
interval that requested them. Rows that did not request the parameter
are `.`:

``` r

kable(as.data.frame(summary(results_linked)))
```

| start | end | PCSPEC | N   | auclast | ae  | clr.last |
|------:|----:|:-------|:----|:--------|:----|:---------|
|     0 |  24 | plasma | 1   | 144     | .   | .        |
|     0 |  24 | urine  | 1   | .       | 350 | 2.43     |

`as.data.frame(filter_requested = TRUE)` reports only the parameters the
interval specification asked for, dropping the source values calculated
to support a link.

## Limitations

- Sparse concentration data (`PKNCAconc(sparse = TRUE)`) with any
  secondary parameter requested is an error. Supporting it is planned.
- The reference for an absolute bioavailability is not yet derived from
  the route of administration; give it with `group_ref`, a
  `f.inf.obs_ref` pointer, or
  [`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md).
- The CDISC `PPTESTCD` of a ratio or a metabolite ratio other than the
  six existing ratios is its name until a controlled-terminology code is
  confirmed.

## See also

- [`vignette("v03-selection-of-calculation-intervals")`](https://humanpred.github.io/pknca/articles/v03-selection-of-calculation-intervals.md)
  for interval specifications generally.
- [`vignette("v07-unit-conversion")`](https://humanpred.github.io/pknca/articles/v07-unit-conversion.md)
  for how units are assigned and converted.
- [`vignette("v80-writing-parameter-functions")`](https://humanpred.github.io/pknca/articles/v80-writing-parameter-functions.md)
  for writing a parameter that needs another interval.
