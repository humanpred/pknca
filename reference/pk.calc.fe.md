# Calculate fraction excreted (typically in urine or feces)

Calculate fraction excreted (typically in urine or feces)

## Usage

``` r
pk.calc.fe(ae, dose)
```

## Arguments

- ae:

  The amount excreted (as a numeric scalar or vector)

- dose:

  The dose (as a numeric scalar or vector)

## Value

The fraction of dose excreted. A missing or zero `dose` gives `NA`; a
result of length one has the reason (`"Dose is missing"` or
`"Dose is zero"`) in its `"exclude"` attribute, which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

## Details

`fe` is `sum(ae) / dose`. The units for `ae` and `dose` should be the
same so that `ae / dose` is a unitless fraction. When called through
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
`dose` is the total dose in the interval (`totdose`, the sum of all
doses in the interval).

## See also

[`pk.calc.ae()`](https://humanpred.github.io/pknca/reference/pk.calc.ae.md),
[`pk.calc.clr()`](https://humanpred.github.io/pknca/reference/pk.calc.clr.md)

Other Urine/Excretion parameters:
[`pk.calc.ae()`](https://humanpred.github.io/pknca/reference/pk.calc.ae.md),
[`pk.calc.clr()`](https://humanpred.github.io/pknca/reference/pk.calc.clr.md),
[`pk.calc.erint()`](https://humanpred.github.io/pknca/reference/pk.calc.erint.md),
[`pk.calc.erlst()`](https://humanpred.github.io/pknca/reference/pk.calc.erlst.md),
[`pk.calc.ermax()`](https://humanpred.github.io/pknca/reference/pk.calc.ermax.md),
[`pk.calc.ertlst()`](https://humanpred.github.io/pknca/reference/pk.calc.ertlst.md),
[`pk.calc.ertmax()`](https://humanpred.github.io/pknca/reference/pk.calc.ertmax.md),
[`pk.calc.volpk()`](https://humanpred.github.io/pknca/reference/pk.calc.volpk.md)
