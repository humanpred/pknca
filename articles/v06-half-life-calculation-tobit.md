# Half-life calculation with Tobit regression

``` r

library(PKNCA)
#> 
#> Attaching package: 'PKNCA'
#> The following object is masked from 'package:stats':
#> 
#>     filter
```

## Half-life calculation with Tobit regression

Half-life calculation with Tobit regression allows inclusion of
concentrations that are below the lower limit of quantification in the
half-life estimate.

### Comparison to semi-log regression

Typical half-life calculation uses curve-stripping semi-log regression
of the natural logarithm of the concentration by time. Based on the use
of the logarithm of the concentration, concentrations below the lower
limit of quantification (LLOQ) which are set to zero are ignored.

Tobit regression allows inclusion of the concentrations below the LLOQ
in the half-life calculation. Tobit regression for half-life is
equivalent to using Beal’s M3 method in population pharmacokinetic (PK)
models.

With Tobit regression, a line is fit using maximum likelihood. For
points above the LLOQ, the likelihood is based on the probability
density at the observed concentration. For points below the LLOQ, the
likelihood is based on the cumulative probability distribution function
from negative infinity to the limit of quantification.

### Automatic point selection

#### Automatic point selection with semi-log regression

With semi-log regression, the typical method used to automatically
select concentrations for inclusion in the half-life estimate is to:

1.  Omit all concentrations that are missing.
2.  Omit all concentrations that are below the LLOQ.
3.  Omit all concentrations at or before the end of the last dose
    (including any infusion duration), if dosing information is
    provided; through
    [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
    this includes a dose such as an infusion that started before the
    interval and is still running at its start.
4.  Restrict candidate points to those after T_(max) (or at or after
    T_(max) when `allow.tmax.in.half.life = TRUE`) and at or after
    `min.hl.start.time` (default 0, which does not restrict them).
    T_(max) and T_(last) are determined before the end-of-dose filter is
    applied.
5.  Estimate the half-life for each trailing set of points ending at
    T_(last) that includes at least `min.hl.points` (default 3, so the
    smallest set starts at the third-to-last measurement, two measures
    before T_(last)) and at most `max.hl.points` (default `Inf`, no
    upper limit) points.
6.  Select the best half-life with the following criteria, in order:
    1.  The adjusted r-squared must be strictly within a tolerance
        factor (`adj.r.squared.factor`, default 0.0001) of the largest
        adjusted r-squared across all candidate sets (or equal to it).
        Setting the `r.squared.factor` option selects on the unadjusted
        r-squared instead; see the “Half-Life Calculation” vignette.
    2.  The $`\lambda_z`$ value (slope for the half-life line) must be
        positive; in other words, the half-life slope must be
        decreasing.
    3.  If multiple choices of points fit the above criteria, choose the
        one with the most concentration measurements included.

For comparison with PKNCA, note that Phoenix WinNonlin switches the
order for selection of 6.1 and 6.2 above. So, if the best adjusted
r-squared is for an increasing slope but there is another adjusted
r-squared with a decreasing slope, Phoenix will report the half-life.

#### Automatic point selection with Tobit regression

With Tobit regression, the method is generally similar to the semi-log
regression with two changes. The first change is that concentrations
below the LLOQ are retained in the estimate as left-censored values. The
second change is that the adjusted r-squared is not possible to
calculate when including points below the LLOQ, so the adjusted residual
standard deviation of the Tobit fit (`adj.tobit.residual`) is minimized
instead. Neither `adj.r.squared.factor` nor `r.squared.factor` applies
to `hl_method = "tobit"`; its tolerance is `adj.tobit.residual.factor`
(default 0, the exact best set).

The selection method below results in effectively the same estimates for
half-life when all points are above the LLOQ and improved estimates for
half-life when some points are below the LLOQ. Future research may
investigate optimization of this method.

The steps for Tobit regression are:

1.  Omit all concentrations that are missing.
2.  Omit all concentrations at or before the end of the last dose
    (including any infusion duration), if dosing information is
    provided; through
    [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
    this includes a dose such as an infusion that started before the
    interval and is still running at its start. Under manual selection
    (`include_half.life` or `manually.selected.points = TRUE`),
    supplying any observation with a time and a concentration (including
    a BLQ observation, whether or not it has an LLOQ) at or before the
    end of the last dose raises an error
    (`pknca_error_halflife_manual_before_end_of_dose`).
3.  Restrict candidate points to those after T_(max) (or at or after
    T_(max) when `allow.tmax.in.half.life = TRUE`) and at or after
    `min.hl.start.time` (default 0, which does not restrict them).
    T_(max) and T_(last) are determined from the measured (positive)
    concentrations before the end-of-dose filter is applied. Any BLQ
    observation (`conc <= 0`) whose LLOQ is missing is omitted with a
    warning because it cannot be left-censored; measured concentrations
    (`conc > 0`) with a missing LLOQ are kept as above-LLOQ
    observations.
4.  Estimate the half-life for each candidate trailing set of points
    ending at the last remaining measurement. Concentrations below the
    LLOQ anywhere within the set are retained and treated as
    left-censored. Only above-LLOQ concentrations count toward
    `min.hl.points` (default 3) and `max.hl.points` (default `Inf`, no
    upper limit; must be greater than `min.hl.points` under automatic
    selection), so a set is fit only if it includes between
    `min.hl.points` and `max.hl.points` above-LLOQ concentrations (a set
    may start on a BLQ observation preceding an above-LLOQ point). A set
    also needs more than 2 points at or before T_(last), without which
    its adjusted residual (`adj.tobit.residual`, see below) is undefined
    and it cannot be selected. Each fit is estimated by maximum
    likelihood with
    [`stats::optim()`](https://rdrr.io/r/stats/optim.html) (method
    `"BFGS"` with the analytic gradient); the `tobit_optim_control`
    option passes control parameters to the optimizer.
5.  Select the best half-life with the following criteria, in order (the
    same order as the semi-log regression):
    1.  Sets of points where `adj.tobit.residual` is `NA` (at most 2
        points at or before T_(last)) are removed from consideration.
    2.  Keep the set with the smallest
        `adj.tobit.residual * n ^ (-tobit_n_points_penalty)` over all
        remaining sets, whatever their $`\lambda_z`$, and every set
        strictly within `adj.tobit.residual.factor` of it, where
        `adj.tobit.residual = tobit.residual * sqrt((n_tlast - 1) / (n_tlast - 2))`
        adjusts the residual standard deviation of the Tobit fit on the
        log-concentration scale using the square root of the adjusted
        r-squared degrees-of-freedom factor (`n_tlast` is the number of
        points in the set at or before T_(last), or all points in the
        set when T_(last) is `NA`), and `n` (`lambda.z.n.points`) is the
        total number of points in the set. The `tobit_n_points_penalty`
        option (default 0, must be non-negative) controls any additional
        preference for larger windows: 0 is neutral (selecting on
        `adj.tobit.residual` directly) and positive values favor larger
        windows. The `adj.tobit.residual.factor` option (default 0, must
        be non-negative) sets the additive tolerance on this criterion
        scale (log-concentration SD units); 0 selects only windows
        matching the exact minimum.
    3.  Among those, sets where the $`\lambda_z`$ value (slope for the
        half-life line) is not positive are removed; in other words, the
        half-life slope must be decreasing. If none remain, no half-life
        is calculated.
    4.  Select the remaining set with the most total points included
        (`lambda.z.n.points`).

## Comparison of Tobit and semi-log regression

In almost all scenarios, Tobit regression using the algorithm above
improves the half-life estimate compared to semi-log regression. In the
figure below, concentration-time profiles were simulated with 1-, 2-,
and 3-compartment linear PK models with intravenous or extravascular
administration and a variety of compartmental model parameters. The true
half-life was calculated based on the compartmental model parameters.
Then, the ratio of the estimated to true half-life was calculated.
Values closer to 1 indicate a better fit and values farther from 1
indicate a poorer fit.

![The empirical cumulative distribution function for ratio of estimated
to theoretical half-lives for Tobit regression (aqua line) and semi-log
regression (red line) are
shown.](v06-half-life-calculation-tobit_figure_1.svg)

The empirical cumulative distribution function for ratio of estimated to
theoretical half-lives for Tobit regression (aqua line) and semi-log
regression (red line) are shown.

Tobit regression performs universally better than least-squares up to
the estimated theoretical half-life, and better at \>2-fold above the
theoretical half-life while least-squares performs slightly better
between the theoretical and 2-fold above. The fact that the Tobit
regression cumulative distribution function is closer to 1 across the
range of simulations indicates that Tobit regression provides better
half-life estimate across a broad range of data.

## Usage

### Basic usage: a single subject

The `hl_method` argument to
[`pk.calc.half.life()`](https://humanpred.github.io/pknca/reference/pk.calc.half.life.md)
selects the estimation method. When using `"tobit"`, the `lloq` argument
is required and must be either a scalar (one LLOQ applied to all
observations) or a vector the same length as `conc`.

#### Example 1: All observations above the LLOQ

When no observations are below the LLOQ, Tobit and log-linear regression
produce essentially the same answer.

``` r

conc_no_blq <- c(10, 5, 2.5, 1.25, 0.625)
time_points  <- c(0,  1, 2,   3,    4)
lloq         <- 0.1   # well below all observations

hl_loglinear <- pk.calc.half.life(
  conc = conc_no_blq,
  time = time_points,
  allow.tmax.in.half.life = TRUE
)

hl_tobit <- pk.calc.half.life(
  conc = conc_no_blq,
  time = time_points,
  lloq = lloq,
  hl_method = "tobit",
  allow.tmax.in.half.life = TRUE
)

cat("Log-linear half-life:", round(hl_loglinear$half.life, 3), "\n")
#> Log-linear half-life: 1
cat("Tobit half-life:     ", round(hl_tobit$half.life, 3),    "\n")
#> Tobit half-life:      1
```

Note the columns that are returned:

``` r

# Log-linear returns r-squared and related diagnostics
names(hl_loglinear)
#>  [1] "lambda.z"            "r.squared"           "adj.r.squared"      
#>  [4] "lambda.z.corrxy"     "lambda.z.time.first" "lambda.z.time.last" 
#>  [7] "lambda.z.n.points"   "clast.pred"          "half.life"          
#> [10] "span.ratio"          "tmax"                "tlast"

# Tobit returns tobit.residual and BLQ point counts instead
names(hl_tobit)
#>  [1] "lambda.z"              "lambda.z.time.first"   "lambda.z.time.last"   
#>  [4] "lambda.z.n.points"     "lambda.z.n.points.blq" "clast.pred"           
#>  [7] "half.life"             "span.ratio"            "tobit.residual"       
#> [10] "adj.tobit.residual"    "tmax"                  "tlast"
```

#### Example 2: BLQ observations after T_(last)

When observations after T_(last) are below the LLOQ, the log-linear
method drops them entirely. Tobit regression retains them as
left-censored observations, which can provide a better estimate.

``` r

lloq <- 1.0
conc_true  <- c(10, 5, 2.5, 1.25, 0.5, 0.2)
time_points <- c(0,  1, 2,   3,    4,   5)
# Observations below the LLOQ are reported as zero
conc_obs <- ifelse(conc_true < lloq, 0, conc_true)

cat("Observed concentrations:", conc_obs, "\n")
#> Observed concentrations: 10 5 2.5 1.25 0 0
cat("LLOQ:", lloq, "\n")
#> LLOQ: 1
cat("Number of BLQ observations:", sum(conc_obs < lloq), "\n")
#> Number of BLQ observations: 2

hl_loglinear <- pk.calc.half.life(
  conc = conc_obs,
  time = time_points,
  allow.tmax.in.half.life = TRUE
)

hl_tobit <- pk.calc.half.life(
  conc = conc_obs,
  time = time_points,
  lloq = lloq,
  hl_method = "tobit",
  allow.tmax.in.half.life = TRUE
)

cat("\nLog-linear (drops BLQ):\n")
#> 
#> Log-linear (drops BLQ):
cat("  Half-life:      ", round(hl_loglinear$half.life, 3), "\n")
#>   Half-life:       1
cat("  Points used:    ", hl_loglinear$lambda.z.n.points, "\n")
#>   Points used:     4

cat("\nTobit (includes BLQ as censored):\n")
#> 
#> Tobit (includes BLQ as censored):
cat("  Half-life:      ", round(hl_tobit$half.life, 3), "\n")
#>   Half-life:       1
cat("  Total points:   ", hl_tobit$lambda.z.n.points, "\n")
#>   Total points:    6
cat("  BLQ points:     ", hl_tobit$lambda.z.n.points.blq, "\n")
#>   BLQ points:      2
cat("  Tobit residual: ", round(hl_tobit$tobit.residual, 4), "\n")
#>   Tobit residual:  0
```

### Using the global option

To use Tobit regression for all half-life calculations in a session, set
the global option. Calculations that do not explicitly set `hl_method`
will then use Tobit regression by default.

``` r

PKNCA.options(hl_method = "tobit")

# Now all pk.calc.half.life() calls default to Tobit
# Reset to the package default when done:
PKNCA.options(default = TRUE)
```

### Full NCA workflow with PKNCAdata

When running a full NCA, provide the LLOQ through the `lloq` argument to
[`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md).
It is then automatically passed to
[`pk.calc.half.life()`](https://humanpred.github.io/pknca/reference/pk.calc.half.life.md)
when the Tobit method is selected (here via the `hl_method` option).
`lloq` may be a numeric scalar applied to all observations or the name
of a column in the concentration data giving a per-observation LLOQ.

``` r

lloq <- 1.0
conc_true <- c(10, 5, 2.5, 1.25, 0.5, 0.2)
d_conc <- data.frame(
  subject = 1L,
  time = c(0, 1, 2, 3, 4, 5),
  # Observations below the LLOQ are reported as zero
  conc = ifelse(conc_true < lloq, 0, conc_true)
)
d_dose <- data.frame(subject = 1L, time = 0, dose = 100)

o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = lloq)
o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
o_data <- PKNCAdata(
  o_conc, o_dose,
  intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
  options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
)
o_result <- pk.nca(o_data)
as.data.frame(o_result)[, c("PPTESTCD", "PPORRES")]
#> # A tibble: 12 × 2
#>    PPTESTCD              PPORRES
#>    <chr>                   <dbl>
#>  1 tmax                    0    
#>  2 tlast                   3    
#>  3 lambda.z                0.693
#>  4 lambda.z.time.first     1    
#>  5 lambda.z.time.last      5    
#>  6 lambda.z.n.points       5    
#>  7 lambda.z.n.points.blq   2    
#>  8 clast.pred              1.25 
#>  9 half.life               1    
#> 10 span.ratio              2    
#> 11 tobit.residual          0    
#> 12 adj.tobit.residual      0
```

### Controlling Tobit point selection

The window-boundary options from semi-log regression also apply to
automatic Tobit selection: `min.hl.points` (default 3) and
`max.hl.points` (default `Inf`, must be greater than `min.hl.points`)
bound the number of above-LLOQ observations in each candidate window,
`min.hl.start.time` (default 0, no restriction) sets the earliest
observation time that may enter the window (on the interval time scale
in [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)),
and `allow.tmax.in.half.life` (default `FALSE`) controls whether the
observation at T_(max) may be included. Points at or before the end of
the last dose are always excluded from automatic selection even when
`allow.tmax.in.half.life = TRUE` (as seen in the full NCA example above,
where `time = 0` is excluded because the dose is at `time = 0`). Under
manual selection (`include_half.life` or
`manually.selected.points = TRUE`), all automatic-selection
options—`min.hl.points`, `max.hl.points`, `min.hl.start.time`,
`allow.tmax.in.half.life`, `tobit_n_points_penalty`, and
`adj.tobit.residual.factor`—are ignored, while selecting a point at or
before the end of the last dose raises an error.

The `tobit_n_points_penalty` option controls how the number of points
(`n = lambda.z.n.points`) influences window selection in the criterion
`adj.tobit.residual * n ^ (-tobit_n_points_penalty)`. With the default
value of 0 the criterion is neutral on point count beyond the
degrees-of-freedom adjustment in `adj.tobit.residual`, selecting the
window with the smallest adjusted Tobit residual. Positive values favor
larger windows.

``` r

# Favor larger windows
PKNCA.options(tobit_n_points_penalty = 0.5)
PKNCA.options(default = TRUE)  # reset
```

The `adj.tobit.residual.factor` option sets an additive tolerance on the
selection criterion (in log-concentration SD units) for preferring a
window with more points. Its default, 0, selects only windows matching
the exact minimum criterion; positive values allow a larger window whose
criterion is strictly within `adj.tobit.residual.factor` of the minimum
to be chosen.

``` r

# Allow larger windows within 0.05 log-concentration SD of the best criterion
PKNCA.options(adj.tobit.residual.factor = 0.05)
PKNCA.options(default = TRUE)  # reset
```

The `tobit_optim_control` option passes a list of control parameters to
[`stats::optim()`](https://rdrr.io/r/stats/optim.html), which uses the
`"BFGS"` method. Its entries replace the defaults (`maxit = 500`,
`reltol = 1e-14`, and a `parscale` of length 3), and controls that only
the Nelder-Mead method uses have no effect. This is rarely needed but
can help when the default optimization settings fail to converge for
unusual concentration-time profiles.

``` r

# Increase the maximum number of iterations above the default of 500
PKNCA.options(tobit_optim_control = list(maxit = 1000))
PKNCA.options(default = TRUE)  # reset
```

### Excluding poor Tobit fits

The half-life r-squared exclusion rules do not apply to Tobit results;
the Tobit rules are
[`exclude_nca_max.hl.tobit.residual()`](https://humanpred.github.io/pknca/reference/exclude_nca.md)
and
[`exclude_nca_max.hl.adj.tobit.residual()`](https://humanpred.github.io/pknca/reference/exclude_nca.md),
which exclude the half-life and the parameters that depend on it when
the residual standard deviation is above a threshold (see
[`vignette("v07-post-processing")`](https://humanpred.github.io/pknca/articles/v07-post-processing.md)).
Their default threshold, `NA`, excludes nothing. Each half-life rule
stops with an error on results fitted by the other method.

The residual standard deviation mostly reflects the assay noise of a
profile rather than whether the terminal phase was found, so it is a
weak guide to the accuracy of the half-life. Use a residual limit as a
guard against grossly noisy profiles, not as a quality criterion: for
example, about twice the expected standard deviation of the log
concentration for `max.hl.tobit.residual` (about 2.5 times for
`max.hl.adj.tobit.residual`). In simulations,
[`exclude_nca_span.ratio()`](https://humanpred.github.io/pknca/reference/exclude_nca.md)
separated accurate from inaccurate Tobit half-lives better than either
residual rule.

``` r

exclude(o_result, FUN = exclude_nca_max.hl.adj.tobit.residual(0.3))
```
