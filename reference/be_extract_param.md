# Extract bioequivalence parameters from a fitted model

`be_extract_param()` turns a
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md)
fit into the parameters the regulatory decision needs. It always
computes the intra-subject-contrast (ISC) point estimate and the FDA
within-formulation standard deviations, then dispatches on the model
type to extract the model-based geometric means, the geometric mean
ratio and its confidence interval, and the model's within-formulation
standard deviations. For `"anova"` and `"isc"` in designs with repeated
subjects, arm geometric means and their confidence intervals are
extracted from the `"lmer"` mixed model (requiring `lme4`, `lmerTest`,
and `emmeans`), while parallel designs use the subject-free `lm` fit.

## Usage

``` r
be_extract_param(
  fit,
  ds_ep,
  alpha = 0.1,
  comparison = c("pairwise", "all_arms")
)
```

## Arguments

- fit:

  A `be_fit` object from
  [`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md).

- ds_ep:

  The standardized single-endpoint data.frame from
  [`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md).

- alpha:

  The significance level; the confidence interval has level `1 - alpha`.

- comparison:

  How multi-arm endpoints (more than two treatment arms) are extracted:
  `"pairwise"` (the default) extracts each reference-test pair from a
  pairwise `be_fit` (`fit$pairs`); `"all_arms"` extracts all test arms
  from a single all-arm `be_fit`. Must match how `fit` was created on
  multi-arm data (`pknca_error_be_comparison_mismatch` otherwise).

## Value

A data.frame with one row per test formulation, carrying the model and
ISC point estimates/intervals (with `isc_n`, the number of subjects in
the intra-subject contrasts), geometric means, and within-formulation
variances: `swr`, `swt`, `cvwr_percent`, `cvwt_percent`, `df_wr`,
`df_wt`, `sw_ratio`, and `sw_ratio_ci_upper` from the model's estimator,
and the same columns prefixed `isc_` from the FDA estimator (see
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)).

## See also

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md),
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md),
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)
