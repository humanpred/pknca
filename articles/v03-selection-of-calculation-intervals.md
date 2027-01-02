# Selection of Calculation Intervals

## Introduction

PKNCA considers two types of data grouping within data sets: the group
and the interval. A group typically identifies a single subject given a
single intervention type (a “treatment”) with a single analyte. An
interval subsets a group by times within the group, and primary
noncompartmental analysis (NCA) calculations are performed within an
interval.

As a concrete example, consider the figure below shows the
concentration-time profile of a study subject in a multiple-dose study.
The group is all points in the figure, and the interval for the last day
(144 to 168 hr) is the area with blue shading.

    ## Formula for concentration:
    ##  conc ~ time | treatment + ID
    ## Data are dense PK.
    ## With 1 subjects defined in the 'ID' column.
    ## Nominal time column is not specified.
    ## 
    ## First 6 rows of concentration data:
    ##    study treatment ID time      conc   analyte exclude
    ##  Study 1     Trt 1  1    0 0.0000000 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    1 0.6140526 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    2 0.8100022 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    4 0.8425422 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    6 0.7771994 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    8 0.7052469 Analyte 1    <NA>

``` r

# Plot the concentration-time data and the interval
ggplot(d_conc_multi, aes(x=time, y=conc)) +
  geom_ribbon(data=d_conc_multi[d_conc_multi$time >= 144,],
              aes(ymax=conc, ymin=0),
              fill="skyblue") +
  geom_point() + geom_line() +
  scale_x_continuous(breaks=seq(0, 168, by=12)) +
  scale_y_continuous(limits=c(0, NA)) +
  labs(x="Time Since First Dose (hr)",
       y="Concentration\n(arbitrary units)")
```

![](v03-selection-of-calculation-intervals_files/figure-html/intro_interval_plot-visualization-1.png)

``` r

intervals_manual <- data.frame(start=144, end=168, auclast=TRUE)
knitr::kable(intervals_manual)
```

| start | end | auclast |
|------:|----:|:--------|
|   144 | 168 | TRUE    |

``` r

d_conc_multi_obj <- PKNCAconc(d_conc_multi, conc~time|treatment+ID)
PKNCAdata(d_conc_multi_obj, intervals=intervals_manual)
```

    ## Formula for concentration:
    ##  conc ~ time | treatment + ID
    ## Data are dense PK.
    ## With 1 subjects defined in the 'ID' column.
    ## Nominal time column is not specified.
    ## 
    ## First 6 rows of concentration data:
    ##  treatment ID      conc time exclude
    ##      Trt 1  1 0.0000000    0    <NA>
    ##      Trt 1  1 0.6140526    1    <NA>
    ##      Trt 1  1 0.8100022    2    <NA>
    ##      Trt 1  1 0.8425422    4    <NA>
    ##      Trt 1  1 0.7771994    6    <NA>
    ##      Trt 1  1 0.7052469    8    <NA>
    ## No dosing information.
    ## 
    ## With 1 rows of interval specifications.
    ## No options are set differently than default.

## Group Matching

Group matching occurs by matching all overlapping column names between
the groups and the interval data.frame. (Note that grouping columns
cannot be the word `start`, `end`, or share a name with an NCA
parameter.)

### Selecting the Subjects for an Interval

The groups for an interval prepare for summarization. Typically the
groups will take a structure similar to the preferred summarization
structure with groups nested in the logical method for summary. As an
example, the group structure may be: study, treatment, day, analyte, and
subject. The grouping names for an interval must be the same as or a
subset of the grouping names used for the concentration data.

As the matching occurs with all available columns, the grouping columns
names are only required to the level of specificity for the calculations
desired. As an example, if you want AUC_(inf,obs) in subjects who
received single doses and AUC_(last) on days 1 (0 to 24 hours) and 10
(216 to 240 hours) in subjects who received multiple doses, with
treatment defined as “Drug 1 Single” or “Drug 1 Multiple”, the intervals
could be defined as below.

``` r

intervals_manual <-
  data.frame(
    treatment=c("Drug 1 Single", "Drug 1 Multiple", "Drug 1 Multiple"),
    start=c(0, 0, 216),
    end=c(Inf, 24, 240),
    aucinf.obs=c(TRUE, FALSE, FALSE),
    auclast=c(FALSE, TRUE, TRUE)
  )
knitr::kable(intervals_manual)
```

| treatment       | start | end | aucinf.obs | auclast |
|:----------------|------:|----:|:-----------|:--------|
| Drug 1 Single   |     0 | Inf | TRUE       | FALSE   |
| Drug 1 Multiple |     0 |  24 | FALSE      | TRUE    |
| Drug 1 Multiple |   216 | 240 | FALSE      | TRUE    |

## Intervals

Intervals are defined by `data.frame`s with one row per interval, zero
or more columns to match the groups from the `PKNCAdata` object, and one
or more NCA parameters to calculate. An interval may also have an
`impute` column specifying the data imputation method(s) to apply to the
interval before calculation (see the Data Imputation vignette for
details). An interval may have a `tau` column giving the dosing interval
for the multiple-dose parameters (see Multiple-Dose MRT and Vss below).
Any other columns named in the `keep_interval_cols` PKNCA option are
passed through from the intervals to the corresponding rows of the
results.

Selection of points within an interval occurs by choosing any point at
or after the `start` and at or before the `end`.

### Automatic Selection of Intervals

When
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
is given no `intervals`, it chooses them for each group from the
concentration and dose times with
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md).
The parameters within each interval come from
[`pknca_interval_table()`](https://humanpred.github.io/pknca/reference/pknca_interval_table.md),
so each interval is given the parameters and the imputation that suit
its context (see
[`?pknca_interval_table`](https://humanpred.github.io/pknca/reference/pknca_interval_table.md)
for how that table is built).

The rules are:

- A group with no dose times gives no intervals, with a warning.
- A single dose with any sample after it gives one interval from the
  dose to infinity, calculated as a single dose.

The context of each interval is one of the dosing patterns of
[`pknca_dosing()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md):
a `"single"` dose, the `"first_dose"` of a repeated-dose regimen (to the
second dose, such as Day 1), a `"multiple"` dose between two later
doses, or a dose at `"steady_state"`. \* Between two consecutive doses
with samples at both dose times and at least one sample between them, an
interval is generated. It is calculated as a dosing interval when the
samples run up to the next dose (as a first dose after the first dose,
and as a multiple dose after a later one), and as a single-dose profile
bounded by the next dose when they stop partway and leave a washout.
This is what distinguishes two treatment periods recorded in one group
from repeated dosing. \* For the last dose, the dosing interval `tau` is
found from the dose times with
[`find.tau()`](https://humanpred.github.io/pknca/reference/find.tau.md).
When a sample ends it, an interval one `tau` long is generated and
calculated as a dose at steady state. It starts at the first dose of the
last complete cycle, which is the last dose itself unless the regimen
gives more than one dose per `tau`, so the interval never contains a
dose that was not recorded. When samples continue beyond it, the
half-life is calculated from the last dose onward. \* When the dose
times change regimen, such as from once to twice daily, the intervals
follow the segments of the regimen that
[`find.dose.regimen()`](https://humanpred.github.io/pknca/reference/find.dose.regimen.md)
reports instead: one steady-state interval for each segment at its own
period, the interval after the first dose, and the interval after any
other dose only when that dose is sampled densely (at least
`dense.samples` samples within one period after it, judged by nominal
time when the data carry it). The last dose uses the period of the last
segment. An earlier segment’s steady-state interval runs to the dose
that starts its next cycle and, like the interval after the last dose,
needs only a sample at its end, so it may have as few as two samples. A
`pknca_warning_intervals_by_segment` warning names the segments and the
intervals. Sparse designs and a single regimen are unaffected.

Sample and dose times are matched within a tolerance rather than
exactly, so a trough drawn at 167.5 hours still ends an interval that
nominally ends at 168 hours, and a predose sample drawn at -0.05 hours
still starts the interval at the dose. The width of that window is the
`auto.interval.tolerance` option, given as a fraction of the interval’s
length. The window only reaches backward: a sample drawn after a
boundary belongs to what follows it, so a concentration drawn after a
dose cannot stand in for the predose sample, and a trough drawn after
the next dose cannot end the interval before it.

``` r

# Daily dosing with a dense profile on the first and last day
choose.auc.intervals(
  time.conc = c(0, 1, 2, 4, 8, 12, 24, 48, 72, 96, 120,
                144, 145, 146, 148, 152, 156, 168, 192, 216),
  time.dosing = seq(0, 144, by = 24)
)[, c("start", "end", "aucint.inf.obs", "cmax", "ctrough", "half.life", "impute")]
```

    ##   start end aucint.inf.obs  cmax ctrough half.life              impute
    ## 1     0  24           TRUE  TRUE   FALSE     FALSE start_predose_conc0
    ## 2   144 168           TRUE  TRUE    TRUE      TRUE       start_predose
    ## 3   144 Inf          FALSE FALSE   FALSE      TRUE                <NA>

Setting the `auto.interval.method` option to `"legacy"` calculates the
parameter lists PKNCA used before this was added: the `single.dose.aucs`
option for single-dose data, and AUClast, Cmax, and Tmax for each
interval of multiple-dose data. The intervals themselves are found the
same way either way.

``` r

PKNCA.options(auto.interval.method = "legacy")
choose.auc.intervals(
  time.conc = c(0, 1, 2, 4, 8, 24, 48),
  time.dosing = 0
)[, c("start", "end", "auclast", "aucinf.obs", "half.life")]
```

    ##   start end auclast aucinf.obs half.life
    ## 1     0  24    TRUE      FALSE     FALSE
    ## 2     0 Inf   FALSE       TRUE      TRUE

``` r

PKNCA.options(default = TRUE)
```

#### Finding the Dosing Interval

[`find.tau()`](https://humanpred.github.io/pknca/reference/find.tau.md)
gives the period of the regimen that
[`find.dose.regimen()`](https://humanpred.github.io/pknca/reference/find.dose.regimen.md)
finds, using the segment with the most doses. The dose times are sorted
and the ones that repeat are dropped. If the spacings between
consecutive doses are all the same, that spacing is `tau`. Otherwise a
cycle of two to four doses per interval is looked for: each dose’s time
within the interval falls into one of the positions of the cycle, the
spacings between the positions differ from one another, every position
holds doses from at least two complete intervals, and the positions fit
the doses clearly better than evenly spaced doses would, so that doses
recorded a few hours early or late are not mistaken for a cycle. Next,
spacings that are all within a tolerance of their median are doses given
evenly with some scatter in the recorded times, and the median spacing
is `tau`. Otherwise runs of the same spacing form the regimen. A gap
between runs that is a whole number of the spacing is read as a missed
dose, a dose between two gaps that fit neither is a dose off schedule,
and doses squeezed into one interval are extra doses; each gives a
`pknca_warning_tau_irregular_dosing` warning naming the doses. Runs with
different spacings are a change of regimen, which gives a
`pknca_warning_tau_regimen_change` warning. When the runs need missed
doses or a change of regimen to explain the doses, a cycle that most
doses follow is used instead if it explains them at least as well. If
none of that fits, no dosing interval is reported.

Times are compared within a tolerance, so a dose recorded at 23.6 hours
is a daily dose. The intervals found are matched to the `tau.choices`
option’s values when it is given. When it is `NA` (the default), they
are matched to the usual nominal intervals, from every 4 hours to every
12 weeks, in the time unit of the data.
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
and [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
know the time unit when it is given to
[`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md)
as `timeu`;
[`find.tau()`](https://humanpred.github.io/pknca/reference/find.tau.md)
and
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md)
take it as their `timeu` argument. Without a unit, the times are taken
to be hours, as date-times are, so dose times 24 and 26 hours apart are
once-daily dosing. An interval that matches none of the nominal
intervals gives a `pknca_warning_tau_not_nominal` warning, so data in
another unit should state it. Only a unit that cannot be converted to
hours leaves the interval to the data alone.

Looking for a repeating pattern first is what keeps a regimen with a
regular gap in it from being misread. Dosing three times a day at 0, 6,
and 12 hours repeats daily; the 12 hour overnight gap is the regimen,
not two doses that were never given. That holds when a dose is missing
too: the doses that were given keep their time of day, so the regimen is
still three times daily, with one missed dose.

``` r

# Twice-daily dosing repeats daily although no two doses are a day apart
find.tau(c(0, 10, 24, 34, 48, 58, 72, 82))
```

    ## [1] 24

[`find.dose.regimen()`](https://humanpred.github.io/pknca/reference/find.dose.regimen.md)
gives the whole regimen, one row per segment, with the dose times within
one interval as `offsets`.

``` r

# Twice daily at breakfast and dinner, then once daily
regimen <-
  suppressWarnings(
    find.dose.regimen(c(0, 10, 24, 34, 48, 58, 72, 96, 120, 144), timeu = "hr")
  )
regimen[, c("start", "end", "n_doses", "interval", "label", "offsets")]
```

    ##   start end n_doses interval label offsets
    ## 1     0  72       7       24   BID   0, 10
    ## 2    72 144       4       24    QD       0

### To Infinity

The end of an interval may be infinity. An interval to infinity works
the same as any other interval in that points are selected by being at
or after the `start` and at or before the `end` of the interval.
Selecting `Inf` or any value at or after the maximum time yields no
difference in effect, but `Inf` is simpler when scripting to ensure that
all points are selected.

    ## Formula for concentration:
    ##  conc ~ time | treatment + ID
    ## Data are dense PK.
    ## With 1 subjects defined in the 'ID' column.
    ## Nominal time column is not specified.
    ## 
    ## First 6 rows of concentration data:
    ##    study treatment ID time      conc   analyte exclude
    ##  Study 1     Trt 1  1    0 0.0000000 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    1 0.6140526 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    2 0.8100022 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    4 0.8425422 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    6 0.7771994 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    8 0.7052469 Analyte 1    <NA>

``` r

# Use superposition to simulate multiple doses
ggplot(as.data.frame(d_conc)[as.data.frame(d_conc)$time <= 48,], aes(x=time, y=conc)) +
  geom_ribbon(data=as.data.frame(d_conc),
              aes(ymax=conc, ymin=0),
              fill="skyblue") +
  geom_point() + geom_line() +
  scale_x_continuous(breaks=seq(0, 72, by=12)) +
  scale_y_continuous(limits=c(0, NA)) +
  labs(x="Time Since First Dose (hr)",
       y="Concentration\n(arbitrary units)")
```

![](v03-selection-of-calculation-intervals_files/figure-html/infinity_interval_plot-visualization-1.png)

``` r

intervals_manual <-
  data.frame(
    start=0,
    end=Inf,
    auclast=TRUE,
    aucinf.obs=TRUE
  )
print(intervals_manual)
```

    ##   start end auclast aucinf.obs
    ## 1     0 Inf    TRUE       TRUE

``` r

my.data <- PKNCAdata(d_conc, intervals=intervals_manual)
```

### Multiple Intervals

More than one interval may be specified for the same subject or group of
subjects by providing more than one row of interval specifications. In
the figure below, the blue and green shaded regions indicate the first
and second rows of the intervals, respectively.

    ## Formula for concentration:
    ##  conc ~ time | treatment + ID
    ## Data are dense PK.
    ## With 1 subjects defined in the 'ID' column.
    ## Nominal time column is not specified.
    ## 
    ## First 6 rows of concentration data:
    ##    study treatment ID time      conc   analyte exclude
    ##  Study 1     Trt 1  1    0 0.0000000 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    1 0.6140526 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    2 0.8100022 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    4 0.8425422 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    6 0.7771994 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    8 0.7052469 Analyte 1    <NA>

``` r

# Plot the concentration-time data and the interval
ggplot(d_conc_multi, aes(x=time, y=conc)) +
  geom_ribbon(data=d_conc_multi[d_conc_multi$time <= 24,],
              aes(ymax=conc, ymin=0),
              fill="skyblue") +
  geom_ribbon(data=d_conc_multi[d_conc_multi$time >= 144,],
              aes(ymax=conc, ymin=0),
              fill="lightgreen") +
  geom_point() + geom_line() +
  scale_x_continuous(breaks=seq(0, 168, by=12)) +
  scale_y_continuous(limits=c(0, NA)) +
  labs(x="Time Since First Dose (hr)",
       y="Concentration\n(arbitrary units)")
```

![](v03-selection-of-calculation-intervals_files/figure-html/multiple_intervals_plot-visualization-1.png)

``` r

intervals_manual <-
  data.frame(
    start=c(0, 144),
    end=c(24, 168),
    auclast=TRUE
  )
knitr::kable(intervals_manual)
```

| start | end | auclast |
|------:|----:|:--------|
|     0 |  24 | TRUE    |
|   144 | 168 | TRUE    |

``` r

d_conc_multi_obj <- PKNCAconc(d_conc_multi, conc~time|treatment+ID)
my.data <- PKNCAdata(d_conc_multi_obj, intervals=intervals_manual)
```

## Overlapping Intervals and Different Calculations by Interval

In some scenarios, multiple intervals may be needed where some intervals
overlap. There is no issue with an interval specification that has two
rows with overlapping times; the rows are considered separately. In the
example below, the 0-24 interval is shared between both the first and
second (shaded blue-green).

The example of overlapping intervals also illustrates that different
calculations can be performed in different intervals. In this case,
`auclast` is calculated in both intervals while `aucinf.obs` is only
calculated in the 0-Inf interval.

    ## Formula for concentration:
    ##  conc ~ time | treatment + ID
    ## Data are dense PK.
    ## With 1 subjects defined in the 'ID' column.
    ## Nominal time column is not specified.
    ## 
    ## First 6 rows of concentration data:
    ##    study treatment ID time      conc   analyte exclude
    ##  Study 1     Trt 1  1    0 0.0000000 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    1 0.6140526 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    2 0.8100022 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    4 0.8425422 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    6 0.7771994 Analyte 1    <NA>
    ##  Study 1     Trt 1  1    8 0.7052469 Analyte 1    <NA>

``` r

# Use superposition to simulate multiple doses
ggplot(as.data.frame(d_conc), aes(x=time, y=conc)) +
  geom_ribbon(data=as.data.frame(d_conc),
              aes(ymax=conc, ymin=0),
              fill="lightgreen",
              alpha=0.5) +
  geom_ribbon(data=as.data.frame(d_conc)[as.data.frame(d_conc)$time <= 24,],
              aes(ymax=conc, ymin=0),
              fill="skyblue",
              alpha=0.5) +
  geom_point() + geom_line() +
  scale_x_continuous(breaks=seq(0, 168, by=12)) +
  scale_y_continuous(limits=c(0, NA)) +
  labs(x="Time Since First Dose (hr)",
       y="Concentration\n(arbitrary units)")
```

![](v03-selection-of-calculation-intervals_files/figure-html/overlapping_intervals_plot-visualization-1.png)

``` r

intervals_manual <-
  data.frame(
    start=0,
    end=c(24, Inf),
    auclast=TRUE,
    aucinf.obs=c(FALSE, TRUE)
  )
knitr::kable(intervals_manual)
```

| start | end | auclast | aucinf.obs |
|------:|----:|:--------|:-----------|
|     0 |  24 | TRUE    | FALSE      |
|     0 | Inf | TRUE    | TRUE       |

``` r

my.data <- PKNCAdata(d_conc, intervals=intervals_manual)
```

## Intervals with Duration

Some events have durations of times rather than instants in time
associated with them. Two typical examples of duration data in NCA are
intravenous infusions and urine or fecal sample collections. Inform
PKNCA of durations with the `duration` argument to the `PKNCAdose` and
`PKNCAconc` functions.

Duration data are selected for an interval by the event time, which is
the time of the start of the duration (for example, the start of a urine
collection). Like any other data point, a duration record is selected
when its start time is at or after the interval `start` and at or before
the interval `end`; the end of the duration is not considered. A
collection that starts within the interval and ends after the interval
`end` is therefore selected, and it contributes its full amount to
calculations within the interval (the amount is not pro-rated to the
portion of the duration inside the interval). For the simplest
interpretation of results, align collection start and end times with the
interval boundaries.

The figures below show which durations are selected for two intervals.
The vertical arrows indicate the interval `start` and `end`, and each
horizontal segment is a duration (for example, a urine collection) with
tick marks at the collection boundaries. In the first figure, the
interval is from 0 to 24, and all four durations are selected, including
the duration from 24 to 48 because its start time is exactly at the
interval `end`. In the second figure, the interval is from 0 to 16: the
duration from 12 to 24 is selected because its start time is within the
interval, even though the collection extends past the interval `end`
(and its full amount contributes to the interval), while the duration
from 24 to 48 is not selected.

![](v03-selection-of-calculation-intervals_files/figure-html/interval_yes_no-1.png)![](v03-selection-of-calculation-intervals_files/figure-html/interval_yes_no-2.png)

## Multiple-Dose MRT and Vss

The multiple-dose parameters `mrt.md.inf.obs`, `mrt.md.inf.pred`,
`vss.md.inf.obs`, and `vss.md.inf.pred` measure MRT and Vss over a
steady-state dosing interval instead of over a single dose.

**These equations hold for linear (time-invariant) PK at steady state.**
The relation follows from linear superposition and requires `AUCinf` to
be the area to infinity extrapolated from the steady-state dosing
interval (`AUCtau` plus the tail extrapolated after `tau`), not a
single-dose AUC. When PK are linear, these parameters recover the same
MRT and Vss from a steady-state dosing interval as the single-dose
parameters (`mrt.inf.obs`, `vss.inf.obs`, and similar) recover from a
single dose. They do not apply when PK are nonlinear, because linear
superposition does not hold.

Taking `mrt.last` or `mrt.int.last` over a dosing interval is not a
substitute. `AUMC` divided by `AUC` over 0 to tau leaves out the drug
still in the body at the end of the interval and underestimates MRT
substantially. The multiple-dose parameters use the interval AUC and
AUMC to `tau` (`aucint.inf.obs` and `aumcint.inf.obs`, or
`aucint.inf.pred` and `aumcint.inf.pred`, and `cl.int.inf.obs` or
`cl.int.inf.pred` for Vss) and add the `tau*(AUCinf - AUCtau)/AUCtau`
term that accounts for the drug still in the body at the end of the
interval.

The dosing interval comes from a `tau` column in the interval
specification, and that column takes precedence whenever it is given:

``` r

intervals_md <-
  data.frame(
    start=0, end=24,
    tau=24,
    mrt.md.inf.obs=TRUE, vss.md.inf.obs=TRUE
  )
```

When no `tau` column is given, `tau` is detected from the dose times
with
[`find.tau()`](https://humanpred.github.io/pknca/reference/find.tau.md),
which needs at least two doses in the dosing data. A steady-state design
that records only the profiled dose has nothing that repeats, so it
needs the `tau` column. If `tau` can be neither given nor detected, the
parameters are `NA` with a warning rather than silently falling back to
the single-dose equation.

### Intravenous Infusions

For an IV infusion, use `mrt.ivmd.inf.obs`, `mrt.ivmd.inf.pred`,
`vss.ivmd.inf.obs`, and `vss.ivmd.inf.pred` instead. They subtract half
of the infusion duration, the same correction that `mrt.iv.inf.obs`
applies to the single-dose MRT. Without it, MRT is high by half the
infusion duration and Vss is high by clearance times half the infusion
duration.

## Parameters Available for Calculation in an Interval

The following parameters are available in an interval. For more
information about the parameter, see the documentation for the function.

| Parameter Name | Formula | Formula Note | Unit Type | Parameter Description | Function for Calculation |
|:---|:---|:---|:---|:---|:---|
| adj_tobit_residual | $`\hat{\sigma}_{\text{Tobit,adj}} = \hat{\sigma}_{\text{Tobit}} \sqrt{\frac{n-1}{n-2}}`$ | Square root of the adjusted $`r^2`$ degrees-of-freedom factor $`(n-1)/(n-2)`$ applied to the residual SD, where $`n`$ is the number of window points at or before $`t_{\text{last}}`$ (all points when $`t_{\text{last}}`$ is NA); NA when $`n \le 2`$ | unitless | Adjusted Tobit residual SD | See the parameter name: half.life |
| adj.r.squared | $`r^2_{adj} = 1 - (1 - r^2) \frac{n-1}{n-2}`$ |  | unitless | Adjusted R-sq of half-life fit | See the parameter name: half.life |
| adj.tobit.residual | $`\hat{\sigma}_{\text{Tobit,adj}} = \hat{\sigma}_{\text{Tobit}} \sqrt{\frac{n-1}{n-2}}`$ | Square root of the adjusted $`r^2`$ degrees-of-freedom factor $`(n-1)/(n-2)`$ applied to the residual SD, where $`n`$ is the number of window points at or before $`t_{\text{last}}`$ (all points when $`t_{\text{last}}`$ is NA); NA when $`n \le 2`$ | unitless | Adjusted Tobit residual SD | See the parameter name: half.life |
| ae | $`AE = \sum_i C_i V_i`$ |  | amount | Amount excreted (urine/feces) | pk.calc.ae |
| aucabove.predose.all | $`AUC_{\text{above,predose}} = \int \max(C(t) - C_{\text{start}},\; 0)\; dt`$ |  | auc | AUC above predose, floor at 0 | pk.calc.aucabove |
| aucabove.trough.all | $`AUC_{\text{above,trough}} = \int \max(C(t) - C_{\text{trough}},\; 0)\; dt`$ |  | auc | AUC above trough, floor at 0 | pk.calc.aucabove |
| aucall | $`AUC_{\text{all}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule (linear-up/log-down by default) | auc | AUClast plus triangle, 0 at BLQ | pk.calc.auc.all |
| aucall_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUCall (sparse PK only) | See the parameter name: aucall |
| aucall_se |  | Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast | auc | SE of AUCall (sparse PK only) | See the parameter name: aucall |
| aucall.dn | $`AUC_{\text{all},dn} = \frac{AUC_{\text{all}}}{Dose}`$ |  | auc_dosenorm | Dose-normalized aucall | pk.calc.dn |
| aucinf.obs | $`AUC_{\infty,\text{obs}} = AUC_{0-\text{last}} + \frac{C_{\text{last,obs}}}{\lambda_z}`$ |  | auc | AUC start to inf, obs Clast extrap | pk.calc.auc.inf.obs |
| aucinf.obs_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUCinf,obs (sparse PK only) | See the parameter name: aucinf.obs |
| aucinf.obs_se | $`SE(AUC_{\infty,\text{obs}}) = \sqrt{\sum_{i,j} g_i g_j \hat{\sigma}_{ij} r_{ij} / (r_i r_j)}`$ | Weights g are the trapezoidal weights plus the extrapolation weight at tlast (Yuan 1993), with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is “delta” | auc | SE of AUCinf,obs (sparse PK only) | See the parameter name: aucinf.obs |
| aucinf.obs.dn | $`AUC_{\infty,\text{obs},dn} = \frac{AUC_{\infty,\text{obs}}}{Dose}`$ |  | auc_dosenorm | Dose-normalized aucinf.obs | pk.calc.dn |
| aucinf.pred | $`AUC_{\infty,\text{pred}} = AUC_{0-\text{last}} + \frac{C_{\text{last,pred}}}{\lambda_z}`$ |  | auc | AUC start to inf, pred Clast extrap | pk.calc.auc.inf.pred |
| aucinf.pred.dn | $`AUC_{\infty,\text{pred},dn} = \frac{AUC_{\infty,\text{pred}}}{Dose}`$ |  | auc_dosenorm | Dose-normalized aucinf.pred | pk.calc.dn |
| aucint.all | $`AUC_{\text{int,all}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCall extrap) | pk.calc.aucint.all |
| aucint.all.dose | $`AUC_{\text{int,all}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCall extrap) | pk.calc.aucint.all |
| aucint.inf.obs | $`AUC_{\text{int,}\infty\text{,obs}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCinf,obs extrap) | pk.calc.aucint.inf.obs |
| aucint.inf.obs.dose | $`AUC_{\text{int,}\infty\text{,obs}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCinf,obs extrap) | pk.calc.aucint.inf.obs |
| aucint.inf.pred | $`AUC_{\text{int,}\infty\text{,pred}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCinf,pred extrap) | pk.calc.aucint.inf.pred |
| aucint.inf.pred.dose | $`AUC_{\text{int,}\infty\text{,pred}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (AUCinf,pred extrap) | pk.calc.aucint.inf.pred |
| aucint.last | $`AUC_{\text{int,last}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (zero extrap) | pk.calc.aucint.last |
| aucint.last.dose | $`AUC_{\text{int,last}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | auc | AUC from T1 to T2 (zero extrap) | pk.calc.aucint.last |
| aucivall | $`AUC_{\text{iv,all}} = AUC_{\text{all}} + AUC(C_0, t_1) - AUC(C(0), t_1)`$ |  | auc | AUCall, IV back-extrap C0 | pk.calc.auciv |
| aucivall_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUCall IV (sparse PK only) | See the parameter name: aucivall |
| aucivall_se |  | With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0 | auc | SE of AUCall IV (sparse PK only) | See the parameter name: aucivall |
| aucivinf.obs | $`AUC_{\text{iv,}\infty\text{,obs}} = AUC_{\infty,\text{obs}} + AUC(C_0, t_1) - AUC(C(0), t_1)`$ |  | auc | AUCinf,obs, IV back-extrap C0 | pk.calc.auciv |
| aucivinf.obs_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUCinf,obs IV (sparse PK only) | See the parameter name: aucivinf.obs |
| aucivinf.obs_se |  | With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0, the extrapolation weight at tlast, and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is “delta” | auc | SE of AUCinf,obs IV (sparse PK only) | See the parameter name: aucivinf.obs |
| aucivinf.pred | $`AUC_{\text{iv,}\infty\text{,pred}} = AUC_{\infty,\text{pred}} + AUC(C_0, t_1) - AUC(C(0), t_1)`$ |  | auc | AUCinf,pred, IV back-extrap C0 | pk.calc.auciv |
| aucivint.all | $`AUC_{\text{iv,int,all}} = AUC_{\text{int,all}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)`$ |  | auc | AUCint,all, IV back-extrap C0 | pk.calc.auciv.int |
| aucivint.inf.obs | $`AUC_{\text{iv,int,}\infty\text{,obs}} = AUC_{\text{int,}\infty\text{,obs}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)`$ |  | auc | AUCint,inf,obs, IV back-extrap C0 | pk.calc.auciv.int |
| aucivint.inf.pred | $`AUC_{\text{iv,int,}\infty\text{,pred}} = AUC_{\text{int,}\infty\text{,pred}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)`$ |  | auc | AUCint,inf,pred, IV back-extrap C0 | pk.calc.auciv.int |
| aucivint.last | $`AUC_{\text{iv,int,last}} = AUC_{\text{int,last}} + AUC(C_0, t_1) - AUC(C_{start}, t_1)`$ |  | auc | AUCint,last, IV back-extrap C0 | pk.calc.auciv.int |
| aucivlast | $`AUC_{\text{iv,last}} = AUC_{\text{last}} + AUC(C_0, t_1) - AUC(C(0), t_1)`$ |  | auc | AUClast, IV back-extrap C0 | pk.calc.auciv |
| aucivlast_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUClast IV (sparse PK only) | See the parameter name: aucivlast |
| aucivlast_se |  | With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0 | auc | SE of AUClast IV (sparse PK only) | See the parameter name: aucivlast |
| aucivpbext.all | $`\%AUC_{\text{bext,all}} = 100 \cdot \left(1 - \frac{AUC_{\text{all}}}{AUC_{\text{iv,all}}}\right)`$ |  | % | Back-extrap %, IV, AUCall | pk.calc.auciv_pbext |
| aucivpbext.inf.obs | $`\%AUC_{\text{bext,}\infty\text{,obs}} = 100 \cdot \left(1 - \frac{AUC_{\infty,\text{obs}}}{AUC_{\text{iv,}\infty\text{,obs}}}\right)`$ |  | % | Back-extrap %, IV, AUCinf,obs | pk.calc.auciv_pbext |
| aucivpbext.inf.pred | $`\%AUC_{\text{bext,}\infty\text{,pred}} = 100 \cdot \left(1 - \frac{AUC_{\infty,\text{pred}}}{AUC_{\text{iv,}\infty\text{,pred}}}\right)`$ |  | % | Back-extrap %, IV, AUCinf,pred | pk.calc.auciv_pbext |
| aucivpbext.int.all | $`\%AUC_{\text{bext,int,all}} = 100 \cdot \left(1 - \frac{AUC_{\text{int,all}}}{AUC_{\text{iv,int,all}}}\right)`$ |  | % | Back-extrap %, IV, AUCint,all | pk.calc.auciv_pbext |
| aucivpbext.int.last | $`\%AUC_{\text{bext,int,last}} = 100 \cdot \left(1 - \frac{AUC_{\text{int,last}}}{AUC_{\text{iv,int,last}}}\right)`$ |  | % | Back-extrap %, IV, AUCint,last | pk.calc.auciv_pbext |
| aucivpbext.last | $`\%AUC_{\text{bext,last}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\text{iv,last}}}\right)`$ |  | % | Back-extrap %, IV, AUClast | pk.calc.auciv_pbext |
| aucivpbextall | $`\%AUC_{\text{bext,all}} = 100 \cdot \left(1 - \frac{AUC_{\text{all}}}{AUC_{\text{iv,all}}}\right)`$ |  | % | Back-extrap %, IV, AUCall | pk.calc.auciv_pbext |
| aucivpbextinf.obs | $`\%AUC_{\text{bext,}\infty\text{,obs}} = 100 \cdot \left(1 - \frac{AUC_{\infty,\text{obs}}}{AUC_{\text{iv,}\infty\text{,obs}}}\right)`$ |  | % | Back-extrap %, IV, AUCinf,obs | pk.calc.auciv_pbext |
| aucivpbextinf.pred | $`\%AUC_{\text{bext,}\infty\text{,pred}} = 100 \cdot \left(1 - \frac{AUC_{\infty,\text{pred}}}{AUC_{\text{iv,}\infty\text{,pred}}}\right)`$ |  | % | Back-extrap %, IV, AUCinf,pred | pk.calc.auciv_pbext |
| aucivpbextint.all | $`\%AUC_{\text{bext,int,all}} = 100 \cdot \left(1 - \frac{AUC_{\text{int,all}}}{AUC_{\text{iv,int,all}}}\right)`$ |  | % | Back-extrap %, IV, AUCint,all | pk.calc.auciv_pbext |
| aucivpbextint.last | $`\%AUC_{\text{bext,int,last}} = 100 \cdot \left(1 - \frac{AUC_{\text{int,last}}}{AUC_{\text{iv,int,last}}}\right)`$ |  | % | Back-extrap %, IV, AUCint,last | pk.calc.auciv_pbext |
| aucivpbextlast | $`\%AUC_{\text{bext,last}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\text{iv,last}}}\right)`$ |  | % | Back-extrap %, IV, AUClast | pk.calc.auciv_pbext |
| aucivpext.inf.obs | $`\%AUC_{\text{iv,ext,obs}} = 100 \cdot \left(1 - \frac{AUC_{\text{iv,last}}}{AUC_{\text{iv,}\infty\text{,obs}}}\right)`$ |  | % | % AUCinf extrap after Tlast, IV, obs | pk.calc.aucpext |
| aucivpext.inf.pred | $`\%AUC_{\text{iv,ext,pred}} = 100 \cdot \left(1 - \frac{AUC_{\text{iv,last}}}{AUC_{\text{iv,}\infty\text{,pred}}}\right)`$ |  | % | % AUCinf extrap after Tlast, IV, pred | pk.calc.aucpext |
| auclast | $`AUC_{\text{last}} = \sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule (linear-up/log-down by default) | auc | AUC start to last conc above LOQ | pk.calc.auc.last |
| auclast_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUClast (sparse PK only) | See the parameter name: auclast |
| auclast_se | $`SE(AUC_{\text{last}}) = \sqrt{\sum_{i,j} w_i w_j \hat{\sigma}_{ij} / n}`$ | Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001) | auc | SE of AUClast (sparse PK only) | See the parameter name: auclast |
| auclast.dn | $`AUC_{\text{last},dn} = \frac{AUC_{\text{last}}}{Dose}`$ |  | auc_dosenorm | Dose-normalized auclast | pk.calc.dn |
| aucpext.inf.obs | $`\%AUC_{\text{ext,obs}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\infty,\text{obs}}}\right)`$ |  | % | % AUCinf extrap after Tlast, obs | pk.calc.aucpext |
| aucpext.inf.pred | $`\%AUC_{\text{ext,pred}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\infty,\text{pred}}}\right)`$ |  | % | % AUCinf extrap after Tlast, pred | pk.calc.aucpext |
| aucpext.obs | $`\%AUC_{\text{ext,obs}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\infty,\text{obs}}}\right)`$ |  | % | % AUCinf extrap after Tlast, obs | pk.calc.aucpext |
| aucpext.pred | $`\%AUC_{\text{ext,pred}} = 100 \cdot \left(1 - \frac{AUC_{\text{last}}}{AUC_{\infty,\text{pred}}}\right)`$ |  | % | % AUCinf extrap after Tlast, pred | pk.calc.aucpext |
| aumcall | $`AUMC_{\text{all}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule (linear-up/log-down by default) | aumc | AUMClast plus triangle moment, 0 at BLQ | pk.calc.aumc.all |
| aumcall_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMCall (sparse PK only) | See the parameter name: aumcall |
| aumcall_se |  | Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast | aumc | SE of AUMCall (sparse PK only) | See the parameter name: aumcall |
| aumcall.dn | $`AUMC_{\text{all},dn} = \frac{AUMC_{\text{all}}}{Dose}`$ |  | aumc_dosenorm | Dose-normalized aumcall | pk.calc.dn |
| aumcinf.obs | $`AUMC_{\infty,\text{obs}} = AUMC_{0-\text{last}} + \frac{C_{\text{last,obs}} T_{\text{last}}}{\lambda_z} + \frac{C_{\text{last,obs}}}{\lambda_z^2}`$ |  | aumc | AUMC start to inf, obs Clast extrap | pk.calc.aumc.inf.obs |
| aumcinf.obs_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMCinf,obs (sparse PK only) | See the parameter name: aumcinf.obs |
| aumcinf.obs_se | $`SE(AUMC_{\infty,\text{obs}}) = \sqrt{\sum_{i,j} g_i g_j \hat{\sigma}^{m}_{ij} r_{ij} / (r_i r_j)}`$ | Weights g on the moment means are the trapezoidal weights plus the extrapolation weight at tlast, with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is “delta” | aumc | SE of AUMCinf,obs (sparse PK only) | See the parameter name: aumcinf.obs |
| aumcinf.obs.dn | $`AUMC_{\infty,\text{obs},dn} = \frac{AUMC_{\infty,\text{obs}}}{Dose}`$ |  | aumc_dosenorm | Dose-normalized aumcinf.obs | pk.calc.dn |
| aumcinf.pred | $`AUMC_{\infty,\text{pred}} = AUMC_{0-\text{last}} + \frac{C_{\text{last,pred}} T_{\text{last}}}{\lambda_z} + \frac{C_{\text{last,pred}}}{\lambda_z^2}`$ |  | aumc | AUMC start to inf, pred Clast extrap | pk.calc.aumc.inf.pred |
| aumcinf.pred.dn | $`AUMC_{\infty,\text{pred},dn} = \frac{AUMC_{\infty,\text{pred}}}{Dose}`$ |  | aumc_dosenorm | Dose-normalized aumcinf.pred | pk.calc.dn |
| aumcint.all | $`AUMC_{\text{int,all}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCall extrap) | pk.calc.aumcint.all |
| aumcint.all.dose | $`AUMC_{\text{int,all}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCall extrap) | pk.calc.aumcint.all |
| aumcint.inf.obs | $`AUMC_{\text{int,}\infty\text{,obs}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCinf,obs extrap) | pk.calc.aumcint.inf.obs |
| aumcint.inf.obs.dose | $`AUMC_{\text{int,}\infty\text{,obs}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCinf,obs extrap) | pk.calc.aumcint.inf.obs |
| aumcint.inf.pred | $`AUMC_{\text{int,}\infty\text{,pred}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCinf,pred extrap) | pk.calc.aumcint.inf.pred |
| aumcint.inf.pred.dose | $`AUMC_{\text{int,}\infty\text{,pred}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (AUMCinf,pred extrap) | pk.calc.aumcint.inf.pred |
| aumcint.last | $`AUMC_{\text{int,last}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (zero extrap) | pk.calc.aumcint.last |
| aumcint.last.dose | $`AUMC_{\text{int,last}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule with interpolation at interval boundaries | aumc | AUMC from T1 to T2 (zero extrap) | pk.calc.aumcint.last |
| aumcivall |  |  | aumc | AUMCall, IV back-extrap C0 | pk.calc.aumciv |
| aumcivall_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMCall IV (sparse PK only) | See the parameter name: aumcivall |
| aumcivall_se |  | With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule) | aumc | SE of AUMCall IV (sparse PK only) | See the parameter name: aumcivall |
| aumcivinf.obs |  |  | aumc | AUMCinf,obs, IV back-extrap C0 | pk.calc.aumciv |
| aumcivinf.obs_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMCinf,obs IV (sparse PK only) | See the parameter name: aumcivinf.obs |
| aumcivinf.obs_se |  | With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule), plus the extrapolation weight at tlast and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is “delta” | aumc | SE of AUMCinf,obs IV (sparse PK only) | See the parameter name: aumcivinf.obs |
| aumcivinf.pred |  |  | aumc | AUMCinf,pred, IV back-extrap C0 | pk.calc.aumciv |
| aumcivint.all |  |  | aumc | AUMCint,all, IV back-extrap C0 | pk.calc.aumciv.int |
| aumcivint.inf.obs |  |  | aumc | AUMCint,inf,obs, IV back-extrap C0 | pk.calc.aumciv.int |
| aumcivint.inf.pred |  |  | aumc | AUMCint,inf,pred, IV back-extrap C0 | pk.calc.aumciv.int |
| aumcivint.last |  |  | aumc | AUMCint,last, IV back-extrap C0 | pk.calc.aumciv.int |
| aumcivlast |  |  | aumc | AUMClast, IV back-extrap C0 | pk.calc.aumciv |
| aumcivlast_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMClast IV (sparse PK only) | See the parameter name: aumcivlast |
| aumcivlast_se |  | With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule) | aumc | SE of AUMClast IV (sparse PK only) | See the parameter name: aumcivlast |
| aumclast | $`AUMC_{\text{last}} = \sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})`$ | Trapezoidal rule (linear-up/log-down by default) | aumc | AUMC start to last conc above LOQ | pk.calc.aumc.last |
| aumclast_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for AUMClast (sparse PK only) | See the parameter name: aumclast |
| aumclast_se | $`SE(AUMC_{\text{last}}) = \sqrt{\sum_{i,j} w_i w_j \hat{\sigma}_{ij} / n}`$ | Variance from the weighted covariance of the moment curve across subjects | aumc | SE of AUMClast (sparse PK only) | See the parameter name: aumclast |
| aumclast.dn | $`AUMC_{\text{last},dn} = \frac{AUMC_{\text{last}}}{Dose}`$ |  | aumc_dosenorm | Dose-normalized aumclast | pk.calc.dn |
| c0 | $`C_0 = \text{if measured and above } C_1\text{, } C_{t=0}; \text{ else, } C_0 = C_1 \exp\left(-\frac{\ln(C_2) - \ln(C_1)}{t_2-t_1} (t_1 - t_{\text{dose}})\right)`$ | Methods are tried in order: c0_above_c1, logslope, c1, cmin, set0; the formula shows c0_above_c1 and logslope | conc | Initial conc after IV bolus | pk.calc.c0 |
| cav | $`C_{av,\text{last}} = \frac{AUC_{\text{last}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUClast) | pk.calc.cav |
| cav.all | $`C_{av,\text{all}} = \frac{AUC_{\text{all}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUCall) | pk.calc.cav |
| cav.dn | $`C_{av,\text{last},dn} = \frac{C_{av,\text{last}}}{Dose}`$ |  | conc_dosenorm | Dose-normalized cav.last | pk.calc.dn |
| cav.int.all | $`C_{av,\text{int},\text{all}} = \frac{AUC_{\text{int},\text{all}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUCint,all) | pk.calc.cav |
| cav.int.inf.obs | $`C_{av,\text{int},\infty,\text{obs}} = \frac{AUC_{\text{int},\infty,\text{obs}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUCint,inf,obs) | pk.calc.cav |
| cav.int.inf.pred | $`C_{av,\text{int},\infty,\text{pred}} = \frac{AUC_{\text{int},\infty,\text{pred}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUCint,inf,pred) | pk.calc.cav |
| cav.int.last | $`C_{av,\text{int},\text{last}} = \frac{AUC_{\text{int},\text{last}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUCint,last) | pk.calc.cav |
| cav.iv.all | $`C_{av,\text{iv},\text{all}} = \frac{AUC_{\text{iv},\text{all}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUCall) | pk.calc.cav |
| cav.iv.last | $`C_{av,\text{iv},\text{last}} = \frac{AUC_{\text{iv},\text{last}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUClast) | pk.calc.cav |
| cav.ivint.all | $`C_{av,\text{iv},\text{int},\text{all}} = \frac{AUC_{\text{iv},\text{int},\text{all}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUCint,all) | pk.calc.cav |
| cav.ivint.inf.obs | $`C_{av,\text{iv},\text{int},\infty,\text{obs}} = \frac{AUC_{\text{iv},\text{int},\infty,\text{obs}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUCint,inf,obs) | pk.calc.cav |
| cav.ivint.inf.pred | $`C_{av,\text{iv},\text{int},\infty,\text{pred}} = \frac{AUC_{\text{iv},\text{int},\infty,\text{pred}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUCint,inf,pred) | pk.calc.cav |
| cav.ivint.last | $`C_{av,\text{iv},\text{int},\text{last}} = \frac{AUC_{\text{iv},\text{int},\text{last}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (IV, AUCint,last) | pk.calc.cav |
| cav.last | $`C_{av,\text{last}} = \frac{AUC_{\text{last}}}{t_{\text{end}} - t_{\text{start}}}`$ |  | conc | Cav (AUClast) | pk.calc.cav |
| cav.last.dn | $`C_{av,\text{last},dn} = \frac{C_{av,\text{last}}}{Dose}`$ |  | conc_dosenorm | Dose-normalized cav.last | pk.calc.dn |
| ceoi | $`C_{\text{eoi}} = C(t = T_{\text{inf}})`$ |  | conc | Concentration at the end of infusion | pk.calc.ceoi |
| cl.all | $`CL_{\text{all}} = \frac{Dose}{AUC_{\text{all}}}`$ |  | clearance | CL (AUCall) | pk.calc.cl |
| cl.inf.obs | $`CL_{\infty,\text{obs}} = \frac{Dose}{AUC_{\infty,\text{obs}}}`$ |  | clearance | CL (AUCinf,obs) | pk.calc.cl |
| cl.inf.pred | $`CL_{\infty,\text{pred}} = \frac{Dose}{AUC_{\infty,\text{pred}}}`$ |  | clearance | CL (AUCinf,pred) | pk.calc.cl |
| cl.int.all | $`CL_{\text{int},\text{all}} = \frac{Dose}{AUC_{\text{int},\text{all}}}`$ |  | clearance | CL (AUCint,all) | pk.calc.cl |
| cl.int.inf.obs | $`CL_{\text{int},\infty,\text{obs}} = \frac{Dose}{AUC_{\text{int},\infty,\text{obs}}}`$ |  | clearance | CL (AUCint,inf,obs) | pk.calc.cl |
| cl.int.inf.pred | $`CL_{\text{int},\infty,\text{pred}} = \frac{Dose}{AUC_{\text{int},\infty,\text{pred}}}`$ |  | clearance | CL (AUCint,inf,pred) | pk.calc.cl |
| cl.int.last | $`CL_{\text{int},\text{last}} = \frac{Dose}{AUC_{\text{int},\text{last}}}`$ |  | clearance | CL (AUCint,last) | pk.calc.cl |
| cl.iv.all | $`CL_{\text{iv},\text{all}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{all}}}`$ |  | clearance | CL (IV, AUCall) | pk.calc.cl |
| cl.iv.inf.obs | $`CL_{\text{iv},\infty,\text{obs}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\infty,\text{obs}}}`$ |  | clearance | CL (IV, AUCinf,obs) | pk.calc.cl |
| cl.iv.inf.pred | $`CL_{\text{iv},\infty,\text{pred}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\infty,\text{pred}}}`$ |  | clearance | CL (IV, AUCinf,pred) | pk.calc.cl |
| cl.iv.last | $`CL_{\text{iv},\text{last}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{last}}}`$ |  | clearance | CL (IV, AUClast) | pk.calc.cl |
| cl.iv.obs | $`CL_{\text{iv},\infty,\text{obs}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\infty,\text{obs}}}`$ |  | clearance | CL (IV, AUCinf,obs) | pk.calc.cl |
| cl.iv.pred | $`CL_{\text{iv},\infty,\text{pred}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\infty,\text{pred}}}`$ |  | clearance | CL (IV, AUCinf,pred) | pk.calc.cl |
| cl.ivint.all | $`CL_{\text{iv},\text{int},\text{all}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{int},\text{all}}}`$ |  | clearance | CL (IV, AUCint,all) | pk.calc.cl |
| cl.ivint.inf.obs | $`CL_{\text{iv},\text{int},\infty,\text{obs}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{int},\infty,\text{obs}}}`$ |  | clearance | CL (IV, AUCint,inf,obs) | pk.calc.cl |
| cl.ivint.inf.pred | $`CL_{\text{iv},\text{int},\infty,\text{pred}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{int},\infty,\text{pred}}}`$ |  | clearance | CL (IV, AUCint,inf,pred) | pk.calc.cl |
| cl.ivint.last | $`CL_{\text{iv},\text{int},\text{last}} = \frac{Dose_{\text{iv}}}{AUC_{\text{iv},\text{int},\text{last}}}`$ |  | clearance | CL (IV, AUCint,last) | pk.calc.cl |
| cl.last | $`CL_{\text{last}} = \frac{Dose}{AUC_{\text{last}}}`$ |  | clearance | CL (AUClast) | pk.calc.cl |
| cl.obs | $`CL_{\infty,\text{obs}} = \frac{Dose}{AUC_{\infty,\text{obs}}}`$ |  | clearance | CL (AUCinf,obs) | pk.calc.cl |
| cl.pred | $`CL_{\infty,\text{pred}} = \frac{Dose}{AUC_{\infty,\text{pred}}}`$ |  | clearance | CL (AUCinf,pred) | pk.calc.cl |
| cl.sparse.last | $`CL_{\text{sparse},\text{last}} = \frac{Dose}{AUC_{\text{sparse},\text{last}}}`$ |  | clearance | CL (sparse, AUClast) | pk.calc.cl |
| clast.obs | $`C_{\text{last,obs}} = C_{i: t_i = T_{\text{last}}}`$ |  | conc | Last conc observed above LOQ | pk.calc.clast.obs |
| clast.obs.dn | $`C_{\text{last,obs},dn} = \frac{C_{\text{last,obs}}}{Dose}`$ |  | conc_dosenorm | Dose-normalized clast.obs | pk.calc.dn |
| clast.pred | $`C_{\text{last,pred}} = e^{\text{intercept} - \lambda_z \cdot t_{\text{last}}}`$ |  | conc | Predicted Clast from half-life | See the parameter name: half.life |
| clast.pred.dn | $`C_{\text{last,pred},dn} = \frac{C_{\text{last,pred}}}{Dose}`$ |  | conc_dosenorm | Dose-normalized clast.pred | pk.calc.dn |
| clr.all | $`CL_{R,\text{all}} = \frac{AE}{AUC_{\text{all}}}`$ |  | renal_clearance | Renal clearance, AUCall | pk.calc.clr |
| clr.inf.obs | $`CL_{R,\text{obs}} = \frac{AE}{AUC_{\infty,\text{obs}}}`$ |  | renal_clearance | Renal clearance, AUCinf,obs | pk.calc.clr |
| clr.inf.pred | $`CL_{R,\text{pred}} = \frac{AE}{AUC_{\infty,\text{pred}}}`$ |  | renal_clearance | Renal clearance, AUCinf,pred | pk.calc.clr |
| clr.int.all | $`CL_{R,\text{int,all}} = \frac{AE}{AUC_{\text{int,all}}}`$ |  | renal_clearance | Renal clearance, AUCint,all | pk.calc.clr |
| clr.int.inf.obs | $`CL_{R,\text{int,inf,obs}} = \frac{AE}{AUC_{\text{int,inf,obs}}}`$ |  | renal_clearance | Renal clearance, AUCint,inf,obs | pk.calc.clr |
| clr.int.inf.pred | $`CL_{R,\text{int,inf,pred}} = \frac{AE}{AUC_{\text{int,inf,pred}}}`$ |  | renal_clearance | Renal clearance, AUCint,inf,pred | pk.calc.clr |
| clr.int.last | $`CL_{R,\text{int,last}} = \frac{AE}{AUC_{\text{int,last}}}`$ |  | renal_clearance | Renal clearance, AUCint,last | pk.calc.clr |
| clr.last | $`CL_{R,\text{last}} = \frac{AE}{AUC_{\text{last}}}`$ |  | renal_clearance | Renal clearance, AUClast | pk.calc.clr |
| clr.obs | $`CL_{R,\text{obs}} = \frac{AE}{AUC_{\infty,\text{obs}}}`$ |  | renal_clearance | Renal clearance, AUCinf,obs | pk.calc.clr |
| clr.pred | $`CL_{R,\text{pred}} = \frac{AE}{AUC_{\infty,\text{pred}}}`$ |  | renal_clearance | Renal clearance, AUCinf,pred | pk.calc.clr |
| cmax | $`C_{\max} = \max_i C_i`$ |  | conc | Maximum observed concentration | pk.calc.cmax |
| cmax.dn | $`C_{\max,dn} = \frac{C_{\max}}{Dose}`$ |  | conc_dosenorm | Dose-normalized cmax | pk.calc.dn |
| cmin | $`C_{\min} = \min_i C_i`$ |  | conc | Minimum observed concentration | pk.calc.cmin |
| cmin.dn | $`C_{\min,dn} = \frac{C_{\min}}{Dose}`$ |  | conc_dosenorm | Dose-normalized cmin | pk.calc.dn |
| count_conc | $`n_{\text{conc}} = \sum_{i} \mathbf{1}(C_i \neq NA)`$ |  | count | Count of non-missing conc | pk.calc.count_conc |
| count_conc_measured | $`n_{\text{measured}} = \sum_{i} \mathbf{1}(C_i > 0)`$ |  | count | Count of measured, non-BLQ conc | pk.calc.count_conc_measured |
| count.conc | $`n_{\text{conc}} = \sum_{i} \mathbf{1}(C_i \neq NA)`$ |  | count | Count of non-missing conc | pk.calc.count_conc |
| count.conc.measured | $`n_{\text{measured}} = \sum_{i} \mathbf{1}(C_i > 0)`$ |  | count | Count of measured, non-BLQ conc | pk.calc.count_conc_measured |
| cstart | $`C_{\text{start}} = C(t_{\text{start}})`$ |  | conc | The predose concentration | pk.calc.cstart |
| ctrough | $`C_{\text{trough}} = C(t_{\text{end}})`$ |  | conc | Trough (end of interval) conc | pk.calc.ctrough |
| ctrough.dn | $`C_{\text{trough},dn} = \frac{C_{\text{trough}}}{Dose}`$ |  | conc_dosenorm | Dose-normalized ctrough | pk.calc.dn |
| deg.fluc | $`DF = 100 \cdot \frac{C_{\max} - C_{\min}}{C_{av}}`$ |  | % | Degree of fluctuation | pk.calc.deg.fluc |
| erint | $`ER_{T_1 \rightarrow T_2} = \frac{A_e}{T_2 - T_1}`$ | Amount recovered during the interval divided by the interval duration | amount_time | Excretion rate from T1 to T2 | pk.calc.erint |
| erlst | $`ER_{\text{last}} = \frac{C_l V_l}{d_l}`$ | The last collection with a nonzero excretion rate, ordered by collection midpoint | amount_time | Last measurable excretion rate | pk.calc.erlst |
| ermax | $`ER_{\max} = \max_i \left( \frac{C_i V_i}{d_i} \right)`$ |  | amount_time | Maximum excretion rate | pk.calc.ermax |
| ertlst | $`T_{\text{last,ER}} = t_{\text{mid},i: ER_i > 0, i = \max}`$ |  | time | Midpoint time of last excr rate | pk.calc.ertlst |
| ertmax | $`T_{\max,ER} = t_{\text{mid},i: ER_i = ER_{\max}}`$ |  | time | Midpoint time of max excr rate | pk.calc.ertmax |
| f.all | $`F_{\text{all}} = \frac{AUC_{\text{all},2} / Dose_2}{AUC_{\text{all},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCall) | pk.calc.f |
| f.inf.obs | $`F_{\infty,\text{obs}} = \frac{AUC_{\infty,\text{obs},2} / Dose_2}{AUC_{\infty,\text{obs},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCinf,obs) | pk.calc.f |
| f.inf.pred | $`F_{\infty,\text{pred}} = \frac{AUC_{\infty,\text{pred},2} / Dose_2}{AUC_{\infty,\text{pred},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCinf,pred) | pk.calc.f |
| f.int.all | $`F_{\text{int},\text{all}} = \frac{AUC_{\text{int},\text{all},2} / Dose_2}{AUC_{\text{int},\text{all},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,all) | pk.calc.f |
| f.int.inf.obs | $`F_{\text{int},\infty,\text{obs}} = \frac{AUC_{\text{int},\infty,\text{obs},2} / Dose_2}{AUC_{\text{int},\infty,\text{obs},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,inf,obs) | pk.calc.f |
| f.int.inf.pred | $`F_{\text{int},\infty,\text{pred}} = \frac{AUC_{\text{int},\infty,\text{pred},2} / Dose_2}{AUC_{\text{int},\infty,\text{pred},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,inf,pred) | pk.calc.f |
| f.int.last | $`F_{\text{int},\text{last}} = \frac{AUC_{\text{int},\text{last},2} / Dose_2}{AUC_{\text{int},\text{last},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,last) | pk.calc.f |
| f.int.obs | $`F_{\text{int},\infty,\text{obs}} = \frac{AUC_{\text{int},\infty,\text{obs},2} / Dose_2}{AUC_{\text{int},\infty,\text{obs},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,inf,obs) | pk.calc.f |
| f.int.pred | $`F_{\text{int},\infty,\text{pred}} = \frac{AUC_{\text{int},\infty,\text{pred},2} / Dose_2}{AUC_{\text{int},\infty,\text{pred},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCint,inf,pred) | pk.calc.f |
| f.last | $`F_{\text{last}} = \frac{AUC_{\text{last},2} / Dose_2}{AUC_{\text{last},1} / Dose_1}`$ |  | fraction | Bioavailability (AUClast) | pk.calc.f |
| f.obs | $`F_{\infty,\text{obs}} = \frac{AUC_{\infty,\text{obs},2} / Dose_2}{AUC_{\infty,\text{obs},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCinf,obs) | pk.calc.f |
| f.pred | $`F_{\infty,\text{pred}} = \frac{AUC_{\infty,\text{pred},2} / Dose_2}{AUC_{\infty,\text{pred},1} / Dose_1}`$ |  | fraction | Bioavailability (AUCinf,pred) | pk.calc.f |
| fe | $`f_e = \frac{AE}{Dose}`$ |  | amount_dose | Fraction of dose excreted | pk.calc.fe |
| half.life | $`t_{1/2} = \frac{\ln(2)}{\lambda_z}`$ |  | time | The (terminal) half-life | pk.calc.half.life |
| kel.all | $`k_{el,\text{all}} = \frac{1}{MRT_{\text{all}}}`$ |  | inverse_time | Kel (AUCall) | pk.calc.kel |
| kel.inf.obs | $`k_{el,\infty,\text{obs}} = \frac{1}{MRT_{\infty,\text{obs}}}`$ |  | inverse_time | Kel (AUCinf,obs) | pk.calc.kel |
| kel.inf.pred | $`k_{el,\infty,\text{pred}} = \frac{1}{MRT_{\infty,\text{pred}}}`$ |  | inverse_time | Kel (AUCinf,pred) | pk.calc.kel |
| kel.int.all | $`k_{el,\text{int},\text{all}} = \frac{1}{MRT_{\text{int},\text{all}}}`$ |  | inverse_time | Kel (AUCint,all) | pk.calc.kel |
| kel.int.inf.obs | $`k_{el,\text{int},\infty,\text{obs}} = \frac{1}{MRT_{\text{int},\infty,\text{obs}}}`$ |  | inverse_time | Kel (AUCint,inf,obs) | pk.calc.kel |
| kel.int.inf.pred | $`k_{el,\text{int},\infty,\text{pred}} = \frac{1}{MRT_{\text{int},\infty,\text{pred}}}`$ |  | inverse_time | Kel (AUCint,inf,pred) | pk.calc.kel |
| kel.int.last | $`k_{el,\text{int},\text{last}} = \frac{1}{MRT_{\text{int},\text{last}}}`$ |  | inverse_time | Kel (AUCint,last) | pk.calc.kel |
| kel.iv.all | $`k_{el,\text{iv},\text{all}} = \frac{1}{MRT_{\text{iv},\text{all}}}`$ |  | inverse_time | Kel (IV, AUCall) | pk.calc.kel |
| kel.iv.inf.obs | $`k_{el,\text{iv},\infty,\text{obs}} = \frac{1}{MRT_{\text{iv},\infty,\text{obs}}}`$ |  | inverse_time | Kel (IV, AUCinf,obs) | pk.calc.kel |
| kel.iv.inf.pred | $`k_{el,\text{iv},\infty,\text{pred}} = \frac{1}{MRT_{\text{iv},\infty,\text{pred}}}`$ |  | inverse_time | Kel (IV, AUCinf,pred) | pk.calc.kel |
| kel.iv.last | $`k_{el,\text{iv},\text{last}} = \frac{1}{MRT_{\text{iv},\text{last}}}`$ |  | inverse_time | Kel (IV, AUClast) | pk.calc.kel |
| kel.iv.obs | $`k_{el,\text{iv},\infty,\text{obs}} = \frac{1}{MRT_{\text{iv},\infty,\text{obs}}}`$ |  | inverse_time | Kel (IV, AUCinf,obs) | pk.calc.kel |
| kel.iv.pred | $`k_{el,\text{iv},\infty,\text{pred}} = \frac{1}{MRT_{\text{iv},\infty,\text{pred}}}`$ |  | inverse_time | Kel (IV, AUCinf,pred) | pk.calc.kel |
| kel.ivint.all | $`k_{el,\text{iv},\text{int},\text{all}} = \frac{1}{MRT_{\text{iv},\text{int},\text{all}}}`$ |  | inverse_time | Kel (IV, AUCint,all) | pk.calc.kel |
| kel.ivint.inf.obs | $`k_{el,\text{iv},\text{int},\infty,\text{obs}} = \frac{1}{MRT_{\text{iv},\text{int},\infty,\text{obs}}}`$ |  | inverse_time | Kel (IV, AUCint,inf,obs) | pk.calc.kel |
| kel.ivint.inf.pred | $`k_{el,\text{iv},\text{int},\infty,\text{pred}} = \frac{1}{MRT_{\text{iv},\text{int},\infty,\text{pred}}}`$ |  | inverse_time | Kel (IV, AUCint,inf,pred) | pk.calc.kel |
| kel.ivint.last | $`k_{el,\text{iv},\text{int},\text{last}} = \frac{1}{MRT_{\text{iv},\text{int},\text{last}}}`$ |  | inverse_time | Kel (IV, AUCint,last) | pk.calc.kel |
| kel.last | $`k_{el,\text{last}} = \frac{1}{MRT_{\text{last}}}`$ |  | inverse_time | Kel (AUClast) | pk.calc.kel |
| kel.obs | $`k_{el,\infty,\text{obs}} = \frac{1}{MRT_{\infty,\text{obs}}}`$ |  | inverse_time | Kel (AUCinf,obs) | pk.calc.kel |
| kel.pred | $`k_{el,\infty,\text{pred}} = \frac{1}{MRT_{\infty,\text{pred}}}`$ |  | inverse_time | Kel (AUCinf,pred) | pk.calc.kel |
| kel.sparse.last | $`k_{el,\text{sparse},\text{last}} = \frac{1}{MRT_{\text{sparse},\text{last}}}`$ |  | inverse_time | Kel (sparse, AUClast) | pk.calc.kel |
| lambda.z | $`\lambda_z = -\text{slope of } \log(C) \text{ vs } t`$ |  | inverse_time | Terminal elim rate (lambda.z) | See the parameter name: half.life |
| lambda.z.corrxy | $`r_{t,\log C} = \text{cor}(t_{\lambda_z}, \log C_{\lambda_z})`$ |  | unitless | Corr(time,log-conc) for lambda.z | See the parameter name: half.life |
| lambda.z.n.points | \$n\_{\lambda_z} = \left&#124; t\_{\lambda_z} \right&#124;\$ |  | count | Number of points used, lambda.z | See the parameter name: half.life |
| lambda.z.n.points_blq | \$n\_{\lambda_z,\text{BLQ}} = \left&#124; \\i \in \lambda_z : C_i \< \text{LLOQ}\_i\\ \right&#124;\$ | Count of left-censored (below-LLOQ) observations included in the Tobit half-life fit | count | BLQ points in Tobit lambda.z | See the parameter name: half.life |
| lambda.z.n.points.blq | \$n\_{\lambda_z,\text{BLQ}} = \left&#124; \\i \in \lambda_z : C_i \< \text{LLOQ}\_i\\ \right&#124;\$ | Count of left-censored (below-LLOQ) observations included in the Tobit half-life fit | count | BLQ points in Tobit lambda.z | See the parameter name: half.life |
| lambda.z.time.first | $`\lambda_z t_{\text{first}} = \min\left(t_{\lambda_z}\right)`$ |  | time | First time point for lambda.z | See the parameter name: half.life |
| lambda.z.time.last | $`\lambda_z t_{\text{last}} = \max\left(t_{\lambda_z}\right)`$ |  | time | Last time point for lambda.z | See the parameter name: half.life |
| mr.ae |  |  | unitless | Metabolite to parent ratio of ae | pk.calc.ratio |
| mr.aucabove.predose.all |  |  | unitless | Met/parent ratio of aucabove.predose.all | pk.calc.ratio |
| mr.aucabove.trough.all |  |  | unitless | Met/parent ratio of aucabove.trough.all | pk.calc.ratio |
| mr.aucall |  |  | unitless | Metabolite to parent ratio of AUCall | pk.calc.ratio |
| mr.aucinf.obs |  |  | unitless | Metabolite to parent ratio of AUCinf,obs | pk.calc.ratio |
| mr.aucinf.pred |  |  | unitless | Met/parent ratio of aucinf.pred | pk.calc.ratio |
| mr.aucint.all |  |  | unitless | Metabolite to parent ratio of aucint.all | pk.calc.ratio |
| mr.aucint.inf.obs |  |  | unitless | Met/parent ratio of aucint.inf.obs | pk.calc.ratio |
| mr.aucint.inf.pred |  |  | unitless | Met/parent ratio of aucint.inf.pred | pk.calc.ratio |
| mr.aucint.last |  |  | unitless | Met/parent ratio of aucint.last | pk.calc.ratio |
| mr.aucivall |  |  | unitless | Metabolite to parent ratio of aucivall | pk.calc.ratio |
| mr.aucivinf.obs |  |  | unitless | Met/parent ratio of aucivinf.obs | pk.calc.ratio |
| mr.aucivinf.pred |  |  | unitless | Met/parent ratio of aucivinf.pred | pk.calc.ratio |
| mr.aucivint.all |  |  | unitless | Met/parent ratio of aucivint.all | pk.calc.ratio |
| mr.aucivint.inf.obs |  |  | unitless | Met/parent ratio of aucivint.inf.obs | pk.calc.ratio |
| mr.aucivint.inf.pred |  |  | unitless | Met/parent ratio of aucivint.inf.pred | pk.calc.ratio |
| mr.aucivint.last |  |  | unitless | Met/parent ratio of aucivint.last | pk.calc.ratio |
| mr.aucivlast |  |  | unitless | Metabolite to parent ratio of aucivlast | pk.calc.ratio |
| mr.auclast |  |  | unitless | Metabolite to parent ratio of AUClast | pk.calc.ratio |
| mr.c0 |  |  | unitless | Metabolite to parent ratio of C0 | pk.calc.ratio |
| mr.cav.all |  |  | unitless | Metabolite to parent ratio of cav.all | pk.calc.ratio |
| mr.cav.int.all |  |  | unitless | Met/parent ratio of cav.int.all | pk.calc.ratio |
| mr.cav.int.inf.obs |  |  | unitless | Met/parent ratio of cav.int.inf.obs | pk.calc.ratio |
| mr.cav.int.inf.pred |  |  | unitless | Met/parent ratio of cav.int.inf.pred | pk.calc.ratio |
| mr.cav.int.last |  |  | unitless | Met/parent ratio of cav.int.last | pk.calc.ratio |
| mr.cav.iv.all |  |  | unitless | Metabolite to parent ratio of cav.iv.all | pk.calc.ratio |
| mr.cav.iv.last |  |  | unitless | Met/parent ratio of cav.iv.last | pk.calc.ratio |
| mr.cav.ivint.all |  |  | unitless | Met/parent ratio of cav.ivint.all | pk.calc.ratio |
| mr.cav.ivint.inf.obs |  |  | unitless | Met/parent ratio of cav.ivint.inf.obs | pk.calc.ratio |
| mr.cav.ivint.inf.pred |  |  | unitless | Met/parent ratio of cav.ivint.inf.pred | pk.calc.ratio |
| mr.cav.ivint.last |  |  | unitless | Met/parent ratio of cav.ivint.last | pk.calc.ratio |
| mr.cav.last |  |  | unitless | Metabolite to parent ratio of cav.last | pk.calc.ratio |
| mr.ceoi |  |  | unitless | Metabolite to parent ratio of Ceoi | pk.calc.ratio |
| mr.clast.obs |  |  | unitless | Metabolite to parent ratio of Clast | pk.calc.ratio |
| mr.cmax |  |  | unitless | Metabolite to parent ratio of Cmax | pk.calc.ratio |
| mr.cmin |  |  | unitless | Metabolite to parent ratio of Cmin | pk.calc.ratio |
| mr.cstart |  |  | unitless | Metabolite to parent ratio of Cstart | pk.calc.ratio |
| mr.ctrough |  |  | unitless | Metabolite to parent ratio of Ctrough | pk.calc.ratio |
| mrt.all | $`MRT_{\text{all}} = \frac{AUMC_{\text{all}}}{AUC_{\text{all}}}`$ |  | time | MRT (AUCall) | pk.calc.mrt |
| mrt.inf.obs | $`MRT_{\infty,\text{obs}} = \frac{AUMC_{\infty,\text{obs}}}{AUC_{\infty,\text{obs}}}`$ |  | time | MRT (AUCinf,obs) | pk.calc.mrt |
| mrt.inf.pred | $`MRT_{\infty,\text{pred}} = \frac{AUMC_{\infty,\text{pred}}}{AUC_{\infty,\text{pred}}}`$ |  | time | MRT (AUCinf,pred) | pk.calc.mrt |
| mrt.int.all | $`MRT_{\text{int},\text{all}} = \frac{AUMC_{\text{int},\text{all}}}{AUC_{\text{int},\text{all}}}`$ |  | time | MRT (AUCint,all) | pk.calc.mrt |
| mrt.int.inf.obs | $`MRT_{\text{int},\infty,\text{obs}} = \frac{AUMC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}}`$ |  | time | MRT (AUCint,inf,obs) | pk.calc.mrt |
| mrt.int.inf.pred | $`MRT_{\text{int},\infty,\text{pred}} = \frac{AUMC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}}`$ |  | time | MRT (AUCint,inf,pred) | pk.calc.mrt |
| mrt.int.last | $`MRT_{\text{int},\text{last}} = \frac{AUMC_{\text{int},\text{last}}}{AUC_{\text{int},\text{last}}}`$ |  | time | MRT (AUCint,last) | pk.calc.mrt |
| mrt.iv.all | $`MRT_{\text{iv},\text{all}} = \frac{AUMC_{\text{iv},\text{all}}}{AUC_{\text{iv},\text{all}}} - \text{MIT}`$ |  | time | MRT (IV, AUCall) | pk.calc.mrt.iv |
| mrt.iv.inf.obs | $`MRT_{\text{iv},\infty,\text{obs}} = \frac{AUMC_{\infty,\text{obs}}}{AUC_{\infty,\text{obs}}} - \text{MIT}`$ |  | time | MRT (IV, AUCinf,obs) | pk.calc.mrt.iv |
| mrt.iv.inf.pred | $`MRT_{\text{iv},\infty,\text{pred}} = \frac{AUMC_{\infty,\text{pred}}}{AUC_{\infty,\text{pred}}} - \text{MIT}`$ |  | time | MRT (IV, AUCinf,pred) | pk.calc.mrt.iv |
| mrt.iv.last | $`MRT_{\text{iv},\text{last}} = \frac{AUMC_{\text{last}}}{AUC_{\text{last}}} - \text{MIT}`$ |  | time | MRT (IV, AUClast) | pk.calc.mrt.iv |
| mrt.iv.obs | $`MRT_{\text{iv},\infty,\text{obs}} = \frac{AUMC_{\infty,\text{obs}}}{AUC_{\infty,\text{obs}}} - \text{MIT}`$ |  | time | MRT (IV, AUCinf,obs) | pk.calc.mrt.iv |
| mrt.iv.pred | $`MRT_{\text{iv},\infty,\text{pred}} = \frac{AUMC_{\infty,\text{pred}}}{AUC_{\infty,\text{pred}}} - \text{MIT}`$ |  | time | MRT (IV, AUCinf,pred) | pk.calc.mrt.iv |
| mrt.ivint.all | $`MRT_{\text{iv},\text{int},\text{all}} = \frac{AUMC_{\text{iv},\text{int},\text{all}}}{AUC_{\text{iv},\text{int},\text{all}}} - \text{MIT}`$ |  | time | MRT (IV, AUCint,all) | pk.calc.mrt.iv |
| mrt.ivint.inf.obs | $`MRT_{\text{iv},\text{int},\infty,\text{obs}} = \frac{AUMC_{\text{iv},\text{int},\infty,\text{obs}}}{AUC_{\text{iv},\text{int},\infty,\text{obs}}} - \text{MIT}`$ |  | time | MRT (IV, AUCint,inf,obs) | pk.calc.mrt.iv |
| mrt.ivint.inf.pred | $`MRT_{\text{iv},\text{int},\infty,\text{pred}} = \frac{AUMC_{\text{iv},\text{int},\infty,\text{pred}}}{AUC_{\text{iv},\text{int},\infty,\text{pred}}} - \text{MIT}`$ |  | time | MRT (IV, AUCint,inf,pred) | pk.calc.mrt.iv |
| mrt.ivint.last | $`MRT_{\text{iv},\text{int},\text{last}} = \frac{AUMC_{\text{iv},\text{int},\text{last}}}{AUC_{\text{iv},\text{int},\text{last}}} - \text{MIT}`$ |  | time | MRT (IV, AUCint,last) | pk.calc.mrt.iv |
| mrt.ivmd.inf.obs | $`MRT_{\text{iv},\text{md},\infty,\text{obs}} = \frac{AUMC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} + \tau \cdot \frac{AUC_{\infty,\text{obs}} - AUC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} - \text{MIT}`$ |  | time | MRT (IV, multi-dose, AUCinf,obs) | pk.calc.mrt.md.iv |
| mrt.ivmd.inf.pred | $`MRT_{\text{iv},\text{md},\infty,\text{pred}} = \frac{AUMC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} + \tau \cdot \frac{AUC_{\infty,\text{pred}} - AUC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} - \text{MIT}`$ |  | time | MRT (IV, multi-dose, AUCinf,pred) | pk.calc.mrt.md.iv |
| mrt.ivmd.obs | $`MRT_{\text{iv},\text{md},\infty,\text{obs}} = \frac{AUMC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} + \tau \cdot \frac{AUC_{\infty,\text{obs}} - AUC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} - \text{MIT}`$ |  | time | MRT (IV, multi-dose, AUCinf,obs) | pk.calc.mrt.md.iv |
| mrt.ivmd.pred | $`MRT_{\text{iv},\text{md},\infty,\text{pred}} = \frac{AUMC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} + \tau \cdot \frac{AUC_{\infty,\text{pred}} - AUC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} - \text{MIT}`$ |  | time | MRT (IV, multi-dose, AUCinf,pred) | pk.calc.mrt.md.iv |
| mrt.last | $`MRT_{\text{last}} = \frac{AUMC_{\text{last}}}{AUC_{\text{last}}}`$ |  | time | MRT (AUClast) | pk.calc.mrt |
| mrt.md.inf.obs | $`MRT_{\text{md},\infty,\text{obs}} = \frac{AUMC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} + \tau \cdot \frac{AUC_{\infty,\text{obs}} - AUC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}}`$ |  | time | MRT (multi-dose, AUCinf,obs) | pk.calc.mrt.md |
| mrt.md.inf.pred | $`MRT_{\text{md},\infty,\text{pred}} = \frac{AUMC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} + \tau \cdot \frac{AUC_{\infty,\text{pred}} - AUC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}}`$ |  | time | MRT (multi-dose, AUCinf,pred) | pk.calc.mrt.md |
| mrt.md.obs | $`MRT_{\text{md},\infty,\text{obs}} = \frac{AUMC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}} + \tau \cdot \frac{AUC_{\infty,\text{obs}} - AUC_{\text{int},\infty,\text{obs}}}{AUC_{\text{int},\infty,\text{obs}}}`$ |  | time | MRT (multi-dose, AUCinf,obs) | pk.calc.mrt.md |
| mrt.md.pred | $`MRT_{\text{md},\infty,\text{pred}} = \frac{AUMC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}} + \tau \cdot \frac{AUC_{\infty,\text{pred}} - AUC_{\text{int},\infty,\text{pred}}}{AUC_{\text{int},\infty,\text{pred}}}`$ |  | time | MRT (multi-dose, AUCinf,pred) | pk.calc.mrt.md |
| mrt.obs | $`MRT_{\infty,\text{obs}} = \frac{AUMC_{\infty,\text{obs}}}{AUC_{\infty,\text{obs}}}`$ |  | time | MRT (AUCinf,obs) | pk.calc.mrt |
| mrt.pred | $`MRT_{\infty,\text{pred}} = \frac{AUMC_{\infty,\text{pred}}}{AUC_{\infty,\text{pred}}}`$ |  | time | MRT (AUCinf,pred) | pk.calc.mrt |
| mrt.sparse.last | $`MRT_{\text{sparse},\text{last}} = \frac{AUMC_{\text{sparse},\text{last}}}{AUC_{\text{sparse},\text{last}}}`$ |  | time | MRT (sparse, AUClast) | pk.calc.mrt |
| ptr | $`PTR = \frac{C_{\max}}{C_{\text{trough}}}`$ |  | unitless | Peak-to-trough ratio | pk.calc.ptr |
| r.squared | $`r^2 = 1 - \frac{\sum_{i \in \lambda_z} (y_i - \hat{y}_i)^2}{\sum_{i \in \lambda_z} (y_i - \bar{y})^2}`$ | Regression of $`y = \log C`$ on time over the terminal points | unitless | R-squared of half-life fit | See the parameter name: half.life |
| ratio.ae |  |  | unitless | Ratio of Amount excreted to reference | pk.calc.ratio |
| ratio.aucabove.predose.all |  |  | unitless | Ratio of AUC above predose to reference | pk.calc.ratio |
| ratio.aucabove.trough.all |  |  | unitless | Ratio of AUC above trough to reference | pk.calc.ratio |
| ratio.aucall |  |  | unitless | Ratio of AUCall to reference | pk.calc.ratio |
| ratio.aucinf.obs |  |  | unitless | Ratio of AUCinf,obs to reference | pk.calc.ratio |
| ratio.aucinf.pred |  |  | unitless | Ratio of AUCinf,pred to reference | pk.calc.ratio |
| ratio.aucint.all |  |  | unitless | Ratio of AUCint,all to reference | pk.calc.ratio |
| ratio.aucint.inf.obs |  |  | unitless | Ratio of aucint.inf.obs to reference | pk.calc.ratio |
| ratio.aucint.inf.pred |  |  | unitless | Ratio of aucint.inf.pred to reference | pk.calc.ratio |
| ratio.aucint.last |  |  | unitless | Ratio of AUCint,last to reference | pk.calc.ratio |
| ratio.aucivall |  |  | unitless | Ratio of AUCall (IV dosing) to reference | pk.calc.ratio |
| ratio.aucivinf.obs |  |  | unitless | Ratio of aucivinf.obs to reference | pk.calc.ratio |
| ratio.aucivinf.pred |  |  | unitless | Ratio of aucivinf.pred to reference | pk.calc.ratio |
| ratio.aucivint.all |  |  | unitless | Ratio of aucivint.all to reference | pk.calc.ratio |
| ratio.aucivint.inf.obs |  |  | unitless | Ratio of aucivint.inf.obs to reference | pk.calc.ratio |
| ratio.aucivint.inf.pred |  |  | unitless | Ratio of aucivint.inf.pred to reference | pk.calc.ratio |
| ratio.aucivint.last |  |  | unitless | Ratio of aucivint.last to reference | pk.calc.ratio |
| ratio.aucivlast |  |  | unitless | Ratio of aucivlast to reference | pk.calc.ratio |
| ratio.auclast |  |  | unitless | Ratio of AUClast to reference | pk.calc.ratio |
| ratio.c0 |  |  | unitless | Ratio of C0 to reference | pk.calc.ratio |
| ratio.cav.all |  |  | unitless | Ratio of cav.all to reference | pk.calc.ratio |
| ratio.cav.int.all |  |  | unitless | Ratio of cav.int.all to reference | pk.calc.ratio |
| ratio.cav.int.inf.obs |  |  | unitless | Ratio of cav.int.inf.obs to reference | pk.calc.ratio |
| ratio.cav.int.inf.pred |  |  | unitless | Ratio of cav.int.inf.pred to reference | pk.calc.ratio |
| ratio.cav.int.last |  |  | unitless | Ratio of cav.int.last to reference | pk.calc.ratio |
| ratio.cav.iv.all |  |  | unitless | Ratio of cav.iv.all to reference | pk.calc.ratio |
| ratio.cav.iv.last |  |  | unitless | Ratio of cav.iv.last to reference | pk.calc.ratio |
| ratio.cav.ivint.all |  |  | unitless | Ratio of cav.ivint.all to reference | pk.calc.ratio |
| ratio.cav.ivint.inf.obs |  |  | unitless | Ratio of cav.ivint.inf.obs to reference | pk.calc.ratio |
| ratio.cav.ivint.inf.pred |  |  | unitless | Ratio of cav.ivint.inf.pred to reference | pk.calc.ratio |
| ratio.cav.ivint.last |  |  | unitless | Ratio of cav.ivint.last to reference | pk.calc.ratio |
| ratio.cav.last |  |  | unitless | Ratio of cav.last to reference | pk.calc.ratio |
| ratio.ceoi |  |  | unitless | Ratio of Ceoi to reference | pk.calc.ratio |
| ratio.clast.obs |  |  | unitless | Ratio of Clast to reference | pk.calc.ratio |
| ratio.cmax |  |  | unitless | Ratio of Cmax to reference | pk.calc.ratio |
| ratio.cmin |  |  | unitless | Ratio of Cmin to reference | pk.calc.ratio |
| ratio.cstart |  |  | unitless | Ratio of Cstart to reference | pk.calc.ratio |
| ratio.ctrough |  |  | unitless | Ratio of Ctrough to reference | pk.calc.ratio |
| span.ratio | $`\text{span ratio} = \frac{t_{\lambda_z,\text{last}} - t_{\lambda_z,\text{first}}}{t_{1/2}}`$ | For hl_method = “tobit”, the time span uses only the above-LLOQ observations in the fit | unitless | Ratio of lambda.z time span to half-life | See the parameter name: half.life |
| sparse_auc_df | $`df = \frac{\left(tr(M\Omega)\right)^2}{tr\left(\left(M\Omega\right)^2\right)}`$ | Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6) | count | DF for sparse AUC to last conc above LOQ | See the parameter name: sparse_auclast |
| sparse_auc_se | $`SE(AUC_{\text{sparse}}) = \sqrt{\sum_{i,j} w_i w_j \hat{\sigma}_{ij} / n}`$ | Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001) | auc | SE of sparse AUC to last conc above LOQ | See the parameter name: sparse_auclast |
| sparse_auclast | $`AUC_{\text{sparse}} = \sum_k \frac{\bar{C}_k + \bar{C}_{k+1}}{2} \Delta t_k`$ | Linear trapezoidal using population mean concentrations | auc | Sparse AUC to last conc above LOQ | pk.calc.sparse_auclast |
| sparse_aumc_df |  |  | count | DF for sparse AUMClast | See the parameter name: sparse_aumclast |
| sparse_aumc_se |  |  | aumc | SE of sparse AUMC to last conc above LOQ | See the parameter name: sparse_aumclast |
| sparse_aumclast |  |  | aumc | Sparse AUMC to last conc above LOQ | pk.calc.sparse_aumclast |
| swing | $`Swing = 100 \cdot \frac{C_{\max} - C_{\min}}{C_{\min}}`$ |  | % | Swing relative to Cmin | pk.calc.swing |
| tfirst | $`T_{\text{first}} = t_{i: C_i > 0, i = \min}`$ |  | time | Time of first conc above LOQ | pk.calc.tfirst |
| thalf.eff.all | $`t_{1/2,\text{eff},\text{all}} = \ln(2) \cdot MRT_{\text{all}}`$ |  | time | Effective HL (AUCall) | pk.calc.thalf.eff |
| thalf.eff.inf.obs | $`t_{1/2,\text{eff},\infty,\text{obs}} = \ln(2) \cdot MRT_{\infty,\text{obs}}`$ |  | time | Effective HL (AUCinf,obs) | pk.calc.thalf.eff |
| thalf.eff.inf.pred | $`t_{1/2,\text{eff},\infty,\text{pred}} = \ln(2) \cdot MRT_{\infty,\text{pred}}`$ |  | time | Effective HL (AUCinf,pred) | pk.calc.thalf.eff |
| thalf.eff.int.all | $`t_{1/2,\text{eff},\text{int},\text{all}} = \ln(2) \cdot MRT_{\text{int},\text{all}}`$ |  | time | Effective HL (AUCint,all) | pk.calc.thalf.eff |
| thalf.eff.int.inf.obs | $`t_{1/2,\text{eff},\text{int},\infty,\text{obs}} = \ln(2) \cdot MRT_{\text{int},\infty,\text{obs}}`$ |  | time | Effective HL (AUCint,inf,obs) | pk.calc.thalf.eff |
| thalf.eff.int.inf.pred | $`t_{1/2,\text{eff},\text{int},\infty,\text{pred}} = \ln(2) \cdot MRT_{\text{int},\infty,\text{pred}}`$ |  | time | Effective HL (AUCint,inf,pred) | pk.calc.thalf.eff |
| thalf.eff.int.last | $`t_{1/2,\text{eff},\text{int},\text{last}} = \ln(2) \cdot MRT_{\text{int},\text{last}}`$ |  | time | Effective HL (AUCint,last) | pk.calc.thalf.eff |
| thalf.eff.iv.all | $`t_{1/2,\text{eff},\text{iv},\text{all}} = \ln(2) \cdot MRT_{\text{iv},\text{all}}`$ |  | time | Effective HL (IV, AUCall) | pk.calc.thalf.eff |
| thalf.eff.iv.inf.obs | $`t_{1/2,\text{eff},\text{iv},\infty,\text{obs}} = \ln(2) \cdot MRT_{\text{iv},\infty,\text{obs}}`$ |  | time | Effective HL (IV, AUCinf,obs) | pk.calc.thalf.eff |
| thalf.eff.iv.inf.pred | $`t_{1/2,\text{eff},\text{iv},\infty,\text{pred}} = \ln(2) \cdot MRT_{\text{iv},\infty,\text{pred}}`$ |  | time | Effective HL (IV, AUCinf,pred) | pk.calc.thalf.eff |
| thalf.eff.iv.last | $`t_{1/2,\text{eff},\text{iv},\text{last}} = \ln(2) \cdot MRT_{\text{iv},\text{last}}`$ |  | time | Effective HL (IV, AUClast) | pk.calc.thalf.eff |
| thalf.eff.iv.obs | $`t_{1/2,\text{eff},\text{iv},\infty,\text{obs}} = \ln(2) \cdot MRT_{\text{iv},\infty,\text{obs}}`$ |  | time | Effective HL (IV, AUCinf,obs) | pk.calc.thalf.eff |
| thalf.eff.iv.pred | $`t_{1/2,\text{eff},\text{iv},\infty,\text{pred}} = \ln(2) \cdot MRT_{\text{iv},\infty,\text{pred}}`$ |  | time | Effective HL (IV, AUCinf,pred) | pk.calc.thalf.eff |
| thalf.eff.ivint.all | $`t_{1/2,\text{eff},\text{iv},\text{int},\text{all}} = \ln(2) \cdot MRT_{\text{iv},\text{int},\text{all}}`$ |  | time | Effective HL (IV, AUCint,all) | pk.calc.thalf.eff |
| thalf.eff.ivint.inf.obs | $`t_{1/2,\text{eff},\text{iv},\text{int},\infty,\text{obs}} = \ln(2) \cdot MRT_{\text{iv},\text{int},\infty,\text{obs}}`$ |  | time | Effective HL (IV, AUCint,inf,obs) | pk.calc.thalf.eff |
| thalf.eff.ivint.inf.pred | $`t_{1/2,\text{eff},\text{iv},\text{int},\infty,\text{pred}} = \ln(2) \cdot MRT_{\text{iv},\text{int},\infty,\text{pred}}`$ |  | time | Effective HL (IV, AUCint,inf,pred) | pk.calc.thalf.eff |
| thalf.eff.ivint.last | $`t_{1/2,\text{eff},\text{iv},\text{int},\text{last}} = \ln(2) \cdot MRT_{\text{iv},\text{int},\text{last}}`$ |  | time | Effective HL (IV, AUCint,last) | pk.calc.thalf.eff |
| thalf.eff.last | $`t_{1/2,\text{eff},\text{last}} = \ln(2) \cdot MRT_{\text{last}}`$ |  | time | Effective HL (AUClast) | pk.calc.thalf.eff |
| thalf.eff.obs | $`t_{1/2,\text{eff},\infty,\text{obs}} = \ln(2) \cdot MRT_{\infty,\text{obs}}`$ |  | time | Effective HL (AUCinf,obs) | pk.calc.thalf.eff |
| thalf.eff.pred | $`t_{1/2,\text{eff},\infty,\text{pred}} = \ln(2) \cdot MRT_{\infty,\text{pred}}`$ |  | time | Effective HL (AUCinf,pred) | pk.calc.thalf.eff |
| time_above | $`T_{\text{above}} = \sum \Delta t_{i: C_i \geq C_{\text{ref}}}`$ | Crossing times interpolated using the AUC method (linear or log-linear) | time | Time above a given concentration | pk.calc.time_above |
| time.above | $`T_{\text{above}} = \sum \Delta t_{i: C_i \geq C_{\text{ref}}}`$ | Crossing times interpolated using the AUC method (linear or log-linear) | time | Time above a given concentration | pk.calc.time_above |
| tlag | $`T_{\text{lag}} = t_{i: C_{i+1} > C_i, i = \min}`$ |  | time | Lag time | pk.calc.tlag |
| tlast | $`T_{\text{last}} = t_{i: C_i > 0, i = \max}`$ |  | time | Time of last conc above LOQ | pk.calc.tlast |
| tmax | $`T_{\max} = t_{i: C_i = C_{\max}}`$ |  | time | Time of maximum observed conc | pk.calc.tmax |
| tmin |  |  | time | Time of minimum observed conc | pk.calc.tmin |
| tobit_residual | $`\hat{\sigma}_{\text{Tobit}}`$ | Maximum-likelihood residual standard deviation of $`\log C`$ vs time from the censored Tobit regression | unitless | Tobit fit residual SD, log-conc | See the parameter name: half.life |
| tobit.residual | $`\hat{\sigma}_{\text{Tobit}}`$ | Maximum-likelihood residual standard deviation of $`\log C`$ vs time from the censored Tobit regression | unitless | Tobit fit residual SD, log-conc | See the parameter name: half.life |
| totdose | $`Dose_{\text{total}} = \sum_i Dose_i`$ |  | dose | Total dose given in interval | pk.calc.totdose |
| volpk | $`V_{\text{urine}} = \sum_i V_i`$ |  | collected_volume | Sum of urine volumes for interval | pk.calc.volpk |
| vss.all | $`V_{ss,\text{all}} = CL_{\text{all}} \cdot MRT_{\text{all}}`$ |  | volume | Vss (AUCall) | pk.calc.vss |
| vss.inf.obs | $`V_{ss,\infty,\text{obs}} = CL_{\infty,\text{obs}} \cdot MRT_{\infty,\text{obs}}`$ |  | volume | Vss (AUCinf,obs) | pk.calc.vss |
| vss.inf.pred | $`V_{ss,\infty,\text{pred}} = CL_{\infty,\text{pred}} \cdot MRT_{\infty,\text{pred}}`$ |  | volume | Vss (AUCinf,pred) | pk.calc.vss |
| vss.int.all | $`V_{ss,\text{int},\text{all}} = CL_{\text{int},\text{all}} \cdot MRT_{\text{int},\text{all}}`$ |  | volume | Vss (AUCint,all) | pk.calc.vss |
| vss.int.inf.obs | $`V_{ss,\text{int},\infty,\text{obs}} = CL_{\text{int},\infty,\text{obs}} \cdot MRT_{\text{int},\infty,\text{obs}}`$ |  | volume | Vss (AUCint,inf,obs) | pk.calc.vss |
| vss.int.inf.pred | $`V_{ss,\text{int},\infty,\text{pred}} = CL_{\text{int},\infty,\text{pred}} \cdot MRT_{\text{int},\infty,\text{pred}}`$ |  | volume | Vss (AUCint,inf,pred) | pk.calc.vss |
| vss.int.last | $`V_{ss,\text{int},\text{last}} = CL_{\text{int},\text{last}} \cdot MRT_{\text{int},\text{last}}`$ |  | volume | Vss (AUCint,last) | pk.calc.vss |
| vss.iv.all | $`V_{ss,\text{iv},\text{all}} = CL_{\text{iv},\text{all}} \cdot MRT_{\text{iv},\text{all}}`$ |  | volume | Vss (IV, AUCall) | pk.calc.vss |
| vss.iv.inf.obs | $`V_{ss,\text{iv},\infty,\text{obs}} = CL_{\infty,\text{obs}} \cdot MRT_{\text{iv},\infty,\text{obs}}`$ |  | volume | Vss (IV, AUCinf,obs) | pk.calc.vss |
| vss.iv.inf.pred | $`V_{ss,\text{iv},\infty,\text{pred}} = CL_{\infty,\text{pred}} \cdot MRT_{\text{iv},\infty,\text{pred}}`$ |  | volume | Vss (IV, AUCinf,pred) | pk.calc.vss |
| vss.iv.last | $`V_{ss,\text{iv},\text{last}} = CL_{\text{last}} \cdot MRT_{\text{iv},\text{last}}`$ |  | volume | Vss (IV, AUClast) | pk.calc.vss |
| vss.iv.obs | $`V_{ss,\text{iv},\infty,\text{obs}} = CL_{\infty,\text{obs}} \cdot MRT_{\text{iv},\infty,\text{obs}}`$ |  | volume | Vss (IV, AUCinf,obs) | pk.calc.vss |
| vss.iv.pred | $`V_{ss,\text{iv},\infty,\text{pred}} = CL_{\infty,\text{pred}} \cdot MRT_{\text{iv},\infty,\text{pred}}`$ |  | volume | Vss (IV, AUCinf,pred) | pk.calc.vss |
| vss.ivint.all | $`V_{ss,\text{iv},\text{int},\text{all}} = CL_{\text{iv},\text{int},\text{all}} \cdot MRT_{\text{iv},\text{int},\text{all}}`$ |  | volume | Vss (IV, AUCint,all) | pk.calc.vss |
| vss.ivint.inf.obs | $`V_{ss,\text{iv},\text{int},\infty,\text{obs}} = CL_{\text{iv},\text{int},\infty,\text{obs}} \cdot MRT_{\text{iv},\text{int},\infty,\text{obs}}`$ |  | volume | Vss (IV, AUCint,inf,obs) | pk.calc.vss |
| vss.ivint.inf.pred | $`V_{ss,\text{iv},\text{int},\infty,\text{pred}} = CL_{\text{iv},\text{int},\infty,\text{pred}} \cdot MRT_{\text{iv},\text{int},\infty,\text{pred}}`$ |  | volume | Vss (IV, AUCint,inf,pred) | pk.calc.vss |
| vss.ivint.last | $`V_{ss,\text{iv},\text{int},\text{last}} = CL_{\text{iv},\text{int},\text{last}} \cdot MRT_{\text{iv},\text{int},\text{last}}`$ |  | volume | Vss (IV, AUCint,last) | pk.calc.vss |
| vss.ivmd.inf.obs | $`V_{ss,\text{iv},\text{md},\infty,\text{obs}} = CL_{\text{int},\infty,\text{obs}} \cdot MRT_{\text{iv},\text{md},\infty,\text{obs}}`$ |  | volume | Vss (IV, multi-dose, AUCinf,obs) | pk.calc.vss |
| vss.ivmd.inf.pred | $`V_{ss,\text{iv},\text{md},\infty,\text{pred}} = CL_{\text{int},\infty,\text{pred}} \cdot MRT_{\text{iv},\text{md},\infty,\text{pred}}`$ |  | volume | Vss (IV, multi-dose, AUCinf,pred) | pk.calc.vss |
| vss.ivmd.obs | $`V_{ss,\text{iv},\text{md},\infty,\text{obs}} = CL_{\text{int},\infty,\text{obs}} \cdot MRT_{\text{iv},\text{md},\infty,\text{obs}}`$ |  | volume | Vss (IV, multi-dose, AUCinf,obs) | pk.calc.vss |
| vss.ivmd.pred | $`V_{ss,\text{iv},\text{md},\infty,\text{pred}} = CL_{\text{int},\infty,\text{pred}} \cdot MRT_{\text{iv},\text{md},\infty,\text{pred}}`$ |  | volume | Vss (IV, multi-dose, AUCinf,pred) | pk.calc.vss |
| vss.last | $`V_{ss,\text{last}} = CL_{\text{last}} \cdot MRT_{\text{last}}`$ |  | volume | Vss (AUClast) | pk.calc.vss |
| vss.md.inf.obs | $`V_{ss,\text{md},\infty,\text{obs}} = CL_{\text{int},\infty,\text{obs}} \cdot MRT_{\text{md},\infty,\text{obs}}`$ |  | volume | Vss (multi-dose, AUCinf,obs) | pk.calc.vss |
| vss.md.inf.pred | $`V_{ss,\text{md},\infty,\text{pred}} = CL_{\text{int},\infty,\text{pred}} \cdot MRT_{\text{md},\infty,\text{pred}}`$ |  | volume | Vss (multi-dose, AUCinf,pred) | pk.calc.vss |
| vss.md.obs | $`V_{ss,\text{md},\infty,\text{obs}} = CL_{\text{int},\infty,\text{obs}} \cdot MRT_{\text{md},\infty,\text{obs}}`$ |  | volume | Vss (multi-dose, AUCinf,obs) | pk.calc.vss |
| vss.md.pred | $`V_{ss,\text{md},\infty,\text{pred}} = CL_{\text{int},\infty,\text{pred}} \cdot MRT_{\text{md},\infty,\text{pred}}`$ |  | volume | Vss (multi-dose, AUCinf,pred) | pk.calc.vss |
| vss.obs | $`V_{ss,\infty,\text{obs}} = CL_{\infty,\text{obs}} \cdot MRT_{\infty,\text{obs}}`$ |  | volume | Vss (AUCinf,obs) | pk.calc.vss |
| vss.pred | $`V_{ss,\infty,\text{pred}} = CL_{\infty,\text{pred}} \cdot MRT_{\infty,\text{pred}}`$ |  | volume | Vss (AUCinf,pred) | pk.calc.vss |
| vss.sparse.last | $`V_{ss,\text{sparse},\text{last}} = CL_{\text{sparse},\text{last}} \cdot MRT_{\text{sparse},\text{last}}`$ |  | volume | Vss (sparse, AUClast) | pk.calc.vss |
| vz.all | $`V_{z,\text{all}} = \frac{CL_{\text{all}}}{\lambda_z}`$ |  | volume | Vz (AUCall) | pk.calc.vz |
| vz.inf.obs | $`V_{z,\infty,\text{obs}} = \frac{CL_{\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (AUCinf,obs) | pk.calc.vz |
| vz.inf.pred | $`V_{z,\infty,\text{pred}} = \frac{CL_{\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (AUCinf,pred) | pk.calc.vz |
| vz.int.all | $`V_{z,\text{int},\text{all}} = \frac{CL_{\text{int},\text{all}}}{\lambda_z}`$ |  | volume | Vz (AUCint,all) | pk.calc.vz |
| vz.int.inf.obs | $`V_{z,\text{int},\infty,\text{obs}} = \frac{CL_{\text{int},\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (AUCint,inf,obs) | pk.calc.vz |
| vz.int.inf.pred | $`V_{z,\text{int},\infty,\text{pred}} = \frac{CL_{\text{int},\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (AUCint,inf,pred) | pk.calc.vz |
| vz.int.last | $`V_{z,\text{int},\text{last}} = \frac{CL_{\text{int},\text{last}}}{\lambda_z}`$ |  | volume | Vz (AUCint,last) | pk.calc.vz |
| vz.iv.all | $`V_{z,\text{iv},\text{all}} = \frac{CL_{\text{iv},\text{all}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCall) | pk.calc.vz |
| vz.iv.inf.obs | $`V_{z,\text{iv},\infty,\text{obs}} = \frac{CL_{\text{iv},\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCinf,obs) | pk.calc.vz |
| vz.iv.inf.pred | $`V_{z,\text{iv},\infty,\text{pred}} = \frac{CL_{\text{iv},\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCinf,pred) | pk.calc.vz |
| vz.iv.last | $`V_{z,\text{iv},\text{last}} = \frac{CL_{\text{iv},\text{last}}}{\lambda_z}`$ |  | volume | Vz (IV, AUClast) | pk.calc.vz |
| vz.iv.obs | $`V_{z,\text{iv},\infty,\text{obs}} = \frac{CL_{\text{iv},\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCinf,obs) | pk.calc.vz |
| vz.iv.pred | $`V_{z,\text{iv},\infty,\text{pred}} = \frac{CL_{\text{iv},\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCinf,pred) | pk.calc.vz |
| vz.ivint.all | $`V_{z,\text{iv},\text{int},\text{all}} = \frac{CL_{\text{iv},\text{int},\text{all}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCint,all) | pk.calc.vz |
| vz.ivint.inf.obs | $`V_{z,\text{iv},\text{int},\infty,\text{obs}} = \frac{CL_{\text{iv},\text{int},\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCint,inf,obs) | pk.calc.vz |
| vz.ivint.inf.pred | $`V_{z,\text{iv},\text{int},\infty,\text{pred}} = \frac{CL_{\text{iv},\text{int},\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCint,inf,pred) | pk.calc.vz |
| vz.ivint.last | $`V_{z,\text{iv},\text{int},\text{last}} = \frac{CL_{\text{iv},\text{int},\text{last}}}{\lambda_z}`$ |  | volume | Vz (IV, AUCint,last) | pk.calc.vz |
| vz.last | $`V_{z,\text{last}} = \frac{CL_{\text{last}}}{\lambda_z}`$ |  | volume | Vz (AUClast) | pk.calc.vz |
| vz.obs | $`V_{z,\infty,\text{obs}} = \frac{CL_{\infty,\text{obs}}}{\lambda_z}`$ |  | volume | Vz (AUCinf,obs) | pk.calc.vz |
| vz.pred | $`V_{z,\infty,\text{pred}} = \frac{CL_{\infty,\text{pred}}}{\lambda_z}`$ |  | volume | Vz (AUCinf,pred) | pk.calc.vz |
| vz.sparse.last | $`V_{z,\text{sparse},\text{last}} = \frac{CL_{\text{sparse},\text{last}}}{\lambda_z}`$ |  | volume | Vz (sparse, AUClast) | pk.calc.vz |
