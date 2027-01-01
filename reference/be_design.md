# Classify a bioequivalence crossover design

`be_design()` inspects the treatment-by-period pattern of a crossover
study and reports the design type, the replication of the reference and
test formulations, and which regulatory frameworks are feasible.
Reference scaling (EMA/HC/GCC/FDA) requires the reference to be
replicated; the narrow therapeutic index frameworks additionally require
the test to be replicated.

## Usage

``` r
be_design(data, subject, sequence, period, treatment, reference_value)
```

## Arguments

- data:

  A long data.frame with one row per subject and period for a single
  endpoint (filter long NCA results to one `PPTESTCD` first).

- subject, sequence, period, treatment:

  Column names (length-1 character) identifying the subject,
  randomization sequence, period, and treatment. `sequence` may be `NA`
  to derive it from the treatment-by-period pattern.

- reference_value:

  The value of `treatment` that is the reference formulation.

## Value

An object of class `be_design`: a list with elements `design` (one of
`"parallel"`, `"2x2x2"`, `"full_replicate"`, `"partial_replicate"`,
`"other"`), `n_sequences`, `n_periods`, `n_treatments`, `n_subjects`,
`sequences`, `treatments`, `reference`, `replicate_reference`,
`replicate_test`, `reps_reference`, `reps_test`,
`n_replicated_reference`, `n_replicated_test`, `balanced`, `feasible` (a
named logical vector for `abe`, `abel`, `rsabe`, `ntid`, `hvntid`), and
`recommended_model_type`. A formulation is replicated when at least one
sequence gives it two or more times together with another formulation
(`replicate_reference` for the reference, and `replicate_test` when
every test formulation is replicated in at least one sequence); the RR
and TT sequences of Balaam's design do not replicate, so it is
`"2x2x2"`. A design where no subject receives two formulations (RR/TT)
is `"parallel"`, with repeated measures. `n_replicated_reference` is the
number of subjects who received the reference at least twice and another
formulation at least once; `n_replicated_test` is the same count per
test formulation (the smallest across test formulations when there are
several). `reps_reference` and `reps_test` are informational medians,
over subjects, of the number of administrations (the smallest
per-formulation median for `reps_test`). When `replicate_reference` is
`TRUE` and `n_replicated_reference < 12`, a warning of class
`pknca_warning_be_few_replicated_subjects` is signaled without changing
`design` or `feasible`.

## See also

[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md)

Other Bioequivalence:
[`be_assess()`](https://humanpred.github.io/pknca/reference/be_assess.md),
[`be_compare()`](https://humanpred.github.io/pknca/reference/be_compare.md),
[`be_dataset()`](https://humanpred.github.io/pknca/reference/be_dataset.md),
[`be_expand_limits()`](https://humanpred.github.io/pknca/reference/be_expand_limits.md),
[`be_extract_param()`](https://humanpred.github.io/pknca/reference/be_extract_param.md),
[`be_fit_model_single()`](https://humanpred.github.io/pknca/reference/be_fit_model_single.md),
[`be_fit_models()`](https://humanpred.github.io/pknca/reference/be_fit_models.md),
[`be_regulator()`](https://humanpred.github.io/pknca/reference/be_regulator.md),
[`be_table()`](https://humanpred.github.io/pknca/reference/be_table.md),
[`be_within_var()`](https://humanpred.github.io/pknca/reference/be_within_var.md)

## Examples

``` r
d <- data.frame(
  subject = rep(1:12, each = 4),
  period = rep(1:4, times = 12),
  sequence = rep(c("TRTR", "RTRT"), each = 24),
  treatment = c(
    rep(c("T", "R", "T", "R"), 6),
    rep(c("R", "T", "R", "T"), 6)
  )
)
be_design(d, "subject", "sequence", "period", "treatment", reference_value = "R")
#> Bioequivalence design: full_replicate
#>   2 sequence(s) (RTRT, TRTR), 4 period(s), 2 treatment(s), 12 subject(s), balanced
#>   Reference "R" replicated: TRUE (12 subject(s) >= 2, median 2); test replicated: TRUE (12 subject(s) >= 2, median 2)
#>   Feasible frameworks: ABE, ABEL, RSABE, NTID, HVNTID
```
