# Compare a bioequivalence dataset across regulatory frameworks

`be_compare()` runs
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
under several regulatory frameworks and stacks the results, so the same
study can be judged side by side under the different reference-scaling
rules. Frameworks that the design does not support (for example NTID on
a partial replicate) are skipped with a warning. When every framework
fails because the data give no usable estimate (for example no degrees
of freedom; an error of class `pknca_error_be_not_estimable`), that
error is raised. Rows for the `"descriptive"` framework have `NA` in the
decision columns.

## Usage

``` r
be_compare(
  object,
  reference_col,
  reference_value,
  endpoints = c("cmax", "aucinf.obs", "aucinf.pred", "auclast"),
  regulators = c("ABE", "EMA", "HC", "GCC", "FDA"),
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
  min_replicates = NULL,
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

- regulators:

  A character vector of regulatory frameworks to compare (see
  [`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md)).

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
  `be_compare()` passes it to the expanding-limits frameworks only, and
  each adds it to its own choice.

- widen_default:

  For the expanding-limits frameworks, whether the framework's own
  choice of endpoints widens (the default, `TRUE`). With `FALSE` only
  the endpoints in `widen_endpoints` widen, for example none when the
  protocol did not specify widening in advance; Health Canada still
  judges Cmax by its point estimate. `FALSE` for another framework is an
  error; `be_compare()` applies it to the expanding-limits frameworks
  only.

- min_replicates:

  For sparse-bootstrap results (`PKNCAresults_sparse_bootstrap`), the
  minimum number of finite bootstrap replicate ratios required per
  endpoint and test formulation; `NULL` (the default) is `0.9`. A value
  in `(0, 1]` is a fraction of `n_boot` (the required count is
  `ceiling(min_replicates * n_boot)`, so `1` requires every replicate);
  a value greater than `1` must be a whole count; anything else stops
  with `pknca_error_be_min_replicates_invalid`. Fewer surviving
  replicates stop with `pknca_error_be_bootstrap_too_few_replicates`.
  For inputs that are not a sparse bootstrap, any value stops with
  `pknca_error_be_min_replicates_not_bootstrap`.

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

An object of class `be_compare` (a data.frame) with the
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)
columns for every endpoint, test formulation, and regulator.

## See also

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_design()`](https://humanpred.github.io/pknca/reference/be_design.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md),
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md),
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md),
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)

## Examples

``` r
set.seed(1)
nsub <- 24
seqs <- rep(c("TRTR", "RTRT"), length.out = nsub)
b <- stats::rnorm(nsub, sd = 0.4)
d <- do.call(rbind, lapply(seq_len(nsub), function(i) {
  trt <- strsplit(seqs[i], "")[[1]]
  data.frame(
    subject = i, sequence = seqs[i], period = seq_along(trt), treatment = trt,
    PPTESTCD = "auclast",
    PPORRES = exp(log(100) + ifelse(trt == "T", 0.04, 0) + b[i] +
                    stats::rnorm(length(trt), sd = 0.45))
  )
}))
be_compare(d, reference_col = "treatment", reference_value = "R",
           endpoints = "auclast", regulators = c("EMA", "HC", "GCC", "FDA"))
#> Warning: Units were not found in the data; `units` is `NA`. Supply units via a PKNCAresults object or `PPSTRESU`/`PPORRESU` columns.
#> Bioequivalence comparison across EMA, HC, GCC, FDA (90% CI, comparison: pairwise)
#> 
#>  regulator endpoint test gmr_percent ci_lower ci_upper cvwr_percent  rule
#>        EMA  auclast    T          98    85.72   112.04        34.11   ABE
#>         HC  auclast    T          98    85.72   112.04        34.11  ABEL
#>        GCC  auclast    T          98    85.72   112.04        34.11   ABE
#>        FDA  auclast    T          98    85.48   112.35        34.11 RSABE
#>  limit_lower limit_upper criterion pass
#>        80.00      125.00        NA TRUE
#>        77.71      128.68        NA TRUE
#>        80.00      125.00        NA TRUE
#>           NA          NA  -0.05022 TRUE
```
