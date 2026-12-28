# Record session information as object provenance

Adds a `"provenance"` attribute (class `"provenance"`) containing
`sessionInfo`, `datetime`, and `sysInfo` from the session that created
the object.

## Usage

``` r
addProvenance(object, replace = FALSE)
```

## Arguments

- object:

  The object to add provenance to

- replace:

  Replace provenance if the object already has a provenance attribute.
  (If the object already has provenance and `replace` is `FALSE`, then
  an error will be raised.)

## Value

`object` with a `"provenance"` attribute added
