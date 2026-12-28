# Determine dose normalized NCA parameter

Determine dose normalized NCA parameter

## Usage

``` r
pk.calc.dn(parameter, dose)
```

## Arguments

- parameter:

  Parameter to dose normalize

- dose:

  Dose in units compatible with `parameter`

## Value

A number for the dose-normalized parameter. A missing or zero `dose`
gives `NA`; a result of length one has the reason (`"Dose is missing"`
or `"Dose is zero"`) in its `"exclude"` attribute, which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

## Details

Direct calls are vectorized over `parameter` and `dose`
(`parameter / dose`). When called through
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
`dose` is the total dose in the interval (`totdose`, the sum of all
doses in the interval).

## Examples

``` r
pk.calc.dn(90, 10)
#> [1] 9
```
