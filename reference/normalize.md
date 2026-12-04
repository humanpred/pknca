# Normalize parameters in a PKNCAresults object or data.frame

Normalize parameters in a PKNCAresults object or data.frame

## Usage

``` r
normalize(object, norm_table, parameters, suffix)
```

## Arguments

- object:

  A PKNCAresults object or result data.frame

- norm_table:

  data.frame with group columns, normalization values (`normalization`),
  and units (`unit`)

- parameters:

  character vector of parameter names to normalize

- suffix:

  character value to add for the normalized parameter names

## Value

For a data.frame, a data.frame with one row for each row of the
requested `parameters` whose group is in `norm_table`, with the
normalized values and units and the parameter names (`PPTESTCD`)
extended with `suffix`. The original rows are not included, and rows of
a group that is not in `norm_table` are dropped. For a PKNCAresults
object, the PKNCAresults object with those rows added to its results
(the original rows are kept).
