# Add parentheses to a unit value, if needed

Wraps any unit string that is not a single bare unit token (anything
containing whitespace, `*`, `.`, a middle dot, `/`, `^`, `(`, `)`, or a
signed exponent following a letter, such as `"ng mL-1"`, `"ng.mL"`, or
`"mL-1"`), leaving single tokens and strings already enclosed in a
matching pair of outer parentheses unchanged. A positive exponent
written as a bare digit (`"cm3"`, `"m2"`) binds more tightly than `/`,
so it is not wrapped.

## Usage

``` r
pknca_units_add_paren(unit)
```

## Arguments

- unit:

  A character vector of unit strings

## Value

A character vector of the same length, with compound unit strings
wrapped in parentheses and `NA` values preserved
