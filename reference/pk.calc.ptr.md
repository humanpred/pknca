# Determine the peak-to-trough ratio

Determine the peak-to-trough ratio

## Usage

``` r
pk.calc.ptr(cmax, ctrough)
```

## Arguments

- cmax:

  The maximum observed concentration

- ctrough:

  The last concentration in an interval

## Value

The ratio of cmax to ctrough (if ctrough == 0, NA). A result of length
one that is `NA` because of missing or unusable data has the reason in
its "exclude" attribute, which
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
reports.

## Details

`ptr` is `cmax/ctrough`. It is registered with `unit_type = "unitless"`
because it is a ratio of two concentrations rather than a fraction of a
whole, so converting `"fraction"` to `"%"` leaves it unchanged.

## See also

Other Multiple-dose PK parameters:
[`pk.calc.deg.fluc()`](https://humanpred.github.io/pknca/reference/pk.calc.deg.fluc.md)
