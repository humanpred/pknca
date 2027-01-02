# Half-life calculation decisions

This document records the half-life decisions and the behaviour that follows from them.

## 1. No half-life point at or before the end of the dose

### Decision and reason

No observation at or before the end of the last dose (`max(time.dose + duration.dose)`) enters a half-life fit.  Through `pk.nca()`, the doses are those of the group that start before the interval end, including one still running at the interval start (section 2a).  Up to and including that time, drug is still entering the body, so those points do not belong to the terminal elimination phase.  Route enters the half-life calculation only through this boundary:  the dose time for extravascular and IV bolus dosing (`duration.dose = 0`), and the end of the infusion (`time.dose + duration.dose`) for IV infusions.

### Behaviour

- **Automatic selection.**  When `time.dose` is given and at least one `time.dose + duration.dose` value is non-missing, `pk.calc.half.life()` excludes every observation with `time <= max(time.dose + duration.dose)` before selecting the terminal phase, for both `hl_method = "log-linear"` and `hl_method = "tobit"`.  A dose with a missing `duration.dose` ends no earlier than its dose time, so an unknown infusion duration never moves the boundary before that dose.  An observation exactly at the end of an infusion is excluded even when `allow.tmax.in.half.life = TRUE`.
- **Manual selection.**  When `manually.selected.points = TRUE` and `time.dose` is given, supplying any observation at or before `max(time.dose + duration.dose)` that would otherwise enter the fit raises a classed error (`pknca_error_halflife_manual_before_end_of_dose`) naming the offending times and the end-of-dose time.  Only points that would otherwise enter the fit count:  non-missing time and concentration, and for `hl_method = "log-linear"` a concentration greater than zero (so a predose concentration of zero at the dose time is ignored under log-linear regression, whereas it counts under Tobit regression because BLQ observations enter the Tobit likelihood).  Through `pk.nca()`, manual selection via `include_half.life` surfaces the same error in the chained condition (with `pknca_error_halflife_manual_before_end_of_dose` as the underlying cause).
- **Tmax and Tlast.**  When `tmax` or `tlast` is not supplied to `pk.calc.half.life()`, it is computed from the standard (above-LOQ) observations before the end-of-dose filter is applied.  A direct call to `pk.calc.half.life()` therefore agrees with `pk.nca()`, where `tmax` and `tlast` are calculated on the full interval data:  when peak concentration occurs at the end of an infusion, `tmax` is that end-of-infusion time, and with `allow.tmax.in.half.life = FALSE` all post-infusion points remain eligible for the fit instead of dropping the first post-infusion point as a false Tmax.

## 2. The route enters through the earliest time

### Decision and reason

The dosing route enters the half-life calculation only through the earliest time a point may have—the end-of-dose boundary `max(time.dose + duration.dose)` from Section 1.  `pk.calc.half.life()` takes no `route` argument, and `allow.tmax.in.half.life` stays route-independent.

The three dosing routes map onto this boundary through `time.dose` and `duration.dose`, which `PKNCAdose()` always populates and `pk.nca()` passes to `pk.calc.half.life()` for every interval:

- **Extravascular dosing.**  `duration.dose` is `0`, so the boundary is the latest dose time before the interval end (`max(time.dose)`).
- **IV bolus.**  `duration.dose` is `0`, so the boundary is the latest dose time before the interval end (`max(time.dose)`).  An intravascular dose given with neither `duration` nor `rate` is a bolus:  `PKNCAdose()` sets its duration to 0.
- **IV infusion.**  `duration.dose` is the infusion duration (supplied via `duration` or derived from `dose / rate`), so the boundary is the latest infusion end among doses starting before the interval end (`max(time.dose + duration.dose)`).

`allow.tmax.in.half.life` stays route-independent because the two filters serve separate purposes.  The end-of-dose filter excludes observations taken while drug is still entering the body, which cannot belong to the terminal elimination phase.  `allow.tmax.in.half.life` controls whether the observed peak concentration *after* dosing may enter the terminal regression (for example, after an oral dose where absorption slows near Tmax, or after an IV bolus when the first post-dose sample is the observed Cmax).  Keeping the two rules separate avoids route-specific overrides of `allow.tmax.in.half.life` while guaranteeing that no point at or before the end of dosing enters the fit even when `allow.tmax.in.half.life = TRUE`.

### Behaviour

- **Argument flow through `pk.nca()`.**  `PKNCAdose()` sets `duration = 0` by default for extravascular and IV bolus dosing and computes `duration` from `duration` or `dose / rate` for IV infusions.  `pk.nca.intervals()` selects the interval's own doses in `[start, end)` (`include_end = FALSE`) for general parameters and passes the group's full dose vectors (`time.dose.group`, `duration.dose.group`) to `pk.nca.interval()`.  For `half.life`, `pk.nca.interval()` uses `hl_doses_before_end()` to select every non-missing dose of the group starting before `interval$end`, shifts `time.dose` relative to `interval$start`, and passes both `time.dose` and `duration.dose` to `pk.calc.half.life()`.  `filter_hl_after_dose()` then removes all points with `time <= max(time.dose + duration.dose)`.
- **Multiple doses.**  When more than one dose starts before the interval end, `max(time.dose + duration.dose)` takes the latest end-of-dose time across all of them, so only observations strictly after the latest dose end enter the half-life fit.
- **No `route` argument.**  `pk.calc.half.life()` receives `time.dose` and `duration.dose` without a `route` argument; the end-of-dose filter and the Tmax filter (`allow.tmax.in.half.life`) act independently in sequence.

## 2a. A dose still running at the interval start

### Decision and reason

An infusion (or other dose with duration) that starts before an interval's start and is still running at or after the interval start bounds the earliest half-life point by its end (`time.dose + duration.dose`).  The bound is the latest end of any dose of the group that starts before the interval end, including doses that started before the interval start.  Drug is still entering the body while that infusion runs, so observations at or before its end cannot belong to the terminal elimination phase.

Only half-life receives this wider dose set; other parameters (such as clearance and dose normalization) keep the interval's own `[start, end)` doses so that dose amounts attributed to an interval do not change.

### Behaviour

- **Spanning infusion.**  In `pk.nca.interval()`, `pk.calc.half.life()` receives every non-missing dose of the group with `time.dose.group < interval$end`, shifted by `interval$start`, paired with `duration.dose.group`.  For example, with interval `[24, 48]` and a 6 h infusion starting at 20 h (ending at 26 h, relative time 2 h), no observation at or before relative time 2 enters the fit, even with `allow.tmax.in.half.life = TRUE`.
- **Manual selection.**  Under `include_half.life`, flagging an observation at or before a spanning infusion's end raises `pknca_error_halflife_manual_before_end_of_dose` (wrapped in `pknca_error_interval_calculation` by `pk.nca()`).
- **Overlapping doses.**  Taking `max(time.dose + duration.dose)` over all doses starting before `interval$end` ensures that an earlier, longer infusion whose end is later than a shorter dose inside the interval still bounds the fit by the earlier infusion's end.
- **Boundary and prior doses.**  A dose starting exactly at `interval$end` belongs to the next interval and is not included (`time.dose.group < end`).  A dose that both started and ended before `interval$start` (such as a prior bolus or extravascular dose) has a negative relative end and does not filter any observation in the interval.  When a group has no dose information, no dose bound is applied.

## 3. Half-life summary statistics

### Decision and reason

Terminal half-life (`half.life`) is summarized with the arithmetic mean and standard deviation (`business.mean` and `business.sd`), while the terminal elimination rate constant (`lambda.z`) and effective half-life parameters (`thalf.eff.*`) use the geometric mean and geometric coefficient of variation (`business.geomean` and `business.geocv`).  This choice is deliberate (maintainer decision) and is not changed to match `lambda.z` or `thalf.eff.*`.  Callers who want a different summary for `half.life` can override it in their session with `PKNCA.set.summary()`.

### Behaviour

- **`half.life` default summary.**  `PKNCA.set.summary()` in `R/half.life.R` registers `half.life` with `description = "arithmetic mean and standard deviation"`, `point = business.mean`, and `spread = business.sd`.
- **Related parameters.**  `lambda.z` (in `R/half.life.R`) and all `thalf.eff.*` parameters (in `R/pk.calc.simple.R`) remain registered with `description = "geometric mean and geometric coefficient of variation"`, `point = business.geomean`, and `spread = business.geocv`.
- **Regression guard.**  `tests/testthat/test-half.life.R` pins the `description`, `point`, and `spread` summary settings for `half.life` (and `lambda.z`) so that any accidental change fails the test suite.

## 4. Choosing between adjusted r-squared and r-squared

### Decision and reason

`pk.calc.half.life()` accepts both `adj.r.squared.factor` and `r.squared.factor` as formal arguments, and both also exist as PKNCA options.  The two factors select on competing criteria (adjusted versus unadjusted $r^2$), so exactly one is ever in use:

- **At most one formal argument.**  Supplying both `adj.r.squared.factor` and `r.squared.factor` as non-`NULL` arguments to `pk.calc.half.life()` is contradictory rather than an ordered sequence of updates, so it raises a classed error (`pknca_error_halflife_both_r_squared_factors`).
- **Explicit formal beats `options`.**  When one formal argument is given, it overrides `options` and `PKNCA.options()` and takes the other factor out of use (`NA`), following standard R argument precedence.  Passing `NA` for a formal disables that factor and hands selection to the other factor, keeping any tolerance resolved from `options` or `PKNCA.options()` for the other factor (or falling back to the standard default `0.0001` when both are `NA`).
- **Order-preserving `options` fallback.**  When neither formal argument is given, `options` is applied on top of `PKNCA.options()` in the order of `names(options)`.  If both factors appear in `options`, the later one wins and takes the earlier one out of use, matching `PKNCA.options()` and `pk.nca()`.

### Behaviour

- **Shared option pairing.**  `apply_r_squared_factor_options()` in `R/PKNCA.options.R` starts from the current `PKNCA.options()` values of `adj.r.squared.factor` and `r.squared.factor` and applies every matching entry of `options` in index order through `pair_r_squared_factors()`.  Both `pk_nca_run()` (in `R/pk.calc.all.R`) and `resolve_r_squared_factors()` (in `R/half.life.R`) use it, so direct `pk.calc.half.life()` calls and `pk.nca()` runs agree for every option order.
- **Formal resolution in `pk.calc.half.life()`.**  For `hl_method = "log-linear"`, `resolve_r_squared_factors()` checks the two formals first:  both non-`NULL` raises `pknca_error_halflife_both_r_squared_factors`; a single non-`NULL`, non-`NA` formal is validated and paired directly (setting the other factor to `NA_real_` regardless of `options`); a single formal equal to `NA` resolves `options` first and then disables that factor through `pair_r_squared_factors()`; neither formal given delegates directly to `apply_r_squared_factor_options()`.
- **Unused under Tobit.**  When `hl_method = "tobit"`, neither r-squared factor is consulted.

## 5. Tobit observations without a limit of quantification

### Decision and reason

Under `hl_method = "tobit"`, `lloq` is validated as a numeric scalar or a vector of length `length(conc)` whose non-missing values are finite and strictly positive (an entirely missing atomic value is accepted and coerced to `NA_real_`, matching `PKNCAconc()`).  Partial-`NA` `lloq` vectors arise naturally in PKNCA:  `PKNCAconc()` permits missing `lloq` entries, imputation adds rows with `NA` `lloq` when a profile's LLOQ is not constant, and sparse mean profiles carry `NA` at any time whose samples have no LLOQ.

When an observation enters the Tobit candidate set with a missing `lloq`:

- **Measured concentration (`conc > 0`, non-`NA`).**  Treated as above the LLOQ (`mask_blq = FALSE`).  The concentration is a measurement and enters the normal density term of the Tobit likelihood; only left-censoring requires the limit.
- **BLQ concentration (`conc <= 0`, non-`NA`).**  A zero or negative concentration is BLQ and cannot be left-censored without a finite positive limit, so it is dropped from the Tobit fit with one classed warning (`pknca_warning_tobit_lloq_na`) per call reporting how many observations were left out.

Dropping uncensorable BLQ observations is performed on the Tobit candidate set—after `filter_hl_after_dose()`, the `tmax` filter (`allow.tmax.in.half.life`), and `min.hl.start.time` under automatic selection, and after `filter_hl_after_dose()` under manual selection—so that predose or pre-Tmax BLQ rows without an LLOQ (such as imputed predose zero concentrations) do not trigger a spurious warning, and every call emits at most one warning rather than one per candidate window.

### Behaviour

- **Validation in `pk.calc.half.life()`.**  When `hl_method = "tobit"`, `pk.calc.half.life()` rejects `NULL` (`pknca_error_lloq_required_tobit`), non-numeric values other than all-`NA` atomic vectors (`pknca_error_lloq_not_numeric`), lengths other than `1` or `length(conc)` (`pknca_error_lloq_length`), and any non-`NA` value that is `NaN`, infinite, or `<= 0` (`pknca_error_lloq_not_positive`), reusing `pknca_lloq_check_values()`.  Validation is skipped when `hl_method = "log-linear"`.
- **Classification.**  For surviving rows in `data_tobit`, `mask_blq` is `!is.na(lloq) & conc < lloq`, which is always `TRUE` or `FALSE` (never `NA`).  Every censored row has a finite positive `lloq` (so `log_lloq[mask_blq]` is finite), and every uncensored row has `conc > 0` (so `log_conc[!mask_blq]` is finite).
- **Leaving out BLQ rows without an LLOQ.**  `hl_fit_points()` removes rows with `is.na(lloq) & conc <= 0` from `data_tobit` after `filter_hl_after_dose()` (so both `pk.calc.half.life()` and `get_halflife_points()` exclude them in one place) and returns the dropped rows in `tobit_dropped`.  `pk.calc.half.life()` counts the dropped rows that reach the candidate set (all of `tobit_dropped` for manual selection, or after `filter_hl_candidates()` for automatic selection) and signals `pknca_warning_tobit_lloq_na` once per call through `warn_tobit_blq_na_lloq()`.

## 6. Tobit optimization

### Decision and reason

Each Tobit half-life window is fitted by maximum likelihood using `stats::optim(method = "BFGS")` with an analytic gradient in Olsen's (1978) parameterization, after centering time at the mean above-LLOQ time in the window and initializing from ordinary least squares (OLS) on the above-LLOQ observations.

- **Parameterization and concavity.**  Writing the mean log-concentration as $a - b(t - t_{\text{ref}})$ and transforming to $\alpha = a/\sigma$, $\beta = b/\sigma$, and $h = 1/\sigma > 0$, the Tobit log-likelihood is
  $$\ell(\alpha, \beta, h) = \sum_{i \in U} \bigl[\log h + \log \phi(h y_i - \alpha + \beta t'_i)\bigr] + \sum_{i \in C} \log \Phi(h \log \text{LLOQ}_i - \alpha + \beta t'_i),$$
  where $t'_i = t_i - t_{\text{ref}}$, $U$ is the set of above-LLOQ observations, and $C$ is the set of left-censored (BLQ) observations.  In $(\alpha, \beta, h)$ this log-likelihood is globally concave (Olsen 1978), so any stationary point is a global maximum.  A finite maximum need not exist:  when the above-LLOQ points lie exactly on a line and no BLQ point is predicted above its LLOQ, the likelihood increases without bound as $h \to \infty$ (see the boundary case below).  To enforce $h > 0$ smoothly without bound constraints, the optimizer operates on $(\alpha, \beta, \log h) \in \mathbb{R}^3$: because $h = \exp(\log h)$ is a diffeomorphism onto $(0, \infty)$, the transformed negative log-likelihood preserves the unique stationary point and avoids trial steps with $h \le 0$.
- **Analytic gradient.**  Supplying the exact gradient removes finite-difference step-size errors from the optimization.  For censored observations, the derivative depends on the inverse Mills ratio $\lambda(z) = \phi(z)/\Phi(z)$, computed as $\exp(\log \phi(z) - \log \Phi(z))$ where accurate and via a five-term asymptotic expansion for $z < -60$ so extreme lower-tail arguments never suffer catastrophic cancellation or `NaN`.
- **Time centering and conditioning.**  Centering time at $t_{\text{ref}} = \text{mean}(t_U)$ decouples the intercept and slope, so a profile shifted to late times (such as 100 h or 500 h) gives the same estimates, to optimizer tolerance, as the profile starting at 0 h.  Shifting `log_conc` and `log_lloq` by the OLS baseline $a_0 - b_0 t'$ is an affine reparameterization of Olsen's coordinates.  At the starting point $(\tilde{\alpha}, \tilde{\beta}) = (0, 0)$ the shifted above-LLOQ residuals sum to zero and are orthogonal to the centered times (the OLS normal equations), so the Hessian of the uncensored part is diagonal there; censored observations add off-diagonal terms.  `parscale = c(1, 1 / t_scale, 1)` (with $t_{\text{scale}} = \sqrt{\text{mean}(t'^2_U)}$) puts the slope on the same scale as the other two parameters whatever the time unit.
- **Starting values and boundary cases.**  Starting from the OLS intercept $a_0$ (at $t_{\text{ref}}$), elimination rate $b_0 = -\text{slope}$, and residual standard deviation starts BFGS at the maximum-likelihood fit of the above-LLOQ points, which is the Tobit maximum when no BLQ point is predicted above its LLOQ.  When any BLQ observation has an OLS prediction above its LLOQ, its violation contributes to the initial standard deviation so the starting scale stays realistic even with 2 above-LLOQ points (zero OLS residual degrees of freedom) or tiny above-LLOQ residuals.  When above-LLOQ points are collinear to machine precision and no BLQ observation is predicted above its LLOQ, the log-likelihood is unbounded as $\sigma \to 0^+$ along $(a_0, b_0)$, so the fit returns the boundary MLE $(a_0, b_0)$ with `tobit.residual = 0` directly rather than letting BFGS diverge along $h \to \infty$.

### Behaviour

- **Top-level likelihood and gradient helpers.**  `fit_half_life_tobit_LL()` and `fit_half_life_tobit_grad()` evaluate the negative log-likelihood and its gradient with respect to `par = c(alpha, beta, log_h)`, using `tobit_inv_mills_ratio()` for censored observations.
- **Guards and warnings.**  `fit_half_life_tobit()` keeps its existing guards: fewer than 2 above-LLOQ points warns `pknca_warning_tobit_too_few_points` and returns an `NA` fit row; zero variability among above-LLOQ log-concentrations warns `pknca_warning_tobit_no_variability` and returns an `NA` fit row; above-LLOQ points all at one time warn `pknca_warning_tobit_too_few_points` and return an `NA` fit row, because no slope can be estimated.
- **Optimizer control and convergence.**  `fit_half_life_tobit()` runs `stats::optim(method = "BFGS", gr = fit_half_life_tobit_grad)` with default controls `maxit = 500`, `reltol = 1e-14`, and `parscale = c(1, 1 / t_scale, 1)`, merged with `tobit_optim_control` via `utils::modifyList()` so caller-supplied entries override the defaults.  Non-zero convergence codes emit `pknca_warning_tobit_no_convergence` and return the `NA` fit row.
- **Back-transformation and return columns.**  From the converged optimum, `h = exp(log_h)`, `tobit.residual = 1 / h` ($\sigma$), `a = a0 + alpha / h`, `lambda.z = b0 + beta / h`, and the intercept at time 0 is `log_c0 = a + lambda.z * t_ref` (`clast.pred` is evaluated equivalently as `exp(a - lambda.z * (tlast - t_ref))` to avoid cancellation when `tlast` is large).  All returned columns and their meanings are unchanged.

## 7. Tobit window selection

### Decision and reason

The criterion for automatic window selection with `hl_method = "tobit"` is `adj.tobit.residual * n ^ (-tobit_n_points_penalty)`, minimized, where `n` is `lambda.z.n.points` (the total number of points in the candidate window, including BLQ points); section 8 gives the order in which it is applied with the tolerance and `lambda.z > 0`.

- **Adjusted residual factor.**  `adj.tobit.residual` is defined as
  $$\hat{\sigma}_{\text{Tobit,adj}} = \hat{\sigma}_{\text{Tobit}} \sqrt{\frac{n_{\text{tlast}} - 1}{n_{\text{tlast}} - 2}},$$
  where $n_{\text{tlast}}$ is the number of points in the window at or before `tlast` (or all points in the window when `tlast` is `NA`), and is `NA` when $n_{\text{tlast}} \le 2$.  Adjusted $r^2$ applies $(n - 1) / (n - 2)$ to the unexplained-to-total variance ratio so that smaller windows are penalized for consuming degrees of freedom; because `tobit.residual` is a standard deviation rather than a variance, it takes the square root of that factor.  Since $\sqrt{(n_{\text{tlast}} - 1)/(n_{\text{tlast}} - 2)} > 1$ and decreases toward 1 as $n_{\text{tlast}}$ grows, smaller windows are inflated more strongly than larger windows.
- **Point-count penalty semantics.**  `tobit_n_points_penalty` is constrained to be non-negative (`lower = 0` in `PKNCA.options()`) and enters the criterion as $n^{-\text{tobit\_n\_points\_penalty}}$.  Zero is neutral (selecting purely on `adj.tobit.residual`) and positive values strictly favor larger windows; the penalty never biases selection toward smaller windows.
- **Default penalty value.**  The current default `tobit_n_points_penalty = 0` came from simulation-estimation under the earlier unadjusted-residual criterion and is being re-estimated separately as part of the Tobit manuscript work.
- **Undefined adjusted residuals.**  Windows with `adj.tobit.residual` equal to `NA` (those with $n_{\text{tlast}} \le 2$) cannot be selected.

### Behaviour

- **Adjusted residual calculation.**  In `fit_half_life_tobit()`, `n_before_tlast` counts points with `time <= tlast`, or uses `nrow(data)` when `tlast` is missing/`NA` so that missing `tlast` does not error.  `adj.tobit.residual` is `tobit.residual * sqrt((n_before_tlast - 1) / (n_before_tlast - 2))` for `n_before_tlast > 2` and `NA_real_` otherwise.
- **Window selection.**  In `pk.calc.half.life()`, the Tobit criterion `adj.tobit.residual * lambda.z.n.points ^ (-tobit_n_points_penalty)` is minimized through the shared selection routine in Section 8 (`select_half_life_fit()`), using `adj.tobit.residual.factor` as the tolerance.  Candidates with `NA` `adj.tobit.residual` are dropped before computing the best criterion.  When positive `lambda.z` spans exist but every candidate has `NA` `adj.tobit.residual`, the result is `NA` with `exclude = "No valid terminal phase: no Tobit span with a defined adj.tobit.residual"`.
- **Registry metadata.**  `add.interval.col()` records LaTeX `formula` and `formula_note` metadata for `tobit.residual`, `adj.tobit.residual`, and `lambda.z.n.points.blq`, and adds a `formula_note` to `span.ratio` stating that `hl_method = "tobit"` uses only the above-LLOQ time span.

## 8. One selection rule for both methods

### Decision and reason

Automatic half-life window selection uses one shared rule and one top-level selection function (`select_half_life_fit()`) for both `hl_method = "log-linear"` and `hl_method = "tobit"`:

1. Drop candidates whose criterion is `NA` (or non-finite), then retain all candidates within the additive tolerance of the best criterion over **all** remaining candidates, including any with `lambda.z <= 0`.
2. Require `lambda.z > 0`.
3. Prefer the surviving candidate with the most points (`lambda.z.n.points`).

Checking the tolerance over all candidates before requiring `lambda.z > 0` prevents either method from picking a poorly fitting positive-slope span when a non-eliminating span (for example, a flat or rising tail) fits the terminal data substantially better.  Giving `hl_method = "tobit"` the additive tolerance option `adj.tobit.residual.factor` (on the criterion scale, log-concentration SD units) aligns it directly with `adj.r.squared.factor` and `r.squared.factor` on the $r^2$ scale.  Its default is 0, which selects only windows matching the exact minimum criterion.

Candidate filtering (`filter_hl_candidates()`) and trailing-window start-row enumeration (`hl_candidate_start_rows()`) are shared across both methods because both filter observations by `tmax` / `allow.tmax.in.half.life` and `min.hl.start.time` and enumerate trailing windows whose qualifying point count lies in `[min.hl.points, max.hl.points]`.  What differs stays outside those helpers:  log-linear drops BLQ points beforehand so every remaining row qualifies, whereas Tobit retains BLQ points as censored observations (after `hl_fit_points()` drops uncensorable BLQ rows without an LLOQ), and counts only above-LLOQ rows toward `min.hl.points` and `max.hl.points` (allowing windows to start on a preceding BLQ row).

### Behaviour

- **New option and argument.**  `PKNCA.options()` defines `adj.tobit.residual.factor` with default 0, validated as a single finite non-negative number.  Unlike the r-squared factors, where `NA` hands selection to the other factor, Tobit has one criterion, so `NA` would only be a second spelling of 0 and is refused.  `pk.calc.half.life()` accepts `adj.tobit.residual.factor` (resolved with `PKNCA.choose.option()` when `hl_method = "tobit"` and ignored when `manually.selected.points = TRUE`).
- **Shared selection (`select_half_life_fit()`).**  Takes the candidate fits data frame, the criterion column name, the optimization direction (`"maximize"` for log-linear, `"minimize"` for Tobit), and `tolerance` (`NA` treated as `0`), and returns either the chosen 1-row data frame or a 0-row data frame.  For log-linear when `min.hl.points == 2` and only 2 post-Tmax points exist (so `adj.r.squared` is `NA`), `pk.calc.half.life()` passes `"r.squared"` as the criterion so the sole 2-point span still undergoes the `lambda.z > 0` check while preserving `adj.r.squared = NA`.
- **Exclusion messages.**  When no candidate survives `select_half_life_fit()`, log-linear reports `"No valid terminal phase: no span with lambda.z > 0 within the <adjusted r-squared|r-squared> tolerance of the best fit"` and Tobit mirrors it with `"No valid terminal phase: no span with lambda.z > 0 within the adjusted Tobit residual tolerance of the best fit"`.  When every Tobit candidate has `NA` `adj.tobit.residual` despite at least one candidate having `lambda.z > 0`, Tobit retains the more specific reason `"No valid terminal phase: no Tobit span with a defined adj.tobit.residual"`.

## 9. Exclusion rules for Tobit residuals and method-mismatch checks

### Decision and reason

Two exclusion rules mirror `exclude_nca_min.hl.r.squared()` and `exclude_nca_min.hl.adj.r.squared()` for Tobit half-life fits:  `exclude_nca_max.hl.tobit.residual(max.hl.tobit.residual = NA)` and `exclude_nca_max.hl.adj.tobit.residual(max.hl.adj.tobit.residual = NA)`.

- **Default `NA` excludes nothing.**  Recommended residual limits for Tobit half-life fits are being estimated separately by simulation, so the default threshold is `NA`, leaving the selected half-life intact until the caller supplies a threshold.
- **Refusal of the wrong method's rule.**  Applying a log-linear goodness-of-fit rule (`exclude_nca_min.hl.r.squared()`, `exclude_nca_min.hl.adj.r.squared()`) to Tobit results, or a Tobit residual rule (`exclude_nca_max.hl.tobit.residual()`, `exclude_nca_max.hl.adj.tobit.residual()`) to log-linear results, would silently do nothing because the checked parameter is absent.  Instead, all four rules detect the fitting method from the results slice and abort with `pknca_error_exclude_halflife_method_mismatch`, naming the matching rules for the method used.  Results without half-life parameters trigger neither an error nor an exclusion.

### Behaviour

- **Rule factories.**  `exclude_nca_max.hl.tobit.residual()` and `exclude_nca_max.hl.adj.tobit.residual()` validate their threshold with `checkmate::assert_number(..., lower = 0, finite = TRUE, na.ok = TRUE)`, pass `max_thr = NULL` when the threshold is `NA` (so no row is excluded) or the numeric threshold otherwise to `exclude_nca_by_param()` with `affected_parameters = exclude_nca_halflife_affected_parameters()` (section 10), wrap it in `exclude_nca_halflife_method()`, and register with `pknca_register_exclude_rule()`.
- **Method detection.**  `exclude_nca_check_halflife_method()` inspects `x$PPTESTCD` for each group slice passed by `exclude()`:  presence of Tobit-only parameters (`tobit.residual`, `adj.tobit.residual`, `lambda.z.n.points.blq`, or their deprecated aliases) without log-linear parameters identifies `"tobit"`; presence of `r.squared` or `adj.r.squared` without Tobit-only parameters identifies `"log-linear"`; absence of both, or presence of both (which `pk.nca()` does not produce, since `hl_method` is one option per `PKNCAdata`), leaves the method undetermined and skips the check.  Any mismatch with the rule's expected method raises `pknca_error_exclude_halflife_method_mismatch`.

## 10. Half-life QC and interval AUCs

### Decision and reason

The half-life QC exclusion rules (`exclude_nca_span.ratio()`, `exclude_nca_min.hl.r.squared()`, `exclude_nca_min.hl.adj.r.squared()`, `exclude_nca_max.hl.tobit.residual()`, `exclude_nca_max.hl.adj.tobit.residual()`) never exclude the interval AUCs and AUMCs to infinity (`aucint.inf.*`, `aumcint.inf.*`, `aucivint.inf.*`, `aumcivint.inf.*`) or a parameter that depends on the half-life only through them.  A half-life fit that fails a QC threshold can still extrapolate well over the short span between the last measurable concentration and the end of a finite interval, and so still give good interval values.  When the half-life is not estimable, those finite-interval values use the `AUCint.all` fallback (the AUCall region after Tlast), so they are not `NA`.

Interval AUC and AUMC parameters (and every parameter derived from them) are never allowed with an infinite interval end (`end = Inf`).  An infinite interval must request the matching non-interval base parameter (`aucinf.obs`, `aucinf.pred`, `auclast`, `aucall`, `auciv*`, and so on)—which half-life QC rules do exclude when it depends on the half-life—rather than an interval AUC, so the finite-interval exemption of half-life QC rules can never leave an infinite-end extrapolation unexcluded.

### Behaviour

- **Finite end enforced in `assert_intervals()`.**  `assert_interval_auc_finite_end()` (called from `assert_intervals()`, and therefore from `PKNCAdata()`, `set_intervals()`, and `pk.nca()`, including after direct hand edits to `data$intervals`) refuses any row with `end == Inf` (numeric, `units`, `difftime`, or `POSIXct`) that requests (`TRUE`, ignoring `FALSE` and `NA`) any registered interval-AUC/AUMC parameter or parameter derived from one (`interval_auc_params()`:  the parameters `parameter_basis_aucs()` finds from `interval_auc_calc_params()`, following `depends` and `pknca_ref()`).  It aborts with class `pknca_error_aucint_infinite_end`, naming every offending parameter in one message together with its registered non-interval base parameter (resolving historical aliases such as `aucint.*.dose` through their canonical name first, and omitting replacements in `finite_interval_params()` such as `cav.last`), or telling the user to give the interval a finite end when no base parameter exists.
- **Affected set.**  `exclude_nca_halflife_affected_parameters()` searches the dependency graph of the parameter registry from `half.life` with the interval AUC/AUMC parameters (`interval_auc_calc_params()`:  the interval AUCs and AUMCs of `pknca_interval_auc_roots()`, their historical aliases, and any parameter registered with the same calculation function) removed.  The ones that do not use the half-life (`aucint.last`, `aucint.all`, and so on) lead to nothing `half.life` reaches, so removing them changes nothing.  A parameter reached only through them drops out; a parameter also reached by another route (`aucinf.*`, `vz.int.inf.*` through `lambda.z`) stays.  A parameter registered later follows the rule without a list to update.
- **Method column.**  The rules no longer read `PPANMETH` to decide whether an interval AUC used the half-life:  the interval AUCs are never in the affected set, so there is nothing for the method column to decide.  The column still records whether the half-life, the AUCall fallback, or no extrapolation was used.

## 11. Exclusions reaching secondary parameters across intervals

### Decision and reason

Exclusions applied to a `PKNCAresults` object after `pk.nca()` with `exclude()` propagate from reference-interval parameters to the secondary parameters (`f.*`, `clr.*`, `ratio.*`, `mr.*`, and any user-registered parameter using `pknca_ref()`) that reference them.  `exclude()` evaluates each rule on one group and interval at a time, so without cross-interval propagation, excluding a reference interval's `aucinf.obs` (for example, via `exclude_nca_span.ratio()` on a reference IV or plasma interval) would leave the test interval's `f.inf.obs` or urine `clr.inf.obs` unexcluded and included in `summary()`.

Both `pk_nca_secondary()` (during `pk.nca()`) and `exclude()` (post-hoc) share the same lookup and formatting helpers (`secondary_ref_exclusions()` and `secondary_format_ref_exclude()`) so the two paths cannot drift and repeated `exclude()` calls deduplicate cleanly.  Each propagated reason names the referenced parameter and reference interval (for example, `"Reference aucinf.obs (treatment=iv, 0-Inf): span.ratio < 2"`), using the same reference-interval label as `PPANMETH`, so that an exclusion coming from the reference interval is distinguishable from an exclusion on the requesting interval itself.

`get.parameter.deps()` stays a same-interval search over `depends`.  A secondary parameter cannot list its reference AUC in `depends`, because `depends` adds same-interval calculations and would calculate a plasma AUC on a urine profile; and `get.parameter.deps()` has same-interval callers (`halflife_only_PKNCAdata()` keeps the intervals that request a half-life dependent, and parameter classification follows the graph within an interval), so cross-interval references would change them.  The recorded links reach cross-interval dependents instead:  a half-life rule excludes the reference interval's `aucinf.obs`, and propagation carries that exclusion to `clr.inf.obs` or `f.inf.obs`.

### Behaviour

- **Shared reference-exclusion helpers.**  `secondary_ref_label()` formats the reference interval relative to the requesting interval; `pk_nca_secondary()` uses it both to format `PPANMETH` and for reference-exclusion labels.  `secondary_format_ref_exclude()` splits `"; "`-joined exclusion reasons and prefixes each with `"Reference <param> (<label>): "`.  `secondary_ref_exclusions()` looks up each referenced parameter in `results` via `secondary_lookup()` and returns the formatted reasons.
- **Recorded links.**  When `pk_nca_secondary()` resolves a secondary parameter against its reference interval (explicitly linked, automatically derived, `ref_vary`, or `frac_unbound`), it records the resolved link metadata (`param`, `own_group`, `own_start`, `own_end`, `ref_group`, `ref_start`, `ref_end`, `ref_targets`, `ref_label`, `group_cols`) on the returned results and `PKNCAresults()` stores it in `secondary_links` when non-empty.  `PKNCAresults` objects without secondary parameters keep their exact existing structure (`c("result", "data", "columns")`).
- **Post-hoc propagation.**  At the end of `exclude.default()` on a `PKNCAresults` object `propagate_secondary_exclusions()` iterates over `secondary_links` to a fixed point, merges reference exclusions via `combine_exclude_reasons()`, and leaves results unchanged when no new exclusion applies.

## 12. Sparse Vz uses lambda.z from the mean profile

### Decision and reason

`vz.sparse.last` calculates $V_{z,\text{sparse,last}} = CL_{\text{sparse,last}} / \lambda_z$ using `lambda.z` fitted on the sparse arithmetic-mean profile, matching its registered formula and its unified replacement `vz.last`.  Mapping `lambda.z` to `kel.sparse.last` (`1 / mrt.sparse.last`) would make `vz.sparse.last` numerically identical to `vss.sparse.last` (`cl.sparse.last * mrt.sparse.last`) and disconnect it from half-life estimation and half-life exclusion rules.

### Behaviour

- **Registration.**  In `R/pk.calc.simple.R`, `add.interval.col("vz.sparse.last", ...)` maps `formalsmap_sparse = list(cl = "cl.sparse.last")` (leaving `pk.calc.vz()`'s `lambda.z` formal mapped to `"lambda.z"`) and declares `depends = c("cl.sparse.last", "lambda.z")`.
- **Calculation and exclusions.**  On sparse data, `lambda.z` is fitted on the arithmetic-mean profile via `pk.calc.half.life()`, so `vz.sparse.last` equals `cl.sparse.last / lambda.z` (and matches `vz.last`), is `NA` whenever `lambda.z` cannot be estimated, inherits exclusions set on `lambda.z`, and belongs to `get.parameter.deps("half.life")` and `exclude_nca_halflife_affected_parameters()` so half-life QC exclusion rules reach it.
- **Deprecation warning.**  Because all eleven deprecated sparse parameter names produce the same values as their unified replacements, `warn_deprecated_sparse_parameters()` in `R/sparse.R` emits no value-change note for `vz.sparse.last`.

## 13. Identifying half-life points with `get_halflife_points()`

### Decision and reason

`get_halflife_points()` reports, for each row of the concentration data, whether that observation actually entered a half-life fit that was not excluded:  `TRUE` if used, `FALSE` if not used in an interval where half-life was calculated, and `NA` if half-life was not calculated for the interval or the row was excluded from all calculations.

- **One rule for automatic and manual selection.**  Returning `include_half.life` flags verbatim misreports observations that `pk.calc.half.life()` dropped (missing concentrations, BLQ or zero concentrations under `"log-linear"`, BLQ observations without an LLOQ under `"tobit"`, and observations at or before the end of the last dose) as well as failed fits.  Both automatic and manual selection apply the same cleaning (`clean.conc.blq()` for `"log-linear"`, `!is.na(conc)` and `!(is.na(lloq) & conc <= 0)` for `"tobit"`), end-of-dose filtering (`hl_doses_before_end()` and `filter_hl_after_dose()`), and fitted time range check so that `TRUE` rows match the observations that entered the fit.
- **Excluded and failed fits.**  Honoring `results$exclude` (via `normalize_exclude()`, mirroring `get_halflife_fit()`) marks every non-excluded observation in an excluded or failed half-life interval `FALSE`, keeping the distinction between intervals where half-life was attempted (`FALSE`) and intervals without half-life (`NA`) while preserving duplicate-interval detection across overlapping half-life intervals.
- **Floating-point time boundaries.**  Because `lambda.z.time.first` and `lambda.z.time.last` are stored relative to `interval$start`, reconstructing `time_start + PPORRES` can differ from the sample time by a floating-point rounding unit.  Boundary comparisons use `time_same()` (from `R/choose.intervals.R`) so boundary observations are never dropped.
- **Sparse PK support.**  Sparse concentration data live in `object$data$conc$data_sparse` (accessed via `getDataName()`), and `pk.nca()` fits half-life on the arithmetic-mean profile (`data_conc`).  `get_halflife_points()` identifies the used times on the mean profile and marks every non-missing individual sample in `data_sparse_conc` at those times `TRUE` (missing individual samples were dropped by `as_sparse_pk()` and are `FALSE`; excluded rows stay `NA`).
- **No half-life available.**  When no interval calculates a half-life, `get_halflife_points()` returns `NA` for every row on both the `PKNCAdata` and `PKNCAresults` methods, as for a single interval without half-life, so `FALSE` keeps its meaning for intervals where half-life was calculated.

### Behaviour

- **Dispatch and validation.**  `get_halflife_points.PKNCAdata()` validates `object` with `assert_PKNCAdata()`, filters intervals via `halflife_only_PKNCAdata()` (handling 0-row interval tables without error), and returns `NA` for every row when no half-life intervals remain (`get_halflife_fit()` gives a row with an `NA` fit for each group and interval).  `get_halflife_points.PKNCAresults()` returns `NA` for every row when the results contain no `half.life` rows.
- **Joining and overlap checks.**  `get_halflife_points.PKNCAresults()` inserts the row-ID column into `object$data$conc[[getDataName(o_conc)]]`, joins `splitdata` and `splitresults` via `join_unify_factor_keys()` (or `tidyr::crossing()` when there are no grouping columns), and skips intervals with all-`NA` results so a non-half-life interval overlapping a half-life interval does not raise a false `pknca_error_duplicate_halflife_rows` error.
- **Per-interval selection.**  `pk.calc.half.life()` and `pk.nca()` prepare the points a fit chooses from with two helpers, and `hl_used_in_profile()` calls the same two on the interval's data:  `hl_manual_selection()` applies `include_half.life` or `exclude_half.life`, and `hl_fit_points()` applies the BLQ and missing-value rules (log-linear) or keeps the censored observations with their LLOQ while dropping BLQ observations without an LLOQ (Tobit), drops every point at or before the end of the last dose, and records each point's position in the input.  The points of the selected window are those from `lambda.z.time.first` to `lambda.z.time.last`, compared with `time_same()`.  Sharing the preparation means `get_halflife_points()` cannot disagree with the fit about which points were candidates.  For sparse PK, `get_halflife_points_single()` maps the used mean-profile times back to `data_sparse_conc` via `time_in_times()` and marks the non-missing individual samples at those times.

## 14. Half-life fits of intervals split by imputation, and `_ref` columns

### Decision and reason

- **Each imputation method keeps its own results.**  Interval rows that differ only in their imputation method (for example, `aucinf.obs` with `"start_conc0"` and `half.life` without imputation) both calculate the half-life.  `pk.nca()` keeps the imputation column in the results when an interval is split this way (`impute_split_column()`, as if it were named in `keep_interval_cols`), so `get_halflife_fit()`, `get_halflife_curve()`, `as.data.frame()`, `summary()`, `exclude()` with `FUN`, and the CDISC `PPGRPID` keep the methods apart even when their values agree.  The column is added only when methods split an interval, so results without such a split are unchanged.  `interval_keep_cols()` recomputes it from the intervals each time instead of storing it in the options, so a later calculation on intervals that are not split does not keep it.  Secondary parameters whose target or reference window is split by imputation still stop with `pknca_error_secondary_ambiguous_reference`.
- **Points of overlapping fits.**  `get_halflife_points()` gives one value per concentration row, so half-life calculations over the same rows (overlapping intervals, or an interval split by imputation) give their shared answer when they agree on every shared row and stop with `pknca_error_duplicate_halflife_rows` naming the rows where they disagree.
- **No half-life is `NA`, not an error.**  `get_halflife_fit()` gives one row per group and interval of the results; without a half-life the fit is `NA`, as `get_halflife_points()` gives `NA`.
- **`_ref` columns are linkage, never grouping.**  `get_halflife_fit()` leaves the `<group>_ref`, `<param>_ref`, and `<param>_ref_vary` columns out of its grouping.  So that a grouping column can never be mistaken for one, `PKNCAconc()` and `PKNCAdose()` refuse a grouping column named for another grouping column or an NCA parameter followed by `_ref` or `_ref_vary` (`pknca_error_group_col_ref_reserved`); a name like `site_ref` without a `site` column is allowed.
