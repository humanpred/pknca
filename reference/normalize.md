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

  data.frame with optional group columns matching group columns of
  `object`, a positive finite numeric `normalization` column, and
  (required when `object` has unit columns `PPORRESU` or `PPSTRESU`) a
  non-missing character `unit` column. Each row's unit labels the
  results it normalizes, so the units of the results may differ by
  group. A table with no group columns must have a single row, which is
  applied to all requested rows.

- parameters:

  character vector of parameter names to normalize

- suffix:

  character value to add for the normalized parameter names

## Value

For a data.frame, a data.frame with one row for each row of the
requested `parameters`, with the normalized values and units and the
parameter names (`PPTESTCD`) extended with `suffix`. The original rows
are not included. A requested parameter that is not in the results, or a
group of the requested rows that is not in `norm_table`, is an error;
filter the results first to normalize only some groups. A normalized
name (`parameters` with `suffix`) that is already in the results or is a
registered parameter is an error. For a PKNCAresults object, the
PKNCAresults object with those rows added to its results (the original
rows are kept), and each normalized parameter recorded with its base
parameter in its `normalized_parameters` element; the normalized
parameters are kept by `as.data.frame(..., filter_requested = TRUE)` and
summarized by [`summary()`](https://rdrr.io/r/base/summary.html) using
their base parameter's summary instructions. For sparse PK, the standard
errors and degrees of freedom (`*_se`, `*_df`) are not normalized with
their parameters, so a normalized sparse parameter is summarized without
its standard error. In the CDISC output
(`as.data.frame(out_format = "cdisc")`), a normalized parameter has its
PKNCA name as `PPTESTCD` and no `PPTEST`.
