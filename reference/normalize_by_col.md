# Normalize PKNCA results by a column of the concentration data

Normalize PKNCA results by a column of the concentration data

## Usage

``` r
normalize_by_col(object, col, unit, parameters, suffix)
```

## Arguments

- object:

  A PKNCAresults object

- col:

  The column name from PKNCAconc to use for the normalization groups

- unit:

  The unit of the previous column for normalization. Can be a column
  name in PKNCAconc (with a single non-missing unit across groups), a
  single character value, or `NULL` when `object` has no unit columns.

- parameters:

  Character vector of parameter names to normalize

- suffix:

  Suffix to add to the normalized parameter code names

## Value

The PKNCAresults object `object` with the normalized rows added to its
results (see
[`normalize()`](https://humanpred.github.io/pknca/reference/normalize.md));
the original rows are kept.
