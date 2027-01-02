# Noncompartmental evaluation of time to steady-state

Time to steady-state (TSS) can be estimated with PKNCA using either a
monoexponential increase toward an asymptote or by stepwise tests of the
slope of a linear regression. According to Maganti (2008), the
monoexponential method is preferred.

TSS can be estimated using either method using the
[`pk.tss()`](https://humanpred.github.io/pknca/reference/pk.tss.md)
function in PKNCA.

## Example

### Data setup

Illustrating time to steady-state, the example from the [superposition
vignette](https://humanpred.github.io/pknca/articles/v20-superposition.md)
will be used.

``` r

library(PKNCA)
theoph_corrected <- as.data.frame(datasets::Theoph)
theoph_corrected$conc[theoph_corrected$Time == 0] <- 0
conc_obj <- PKNCAconc(theoph_corrected, conc~Time|Subject)
steady_state <- superposition(conc_obj, dose.times = seq(0, 168 - 12, by=12), tau=168, n.tau=1)
# Add some noise to the data so that it seems more reasonable
steady_state_noise <- steady_state
steady_state_noise$conc <-
  withr::with_seed(
    seed = 5,
    steady_state_noise$conc*exp(rnorm(nrow(steady_state_noise), mean = 0, sd = 0.1))
  )
```

Examine the data graphically.

``` r

library(ggplot2)
ggplot(steady_state_noise, aes(x=time, y=conc, group=Subject)) + geom_line()
```

![](v22-time-to-steady-state_files/figure-html/superposition-fig-1.png)

### Estimate time to steady state

#### Monoexponential

The below code estimates four different types of monoexponential time to
steady-state:

1.  tss.monoexponential.population: The population estimate of TSS using
    a nonlinear mixed effects model (one value for all subjects, or one
    value per treatment when `treatment` is given and the selected model
    fits TSS by treatment)
2.  tss.monoexponential.popind: The individual estimate from a nonlinear
    mixed effects model (one value per subject)
3.  tss.monoexponential.individual: The individual estimate using a gnls
    model to estimate each subject separately (one value per subject)
4.  tss.monoexponential.single: The estimate of TSS from one gnls model
    fit to the troughs of all subjects (of each treatment, when a
    treatment is given)

``` r

tss_mono <-
  pk.tss.monoexponential(
    conc = steady_state_noise$conc,
    time = steady_state_noise$time,
    subject = steady_state_noise$Subject,
    time.dosing = seq(0, 168 - 12, by=12)
  )
#> Warning: The selected population model for monoexponential Tss (Fixed effects
#> of Single Ctrough.ss and Single value for Tss; random effects of Ctrough.ss and
#> Tss) gave warnings while fitting: Iteration 1, LME step: nlminb() did not
#> converge (code = 1). Do increase 'msMaxIter'!; Iteration 2, LME step: nlminb()
#> did not converge (code = 1). Do increase 'msMaxIter'!
tss_mono
#>    subject tss.monoexponential.population tss.monoexponential.popind
#> 1        1                       26.41711                   36.94252
#> 2       10                       26.41711                   31.95567
#> 3       11                       26.41711                   22.79716
#> 4       12                       26.41711                   26.59872
#> 5        2                       26.41711                   23.53953
#> 6        3                       26.41711                   24.72262
#> 7        4                       26.41711                   25.73825
#> 8        5                       26.41711                   26.93415
#> 9        6                       26.41711                   23.21922
#> 10       7                       26.41711                   25.39770
#> 11       8                       26.41711                   24.54252
#> 12       9                       26.41711                   24.61726
#>    tss.monoexponential.individual tss.monoexponential.single
#> 1                        40.65290                   27.87592
#> 2                        24.72591                   27.87592
#> 3                        20.18663                   27.87592
#> 4                        22.58610                   27.87592
#> 5                        25.45251                   27.87592
#> 6                        29.97015                   27.87592
#> 7                        21.60401                   27.87592
#> 8                        25.04023                   27.87592
#> 9                        23.53884                   27.87592
#> 10                       31.37369                   27.87592
#> 11                       32.02870                   27.87592
#> 12                       26.01334                   27.87592
```

The population estimate comes from the candidate model with the lowest
AIC. Its warning above (from nlme, while fitting) is given because it is
the selected model’s; the warnings of the other candidates are not
given, because they do not bear on the estimate.

The fraction of steady-state required for time to steady-state can be
changed with the `tss.fraction` argument (see
[`?pk.tss.monoexponential`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md)).

#### How each estimate came about

The result has an `"estimates"` attribute with one row per estimate. Its
`status` says whether steady state was estimated within the data
(`"estimated"`), is later than the last trough (`"not_reached"`), or
could not be estimated (`"fit_failed"`, `"insufficient_data"`, or
`"no_random_effect"`); `fit_warning` holds the warnings of the fit that
gave the estimate; and `lower` and `upper` are the confidence interval,
where one can be defended (see
[`?pk.tss.monoexponential`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md)).
`message` says why there is no interval.

``` r

estimates_mono <- attr(tss_mono, "estimates")
estimates_mono[
  estimates_mono$output %in% c("population", "single") | estimates_mono$subject %in% "1",
  c("output", "subject", "estimate", "lower", "upper", "status")
]
#>        output subject estimate    lower    upper    status
#> 1  population    <NA> 26.41711 22.16025 30.67397 estimated
#> 12     popind       1 36.94252       NA       NA estimated
#> 14     single    <NA> 27.87592       NA       NA estimated
#> 25 individual       1 40.65290 24.22773 57.07807 estimated
```

Read the attribute from the result of the call: some later operations
drop it (such as [`merge()`](https://rdrr.io/r/base/merge.html)), and
others keep it unchanged (such as selecting rows or dplyr verbs), so it
may no longer match the rows of the result.

#### Stepwise Linear

The stepwise linear method tests if the slope of the predose
concentrations over time is statistically significant, beginning with a
window that includes all of the dosing time points. The start of the
window then moves forward in time, dropping the earliest remaining time
point at each step, and every window extends to the last measurement.
The time to steady-state is the start of the first (earliest) window
whose slope is no longer statistically significant. It has bias in that
more individuals will move the time to steady-state to a late time
point.

The slope test uses a t interval on the residual degrees of freedom
([`lm()`](https://rdrr.io/r/stats/lm.html) and
[`confint()`](https://rdrr.io/r/stats/confint.html) without `subject`;
[`nlme::intervals()`](https://rdrr.io/pkg/nlme/man/intervals.html) with
`subject`, which fits a random intercept and slope by subject). An exact
plateau (a zero slope fitted exactly) counts as steady state, and zero
residual degrees of freedom gives `"insufficient_data"`.

``` r

tss_step <-
  pk.tss.stepwise.linear(
    conc = steady_state_noise$conc,
    time = steady_state_noise$time,
    subject = steady_state_noise$Subject,
    time.dosing = seq(0, 168 - 12, by=12)
  )
tss_step
#>   tss.stepwise.linear
#> 1                 108
```

The stepwise linear estimate has no confidence interval: it is the first
dose time of a sequence of tests. When it is `NA`, its `status` says
whether steady state was not reached, the models could not be fit, or
there were too few troughs.

``` r

attr(tss_step, "estimates")[, c("estimate", "status", "message")]
#>   estimate    status
#> 1      108 estimated
#>                                                                                                                          message
#> 1 No confidence interval: the estimate is the first dose time of a sequence of tests, which has no derived sampling distribution
```

## References

1.  Maganti, L., Panebianco, D.L. & Maes, A.L. Evaluation of Methods for
    Estimating Time to Steady State with Examples from Phase 1 Studies.
    AAPS J 10, 141–147 (2008).
    <https://doi.org/10.1208/s12248-008-9014-y>
