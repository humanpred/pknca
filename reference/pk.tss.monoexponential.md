# Compute the time to steady state using nonlinear, mixed-effects modeling of trough concentrations.

Trough concentrations are selected as concentrations at the time of
dosing. A monoexponential curve toward a steady-state trough
concentration (Ctrough,ss) is then fit through the data.

## Usage

``` r
pk.tss.monoexponential(
  ...,
  tss.fraction = 0.9,
  output = c("population", "popind", "individual", "single"),
  check = TRUE,
  verbose = FALSE,
  level = 0.95
)
```

## Arguments

- ...:

  See
  [`pk.tss.data.prep()`](https://humanpred.github.io/pknca/reference/pk.tss.data.prep.md)

- tss.fraction:

  The fraction of steady-state required for calling steady-state

- output:

  Which types of outputs should be produced? `population` is the
  population estimate for time to steady-state (from an nlme model),
  `popind` is the individual estimate (from an nlme model), `individual`
  fits each individual separately with a gnls model (requires more than
  one individual; use `single` for one individual), and `single` fits
  all the data of each treatment (or all the data, without treatment) to
  one gnls model.

- check:

  See
  [`pk.tss.data.prep()`](https://humanpred.github.io/pknca/reference/pk.tss.data.prep.md).

- verbose:

  Describe models as they are run, show convergence of the model (passed
  to the nlme function), and additional details while running.

- level:

  The confidence level of the intervals of the estimates (in the
  `"estimates"` attribute). With
  [`pk.tss()`](https://humanpred.github.io/pknca/reference/pk.tss.md),
  `level` is also the level of the stepwise linear test.

## Value

A data frame with the requested `tss.monoexponential.*` columns, and
`subject` and `treatment` columns for the outputs that are by subject or
by treatment. The population output has one row per subject (and
treatment). A monoexponential Tss is estimated from the fitted curve, so
it can be later than the last trough; `NA` means that the fit failed.
The attribute `"estimates"` says how each estimate came about (see
[`pk.tss()`](https://humanpred.github.io/pknca/reference/pk.tss.md)).

## Details

The population model is selected by AIC from candidate
[`nlme::nlme()`](https://rdrr.io/pkg/nlme/man/nlme.html) models with
random effects by subject on Ctrough,ss, on Tss, or on both. When
`treatment` is given (with more than one treatment), Ctrough,ss is fit
by treatment (as a factor), and candidates are fit with either a single
Tss for all treatments or a separate Tss by treatment (6 candidates).
Without `treatment` (or with a single treatment), both Ctrough,ss and
Tss are fit as single population values (3 candidates).

Every warning raised while a candidate's `nlme()` call runs is kept as a
warning of that fit: those of the selected model are given as one
`pknca_warning_tss_population_fit_warning` that quotes them, and those
of the other candidates are not given because they do not bear on the
estimate (with `verbose = TRUE`, each candidate's warnings are shown as
a `pknca_message_tss_candidate_warnings` message with the candidate's
description). Because the warnings are caught as they are raised, a
candidate is not stopped by its warnings even with `options(warn = 2)`.
The gnls fits of the `individual` and `single` outputs give
`pknca_warning_tss_individual_fit_failed` when a fit fails (its estimate
is `NA`) and `pknca_warning_tss_individual_fit_warning` when a fit that
gives an estimate warns.

## Confidence intervals

The `"estimates"` attribute gives a confidence interval (`lower` and
`upper`) where one can be defended:

- population:

  The approximate (Wald) interval of
  [`nlme::intervals()`](https://rdrr.io/pkg/nlme/man/intervals.html) for
  the fixed effect of Tss: the estimate plus or minus a t quantile times
  the standard error from the linearized covariance of nlme
  ([`vcov()`](https://rdrr.io/r/stats/vcov.html) of the fit, without the
  small-sample factor that
  [`summary()`](https://rdrr.io/r/base/summary.html) gives the standard
  errors of a maximum likelihood fit). nlme gives the fixed effects of
  these models the degrees of freedom of the innermost level: the number
  of troughs, less the number of subjects, less the fixed effects other
  than the first (51 for 56 troughs from 4 subjects with one Ctrough,ss
  and one Tss; 297 for 310 troughs from 10 subjects with both by two
  treatments). So the t quantile reflects the number of troughs, not the
  number of subjects that Tss varies between, and with few subjects the
  interval is likely too narrow. It also assumes that the
  monoexponential model is right, that the random effects and residuals
  are normal and the residuals have constant variance, and that the
  linearization holds near the estimate. It is symmetric on the Tss
  scale, so with poor data it can include zero or negative values; it is
  reported as computed.

- individual, and single with one subject:

  The approximate (Wald) interval of
  [`nlme::intervals()`](https://rdrr.io/pkg/nlme/man/intervals.html) for
  the gnls fit: a t quantile with the number of troughs less two degrees
  of freedom. It assumes independent, normal residuals with constant
  variance; with few troughs, its coverage is approximate.

- popind:

  None: these are predictions of random effects, for which nlme gives no
  standard errors.

- single with several subjects:

  None: the troughs of a subject are correlated, so an interval that
  treats them as independent is too narrow. Without `subject`, the
  number of subjects is not known, so there is no interval either.

## References

Maganti, L., Panebianco, D.L. & Maes, A.L. Evaluation of Methods for
Estimating Time to Steady State with Examples from Phase 1 Studies. AAPS
J 10, 141–147 (2008). https://doi.org/10.1208/s12248-008-9014-y

## See also

Other Time to steady-state calculations:
[`pk.tss()`](https://humanpred.github.io/pknca/reference/pk.tss.md),
[`pk.tss.stepwise.linear()`](https://humanpred.github.io/pknca/reference/pk.tss.stepwise.linear.md)
