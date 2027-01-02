# Within-subject variability for reference-scaled bioequivalence

`be_within_var()` estimates the within-subject standard deviations of
the log-transformed endpoint separately for the reference (`swR`) and
test (`swT`) formulations, the quantities that reference-scaling
frameworks need. The default `model_type = "anova"` is an analysis of
variance (ANOVA) of the replicate observations within each formulation
with subject and period effects; this is the estimator used by both
Method A and Method B of the EMA `replicateBE` reference implementation,
and it works for full and partial replicate designs.
`model_type = "isc"` is the estimator of the FDA progesterone and
warfarin guidances, used by the FDA frameworks in
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md):
each subject's difference between its two administrations of a
formulation, centered within sequence, so that
`s2wR = sum((D - mean D within sequence)^2) / (2 * (n - m))` on `n - m`
degrees of freedom for `n` subjects in `m` sequences. It equals the
`"anova"` estimate for a two-sequence full replicate (`TRTR`/`RTRT`) and
differs for a partial replicate (`TRR`/`RTR`/`RRT`), where the period
effects of the reference administrations differ by sequence.
`model_type = "nlme"` instead fits a single mixed model with
treatment-specific residual variances and requires a fully replicated
design; it can differ slightly from `"anova"`.

## Usage

``` r
be_within_var(
  data,
  value,
  subject,
  period,
  treatment,
  reference_value,
  model_type = c("anova", "nlme", "isc"),
  alpha = 0.1,
  sequence = NULL,
  comparison = c("pairwise", "all_arms")
)
```

## Arguments

- data:

  A long data.frame with one row per observation for a *single* endpoint
  (subject, period, treatment, and the endpoint value).

- value:

  The column name of the (untransformed) endpoint value; it is
  log-transformed internally.

- subject, period, treatment:

  Column names identifying the subject, period, and treatment.

- reference_value:

  The value of `treatment` that is the reference.

- model_type:

  `"anova"` (the default; the EMA estimator), `"isc"` (the FDA
  estimator), or `"nlme"` (mixed model with treatment-specific residual
  variances; full replicate only).

- alpha:

  The significance level for the `swT`/`swR` ratio confidence bound
  (default `0.10` gives the 90% upper bound used for narrow therapeutic
  index drugs).

- sequence:

  The column name of the randomization sequence, used by
  `model_type = "isc"`. When `NULL`, a subject's sequence is its
  treatment-by-period pattern (derived within each reference-test subset
  under `comparison = "pairwise"`).

- comparison:

  How studies with more than two treatment arms are analyzed:
  `"pairwise"` (the default, matching
  [`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md))
  subsets `data` to the reference and each test formulation in turn
  (including derived sequences for `model_type = "isc"` with
  `sequence = NULL`, and the full-replicate requirement of
  `model_type = "nlme"`), while `"all_arms"` analyzes all formulations
  together (fitting a single mixed model for `model_type = "nlme"`).
  Two-arm studies are unaffected.

## Value

An object of class `be_within_var`: a list with `swR`, `swT`, `s2wR`,
`s2wT`, `cvwr_percent`, `cvwt_percent`, `df_wR`, `df_wT`, `sw_ratio` (=
`swT`/`swR`), `sw_ratio_ci_upper` (the upper `1 - alpha` confidence
bound of the ratio), `model_type`, `alpha`, and `comparison`. When
`data` contains a single test formulation (or only the reference), every
element is an unnamed scalar under either `comparison`. When `data`
contains more than one test formulation, multi-arm outputs are named and
ordered by the sorted test levels: under `comparison = "pairwise"`, both
the reference quantities (`swR`, `s2wR`, `cvwr_percent`, `df_wR`) and
the test-arm quantities (`swT`, `s2wT`, `cvwt_percent`, `df_wT`,
`sw_ratio`, `sw_ratio_ci_upper`) are named vectors with one element per
test level (for `"anova"` and `"isc"` with a fixed `sequence`, the
reference values repeat across test levels; for `"nlme"`, and for
`"isc"` with `sequence = NULL` when derived sequences differ by pair,
they are computed per pair); under `comparison = "all_arms"`, the
reference quantities remain unnamed scalars and only the test-arm
quantities are named vectors. `swT` and the ratio are `NA` for any test
formulation that is not replicated (for example a partial replicate
design), with `NA` degrees of freedom; a formulation that is replicated
but whose replicates leave no residual degrees of freedom (too few
subjects with replicate administrations) also has `NA` variances, with 0
degrees of freedom. For `model_type = "nlme"` under
`comparison = "pairwise"`, when a test arm is not estimable (not
replicated or with 0 residual degrees of freedom), that pair's reference
values (`swR`, `s2wR`, `cvwr_percent`, and `df_wR`) are `NA` too (the
reference variance comes from the pair's joint fit) without stopping
estimable pairs, and an error is signaled only if no pair is estimable.

## See also

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md),
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md),
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md)
