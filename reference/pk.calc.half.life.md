# Compute the half-life and associated parameters

The terminal elimination half-life is estimated from the final points in
the concentration-time curve using semi-log regression
(`log(conc)~time`, the `"log-linear"` method) or Tobit regression
(`"tobit"` method) with automated selection of the points for
calculation (unless `manually.selected.points` is `TRUE`).

## Usage

``` r
pk.calc.half.life(
  conc,
  time,
  tmax,
  tlast,
  time.dose = NULL,
  duration.dose = 0,
  lloq = NULL,
  hl_method = NULL,
  manually.selected.points = FALSE,
  options = list(),
  min.hl.points = NULL,
  max.hl.points = NULL,
  min.hl.start.time = NULL,
  adj.r.squared.factor = NULL,
  r.squared.factor = NULL,
  adj.tobit.residual.factor = NULL,
  tobit_n_points_penalty = NULL,
  tobit_optim_control = NULL,
  conc.blq = NULL,
  conc.na = NULL,
  first.tmax = NULL,
  allow.tmax.in.half.life = NULL,
  check = TRUE
)
```

## Arguments

- conc:

  Measured concentrations

- time:

  Time of the measurement of the concentrations

- tmax:

  Time of maximum concentration (will be calculated and included in the
  return data frame if not given)

- tlast:

  Time of last concentration above the limit of quantification (will be
  calculated and included in the return data frame if not given)

- time.dose:

  Time of the dose for the current interval (must be the same length as
  `dose`)

- duration.dose:

  The duration of the dose administration for the current interval
  (typically zero for extravascular and intravascular bolus and nonzero
  for intravascular infusion)

- lloq:

  Lower limit of quantification. A numeric scalar or a vector the same
  length as `conc` (an all-`NA` atomic value is also accepted). Required
  when `hl_method = "tobit"`; every non-`NA` value must be finite and
  greater than zero. An observation with `NA` `lloq` and a measured
  concentration (`> 0`) is treated as above the LLOQ, whereas a zero or
  negative (BLQ) concentration with `NA` `lloq` cannot be censored and
  is left out of the Tobit fit with a `pknca_warning_tobit_lloq_na`
  warning. So with an entirely missing `lloq`, no observation is
  censored.

- hl_method:

  The method used to estimate the half-life: `"log-linear"` uses
  ordinary least-squares regression on log-transformed concentrations,
  and `"tobit"` uses maximum-likelihood Tobit regression that properly
  accounts for BLQ observations. `NULL` (the default) uses the
  `hl_method` entry in `options` or
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
  (whose default is `"log-linear"`).

- manually.selected.points:

  Have the input points (`conc` and `time`) been manually selected? The
  impact of setting this to `TRUE` is that no selection for the best
  points will be done. When `TRUE`, this option causes the options of
  `adj.r.squared.factor`, `r.squared.factor`,
  `adj.tobit.residual.factor`, `tobit_n_points_penalty`,
  `min.hl.points`, `max.hl.points`, `min.hl.start.time`, and
  `allow.tmax.in.half.life` to be ignored.

- options:

  List of changes to the default PKNCA options (see
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md))

- min.hl.points:

  The minimum number of points that must be included to calculate the
  half-life. For `hl_method = "tobit"` this counts only above-LLOQ
  points, and a window also needs more than 2 points at or before
  `tlast` for a defined `adj.tobit.residual`, without which it cannot be
  selected.

- max.hl.points:

  The maximum number of points that automatic point selection may use
  (`Inf`, the default, for no maximum). Under automatic point selection,
  it must be more than `min.hl.points`. For `hl_method = "tobit"` this
  counts only above-LLOQ points.

- min.hl.start.time:

  The earliest time at which automatic point selection may start the
  half-life: points before it are not used. It is on the scale of
  `time`, which within
  [`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md) is
  the time since the start of the interval. The default, 0, does not
  restrict the points.

- adj.r.squared.factor:

  The allowance in adjusted r-squared for adding another point
  (log-linear method only). At most one of `adj.r.squared.factor` and
  `r.squared.factor` may be given as an argument (giving both is an
  error, `pknca_error_halflife_both_r_squared_factors`). Giving
  `adj.r.squared.factor` overrides `options` and
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
  and takes `r.squared.factor` out of use; setting it to `NA` selects
  points with `r.squared.factor` instead. When neither argument is
  given, `options` and
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
  apply (if both appear in `options`, the later one wins).

- r.squared.factor:

  The allowance in r-squared for adding another point (log-linear method
  only). At most one of `adj.r.squared.factor` and `r.squared.factor`
  may be given as an argument (giving both is an error,
  `pknca_error_halflife_both_r_squared_factors`). Giving
  `r.squared.factor` overrides `options` and
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
  and takes `adj.r.squared.factor` out of use; setting it to `NA` (the
  option default) selects points with `adj.r.squared.factor` instead.
  When neither argument is given, `options` and
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
  apply (if both appear in `options`, the later one wins). Unlike the
  adjusted r-squared, the r-squared does not reward more points, so it
  generally selects fewer of them; with `min.hl.points = 2` the
  two-point fit has an r-squared of 1 and is therefore always selected.

- adj.tobit.residual.factor:

  The additive allowance on the Tobit window-selection criterion
  (log-concentration SD units) for adding another point (Tobit method
  only). It is a single non-negative number; the option default, 0,
  selects only windows matching the exact minimum criterion. See
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md).

- tobit_n_points_penalty:

  Non-negative exponent on the number of points
  (`n = lambda.z.n.points`) in the Tobit window-selection criterion
  `adj.tobit.residual * n ^ (-tobit_n_points_penalty)`. Zero (the
  default) is neutral and positive values favor larger windows. See
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md).

- tobit_optim_control:

  A list of control parameters passed to
  [`stats::optim()`](https://rdrr.io/r/stats/optim.html) (method
  `"BFGS"`) for the Tobit fit; its entries replace the defaults
  `maxit = 500`, `reltol = 1e-14`, and a length-3 `parscale`. See
  [`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md).

- conc.blq:

  How to handle a BLQ value that is between above LOQ values? See
  details for description.

- conc.na:

  How to handle NA concentrations. (See
  [`clean.conc.na()`](https://humanpred.github.io/pknca/reference/clean.conc.na.md))

- first.tmax:

  If there is more than one time point with the maximum value (Cmax or
  ERmax), which time should be selected for Tmax/ERTmax? If 'TRUE', the
  first will be selected. If not, then the last is considered
  Tmax/ERTmax.

- allow.tmax.in.half.life:

  Allow the concentration point for tmax to be included in the half-life
  slope calculation.

- check:

  Run
  [`assert_conc_time()`](https://humanpred.github.io/pknca/reference/assert_conc_time.md)?

## Value

A data frame with one row. Columns depend on `hl_method`:

Columns returned by both methods:

- tmax:

  Time of maximum observed concentration (only included if not given as
  an input)

- tlast:

  Time of last observed concentration above the LOQ (only included if
  not given as an input)

- lambda.z:

  elimination rate

- lambda.z.time.first:

  first time for half-life calculation

- lambda.z.time.last:

  last time for half-life calculation

- lambda.z.n.points:

  number of points in half-life calculation (all points for Tobit,
  including BLQ)

- clast.pred:

  Concentration at tlast as predicted by the half-life line

- half.life:

  half-life

- span.ratio:

  ratio of the above-LLOQ time span to the half-life (registered with
  `unit_type = "unitless"` because it is a ratio of two durations rather
  than a fraction of a whole, so converting `"fraction"` to `"%"` leaves
  it unchanged)

Additional columns for `hl_method = "log-linear"`:

- r.squared:

  coefficient of determination

- adj.r.squared:

  adjusted coefficient of determination

- lambda.z.corrxy:

  correlation between time and log-conc for the half-life points

Additional columns for `hl_method = "tobit"`:

- lambda.z.n.points.blq:

  number of BLQ points included in the fit

- tobit.residual:

  estimated residual standard deviation from the Tobit fit (on the
  log-concentration scale); 0 when the above-LLOQ points lie exactly on
  a line and no BLQ point is predicted above its LLOQ, where the
  likelihood has its supremum as the standard deviation goes to 0

- adj.tobit.residual:

  adjusted Tobit residual standard deviation,
  `tobit.residual * sqrt((n - 1) / (n - 2))`, where `n` is the number of
  window points at or before `tlast` (or all points in the window when
  `tlast` is `NA`), and `NA` when `n <= 2`. Because `tobit.residual` is
  a standard deviation while adjusted r-squared applies
  `(n - 1) / (n - 2)` to a variance ratio, the standard deviation takes
  the square root of that factor, penalizing smaller windows.

## Details

See the "Half-Life Calculation" and "Half-Life Calculation with Tobit
Regression" vignettes for more details on the calculation methods.

If `manually.selected.points` is `FALSE` (default), the half-life is
calculated by computing the best fit line for all points at or after
tmax (based on the value of `allow.tmax.in.half.life`).

For `hl_method = "log-linear"`, the best half-life is chosen by the
following rules in order:

- At least `min.hl.points` and at most `max.hl.points` points included,
  the first of them no earlier than `min.hl.start.time`

- Within `adj.r.squared.factor` of the best adjusted r-squared over all
  candidate spans (including any with `lambda.z <= 0`), or within
  `r.squared.factor` of the best r-squared when `adj.r.squared.factor`
  is `NA`

- A `lambda.z` \> 0

- The span with the most points included

For `hl_method = "tobit"`, BLQ observations are retained and treated as
left-censored. The same selection order applies to candidate windows
with at least `min.hl.points` and at most `max.hl.points` above-LLOQ
points and a first point no earlier than `min.hl.start.time`: windows
with `NA` `adj.tobit.residual` are excluded, then candidate windows
within `adj.tobit.residual.factor` (default 0, the exact minimum) of the
minimum `adj.tobit.residual * n ^ (-tobit_n_points_penalty)` over all
candidate windows (where `n` is `lambda.z.n.points`; default penalty 0
uses `adj.tobit.residual` directly, and positive values favor larger
windows) are retained, then `lambda.z > 0` is required, and the largest
surviving window (most total points) is selected.

If `manually.selected.points` is `TRUE`, the `conc` and `time` data are
used as-is without any form of point selection. When `TRUE`,
`adj.r.squared.factor`, `r.squared.factor`, `adj.tobit.residual.factor`,
`tobit_n_points_penalty`, `min.hl.points`, `max.hl.points`,
`min.hl.start.time`, and `allow.tmax.in.half.life` are ignored. If the
selected points give a half-life that is not positive, `lambda.z` and
every other value from the fit (such as `half.life`, `span.ratio`,
`clast.pred`, and the times and number of points used) are `NA`, and the
result is excluded with the reason. If fewer than two distinct times are
available (for `hl_method = "tobit"`, fewer than two distinct above-LLOQ
times), no fit is attempted, every value from the fit is `NA`, and the
result is excluded with a too-few-points warning. Points that all have
the same concentration are excluded for having no variability before
this check, so two points at one time with one concentration give that
reason instead.

When `time.dose` is given, no point at or before the end of the last
dose (`max(time.dose + duration.dose)`) may enter the half-life fit,
because the drug is still entering the body. Automatic selection drops
those points; manual selection raises a
`pknca_error_halflife_manual_before_end_of_dose` error if any point that
would enter the fit lies at or before that time. Through
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md),
`time.dose` and `duration.dose` are every dose of the group that starts
before the interval end, including a dose (such as an infusion) that
started before the interval and is still running at its start. `tmax`
and `tlast`, when not supplied, are computed from the data before the
end-of-dose filter so that a direct call agrees with
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md).

`conc` and `time` may carry `units`. The time arguments (`tmax`,
`tlast`, `time.dose`, `duration.dose`, and `min.hl.start.time`) are
converted to `time`'s unit and `lloq` to `conc`'s unit; a plain number
is taken to be in that unit already, and a `units` value is an error
when `time` (or `conc`) has none. The calculation uses plain numbers, so
the returned data frame has plain-numeric columns without `units`.

## References

Gabrielsson J, Weiner D. "Section 2.8.4 Strategies for estimation of
lambda-z." Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts and
Applications, 4th Edition. Stockholm, Sweden: Swedish Pharmaceutical
Press, 2000. 167-9.

## See also

Other Half-life and elimination:
[`adj.r.squared()`](https://humanpred.github.io/pknca/reference/adj.r.squared.md),
[`pk.calc.aucpext()`](https://humanpred.github.io/pknca/reference/pk.calc.aucpext.md),
[`pk.calc.thalf.eff()`](https://humanpred.github.io/pknca/reference/pk.calc.thalf.eff.md)
