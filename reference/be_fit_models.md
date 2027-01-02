# Coordinate the bioequivalence calculation path

`be_fit_models()` runs the single bioequivalence calculation path and
returns the regulatory pass/fail table. It coordinates the stages in
order:
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md)
to prepare the data,
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md)
to classify the design (from the subjects, periods, and treatments of
the requested endpoints) and choose the model,
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md)
to fit,
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md)
to extract the parameters, and
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md)
to apply the regulatory decision.
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
and
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md)
are thin verbs over it.

## Usage

``` r
be_fit_models(
  object,
  reference_col,
  reference_value,
  endpoints = c("cmax", "aucinf.obs", "aucinf.pred", "auclast"),
  regulator = "ABE",
  model_type = NULL,
  alpha = 0.1,
  subject = NULL,
  sequence = NULL,
  period = NULL,
  design = NULL,
  covariates = NULL,
  heteroscedastic = FALSE,
  widen_endpoints = NULL,
  widen_default = TRUE,
  comparison = c("pairwise", "all_arms")
)
```

## Arguments

- object:

  A `PKNCAresults` object or a tidy long data.frame with a `PPTESTCD`
  column of parameter names, a `PPORRES`/`PPSTRES` column of values, and
  subject/sequence/period/treatment columns. The results of a sparse
  bootstrap (from a `PKNCAconc` object made by
  [`sparse_bootstrap()`](https://humanpred.github.io/pknca/reference/sparse_bootstrap.md))
  are compared with the percentile intervals of the bootstrap replicates
  (Shen and Machado 2017); see Details.

- reference_col:

  The column identifying the formulation/treatment.

- reference_value:

  The value of `reference_col` that is the reference formulation.

- endpoints:

  Character vector of NCA parameters (matched against `PPTESTCD`) to
  assess.

- regulator:

  The regulatory framework (see
  [`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md));
  one of `"ABE"`, `"EMA"`, `"HC"`, `"GCC"`, `"FDA"`, `"NTID"`,
  `"HVNTID"`, or `"descriptive"` (no acceptance limits or pass/fail).

- model_type:

  The model for the average-BE point estimate, one of `"lmer"` (mixed
  model, for crossover/replicate designs), `"anova"` (fixed-effects, for
  parallel designs), `"isc"` (intra-subject contrasts, the FDA
  reference-scaled path), `"nlme"` (mixed model with treatment-specific
  residual variances, for crossover/replicate designs), or `"gls"`
  (generalized least squares with treatment-specific residual variances,
  for parallel designs). When `NULL` (default) it is chosen from the
  design, the regulator, and `heteroscedastic`.

- alpha:

  The significance level; the confidence interval has level `1 - alpha`
  (default `0.10` gives the 90% interval).

- subject, sequence, period:

  Column names for the subject, randomization sequence, and period. When
  `NULL` they are taken from the `PKNCAresults` object or detected from
  common column names. `sequence` may be absent. `period` may be absent
  when each subject has one row per requested endpoint (a parallel
  design), and the data are then a single period.

- design:

  An optional
  [`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md)
  object. When `NULL`, the design is classified from the subjects,
  periods, and treatments of the requested endpoints, including
  administrations where an endpoint's value is missing.

- covariates:

  An optional character vector of column names added to every model as
  additive fixed effects (numeric columns as linear terms, character or
  factor columns as factors). They must not be missing in any analyzed
  row. For a `PKNCAresults` object they must be columns of
  `as.data.frame(object)`, which means grouping columns. The
  within-subject variances used for reference scaling and the
  intra-subject contrasts do not use covariates.

- heteroscedastic:

  Logical. When `TRUE`, estimate a separate residual variance for each
  treatment (see Details).

- widen_endpoints:

  For the expanding-limits frameworks (`"EMA"`, `"HC"`, and `"GCC"`),
  endpoints whose acceptance limits widen in addition to the framework's
  own choice (the endpoints judged like Cmax for the EMA and GCC, like
  AUC for Health Canada; see
  [`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md)).
  Use it for an endpoint that the guidance widens but PKNCA cannot
  recognize from its name, such as a partial AUC of a modified-release
  product (EMA), or an endpoint that is neither a PKNCA parameter nor a
  CDISC code. Naming an endpoint for another framework is an error;
  [`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md)
  passes it to the expanding-limits frameworks only, and each adds it to
  its own choice.

- widen_default:

  For the expanding-limits frameworks, whether the framework's own
  choice of endpoints widens (the default, `TRUE`). With `FALSE` only
  the endpoints in `widen_endpoints` widen, for example none when the
  protocol did not specify widening in advance; Health Canada still
  judges Cmax by its point estimate. `FALSE` for another framework is an
  error;
  [`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md)
  applies it to the expanding-limits frameworks only.

- comparison:

  How multi-arm studies (more than two treatment arms) are analyzed:
  `"pairwise"` (the default) subsets each endpoint to the reference and
  one test arm per comparison, excluding other arms per ICH M13A section
  2.2.3 and the EMA bioequivalence guideline (CPMP/EWP/QWP/1401/98 Rev.
  1); `"all_arms"` fits a single model over all arms for every model
  type. Any other value stops with `pknca_error_be_comparison_invalid`.
  For sparse bootstraps, `"all_arms"` stops with
  `pknca_error_be_bootstrap_argument`.

## Value

A data.frame with one row per endpoint and test formulation (the columns
described in
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)).

## See also

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md),
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md),
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)
