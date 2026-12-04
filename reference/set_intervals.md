# Set Intervals

Takes in two objects, the PKNCAdata object and the proposed intervals.
It will then check that the intervals are valid, given the data object.
If the intervals are valid, it will set them in the object, completed as
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
completes them (see
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md)):
a parameter that the intervals do not name is added as a column that
does not request it. When the units table of the object is the one
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)
builds (see
[`pknca_units_table()`](https://humanpred.github.io/pknca/reference/pknca_units_table.md)),
a requested parameter that has no row in it, such as one registered with
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md)
after the object was built, gets its rows. A units table given to
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md),
or a built one that was edited, is kept as it is. It will return the
data object with the intervals set.

## Usage

``` r
set_intervals(data, intervals)
```

## Arguments

- data:

  PKNCAdata object

- intervals:

  Proposed intervals

## Value

The data object with the intervals set.

## Details

With date-time data, `start` and `end` may be date-times; they are kept
as given and converted to numeric time relative to each group's time
reference by
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md) (see
the "Date-time input" section of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)).
