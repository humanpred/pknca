# Compute the time to steady-state (tss)

Compute the time to steady-state (tss)

## Usage

``` r
pk.tss(
  ...,
  type = c("monoexponential", "stepwise.linear"),
  check = TRUE,
  level = 0.95
)
```

## Arguments

- ...:

  Passed to
  [`pk.tss.monoexponential()`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md)
  or
  [`pk.tss.stepwise.linear()`](https://humanpred.github.io/pknca/reference/pk.tss.stepwise.linear.md).

- type:

  The type of Tss to calculate, either `stepwise.linear` or
  `monoexponential`

- check:

  See
  [`pk.tss.data.prep()`](https://humanpred.github.io/pknca/reference/pk.tss.data.prep.md)

- level:

  Both the confidence level of the monoexponential intervals and the
  level of the stepwise linear test (see
  [`pk.tss.monoexponential()`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md)
  and
  [`pk.tss.stepwise.linear()`](https://humanpred.github.io/pknca/reference/pk.tss.stepwise.linear.md))

## Value

A data frame with columns as defined from `pk.tss.monoexponential`
and/or `pk.tss.stepwise.linear`, with an attribute `"estimates"` that
says how each estimate came about (see below).

## The estimates attribute

`attr(result, "estimates")` is a data frame with one row per estimate:
one for each output of the monoexponential method (one row for the
population Tss, or one per treatment when the selected model has a Tss
by treatment; one per subject for `popind` and `individual`; one per
treatment for `single`) and one for the stepwise linear method. Its
columns are:

- type:

  `"monoexponential"` or `"stepwise.linear"`

- output:

  The monoexponential output (`"population"`, `"popind"`,
  `"individual"`, or `"single"`), `NA` for stepwise linear

- treatment, subject:

  The treatment and subject of the estimate, or `NA` when it is for all
  of them (the stepwise linear estimate is always for all treatments)

- estimate:

  The time to steady state, the value in the result's column

- lower, upper:

  The confidence interval of the estimate, `NA` where there is none (see
  the section "Confidence intervals" of
  [`pk.tss.monoexponential()`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md);
  there is none for stepwise linear)

- level:

  The confidence level: of the interval, or for stepwise linear, of its
  test

- status:

  Why the estimate is or is not there:

  `"estimated"`

  :   Steady state is estimated within the data.

  `"not_reached"`

  :   Steady state is not observed in the data. A monoexponential
      estimate is still given: it is extrapolated from the fitted curve
      beyond the last trough. The stepwise linear estimate is `NA`: the
      slope of the troughs is significant from every start time.

  `"fit_failed"`

  :   The model could not be fit (for stepwise linear, from at least one
      start time, so steady state may have been missed); the estimate is
      `NA`.

  `"insufficient_data"`

  :   Fewer dose times than `min.points` or no residual degrees of
      freedom (stepwise linear), troughs from one subject for the
      `population`, `popind`, or `individual` output, which need
      several, or fewer than three troughs for an `individual` or
      `single` fit (which is then not run); the estimate is `NA`. When
      another output is requested, those outputs are left out of the
      result and are only in this table.

  `"no_random_effect"`

  :   `popind` was requested, but the selected population model has no
      random effect on Tss; the estimate is `NA`.

- fit_warning:

  The warnings from fitting the model that gave the estimate (separated
  by "; "), or `NA`. An estimate with a warning is still given; whether
  to report it is the caller's choice.

- message:

  Why there is no estimate or no interval, or what the status means for
  the estimate, or `NA`

The `treatment` and `subject` columns of the attribute are character,
while those of the result are factors: compare them with
[`as.character()`](https://rdrr.io/r/base/character.html).

An `NA` estimate never means "steady state not reached" by itself: use
`status`. Read the attribute from the result of the call: some later
operations drop it ([`merge()`](https://rdrr.io/r/base/merge.html),
selecting columns, [`subset()`](https://rdrr.io/r/base/subset.html),
[`cbind()`](https://rdrr.io/r/base/cbind.html)) and others keep it
unchanged (selecting rows,
[`rbind()`](https://rdrr.io/r/base/cbind.html), and dplyr verbs), so
after any operation it may be missing or describe rows that are no
longer there.

## See also

Other Time to steady-state calculations:
[`pk.tss.monoexponential()`](https://humanpred.github.io/pknca/reference/pk.tss.monoexponential.md),
[`pk.tss.stepwise.linear()`](https://humanpred.github.io/pknca/reference/pk.tss.stepwise.linear.md)
