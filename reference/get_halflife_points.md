# Determine which concentrations were used for half-life calculation

Determine which concentrations were used for half-life calculation

## Usage

``` r
get_halflife_points(object)
```

## Arguments

- object:

  A PKNCAresults or PKNCAdata object

## Value

A logical vector with one value per row of the concentration data:
`TRUE` if the observation was used in a half-life fit that was not
excluded, `FALSE` if it was not used in an interval where half-life was
calculated (including observations outside the fitted time range,
missing concentrations, BLQ or zero concentrations under `"log-linear"`
half-life, BLQ concentrations without an LLOQ under `"tobit"` half-life,
and every observation in an interval whose half-life failed or was
excluded), and `NA` if half-life was not calculated for the interval or
if the row was excluded from all calculations. For sparse PK, half-life
is fitted on the mean profile, and every non-missing individual sample
at a time used in that fit is marked `TRUE`. The points are those of the
concentration data: a point that imputation adds to an interval (see the
`impute` argument of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md))
has no row, so when one enters the fit, `lambda.z.n.points` counts it
and the result does not. When no interval calculates a half-life, every
value is `NA`.

## Examples

``` r
o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
o_nca <- pk.nca(o_data)
get_halflife_points(o_nca)
#>   [1] FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE  TRUE FALSE
#>  [13] FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE  TRUE  TRUE FALSE FALSE
#>  [25] FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE  TRUE FALSE FALSE FALSE
#>  [37] FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE
#>  [49] FALSE FALSE FALSE  TRUE  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE  TRUE
#>  [61]  TRUE  TRUE  TRUE  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE FALSE FALSE
#>  [73] FALSE  TRUE  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE
#>  [85]  TRUE  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE
#>  [97]  TRUE  TRUE  TRUE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE  TRUE
#> [109]  TRUE  TRUE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE
#> [121]  TRUE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE  TRUE
```
