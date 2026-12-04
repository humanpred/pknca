# Integrate the area above a concentration within each interval

Integrate the area above a concentration within each interval

## Usage

``` r
aucaboveintegrate_linear(conc.1, conc.2, time.1, time.2, conc_above)

aucaboveintegrate_log(conc.1, conc.2, time.1, time.2, conc_above)
```

## Arguments

- conc.1, conc.2:

  The concentration at `time.1` and `time.2`

- time.1, time.2:

  The time at the start and end of each interval

- conc_above:

  The concentration to integrate above

## Value

The area between the interpolated concentrations and `conc_above` while
the concentration is above `conc_above`
