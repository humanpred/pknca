# Fit the bioequivalence model(s) for one endpoint

`be_fit_model_single()` fits the primary average-BE model for a single
endpoint and dispatches on `model_type` to `be_fit_model_lmer()`,
`be_fit_model_nlme()`, `be_fit_model_gls()`, or `be_fit_model_anova()`.
In multi-arm studies (more than two treatment arms),
`comparison = "pairwise"` (the default) subsets `ds_ep` to each
reference-test pair and fits one model per pair (stored in `$pairs`,
keyed by test arm), matching
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md);
`comparison = "all_arms"` fits a single model over all arms. For the
`"lmer"`, `"anova"`, and `"isc"` types the within-formulation ANOVA
variances are also fit here; for `"nlme"` they come from the single
mixed model. The `"isc"` type, the FDA path, also fits the FDA
mixed-effects model for the unscaled ratio (treatment-specific between-
and within-subject variances, Satterthwaite degrees of freedom, as in
the FDA progesterone and warfarin guidance SAS code). For
repeated-measures `"anova"` and `"isc"`,
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md)
additionally fits the fixed-subject ANOVA contrast model, the `"lmer"`
arm-mean model, and the FDA within-formulation variances. Covariate
columns carried by
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md)
(`.cov_<name>`) enter every model as additive fixed effects.

## Usage

``` r
be_fit_model_single(
  ds_ep,
  model_type = c("lmer", "nlme", "anova", "isc", "gls"),
  scaling = TRUE,
  comparison = c("pairwise", "all_arms")
)
```

## Arguments

- ds_ep:

  The standardized single-endpoint data.frame from
  [`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md)
  (`be_dataset(...)$data` filtered to one endpoint).

- model_type:

  One of `"lmer"`, `"nlme"`, `"anova"`, `"isc"` (the FDA path: for a
  replicate design, the FDA mixed-effects model for the unscaled ratio;
  arm geometric means come from `"lmer"` for repeated subjects via
  [`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md)),
  or `"gls"` (generalized least squares with treatment-specific residual
  variances, for parallel designs).

- scaling:

  Logical; whether reference scaling is needed (controls whether the
  within-formulation variances are estimated).

- comparison:

  How multi-arm endpoints (more than two treatment arms) are fit:
  `"pairwise"` (the default) fits a separate two-arm model for each
  reference-test pair; `"all_arms"` fits one model over all arms.
  Two-arm endpoints give identical fits under both options.

## Value

An object of class `be_fit`. For two-arm endpoints or
`comparison = "all_arms"`, it is a list with `model_type`, the fitted
`model`, (for lmer/anova/isc) `ref_var`/`test_var`/`test_vars`
within-formulation ANOVA variances, and (for isc with repeated measures)
`fda`, the FDA mixed-model estimates. For multi-arm endpoints under
`comparison = "pairwise"`, it is a list with `model_type` and `pairs`, a
named list of two-arm `be_fit` objects keyed by test formulation. The
endpoint's measurement units and `comparison` choice are attached as
attributes (`units` is `NA_character_` when not provided); an endpoint
whose rows have more than one unit, or a unit on some rows only, stops
with `pknca_error_be_units_mixed`. An endpoint with fewer than two
subjects, or without values for both the reference and a test
formulation, stops with an error of class `pknca_error_be_not_estimable`
before any model is fit, as does a mixed model that
[`lme4::lmer()`](https://rdrr.io/pkg/lme4/man/lmer.html) cannot fit
(with the `lme4` error as its parent).

## See also

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md),
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md),
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)
