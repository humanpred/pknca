# Bioequivalence Calculations

After noncompartmental analysis (NCA) parameters such as the area under
the curve (AUC) and maximum concentration (C_(max)) have been
calculated, average bioequivalence (BE) of a test formulation relative
to a reference formulation is assessed with inferential statistics.
PKNCA provides a single function for the whole assessment:

- **[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)**
  takes the results of
  [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
  (or a tidy data.frame), a regulatory framework, and the reference
  formulation, and returns a table with the geometric mean ratio (GMR),
  its confidence interval, the within-subject variability, the (possibly
  scaled) acceptance limits or criterion, and the pass/fail decision for
  each endpoint.
- **[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md)**
  runs the same study under several frameworks side by side.

These consume the results of
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
directly, so the same workflow that produces NCA parameters flows into
the bioequivalence assessment.

## How the calculation works

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
(and
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md))
are thin verbs over a single calculation path, the coordinator
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
which runs these stages in order:

1.  **[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md)**
    – validate the data, resolve the value column, drop excluded rows,
    detect the subject/sequence/period columns, set the reference as the
    first factor level, and carry any covariates.
2.  **[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md)**
    – classify the design (parallel, 2x2x2 crossover, full or partial
    replicate) and report which frameworks it can support.
3.  **[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md)**
    – fit the primary average-BE model, dispatching on the model type to
    `be_fit_model_lmer()`, `be_fit_model_nlme()`, `be_fit_model_gls()`,
    or `be_fit_model_anova()`.
4.  **[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md)**
    – extract the geometric means, the GMR and its confidence interval,
    and the within-formulation standard deviations (fitting the
    fixed-subject ANOVA contrast, the `lmer` arm-mean model for
    repeated-measures `"anova"`/`"isc"`, and the FDA within-formulation
    variances as needed).
5.  **[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md)**
    – apply the regulatory limits or criterion and decide pass/fail
    (using the constants from
    [`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md)),
    or, for the `"descriptive"` framework, report the estimates without
    a decision.

The model type is selected automatically from the **design and the
regulator**; pass `model_type` to
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
to override it. A parallel study (one measurement per subject) is
analyzed by a fixed-effects ANOVA, while a crossover or replicate study
(repeated measures per subject) uses the mixed model. The FDA
reference-scaled family always uses intra-subject contrasts (`"isc"`)
regardless of design: each subject’s mean log test minus mean log
reference, from the subjects with every administration their sequence
calls for, averaged with equal weight per sequence and with `n - m`
degrees of freedom (`n` subjects, `m` sequences), as the FDA
progesterone and warfarin guidances specify. Their within-subject
variability comes from each subject’s difference between its two
administrations of a formulation, centered within sequence
(`be_within_var(model_type = "isc")`); the expanding-limits frameworks
use the EMA ANOVA estimator. The two agree for a `TRTR`/`RTRT` full
replicate. The unscaled 80.00-125.00% criterion of the FDA frameworks
(RSABE below the switching variability, NTID, and HVNTID) uses the
guidance’s mixed-effects model, with correlated treatment random effects
per subject, a residual variance per treatment, and Satterthwaite
degrees of freedom; for a complete `TRTR`/`RTRT` full replicate with a
positive-definite between-subject covariance estimate it gives the same
ratio and interval as the intra-subject contrasts, whereas incomplete
data, a singular between-subject covariance estimate, or a three-period
design (`TRR`/`RTR`/`RRT`, `TRT`/`RTR`) can differ.

| Regulator | Design required | Auto `model_type` | Notes |
|----|----|----|----|
| `ABE` | any (test & reference) | `lmer` (crossover/replicate) / `anova` (parallel) | unscaled 80.00-125.00% |
| `EMA` / `GCC` | replicated reference | `lmer` | expanding limits (ABEL) for C_(max); AUC at 80.00-125.00% |
| `HC` | replicated reference | `lmer` | expanding limits (ABEL) for AUC; C_(max) by its point estimate |
| `FDA` (RSABE) | replicated reference | `isc` | intra-subject contrasts + linearized bound |
| `NTID` / `HVNTID` | full replicate (test & reference) | `isc` | adds a swT/swR ratio constraint |
| *(override)* | full replicate | `nlme` | treatment-specific variances from one mixed model |
| any, with `heteroscedastic = TRUE` | any (full replicate if scaling) | `nlme` (crossover/replicate) / `gls` (parallel) | treatment-specific residual variances |
| `descriptive` | any (test & reference) | as for `ABE` | no acceptance limits and no pass/fail |

The table also reports, on the measurement scale, the reference and test
geometric means with their 90% confidence intervals
(`gm_reference`/`gm_test` and their `_lower`/`_upper` bounds) and the
endpoint `units` (taken from the `PKNCAresults` object; `NA` when not
provided, and a column because they differ between C_(max) and AUC).

## Optional packages

The bioequivalence calculations use
[`lme4`](https://cran.r-project.org/package=lme4),
[`lmerTest`](https://cran.r-project.org/package=lmerTest), and
[`emmeans`](https://cran.r-project.org/package=emmeans) to fit the mixed
model and estimate least-squares means. They are *Suggested* packages,
so install them if they are not already present:

``` r

install.packages(c("lme4", "lmerTest", "emmeans"))
```

## Simulating a 2x2 crossover study

A classic average-bioequivalence study uses a two-sequence, two-period
crossover design: each subject receives both the test (T) and reference
(R) formulations, in an order determined by their randomized sequence
(RT or TR). We simulate concentration-time data from a one-compartment
model with first-order absorption, with between-subject variability on
clearance and a small difference between formulations.

``` r

simulate_crossover <- function(nsub = 24, seed = 20251201) {
  set.seed(seed)
  times <- c(0, 0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8, 12, 16, 24)
  sequence <- rep(c("RT", "TR"), length.out = nsub)
  subj_cl <- stats::rnorm(nsub, mean = log(5), sd = 0.25)
  dose <- 100
  v <- 50
  ka <- 1.1
  rows <- list()
  for (i in seq_len(nsub)) {
    forms <- if (sequence[i] == "RT") c("R", "T") else c("T", "R")
    for (p in 1:2) {
      form <- forms[p]
      # The test formulation has slightly higher exposure (lower clearance)
      cl <- exp(subj_cl[i] + ifelse(form == "T", -0.05, 0) + stats::rnorm(1, sd = 0.06))
      ke <- cl / v
      conc <- (dose * ka / (v * (ka - ke))) * (exp(-ke * times) - exp(-ka * times))
      conc <- conc * exp(stats::rnorm(length(times), sd = 0.05))
      conc[times == 0] <- 0
      rows[[length(rows) + 1]] <-
        data.frame(
          subject = i, sequence = sequence[i], period = p, formulation = form,
          time = times, conc = conc
        )
    }
  }
  do.call(rbind, rows)
}

conc_data <- simulate_crossover()
head(conc_data)
#>   subject sequence period formulation time      conc
#> 1       1       RT      1           R 0.00 0.0000000
#> 2       1       RT      1           R 0.25 0.5054207
#> 3       1       RT      1           R 0.50 0.8116205
#> 4       1       RT      1           R 1.00 1.1486459
#> 5       1       RT      1           R 1.50 1.5238739
#> 6       1       RT      1           R 2.00 1.5782127
```

## Noncompartmental analysis

The crossover structure is described in the grouping formula. The
grouping variables are the sequence, period, and formulation, with the
subject as the final grouping variable.

``` r

dose_data <- conc_data[conc_data$time == 0, c("subject", "sequence", "period", "formulation")]
dose_data$dose <- 100
dose_data$time <- 0

o_conc <- PKNCAconc(conc_data, conc ~ time | sequence + period + formulation + subject)
o_dose <- PKNCAdose(dose_data, dose ~ time | sequence + period + formulation + subject)

intervals <-
  data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE, aucinf.obs = TRUE)
o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)

o_results <- pk.nca(o_data)
```

The NCA parameters are available with
[`summary()`](https://rdrr.io/r/base/summary.html) and
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) as usual:

``` r

knitr::kable(head(as.data.frame(o_results)), digits = 2)
```

| sequence | period | formulation | subject | start | end | PPTESTCD | PPORRES | PPANMETH | exclude |
|:---|---:|:---|---:|---:|---:|:---|---:|:---|:---|
| RT | 1 | R | 1 | 0 | Inf | auclast | 20.83 | AUC: lin up/log down | NA |
| RT | 1 | R | 1 | 0 | Inf | cmax | 1.77 |  | NA |
| RT | 1 | R | 1 | 0 | Inf | tmax | 4.00 |  | NA |
| RT | 1 | R | 1 | 0 | Inf | tlast | 24.00 |  | NA |
| RT | 1 | R | 1 | 0 | Inf | clast.obs | 0.31 |  | NA |
| RT | 1 | R | 1 | 0 | Inf | lambda.z | 0.08 |  | NA |

## Bioequivalence assessment

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
takes the `PKNCAresults` object, the column that identifies the
formulation (`reference_col`), the value of that column that is the
reference (`reference_value`), and the regulatory framework. This 2x2
study is not replicated, so only average bioequivalence
(`regulator = "ABE"`) is feasible.

``` r

be <- be_assess(
  o_results,
  endpoints = c("cmax", "auclast", "aucinf.obs"),
  reference_col = "formulation",
  reference_value = "R",
  regulator = "ABE"
)
#> Warning: Units were not found in the data; `units` is `NA`. Supply units via a
#> PKNCAresults object or `PPSTRESU`/`PPORRESU` columns.

knitr::kable(as.data.frame(be), digits = 2)
```

| endpoint | test | n | design | units | gm_reference | gm_reference_lower | gm_reference_upper | gm_test | gm_test_lower | gm_test_upper | gmr_percent | ci_lower | ci_upper | cvwr_percent | cvwt_percent | swr | rule | limit_lower | limit_upper | criterion | regulator | model_type | comparison | pass |
|:---|:---|---:|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|:---|---:|---:|---:|:---|:---|:---|:---|
| cmax | T | 24 | 2x2x2 | NA | 1.59 | 1.55 | 1.62 | 1.58 | 1.55 | 1.62 | 99.68 | 97.21 | 102.20 | NA | NA | NA | ABE | 80 | 125 | NA | ABE | lmer | pairwise | TRUE |
| auclast | T | 24 | 2x2x2 | NA | 16.90 | 15.86 | 18.00 | 17.55 | 16.47 | 18.69 | 103.83 | 100.83 | 106.93 | NA | NA | NA | ABE | 80 | 125 | NA | ABE | lmer | pairwise | TRUE |
| aucinf.obs | T | 24 | 2x2x2 | NA | 18.66 | 17.12 | 20.34 | 19.61 | 17.99 | 21.38 | 105.09 | 101.26 | 109.07 | NA | NA | NA | ABE | 80 | 125 | NA | ABE | lmer | pairwise | TRUE |

## Interpreting the results

For each endpoint and test formulation the table reports:

- `units`: the measurement units of the endpoint (e.g. `ng/mL` for
  C_(max), `hr*ng/mL` for AUC), taken from the `PKNCAresults` object,
- `gm_reference`, `gm_test` (with `_lower`/`_upper` bounds): the
  reference and test geometric means and their 90% confidence intervals,
  on the measurement scale (in `units`),
- `gmr_percent`: the geometric mean ratio (test / reference), as a
  percentage,
- `ci_lower`, `ci_upper`: the bounds of the confidence interval for the
  GMR (90% by default, controlled by `alpha`),
- `cvwr_percent`, `swr`: the within-reference coefficient of variation
  and standard deviation (used by the reference-scaling frameworks; `NA`
  for unscaled ABE),
- `rule`: the criterion the decision used (`"ABE"`, `"ABEL"`, `"PE"` for
  a point estimate alone, `"RSABE"`, `"NTID"`, or `"HVNTID"`),
- `limit_lower`, `limit_upper`: the acceptance limits, and `criterion`
  for the FDA reference-scaled bound, and
- `pass`: the regulatory decision.

Two formulations are declared bioequivalent under ABE when the 90%
confidence interval for the geometric mean ratio falls entirely within
80.00%-125.00% for the primary endpoints (commonly AUC and C_(max)).

For ABE the average-BE model fit for each endpoint is

``` math
\log(\text{value}) = \text{sequence} + \text{period} + \text{formulation} + (1 \mid \text{subject})
```

fit with
[`lmerTest::lmer()`](https://rdrr.io/pkg/lmerTest/man/lmer.html) so that
Satterthwaite degrees of freedom are available, and the confidence
interval is obtained by exponentiating the difference in least-squares
means between the test and reference formulations.

## Reference scaling and regulatory frameworks

Highly variable drugs (within-subject coefficient of variation above
30%) are difficult to show bioequivalent against the fixed 80.00-125.00%
limits, so regulators allow the limits to be *scaled* by the
within-reference variability, estimated from a replicate design in which
the reference is given more than once. PKNCA implements the major
frameworks through
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md):

- **ABE** – average bioequivalence, the unscaled 80.00-125.00% criterion
  for C_(max) and AUC ([ICH
  M13A](https://database.ich.org/sites/default/files/ICH_M13A_Step4_Final_Guideline_2024_0723.pdf),
  section 2.2.4).
- **EMA** and **GCC** – average bioequivalence with expanding limits
  (ABEL) for **C_(max)**: its limits widen with the within-reference
  standard deviation above a 30% CV, up to 69.84-143.19%, while AUC
  keeps 80.00-125.00% ([EMA
  guideline](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-investigation-bioequivalence-rev1_en.pdf),
  sections 4.1.8 and 4.1.10; [GCC guidelines version
  3.2](https://sfda.gov.sa/sites/default/files/2024-05/GCC_Guidelines_Bioequivalence32.pdf),
  sections 3.1.8 and 3.1.10).
- **Health Canada (HC)** – ABEL for **AUC**, up to 66.7-150.0%, and
  C_(max) judged by its point estimate alone within 80.0-125.0%
  ([Comparative Bioavailability
  Standards](https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/applications-submissions/guidance-documents/bioavailability-bioequivalence/comparative-bioavailability-standards-formulations-used-systemic-effects.html),
  sections 2.1 and 2.1.1.8; section 2.1.1.8 incorporates the 2016 highly
  variable drug policy).
- **FDA RSABE** – reference-scaled average bioequivalence for C_(max)
  and AUC, using the linearized Howe/Hyslop criterion ([progesterone
  guidance](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Progesterone_caps_19781_RC02-11.pdf)).
- **FDA NTID** and **HVNTID** – the (highly variable) narrow therapeutic
  index drug frameworks, which add a constraint on the ratio of
  within-subject standard deviations ([warfarin
  guidance](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Warfarin_Sodium_tab_09218_RC12-12.pdf);
  [dabigatran
  guidance](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Dabigatran%20etexilate%20mesylate_oral%20capsule_NDA%20022512_RV05-17.pdf)).

All regulatory constants are built into PKNCA (see
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
which lists the sources); no external package is required. The `rule`
column of the results names the criterion each row used. The other
parameters the guidances name are judged like C_(max) (C_(max,ss),
C_(min,ss), C_(tau,ss), and the urinary R_(max)) or like AUC
(AUC(0-tau), AUC(0-72h), C_(av), and the urinary A_(e)), matched by
their PKNCA names or CDISC `PPTESTCD` codes. For a modified-release
product, the EMA also allows widening partial AUCs, which PKNCA cannot
tell from AUC(0-tau) by name; name them in `widen_endpoints`, which adds
them to the framework’s own choice. `widen_default = FALSE` drops that
choice, as when the protocol did not specify widening in advance.

### A replicate-design study

Reference scaling needs the reference replicated, so we simulate a
four-period, two-sequence full replicate design (`TRTR`/`RTRT`) with
high within-subject variability.

``` r

simulate_replicate <- function(endpoint, nsub = 24, seed = 20251015, cv_wr = 0.45, cv_wt = 0.40) {
  set.seed(seed)
  seqs <- rep(c("TRTR", "RTRT"), length.out = nsub)
  swR <- sqrt(log(cv_wr^2 + 1))
  swT <- sqrt(log(cv_wt^2 + 1))
  subj <- stats::rnorm(nsub, sd = 0.4)
  rows <- list()
  for (i in seq_len(nsub)) {
    trt <- strsplit(seqs[i], "")[[1]]
    for (p in seq_along(trt)) {
      sw <- if (trt[p] == "R") swR else swT
      eff <- if (trt[p] == "T") log(1.05) else 0
      rows[[length(rows) + 1]] <- data.frame(
        subject = i, sequence = seqs[i], period = p, treatment = trt[p],
        PPTESTCD = endpoint,
        PPORRES = exp(log(100) + eff + subj[i] + stats::rnorm(1, sd = sw))
      )
    }
  }
  do.call(rbind, rows)
}

rep_data <- rbind(
  simulate_replicate("cmax", seed = 20251016),
  simulate_replicate("auclast", seed = 20251015)
)
```

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
takes the long data (or a `PKNCAresults` object), the column that
identifies the formulation, the reference value, and the framework. It
returns one row per endpoint and test formulation with the geometric
mean ratio, the confidence interval, the within-subject variability, the
(possibly scaled) acceptance limits or criterion, and the pass/fail
decision.

``` r

ema <- be_assess(rep_data, reference_col = "treatment", reference_value = "R",
                 endpoints = c("cmax", "auclast"), regulator = "EMA")
#> Warning: Units were not found in the data; `units` is `NA`. Supply units via a
#> PKNCAresults object or `PPSTRESU`/`PPORRESU` columns.
knitr::kable(as.data.frame(ema), digits = 3)
```

| endpoint | test | n | design | units | gm_reference | gm_reference_lower | gm_reference_upper | gm_test | gm_test_lower | gm_test_upper | gmr_percent | ci_lower | ci_upper | cvwr_percent | cvwt_percent | swr | rule | limit_lower | limit_upper | criterion | regulator | model_type | comparison | pass |
|:---|:---|---:|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|:---|---:|---:|---:|:---|:---|:---|:---|
| cmax | T | 24 | full_replicate | NA | 90.856 | 78.058 | 105.753 | 106.277 | 91.306 | 123.702 | 116.973 | 100.474 | 136.181 | 43.749 | 46.227 | 0.418 | ABEL | 72.757 | 137.444 | NA | EMA | lmer | pairwise | TRUE |
| auclast | T | 24 | full_replicate | NA | 110.423 | 93.100 | 130.969 | 103.353 | 87.139 | 122.584 | 93.598 | 81.783 | 107.120 | 52.289 | 30.063 | 0.492 | ABE | 80.000 | 125.000 | NA | EMA | lmer | pairwise | TRUE |

For C_(max) the within-reference CV is about 44%, so the EMA limits
expand from 80.00-125.00% to about 72.8-137.4%, and the confidence
interval, whose upper bound is above 125%, fits within them (`rule`
`"ABEL"`). AUC keeps 80.00-125.00% (`rule` `"ABE"`) although its
within-reference CV is higher. The FDA reference-scaled criterion
instead reports the linearized bound (`criterion`), which passes when it
is at most zero:

``` r

fda <- be_assess(rep_data, reference_col = "treatment", reference_value = "R",
                 endpoints = "auclast", regulator = "FDA")
#> Warning: Units were not found in the data; `units` is `NA`. Supply units via a
#> PKNCAresults object or `PPSTRESU`/`PPORRESU` columns.
knitr::kable(as.data.frame(fda)[, c("gmr_percent", "ci_lower", "ci_upper",
                                    "cvwr_percent", "swr", "criterion", "pass")],
             digits = 4)
```

| gmr_percent | ci_lower | ci_upper | cvwr_percent |    swr | criterion | pass |
|------------:|---------:|---------:|-------------:|-------:|----------:|:-----|
|     93.5978 |   82.294 | 106.4543 |      52.2889 | 0.4916 |   -0.1156 | TRUE |

### Comparing frameworks side by side

[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md)
runs the same study under several frameworks at once; frameworks the
design cannot support are skipped with a warning.

``` r

cmp <- be_compare(rep_data, reference_col = "treatment", reference_value = "R",
                  endpoints = c("cmax", "auclast"),
                  regulators = c("EMA", "HC", "GCC", "FDA", "NTID", "HVNTID"))
#> Warning: Units were not found in the data; `units` is `NA`. Supply units via a
#> PKNCAresults object or `PPSTRESU`/`PPORRESU` columns.
summary(cmp)
#>   endpoint  EMA   HC  GCC  FDA  NTID HVNTID
#>  auclast:T TRUE TRUE TRUE TRUE  TRUE   TRUE
#>     cmax:T TRUE TRUE TRUE TRUE FALSE  FALSE
#> 
#> Caption: Pass/fail by endpoint and regulator (comparison: pairwise).
```

The pass/fail decision can differ between frameworks for the same data.
Here C_(max) passes under the EMA and GCC only because its limits widen,
and under Health Canada on its point estimate alone. The narrow
therapeutic index frameworks are the strictest: **NTID** requires the
reference-scaled bound, the conventional 90% confidence interval within
80.00-125.00%, *and* the upper 90% bound of the within-subject
standard-deviation ratio swT/swR at most 2.5; **HVNTID** (highly
variable NTID) drops the reference-scaled bound but keeps the
conventional interval and the swT/swR constraint. These FDA criteria
match those in `PowerTOST`’s `power.NTID()` / `power.HVNTID()`.

> **Note on the geometric-mean intervals.** `gm_reference`/`gm_test` and
> their bounds are the marginal least-squares-mean intervals, so they
> include between-subject variability and are wider than the
> (within-subject) confidence interval for the ratio in
> `ci_lower`/`ci_upper`. For `model_type = "anova"` and `"isc"` in
> designs with repeated subjects, these arm geometric means and
> intervals come from the `"lmer"` mixed model with subject as a random
> effect, so `gm_test / gm_reference` equals `gmr_percent / 100` only
> for complete balanced data; parallel designs keep the subject-free
> `lm` fit.

> **Planning vs. assessment.** PKNCA *assesses* a completed study. Power
> and sample-size *planning* for these designs is not in PKNCA; the
> [`PowerTOST`](https://cran.r-project.org/package=PowerTOST) package
> covers that complementary need.

## Unequal variances, covariates, and descriptive comparisons

Three options extend the same calculation path beyond a regulatory
bioequivalence decision.

- **`heteroscedastic = TRUE`** estimates a separate residual variance
  for each treatment. Crossover and replicate studies use
  [`nlme::lme()`](https://rdrr.io/pkg/nlme/man/lme.html) with
  `varIdent(~ 1 | treatment)`, and parallel studies use
  [`nlme::gls()`](https://rdrr.io/pkg/nlme/man/gls.html) with the same
  variance structure and Satterthwaite degrees of freedom. The `lmer`
  model cannot do this, because
  [`lme4::lmer()`](https://rdrr.io/pkg/lme4/man/lmer.html) fits a single
  residual variance, so `heteroscedastic = TRUE` with
  `model_type = "lmer"` is an error. Without reference scaling the
  `nlme` model accepts non-replicated crossovers and several test
  formulations; with reference scaling it needs a fully replicated
  design.
- **`covariates`** names columns added to every model as additive fixed
  effects. The least-squares means are then at the mean of numeric
  covariates. The intra-subject contrasts and the FDA mixed model used
  by the FDA frameworks and the within-subject variances used for
  reference scaling do not use covariates.
- **`regulator = "descriptive"`** estimates the geometric means, their
  ratio, and its confidence interval exactly as `"ABE"` does, but
  applies no acceptance limits and reports no pass/fail. It is meant for
  comparisons that are estimated rather than judged, such as food effect
  and drug-drug interaction studies. The caption states that no
  regulatory decision was applied.

As an example, a fed/fasted food-effect crossover, where the fed state
is more variable than the fasted state, is summarized descriptively with
treatment-specific variances and body weight as a covariate.

``` r

simulate_food_effect <- function(nsub = 20, seed = 20260927) {
  set.seed(seed)
  sequence <- rep(c("FastedFed", "FedFasted"), length.out = nsub)
  weight <- round(stats::rnorm(nsub, mean = 75, sd = 12))
  subj <- stats::rnorm(nsub, sd = 0.3)
  rows <- list()
  for (i in seq_len(nsub)) {
    states <- if (sequence[i] == "FastedFed") c("Fasted", "Fed") else c("Fed", "Fasted")
    sw <- ifelse(states == "Fed", 0.35, 0.15)
    rows[[i]] <- data.frame(
      subject = i, sequence = sequence[i], period = 1:2, state = states,
      weight = weight[i], PPTESTCD = "cmax", PPORRESU = "ng/mL",
      PPORRES = exp(log(50) + ifelse(states == "Fed", log(1.4), 0) +
                      0.01 * (weight[i] - 75) + subj[i] + stats::rnorm(2, sd = sw))
    )
  }
  do.call(rbind, rows)
}

food <- be_assess(
  simulate_food_effect(),
  reference_col = "state", reference_value = "Fasted", endpoints = "cmax",
  regulator = "descriptive", heteroscedastic = TRUE, covariates = "weight"
)
knitr::kable(as.data.frame(food), digits = 2)
```

| endpoint | test | n | design | units | gm_reference | gm_reference_lower | gm_reference_upper | gm_test | gm_test_lower | gm_test_upper | gmr_percent | ci_lower | ci_upper | cvwr_percent | cvwt_percent | swr | regulator | model_type | comparison |
|:---|:---|---:|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|:---|:---|:---|
| cmax | Fed | 20 | 2x2x2 | ng/mL | 49.13 | 42.27 | 57.1 | 64.88 | 53.89 | 78.12 | 132.07 | 111.68 | 156.18 | NA | NA | NA | descriptive | nlme | pairwise |

The table has no `limit_lower`, `limit_upper`, `criterion`, or `pass`
columns. Its caption records the model and states that no decision was
applied:

``` r

attr(food, "caption")
#> [1] "Descriptive treatment comparison (90% CI). Geometric means and the geometric mean ratio are least-squares means from a mixed-effects model with treatment-specific residual variances (nlme::lme); the 90% CI comes from exponentiated least-squares-mean differences (emmeans). No regulatory decision was applied: there are no acceptance limits and no pass/fail. The model includes weight as additive covariate(s); least-squares means are at the mean of numeric covariates and averaged over the levels of factor covariates."
```

## Multi-arm studies

When a study has more than two treatment arms (for example, a
three-period Williams crossover comparing two test formulations `T1` and
`T2` against one reference `R`, or a three-arm parallel study),
regulatory guidances recommend analyzing each test-versus-reference
comparison excluding the data from treatment arms not involved in that
comparison ([ICH
M13A](https://database.ich.org/sites/default/files/ICH_M13A_Step4_Final_Guideline_2024_0723.pdf),
section 2.2.3; [EMA
guideline](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-investigation-bioequivalence-rev1_en.pdf),
CPMP/EWP/QWP/1401/98 Rev. 1). Otherwise, a more variable third arm
inflates the pooled residual variance and widens the confidence interval
of the pair being judged.

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
and
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md)
control this through the `comparison` argument:

- **`comparison = "pairwise"` (default)**: subsets each endpoint to the
  reference and one test arm per comparison (dropping unused factor
  levels) before fitting, for every model type (`"anova"`, `"lmer"`,
  `"nlme"`, `"gls"`, and `"isc"`). Every reported quantity for a row
  (`gm_*`, `gmr_percent`, confidence interval, degrees of freedom, and
  any residual or within-subject variance used by the decision) comes
  solely from those two arms.
- **`comparison = "all_arms"`**: fits a single model over all treatment
  arms for every model type, including fixed-effects ANOVA.

Two-arm studies give identical estimates under both options. The
`comparison` column and `comparison` attribute of the result record
which analysis was run.

``` r

simulate_williams <- function(nsub = 18, seed = 20260928) {
  set.seed(seed)
  seqs <- list(
    c("R", "T1", "T2"), c("T1", "T2", "R"), c("T2", "R", "T1"),
    c("R", "T2", "T1"), c("T1", "R", "T2"), c("T2", "T1", "R")
  )
  eff <- c(R = 0, T1 = log(1.05), T2 = log(0.85))
  sd_trt <- c(R = 0.15, T1 = 0.35, T2 = 0.25)
  b <- stats::rnorm(nsub, sd = 0.3)
  rows <- vector("list", nsub)
  for (i in seq_len(nsub)) {
    trts <- seqs[[(i - 1L) %% length(seqs) + 1L]]
    rows[[i]] <- data.frame(
      subject = i, sequence = paste(trts, collapse = "-"),
      period = seq_along(trts), treatment = trts,
      PPTESTCD = "auclast", PPORRESU = "h*ng/mL",
      PPORRES = exp(
        log(100) + eff[trts] + b[i] +
          stats::rnorm(length(trts), sd = sd_trt[trts])
      )
    )
  }
  do.call(rbind, rows)
}

williams <- simulate_williams()
be_pw <- be_assess(
  williams,
  reference_col = "treatment", reference_value = "R",
  endpoints = "auclast", comparison = "pairwise"
)
be_all <- be_assess(
  williams,
  reference_col = "treatment", reference_value = "R",
  endpoints = "auclast", comparison = "all_arms"
)
knitr::kable(
  rbind(as.data.frame(be_pw), as.data.frame(be_all))[
    , c("test", "comparison", "gm_reference", "gm_test",
        "gmr_percent", "ci_lower", "ci_upper", "pass")
  ],
  digits = 2
)
```

| test | comparison | gm_reference | gm_test | gmr_percent | ci_lower | ci_upper | pass  |
|:-----|:-----------|-------------:|--------:|------------:|---------:|---------:|:------|
| T1   | pairwise   |        98.73 |  104.97 |      106.32 |    93.75 |   120.57 | TRUE  |
| T2   | pairwise   |        98.73 |   80.17 |       81.20 |    74.32 |    88.70 | FALSE |
| T1   | all_arms   |        98.73 |  104.97 |      106.32 |    95.86 |   117.91 | TRUE  |
| T2   | all_arms   |        98.73 |   80.17 |       81.20 |    73.21 |    90.05 | FALSE |

## Reporting checklist

The assessment table supports common bioequivalence reporting
requirements:

1.  **Framework, model, and comparison scope**: the `regulator`,
    `model_type`, and `comparison` columns record the framework, the
    average-BE model, and whether multi-arm comparisons were fit
    pairwise or across all arms; the table’s `caption` attribute gives a
    short methods statement (model, confidence-interval method,
    within-subject variability, the decision rule for each endpoint, and
    its source guidance).
2.  **%GMR, confidence interval, within-subject CV, limits/criterion,
    and the pass/fail decision**: one row per endpoint and test
    formulation in `as.data.frame(be_assess(...))`.
3.  **Cross-regulator comparison**: `summary(be_compare(...))` gives an
    endpoint-by-regulator pass/fail grid.
4.  **Individual data**: available from `as.data.frame(o_results)` for
    listings and figures.
