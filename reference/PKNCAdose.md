# Create a PKNCAdose object

Create a PKNCAdose object

## Usage

``` r
PKNCAdose(data, ...)

# Default S3 method
PKNCAdose(data, ...)

# S3 method for class 'tbl_df'
PKNCAdose(data, ...)

# S3 method for class 'data.frame'
PKNCAdose(
  data,
  formula,
  route,
  rate,
  duration,
  time.nominal,
  exclude = NULL,
  ...,
  doseu = NULL,
  doseu_pref = NULL
)
```

## Arguments

- data:

  A data frame with time and the groups defined in `formula`.

- ...:

  Ignored.

- formula:

  The formula defining the `dose.amount~time|groups` where `time` is the
  time of the dosing and `dose.amount` is the amount administered at
  that time (see Details). The `time` may be numeric, or it may be a
  date-time (POSIXct) or a date (Date) when the concentration time is
  too (see the "Date-time input" section of
  [`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md)).

- route:

  Define the route of administration. The value may be either a column
  name from the `data` (checked first) or a character string of either
  `"extravascular"` or `"intravascular"` (checked second). If given as a
  column name, then every value of the column must be either
  `"extravascular"` or `"intravascular"`. If omitted, an existing
  `route` column in `data` is used (with a message) and validated;
  otherwise `"extravascular"` is assumed. A value given here replaces an
  existing `route` column.

- rate, duration:

  (optional) for `"intravascular"` dosing, the rate or duration of
  dosing. If given as a character string, it is the name of a column
  from the `data`, and if given as a number, it is the value for all
  doses. Only one may be given; if neither is given, an existing
  `duration` column in `data` is used (with a message) and validated, or
  otherwise the dose is assumed to be a bolus (`duration = 0`). If
  `rate` is given, then the dose amount must be given (the left hand
  side of the `formula`; `pknca_error_rate_without_dose` otherwise), and
  the duration of each dose is its amount divided by its rate. A missing
  dose amount or rate, or a rate of zero, gives no valid duration
  (`pknca_error_dose_invalid_duration`). A numeric duration is in the
  time unit of the analysis; a difftime duration is converted to that
  unit in
  [`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md).

- time.nominal:

  (optional) The name of the nominal time column (if the main time
  variable is actual time. The `time.nominal` is not used during
  calculations; it is available to assist with data summary and
  checking.

- exclude:

  (optional) The name of a column with doses to exclude from
  calculations and summarization. If given, the column should have
  values of `NA` or `""` for doses to include and non-empty text for
  doses to exclude.

- doseu:

  Either unit values (e.g. "mg") or column names within the data where
  units are provided.

- doseu_pref:

  Preferred units for reporting (not column names)

## Value

A PKNCAdose object that can be used for automated NCA.

## Details

The `formula` for a `PKNCAdose` object can be given three ways:
one-sided (missing left side), one-sided (missing right side), or
two-sided. Each of the three ways can be given with or without groups.
When given one-sided missing the left side, the left side can either be
omitted or can be given as a period (`.`): `~time|treatment+subject` and
`.~time|treatment+subject` are identical, and dose-related NCA
parameters will all be reported as not calculable (for example,
clearance). When given one-sided missing the right side, the right side
must be specified as a period (`.`): `dose~.|treatment+subject`, and
only a single row may be given per group. When the right side is
missing, PKNCA assumes that the same dose is given in every interval.
When given as a two-sided formula, both the dose amount and time are
used directly from the data.

A negative numeric dose amount is an error (`pknca_error_dose_negative`,
naming the rows), here and again in
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md) for
a dose made negative later (for example by
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)). A zero
or missing amount is allowed, and a row excluded with `exclude` is not
checked. A dose column that is not numeric is not checked here.

## See also

Other PKNCA objects:
[`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md),
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md),
[`PKNCAresults()`](https://humanpred.github.io/pknca/reference/PKNCAresults.md)
