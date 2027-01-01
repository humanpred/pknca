# Convert an object into a PKNCAconc object

Convert an object into a PKNCAconc object

## Usage

``` r
as_PKNCAconc(x, ...)

as_PKNCAdose(x, ...)

as_PKNCAdata(x, ...)

as_PKNCAresults(x, ...)
```

## Arguments

- x:

  The object to convert

- ...:

  Passed to subsequent methods

## Value

A converted object

## Functions

- `as_PKNCAdose()`: Convert an object into a PKNCAdose object

- `as_PKNCAdata()`: Convert an object into a PKNCAdata object. For a
  `PKNCAresults` object, the returned `PKNCAdata` carries the
  per-analysis options passed to `PKNCAdata(options = )` (an empty list
  when none were given) rather than the full option snapshot recorded by
  [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md).

- `as_PKNCAresults()`: Convert an object into a PKNCAresults object
