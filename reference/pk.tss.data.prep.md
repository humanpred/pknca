# Clean up the time to steady-state parameters and return a data frame for use by the tss calculators.

Clean up the time to steady-state parameters and return a data frame for
use by the tss calculators.

## Usage

``` r
pk.tss.data.prep(
  conc,
  time,
  subject,
  treatment,
  subject.dosing,
  time.dosing,
  options = list(),
  conc.blq = NULL,
  conc.na = NULL,
  check = TRUE,
  ...
)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- subject:

  Subject identifiers (used as a random effect in the model)

- treatment:

  Treatment description (if missing, all subjects are assumed to be on
  the same treatment)

- subject.dosing:

  Subject number for dosing

- time.dosing:

  Time of dosing

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

- conc.blq:

  How to handle a BLQ value that is between above LOQ values? See
  details for description.

- conc.na:

  How to handle NA concentrations. (See
  [`clean.conc.na()`](https://humanpred.github.io/pknca/reference/clean.conc.na.md))

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

- ...:

  Discarded inputs to allow generic calls between tss methods.

## Value

a data frame with columns for `conc`entration, `time`, `subject`, and
`treatment`.

## Details

The BLQ rules (`conc.blq`, see
[`clean.conc.blq()`](https://humanpred.github.io/pknca/reference/clean.conc.blq.md))
are applied to each concentration-time profile on its own, sorted by
time: each subject in each treatment (with `subject` and `treatment`),
each subject (with `subject`), each treatment (with `treatment`), or all
the concentrations (with neither). So whether a BLQ concentration is
first, middle, or last (or before or after Tmax) depends only on its own
profile, not on other subjects or on the order of the rows. The rows are
returned in the order given.

When `check` is `TRUE`, `subject` and `treatment` may not have missing
values (`pknca_error_tss_subject_na` and
`pknca_error_tss_treatment_na`). When `check` is `FALSE`, they are not
checked, and a missing subject or treatment (`NA` or `NaN` alike) is a
value of its own for the BLQ rules: the rows without a subject in a
treatment are one profile, apart from those in another treatment.

When `subject` is given and `check` is `TRUE`, two records for the same
subject, treatment (if given), and time are an error
(`pknca_error_tss_duplicate_rows`, also of class
`pknca_error_duplicate_rows`): they are usually records that another
group column separates (such as plasma and blood), and fitting them
together gives a wrong estimate. Every record given is checked, before
missing and BLQ concentrations are handled and before the troughs are
selected, so a repeated record is an error even at a time that is not a
dose time or with a missing concentration. Without `subject`, repeated
times are pooled troughs and are allowed (with `treatment`). A dose
recorded more than once for a subject and time selects its trough once.
