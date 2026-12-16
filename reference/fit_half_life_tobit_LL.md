# Negative log-likelihood and gradient for Tobit half-life regression

Helper functions used by
[`fit_half_life_tobit()`](https://humanpred.github.io/pknca/reference/fit_half_life_tobit.md)
via [`stats::optim()`](https://rdrr.io/r/stats/optim.html).
Parameterized in Olsen's (1978) coordinates `alpha = a / sigma`,
`beta = b / sigma`, and `h = 1 / sigma` (passed as `log_h = log(h)` so
`h > 0` is unconstrained), where the mean log-concentration is
`a - b * time`. In `(alpha, beta, h)` the Tobit log-likelihood is
globally concave. For observations above the LLOQ, the normal density
contributes to the likelihood; for censored (BLQ) observations, the
normal CDF up to the LLOQ contributes.

## Usage

``` r
fit_half_life_tobit_LL(par, log_conc, time, mask_blq, log_lloq)

fit_half_life_tobit_grad(par, log_conc, time, mask_blq, log_lloq)
```

## Arguments

- par:

  A 3-element numeric vector: `c(alpha, beta, log_h)` where
  `h = exp(log_h) = 1 / sigma`, `alpha = a * h`, and `beta = b * h`.

- log_conc:

  Natural log of observed concentration (may be `-Inf` for BLQ; those
  values are not used when `mask_blq` is `TRUE`)

- time:

  Numeric time vector (typically centered at a reference time)

- mask_blq:

  Logical vector; `TRUE` where the observation is below the LLOQ

- log_lloq:

  Natural log of the lower limit of quantification

## Value

For `fit_half_life_tobit_LL()`, the negative sum of the log-likelihood
(a scalar). For `fit_half_life_tobit_grad()`, a length-3 numeric vector
of partial derivatives with respect to `par`.

## See also

[`fit_half_life_tobit()`](https://humanpred.github.io/pknca/reference/fit_half_life_tobit.md)
