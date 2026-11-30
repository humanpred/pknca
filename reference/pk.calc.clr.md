# Calculate renal clearance

Calculate renal clearance

## Usage

``` r
pk.calc.clr(ae, auc)
```

## Arguments

- ae:

  The amount excreted in urine (as a numeric scalar or vector)

- auc:

  The area under the curve (as a numeric scalar or vector)

## Value

The renal clearance as a number. A zero or negative `auc` gives `NA`, as
for
[`pk.calc.cl()`](https://humanpred.github.io/pknca/reference/pk.calc.cl.md);
a result of length one has the reason, "AUC is zero or negative", in its
"exclude" attribute, which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

## Details

clr is `sum(ae)/auc`.

The units for the `ae` and `auc` should match such that `ae/auc` has
units of volume/time.

## See also

[`pk.calc.ae()`](https://humanpred.github.io/pknca/reference/pk.calc.ae.md),
[`pk.calc.fe()`](https://humanpred.github.io/pknca/reference/pk.calc.fe.md)

Other Urine/Excretion parameters:
[`pk.calc.ae()`](https://humanpred.github.io/pknca/reference/pk.calc.ae.md),
[`pk.calc.erint()`](https://humanpred.github.io/pknca/reference/pk.calc.erint.md),
[`pk.calc.erlst()`](https://humanpred.github.io/pknca/reference/pk.calc.erlst.md),
[`pk.calc.ermax()`](https://humanpred.github.io/pknca/reference/pk.calc.ermax.md),
[`pk.calc.ertlst()`](https://humanpred.github.io/pknca/reference/pk.calc.ertlst.md),
[`pk.calc.ertmax()`](https://humanpred.github.io/pknca/reference/pk.calc.ertmax.md),
[`pk.calc.fe()`](https://humanpred.github.io/pknca/reference/pk.calc.fe.md),
[`pk.calc.volpk()`](https://humanpred.github.io/pknca/reference/pk.calc.volpk.md)
