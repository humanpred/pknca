# Assign units to PKNCA results and convert them to the preferred units

[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md) runs
this as the last step of making its results, with the units table of the
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
object. Run it again on the results to report them in other units
without recalculating: give a new `units` table, made with
[`pknca_units_table()`](https://humanpred.github.io/pknca/reference/pknca_units_table.md)
(for example with its `conversions` argument).

## Usage

``` r
pknca_unit_conversion(object, ...)

# S3 method for class 'PKNCAresults'
pknca_unit_conversion(
  object,
  units = object$data$units,
  ...,
  allow_partial_missing_units = PKNCA.choose.option(name = "allow_partial_missing_units",
    options = object$data$options)
)

# S3 method for class 'data.frame'
pknca_unit_conversion(object, units, ..., allow_partial_missing_units = FALSE)
```

## Arguments

- object:

  The results: a `PKNCAresults` object or a data.frame with `PPTESTCD`
  and `PPORRES` columns (and the grouping columns of the units table, if
  it has any)

- ...:

  Passed to the methods

- units:

  The units table, as made by
  [`pknca_units_table()`](https://humanpred.github.io/pknca/reference/pknca_units_table.md).
  For a `PKNCAresults` object, the default is the units table of the
  `PKNCAdata` object used to calculate it. When `NULL`, `object` is
  returned unchanged.

- allow_partial_missing_units:

  Should missing units be allowed for some but not all parameters? For a
  `PKNCAresults` object, the default is the option of the `PKNCAdata`
  object used to calculate it (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)).

## Value

`object` with its units assigned and converted. For a `PKNCAresults`
object, `units` also becomes the units table of its `PKNCAdata` object,
so that the object describes its own units. Its provenance is renewed
when it was valid; when the object was modified after it was made (for
example by
[`dplyr::filter()`](https://dplyr.tidyverse.org/reference/filter.html)),
the provenance hash is marked `"unit converted from <hash>"` instead, so
[`checkProvenance()`](https://humanpred.github.io/pknca/reference/checkProvenance.md)
still gives `FALSE`.

## Details

The original results (`PPORRES`) are never changed. The units columns
(`PPORRESU`, `PPSTRESU`) and the converted results (`PPSTRES`) are
replaced each time, so a conversion is always from the original results
and a second conversion does not compound the first.

## See also

[`pknca_units_table()`](https://humanpred.github.io/pknca/reference/pknca_units_table.md)

## Examples

``` r
d_conc <- as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1, ]
o_conc <- PKNCAconc(d_conc, conc~Time|Subject, concu = "mg/L", timeu = "hr")
o_dose <- PKNCAdose(d_conc[d_conc$Time == 0, ], Dose~Time|Subject, doseu = "mg/kg")
o_nca <- pk.nca(PKNCAdata(o_conc, o_dose))
if (requireNamespace("units", quietly = TRUE)) {
  # Report the concentrations in ng/mL instead of mg/L
  units_ng <-
    pknca_units_table(
      as_PKNCAdata(o_nca),
      conversions = data.frame(PPORRESU = "mg/L", PPSTRESU = "ng/mL")
    )
  o_nca_ng <- pknca_unit_conversion(o_nca, units = units_ng)
  as.data.frame(o_nca_ng)[as.data.frame(o_nca_ng)$PPTESTCD == "cmax", ]
}
#> # A tibble: 1 × 10
#>   Subject start   end PPTESTCD PPORRES PPANMETH        exclude PPORRESU PPSTRESU
#>   <ord>   <dbl> <dbl> <chr>      <dbl> <chr>           <chr>   <chr>    <chr>   
#> 1 1           0   Inf cmax        10.5 Imputation: st… NA      mg/L     ng/mL   
#> # ℹ 1 more variable: PPSTRES <dbl>
```
