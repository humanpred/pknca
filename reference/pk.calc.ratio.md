# Calculate the ratio of a parameter between two intervals

Calculate the ratio of a parameter between two intervals

## Usage

``` r
pk.calc.ratio(test, reference)
```

## Arguments

- test:

  The parameter value in the current (test) interval

- reference:

  The parameter value in the reference interval

## Value

`test/reference`, or `NA` where the reference is missing or is not above
zero (a ratio to a zero or negative reference is not interpretable). A
single `NA` for a reference that is not above zero has the reason "The
reference is zero or negative" in its "exclude" attribute; a missing
reference carries its own reason from its calculation.

## Details

Parameters built on `pk.calc.ratio()` (`ratio.*` and `mr.*`) are
registered with `unit_type = "unitless"` because they are ratios of two
quantities rather than fractions of a whole, so converting `"fraction"`
to `"%"` leaves them unchanged. Metabolite ratios (`mr.*`) take `"g/g"`
or `"mol/mol"` when their base units identify a mass or amount of
substance, and `"unitless"` otherwise.

## See also

[`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md)

## Examples

``` r
pk.calc.ratio(test = 10, reference = 20)
#> [1] 0.5
```
