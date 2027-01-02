# find.tau() for times without a unit that are not hours:  the times are taken
# to be hours, the interval matches no nominal one, and that is said
find_tau_not_hours <- function(...) {
  expect_warning(ret <- find.tau(...), class = "pknca_warning_tau_not_nominal")
  ret
}

# choose.auc.intervals() for times without a unit that are not hours (see
# find_tau_not_hours())
choose_intervals_not_hours <- function(...) {
  expect_warning(ret <- choose.auc.intervals(...), class = "pknca_warning_tau_not_nominal")
  ret
}

test_that("find.tau", {
  # Regularly spaced intervals give the regular spacing
  expect_equal(
    find.tau(sort(unique(c(seq(0, 168, 12),
                           seq(4, 168, 12)))),
             tau.choices=NA),
    12)
  expect_equal(
    find.tau(sort(unique(c(seq(0, 168, 12),
                           seq(4, 168+12, 12)))),
             tau.choices=NA),
    12)
  # Doses an hour apart are not a nominal interval
  expect_equal(find_tau_not_hours(0:10, tau.choices=NA), 1)
  # It overrides tau.choices if everything is equally spaced, and says that the
  # interval is not one of the choices
  expect_warning(
    tau_hourly <- find.tau(0:10, tau.choices=c(24, 168)),
    class="pknca_warning_tau_not_nominal"
  )
  expect_equal(tau_hourly, 1)
  expect_warning(
    tau_ten <- find.tau(seq(0, 100, by=10), tau.choices=c(24, 168)),
    class="pknca_warning_tau_not_nominal"
  )
  expect_equal(tau_ten, 10)
  expect_equal(find.tau(seq(0, 48, by=24),
                        tau.choices=c(24, 168)), 24)
  # Alternatively spaced intervals give the alternative spacing
  expect_equal(find.tau(c(seq(0, 48, by=24),
                          seq(10, 48, by=24)),
                        tau.choices=c(24, 168)),
               24)
  # Smaller interval spacing adheres to tau.choices with unequal
  # spacing.
  expect_equal(find.tau(c(seq(0, 48, by=12),
                          seq(10, 48, by=12)),
                        tau.choices=c(24, 168)),
               24)
  # It works with more complex spacing and many intervals
  expect_equal(find.tau(
    sort(unique(c(seq(0, 168, by=24),
                  seq(4, 168, by=24),
                  seq(10, 168, by=24)))),
    tau.choices=c(24, 168)),
    24)
  expect_equal(find.tau(c(0, 5, 19, 30) + rep((0:5)*168, each=4),
                        tau.choices=c(24, 168)),
               168)
  # If there is only one dosing time, return 0-- regardless of the
  # option.
  expect_equal(find.tau(rep(5, 5), tau.choices=c(24, 168)), 0)
  expect_equal(find.tau(rep(0, 5), tau.choices=c(24, 168)), 0)
  # If everything is NA, return NA
  expect_equal(find.tau(NA,
                        tau.choices=c(24, 168)),
               NA)
  expect_equal(find.tau(rep(NA, 10),
                        tau.choices=c(24, 168)),
               NA)
  # If there is no sequence, return NA
  expect_equal(find.tau(c(0, 1, 3, 5, 9),
                        tau.choices=c(24, 168)),
               NA)
  expect_equal(find.tau(c(0, 1, 3, 5, 9, 24),
                        tau.choices=NA),
               NA)
})

test_that("find.tau reads a dose off schedule as irregular daily dosing", {
  # A single dose off schedule leaves gaps of 32 and 16 hours among otherwise
  # daily doses.  The daily runs either side of it hold most of the spacings, so
  # the interval is daily and the dose between the two gaps is named.  The 96 hours that the
  # doses span is not an interval:  no two doses are 96 hours apart.
  expect_warning(
    tau <- find.tau(c(0, 24, 48, 80, 96, 120, 144)),
    regexp="Doses are off schedule at time 80[.]$",
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau, 24)
  expect_warning(
    tau_choice <- find.tau(c(0, 24, 48, 80, 96, 120, 144), tau.choices=24),
    regexp="Doses are off schedule at time 80[.]$",
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau_choice, 24)
  # The same doses, without the one that is off schedule, do repeat
  expect_equal(find.tau(c(0, 24, 48, 72, 96, 120, 144)), 24)
})

test_that("find.tau reports a missed dose rather than the length of the gap", {
  expect_warning(
    tau <- find.tau(c(0, 24, 48, 96, 120, 144)),
    regexp="Doses appear to be missing after time 48",
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau, 24)
  # Every gap that is longer than the interval is named.  The gaps here fall
  # after 48 and 168 hours, which is not itself a repeating pattern; doses at
  # 0, 24, 48, 96, 120, 144, 192, 216, and 240 hours are three days on and one
  # day off, and that repeats over 96 hours, so it is reported as the regimen
  # it is rather than as missed doses.
  expect_warning(
    tau_two <- find.tau(c(0, 24, 48, 96, 120, 144, 168, 216)),
    regexp="missing after times 48, 168",
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau_two, 24)
  expect_equal(find_tau_not_hours(c(0, 24, 48, 96, 120, 144, 192, 216, 240)), 96)
  # A gap that is not a whole number of intervals is not a missed dose; the dose
  # that ends it is off schedule, and the schedule continues from it
  expect_warning(
    tau_early <- find.tau(c(0, 24, 48, 60, 84, 108), tau.choices=24),
    regexp="using the most common interval of 24[.] Doses are off schedule at time 60[.]$",
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau_early, 24)
})

test_that("find.tau prefers a repeating pattern to a missed dose", {
  # Three times a day with an overnight gap:  the doses repeat daily, and the
  # 12 hour overnight gap is the regimen rather than two doses that were not
  # given.  Reading it as a 6 hour interval with missed doses would put the
  # multiple-dose parameters on the wrong interval.
  expect_equal(find.tau(c(0, 6, 12, 24, 30, 36, 48, 54, 60)), 24)
  # Every four hours during the day, with the same overnight gap
  expect_equal(find.tau(c(0, 4, 8, 24, 28, 32, 48, 52, 56)), 24)
  # Neither gives the irregular-dosing warning, because nothing is missing
  expect_no_warning(find.tau(c(0, 6, 12, 24, 30, 36, 48, 54, 60)))
  expect_no_warning(find.tau(c(0, 4, 8, 24, 28, 32, 48, 52, 56)))
  # Twice a day at 0 and 10 hours, which repeats daily
  expect_equal(find.tau(c(0, 10, 24, 34, 48, 58)), 24)
})

test_that("find.tau sorts and de-duplicates the dose times", {
  # The order the dose times arrive in and a dose recorded twice must not
  # change the interval.
  expect_equal(find.tau(c(48, 24, 0)), 24)
  expect_equal(find.tau(c(0, 0, 24)), 24)
  expect_equal(find.tau(c(48, 0, 24, 24, 0)), 24)
  expect_equal(find.tau(c(144, 0, 24, 48, 72, 96, 120)), 24)
})

test_that("find.tau matches times within a tolerance", {
  # Dosing three times a day with time in days:  the spacings differ in the
  # last bits, so exact comparison gave no interval at all.  Without a unit the
  # times are taken to be hours, so a third of one is not a nominal interval.
  expect_equal(find_tau_not_hours(seq(0, 2, by=1/3)), 1/3)
  expect_equal(find_tau_not_hours(c(0, 1/3, 2/3, 1)), 1/3)
  # Dosing every twenty minutes with time in hours
  expect_equal(find_tau_not_hours((0:5)*20/60), 20/60)
  expect_equal(find_tau_not_hours(seq(0, 0.5, by=0.1)), 0.1)
  # Twice daily in days, where the interval repeats but no two doses are a day
  # apart
  expect_equal(find.tau(c(0, 1/3, 1, 4/3, 2, 7/3), tau.choices=1), 1)
})

test_that("find.tau handles two doses and no doses", {
  # Two doses give the spacing between them
  expect_equal(find.tau(c(0, 24)), 24)
  expect_equal(find.tau(c(0, 336)), 336)
  expect_equal(find.tau(c(336, 0)), 336)
  # No doses at all is not an error
  expect_equal(find.tau(numeric(0)), NA)
  expect_equal(find.tau(c(NA, NA)), NA)
})

test_that("find.tau uses tau.choices from the options", {
  # Twice-daily dosing for five days repeats every 24 hours, and also every 48;
  # naming 48 as the only choice selects it, which is how the option reaches
  # find.tau() from PKNCAdata(options=).
  doses <- c(0, 10, 24, 34, 48, 58, 72, 82, 96, 106)
  expect_equal(find.tau(doses), 24)
  expect_equal(find.tau(doses, tau.choices=48), 48)
  expect_equal(find.tau(doses, options=list(tau.choices=48)), 48)
  # An explicit argument wins over the option
  expect_equal(find.tau(doses, options=list(tau.choices=48), tau.choices=24), 24)
})

test_that("choose.auc.intervals checks its inputs", {
  expect_error(choose.auc.intervals(NA, 1),
               regexp="time.conc may not have any NA values",
               class="pknca_error_timeconc_na")
  expect_error(choose.auc.intervals(1, NA),
               regexp="time.dosing may not have any NA values",
               class="pknca_error_timedosing_na")
  # The single-dose table is validated while the option is resolved
  expect_error(choose.auc.intervals(1, 1, single.dose.aucs=data.frame()),
               regexp="interval specification has no rows")
  expect_error(choose.auc.intervals(c(0, 1), 0, route="subcutaneous"),
               regexp="'arg' should be one of")
})

test_that("choose.auc.intervals gives no intervals when a group has no doses", {
  # A concentration group with no dose rows used to abort in seq_len(-1)
  expect_warning(
    ret <- choose.auc.intervals(c(0, 1, 2), numeric(0)),
    regexp="No dose times are available",
    class="pknca_warning_no_dose_times_for_group"
  )
  expect_equal(nrow(ret), 0)
  expect_true(all(c("start", "end") %in% names(ret)))
  expect_warning(
    ret_null <- choose.auc.intervals(c(0, 1, 2), NULL),
    class="pknca_warning_no_dose_times_for_group"
  )
  expect_equal(nrow(ret_null), 0)
})

test_that("choose.auc.intervals requires a sample after the dose", {
  # Nothing can be calculated from samples that all precede the dose, so the
  # single-dose branch gives no intervals just as the multiple-dose branch does
  expect_equal(nrow(choose.auc.intervals(c(-2, -1), 0)), 0)
  expect_equal(nrow(choose.auc.intervals(-2, 0)), 0)
  expect_equal(nrow(choose.auc.intervals(c(-2, -1), c(0, 24))), 0)
  # A sample at the dose time is not a sample after it
  expect_equal(nrow(choose.auc.intervals(c(-1, 0), 0)), 0)
})

test_that("choose.auc.intervals builds the single-dose interval from the builder", {
  # The interval is the whole profile rather than a hard-coded 24 hour window
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24, 48), 0),
    pknca_interval_table(0, Inf, dosing="single")
  )
  # The dose time offsets it
  expect_equal(
    choose.auc.intervals(c(5, 6, 7, 9, 13, 29), 5),
    pknca_interval_table(5, Inf, dosing="single")
  )
  # Time in days rather than hours no longer forces a 24 day interval
  expect_equal(
    choose.auc.intervals(c(0, 0.25, 0.5, 1, 2, 7), 0),
    pknca_interval_table(0, Inf, dosing="single")
  )
  # The route comes through to the parameters:  a bolus uses the
  # C0-back-extrapolated family and splits c0 onto its own unimputed row
  ret_bolus <- choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, route="iv_bolus")
  expect_equal(ret_bolus, pknca_interval_table(0, Inf, dosing="single", route="iv_bolus"))
  expect_true(any(ret_bolus$c0))
  expect_true(any(ret_bolus$aucivlast))
  expect_true(any(ret_bolus$aucivpext.inf.obs))
  expect_true(any(ret_bolus$cl.iv.inf.obs))
  expect_false(any(ret_bolus$auclast))
  expect_false(any(ret_bolus$aucpext.inf.obs))
  expect_false(any(ret_bolus$cl.inf.obs))
  expect_false(any(choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, route="extravascular")$c0))
  # A sparse single dose uses the same default imputation as dense
  expect_equal(
    unique(choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, sparse=TRUE)$impute),
    "start_predose_conc0"
  )
})

test_that("auto.interval.method chooses the parameter lists", {
  # "legacy" gives the parameter lists PKNCA used before pknca_interval_table()
  # was available, which is the documented way back to them.
  legacy <- list(auto.interval.method="legacy")
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24, 48), 0, options=legacy),
    check.interval.specification(PKNCA.options("single.dose.aucs"))
  )
  # The single-dose table is offset by the dose time
  expect_equal(
    choose.auc.intervals(c(5, 6, 7, 9, 13, 29), 5, options=legacy)$end,
    c(29, Inf)
  )
  # A user-supplied single.dose.aucs is used under "legacy"
  tmp_single_dose_auc <-
    check.interval.specification(
      data.frame(start=0,
                 end=c(12, Inf),
                 auclast=c(TRUE, FALSE),
                 aucinf.obs=c(FALSE, TRUE),
                 half.life=c(FALSE, TRUE)))
  expect_equal(
    choose.auc.intervals(c(1, 2, 3), 1,
                         single.dose.aucs=tmp_single_dose_auc, options=legacy),
    check.interval.specification(
      data.frame(start=1,
                 end=c(13, Inf),
                 auclast=c(TRUE, FALSE),
                 aucinf.obs=c(FALSE, TRUE),
                 half.life=c(FALSE, TRUE)))
  )
  # Multiple-dose intervals get AUClast, Cmax, and Tmax under "legacy"
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  conc <- sort(unique(c(dense, 48, 72, 96, 120, 144 + dense, 144 + c(48, 72, 96))))
  ret_legacy <- choose.auc.intervals(conc, seq(0, 144, by=24), options=legacy)
  expect_equal(ret_legacy$start, c(0, 144, 144))
  expect_equal(ret_legacy$end, c(24, 168, Inf))
  expect_equal(ret_legacy$auclast, c(TRUE, TRUE, FALSE))
  expect_equal(ret_legacy$cmax, c(TRUE, TRUE, FALSE))
  expect_equal(ret_legacy$tmax, c(TRUE, TRUE, FALSE))
  expect_equal(ret_legacy$half.life, c(FALSE, FALSE, TRUE))
  expect_false("aucint.last" %in% names(ret_legacy)[vapply(ret_legacy, isTRUE, TRUE)])
  # "builder" is the default and uses pknca_interval_table() when
  # single.dose.aucs is left at its shipped default
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24, 48), 0),
    pknca_interval_table(0, Inf, dosing="single")
  )
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24, 48), 0,
                         options=list(auto.interval.method="builder")),
    pknca_interval_table(0, Inf, dosing="single")
  )
  # Passing single.dose.aucs explicitly as the argument uses it even when its
  # value matches the shipped default
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24, 48), 0,
                         single.dose.aucs=PKNCA.options("single.dose.aucs")),
    check.interval.specification(PKNCA.options("single.dose.aucs"))
  )
})

test_that("auto.interval.method is a documented option", {
  expect_equal(PKNCA.options("auto.interval.method"), "builder")
  expect_true(grepl("legacy", PKNCA.options.describe("auto.interval.method")))
  expect_error(PKNCA.options(auto.interval.method="nope"))
  expect_error(PKNCA.options(auto.interval.method=1))
})

test_that("choose.auc.intervals finds the intervals between doses", {
  # The interval boundaries are unchanged from before the parameters came from
  # pknca_interval_table(); the parameters within them are not, so these pin
  # the boundaries and one parameter set is checked in full below.
  # The times here are abstract, so they are compared with no nominal intervals
  bounds <- function(...) {
    ret <- choose.auc.intervals(..., timeu=NA)
    data.frame(start=ret$start, end=ret$end)
  }
  # Two doses with samples at both and one between
  expect_equal(bounds(c(1, 2, 3), c(1, 3)), data.frame(start=1, end=3))
  # A sample after the second dose adds its dosing interval
  expect_equal(bounds(1:5, c(1, 3)), data.frame(start=c(1, 3), end=c(3, 5)))
  # Samples beyond the last dosing interval add the half-life
  expect_equal(
    bounds(1:6, c(1, 3)),
    data.frame(start=c(1, 3, 3), end=c(3, 5, Inf))
  )
  # Doses with no samples between them are skipped
  expect_equal(bounds(1:6, c(1, 3, 5, 7, 9)), data.frame(start=c(1, 3), end=c(3, 5)))
  expect_equal(
    bounds(c(1, 2, 3, 5, 6, 7), c(1, 3, 5, 7, 9)),
    data.frame(start=c(1, 5), end=c(3, 7))
  )
  # Dose times that repeat or arrive out of order give the same intervals
  expect_equal(
    bounds(c(0, 4, 24, 28, 48, 72), c(24, 0, 0)),
    bounds(c(0, 4, 24, 28, 48, 72), c(0, 24))
  )
  expect_equal(
    bounds(c(0, 4, 24, 28, 48, 72), c(24, 0, 0)),
    data.frame(start=c(0, 24, 24), end=c(24, 48, Inf))
  )
})

test_that("choose.auc.intervals gives the parameters for each kind of interval", {
  # The first dosing interval is a first dose, built on the AUCint family; the
  # last dose is at steady state; and the terminal interval is the half-life
  # alone.
  conc <- sort(unique(c(c(0, 0.5, 1, 2, 4, 8, 12, 24), 48, 72, 96, 120,
                        144 + c(0, 0.5, 1, 2, 4, 8, 12, 24), 144 + c(48, 72, 96))))
  ret <- choose.auc.intervals(conc, seq(0, 144, by=24))
  expect_equal(ret$start, c(0, 144, 144))
  expect_equal(ret$end, c(24, 168, Inf))
  expect_equal(ret$impute, c("start_predose_conc0", "start_predose", NA_character_))
  expect_equal(ret$aucint.inf.obs, c(TRUE, TRUE, FALSE))
  expect_equal(ret$auclast, c(FALSE, FALSE, FALSE))
  expect_equal(ret$half.life, c(FALSE, TRUE, TRUE))
  expect_equal(ret$cmax, c(TRUE, TRUE, FALSE))
  expect_equal(ret$ctrough, c(FALSE, TRUE, FALSE))
  # The first two rows are what the builder gives for those contexts
  expect_equal(
    ret[1, , drop=FALSE],
    pknca_interval_table(0, 24, dosing="first_dose"),
    ignore_attr="row.names"
  )
  expect_equal(
    ret[2, , drop=FALSE],
    pknca_interval_table(144, 168, dosing="steady_state"),
    ignore_attr="row.names"
  )
})

test_that("choose.auc.intervals agrees with pknca_interval_table for route = 'iv_bolus'", {
  # Repeated daily dosing with dense profiles on Day 1, Day 2, and Day 7
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  conc <- sort(unique(c(dense, 24 + dense, 72, 96, 120, 144 + dense, 144 + c(48, 72))))
  ret <- choose.auc.intervals(conc, seq(0, 144, by=24), route="iv_bolus")
  expect_equal(
    ret[ret$start == 0 & ret$end == 24, , drop=FALSE],
    pknca_interval_table(0, 24, dosing="first_dose", route="iv_bolus"),
    ignore_attr="row.names"
  )
  expect_equal(
    ret[ret$start == 24 & ret$end == 48, , drop=FALSE],
    pknca_interval_table(24, 48, dosing="multiple", route="iv_bolus"),
    ignore_attr="row.names"
  )
  expect_equal(
    ret[ret$start == 144 & ret$end == 168, , drop=FALSE],
    pknca_interval_table(144, 168, dosing="steady_state", route="iv_bolus"),
    ignore_attr="row.names"
  )
  expect_false(any(ret$aucint.inf.obs))
  expect_false(any(ret$cl.int.inf.obs))
  expect_true(any(ret$aucivint.inf.obs))
  expect_true(any(ret$cl.ivint.inf.obs))

  # Sparse IV bolus agrees with pknca_interval_table(..., sparse = TRUE)
  ret_sp <- choose.auc.intervals(conc, seq(0, 144, by=24), route="iv_bolus", sparse=TRUE)
  expect_equal(
    ret_sp[ret_sp$start == 0 & ret_sp$end == 24, , drop=FALSE],
    pknca_interval_table(0, 24, dosing="first_dose", route="iv_bolus", sparse=TRUE),
    ignore_attr="row.names"
  )
  expect_equal(
    ret_sp[ret_sp$start == 24 & ret_sp$end == 48, , drop=FALSE],
    pknca_interval_table(24, 48, dosing="multiple", route="iv_bolus", sparse=TRUE),
    ignore_attr="row.names"
  )
  expect_equal(
    ret_sp[ret_sp$start == 144 & ret_sp$end == 168, , drop=FALSE],
    pknca_interval_table(144, 168, dosing="steady_state", route="iv_bolus", sparse=TRUE),
    ignore_attr="row.names"
  )
})

test_that("choose.auc.intervals matches sample times within a tolerance", {
  doses <- seq(0, 144, by=24)
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  # A trough drawn at 167.5 rather than 168 still ends the dosing interval;
  # exact matching dropped the interval entirely.
  conc_early_trough <-
    sort(unique(c(dense, 48, 72, 96, 120,
                  144 + c(0, 0.5, 1, 2, 4, 8, 12, 23.5), 144 + c(48, 72, 96))))
  ret <- choose.auc.intervals(conc_early_trough, doses)
  expect_equal(ret$start, c(0, 144, 144))
  expect_equal(ret$end, c(24, 168, Inf))
  # A predose sample drawn slightly before the dose still starts the interval
  ret_predose <- choose.auc.intervals(c(-0.05, 2, 23.95, 26, 47.95, 50, 72, 100), c(0, 24, 48))
  expect_equal(ret_predose$start, c(0, 24, 48, 48))
  expect_equal(ret_predose$end, c(24, 48, 72, Inf))
  # Outside the window the sample no longer bounds the interval
  expect_equal(
    nrow(choose.auc.intervals(c(-5, 2, 19, 26, 43, 50, 72, 100), c(0, 24, 48))),
    2
  )
  # The window is the auto.interval.tolerance option as a fraction of tau
  expect_equal(
    choose.auc.intervals(conc_early_trough, doses,
                         options=list(auto.interval.tolerance=0.001))$end,
    c(24, Inf)
  )
})

test_that("choose.auc.intervals handles non-integer dosing times", {
  # Dosing three times a day with time in days, sampled every four hours
  ret <- choose_intervals_not_hours(sort(unique(round(seq(0, 3, by=1/6), 10))), seq(0, 2, by=1/3))
  expect_equal(ret$start, c(0, 1/3, 2/3, 1, 4/3, 5/3, 2, 2))
  expect_equal(ret$end, c(1/3, 2/3, 1, 4/3, 5/3, 2, 7/3, Inf))
  # Dosing every twenty minutes with time in hours
  ret_minutes <- choose_intervals_not_hours((0:11)*10/60, (0:3)*20/60)
  expect_equal(ret_minutes$start, c(0, 20, 40, 60, 60)/60)
  expect_equal(ret_minutes$end, c(20/60, 40/60, 60/60, 80/60, Inf))
})

test_that("choose.auc.intervals gives each dose an interval across a washout", {
  # Two treatment periods in one group:  a dose, a profile, a long washout, and
  # the next period.  One AUClast across the washout describes neither period.
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  ret <- choose.auc.intervals(sort(c(dense, 48, 72, 336 + dense, 336 + c(48, 72))), c(0, 336))
  expect_equal(ret$start, c(0, 336))
  expect_equal(ret$end, c(336, Inf))
  # Each is a single-dose profile, not a dosing interval
  expect_equal(ret$auclast, c(TRUE, TRUE))
  expect_equal(ret$aucinf.obs, c(TRUE, TRUE))
  expect_equal(ret$aucint.inf.obs, c(FALSE, FALSE))
  expect_equal(ret$half.life, c(TRUE, TRUE))
  # When the samples do run up to the next dose it is a dosing interval again
  ret_dosing <-
    choose.auc.intervals(
      sort(unique(c(seq(0, 336, by=24), 336 + dense))),
      c(0, 336)
    )
  expect_equal(ret_dosing$aucint.inf.obs, c(TRUE, FALSE))
  expect_equal(ret_dosing$start, c(0, 336))
  expect_equal(ret_dosing$end, c(336, Inf))
})

test_that("choose.auc.intervals reports irregular dosing while still choosing intervals", {
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  conc <- sort(unique(c(0, 24, 48, 96, 120, 144 + dense, 144 + c(48, 72))))
  expect_warning(
    ret <- choose.auc.intervals(conc, c(0, 24, 48, 96, 120, 144)),
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(ret$start, c(144, 144))
  expect_equal(ret$end, c(168, Inf))
  # A dose off schedule among daily doses still gives the daily tau, so the last
  # dose is anchored on it
  doses_gap <- c(0, 24, 48, 80, 96, 120, 144)
  expect_warning(
    ret_gap <- choose.auc.intervals(sort(unique(c(doses_gap, 144 + dense, 192, 216))), doses_gap),
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(ret_gap$start, c(144, 144))
  expect_equal(ret_gap$end, c(168, Inf))
  # Two spacings, one twice the other, give no tau, so no interval is anchored
  # on the last dose
  doses_none <- c(0, 24, 72)
  conc_none <- sort(unique(c(doses_none, 72 + dense, 120, 144)))
  expect_warning(
    ret_none <- choose.auc.intervals(conc_none, doses_none),
    class="pknca_warning_no_tau_for_intervals"
  )
  expect_equal(ret_none$start, 72)
  expect_equal(ret_none$end, Inf)
  # Dropping the steady-state interval is reported, with its own class so that
  # it is not confused with resolve_dose_tau()'s warning
  expect_warning(
    choose.auc.intervals(conc_none, doses_none),
    regexp="dosing interval could not be determined",
    class="pknca_warning_no_tau_for_intervals"
  )
})

test_that("choose.auc.intervals uses tau.choices from the options", {
  # The option reaches find.tau(), which sets the last dose's interval.  Twice
  # daily at 0 and 10 hours repeats every 24 hours, and also every 48, so
  # naming 48 selects the longer one.
  doses <- c(0, 10, 24, 34, 48, 58, 72, 82, 96, 106)
  conc <- sort(unique(c(doses, 96 + c(1, 2, 4, 8, 12, 24, 36, 48, 72))))
  # The first row is the dosing interval between the two doses of the last
  # cycle; the second is the cycle itself, which the option moves.
  expect_equal(choose.auc.intervals(conc, doses)$end, c(106, 120, Inf))
  expect_equal(
    choose.auc.intervals(conc, doses, options=list(tau.choices=48))$end,
    c(106, 144, Inf)
  )
})

test_that("choose.auc.intervals gives the last dose a whole dosing cycle", {
  # Twice-daily dosing that stops at 106 hours has its last complete cycle
  # running from 96 to 120 hours.  An interval from 106 to 130 would span one
  # tau but would contain the dose at 120 that was never recorded.
  doses <- c(0, 10, 24, 34, 48, 58, 72, 82, 96, 106)
  conc <- sort(unique(c(doses, 96 + c(1, 2, 4, 8, 12, 24, 36, 48, 72))))
  ret <- choose.auc.intervals(conc, doses)
  # The 10 hour span between the last two doses is a dosing interval in its own
  # right; the cycle it belongs to runs from 96 to 120.
  expect_equal(ret$start, c(96, 96, 106))
  expect_equal(ret$end, c(106, 120, Inf))
  # One dose per interval already starts the cycle at the last dose
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  ret_qd <-
    choose.auc.intervals(
      sort(unique(c(dense, 48, 72, 96, 120, 144 + dense, 144 + c(48, 72)))),
      seq(0, 144, by=24)
    )
  expect_equal(ret_qd$start, c(0, 144, 144))
})

test_that("choose.auc.intervals gives the last dose a profile when tau ends nothing", {
  # Daily doses, then samples that stop before the next dose would have been
  # given, so no dosing interval and no terminal phase beyond one:  the dose
  # still has a profile worth calculating.
  ret <- choose.auc.intervals(c(0, 24, 48, 49, 50, 52, 56, 60), c(0, 24, 48))
  expect_equal(ret$start, 48)
  expect_equal(ret$end, Inf)
  expect_true(ret$auclast)
  expect_true(ret$aucinf.obs)
})

test_that("PKNCAdata generates intervals for the groups that have doses", {
  # A concentration group with no dose rows used to abort the whole call
  d_conc <-
    data.frame(
      id=rep(1:2, each=5),
      time=rep(c(0, 1, 2, 4, 8), 2),
      conc=c(0, 5, 4, 2, 1, 0, 6, 5, 3, 1)
    )
  d_dose <- data.frame(id=1, time=0, dose=1)
  expect_warning(
    expect_warning(
      ret <-
        PKNCAdata(
          PKNCAconc(d_conc, conc~time|id),
          PKNCAdose(d_dose, dose~time|id)
        ),
      class="pknca_warning_no_dose_times_for_group"
    ),
    class="pknca_warning_no_intervals_limited_data"
  )
  expect_equal(ret$intervals$id, 1)
  expect_equal(ret$intervals$start, 0)
  expect_equal(ret$intervals$end, Inf)
})

test_that("PKNCAdata passes the dosing route into the generated intervals", {
  d_conc <- data.frame(time=c(0, 1, 2, 4, 8, 24), conc=c(0, 5, 4, 3, 2, 1))
  d_dose <- data.frame(time=0, dose=1, rt="intravascular", dur=0)
  ret <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(d_dose, dose~time, route="rt", duration="dur")
    )
  # A bolus is back-extrapolated to C0; extravascular dosing is not
  expect_true(any(ret$intervals$c0))
  d_dose_ev <- data.frame(time=0, dose=1)
  ret_ev <-
    PKNCAdata(PKNCAconc(d_conc, conc~time), PKNCAdose(d_dose_ev, dose~time))
  expect_false(any(ret_ev$intervals$c0))
})

test_that("auto.interval.tolerance is a documented option", {
  expect_equal(PKNCA.options("auto.interval.tolerance"), 0.05)
  expect_true(grepl("boundary", PKNCA.options.describe("auto.interval.tolerance")))
  expect_error(
    PKNCA.options(auto.interval.tolerance=-1),
    regexp="auto.interval.tolerance"
  )
  expect_error(
    PKNCA.options(auto.interval.tolerance=2),
    regexp="auto.interval.tolerance"
  )
})

test_that("resolve_dose_tau prefers the interval column over detection", {
  # The interval column wins even when the dose times say otherwise, because
  # only the user knows the regimen when the data hold one dose per profile.
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=0, end=24, tau=12), time.dose=c(0, 24, 48)),
    12
  )
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=0, end=24, tau=24), time.dose=0),
    24
  )
})

test_that("resolve_dose_tau detects tau from repeated dose times", {
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=96, end=120), time.dose=c(0, 24, 48, 72, 96)),
    24
  )
  # An NA tau column falls through to detection
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=0, end=12, tau=NA_real_), time.dose=c(0, 12, 24)),
    12
  )
  # Dose times that repeat or arrive out of order are still detected
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=24, end=48), time.dose=c(0, 0, 24, 48)),
    24
  )
  expect_equal(
    resolve_dose_tau(interval=data.frame(start=24, end=48), time.dose=c(48, 24, 0)),
    24
  )
  # Time in days, where exact comparison gave no tau at all
  expect_warning(
    tau_days <- resolve_dose_tau(interval=data.frame(start=2, end=7/3), time.dose=seq(0, 2, by=1/3)),
    class="pknca_warning_tau_not_nominal"
  )
  expect_equal(tau_days, 1/3)
})

test_that("resolve_dose_tau warns about a tau that spans a missed dose", {
  # The gap reads as a missed dose, so the interval is still the daily one and
  # the multiple-dose parameters are calculated from it with a warning
  expect_warning(
    tau <- resolve_dose_tau(interval=data.frame(start=144, end=168),
                            time.dose=c(0, 24, 48, 96, 120, 144)),
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau, 24)
})

test_that("resolve_dose_tau gives NA with a warning when tau is undetermined", {
  # find.tau() reports 0 for a single dose time; that is not a dosing interval
  expect_warning(
    single_dose <- resolve_dose_tau(interval=data.frame(start=0, end=24), time.dose=0),
    regexp="Cannot determine tau from the dose times",
    class="pknca_warning_tau_undetermined"
  )
  expect_equal(single_dose, NA_real_)
  expect_warning(
    no_dose <- resolve_dose_tau(interval=data.frame(start=0, end=24), time.dose=NA_real_),
    class="pknca_warning_tau_undetermined"
  )
  expect_equal(no_dose, NA_real_)
  # Unequally-spaced doses with no repeating interval
  expect_warning(
    irregular <- resolve_dose_tau(interval=data.frame(start=0, end=24), time.dose=c(0, 5, 17)),
    class="pknca_warning_tau_undetermined"
  )
  expect_equal(irregular, NA_real_)
  # A dose off schedule among daily doses gives the daily interval with a
  # warning, rather than the length of the whole dosing period
  expect_warning(
    off_schedule <-
      resolve_dose_tau(interval=data.frame(start=144, end=168),
                       time.dose=c(0, 24, 48, 80, 96, 120, 144)),
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(off_schedule, 24)
})

test_that("resolve_dose_tau rejects an invalid tau column", {
  # A given tau is validated rather than quietly detected around
  expect_error(
    resolve_dose_tau(interval=data.frame(start=0, end=24, tau=0), time.dose=c(0, 24)),
    regexp="is not > 0",
    class="pknca_error_numeric_between"
  )
  expect_error(
    resolve_dose_tau(interval=data.frame(start=0, end=24, tau=-1), time.dose=c(0, 24)),
    regexp="is not > 0",
    class="pknca_error_numeric_between"
  )
  expect_error(
    resolve_dose_tau(interval=data.frame(start=0, end=24, tau=Inf), time.dose=c(0, 24)),
    regexp="Must be finite"
  )
})

test_that("dose_route_for_intervals maps the recorded route to the parameter route", {
  expect_equal(dose_route_for_intervals(), "extravascular")
  expect_equal(dose_route_for_intervals(NULL, NULL), "extravascular")
  expect_equal(dose_route_for_intervals(character(0)), "extravascular")
  expect_equal(dose_route_for_intervals(NA_character_), "extravascular")
  expect_equal(dose_route_for_intervals("extravascular"), "extravascular")
  # A dose given into a vein with no duration is a bolus, which is the
  # documented default in PKNCAdose()
  expect_equal(dose_route_for_intervals("intravascular"), "iv_bolus")
  expect_equal(dose_route_for_intervals("intravascular", 0), "iv_bolus")
  expect_equal(dose_route_for_intervals("intravascular", NA_real_), "iv_bolus")
  expect_equal(dose_route_for_intervals("intravascular", 2), "iv_infusion")
  # Case and a group giving more than one route
  expect_equal(dose_route_for_intervals("Intravascular", 0), "iv_bolus")
  expect_warning(
    mixed <- dose_route_for_intervals(c("intravascular", "extravascular"), c(0, 0)),
    regexp = "^More than one dosing route in a group \\(intravascular, extravascular\\); each interval uses the route of its governing dose$",
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_equal(mixed, "iv_bolus")
  # Continuous infusion when dose time + duration >= last sample time
  expect_equal(
    dose_route_for_intervals("intravascular", 24, time.dose = 0, last_sample_time = 24),
    "iv_continuous_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 24, time.dose = 0, last_sample_time = 12),
    "iv_continuous_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 1, time.dose = 0, last_sample_time = 24),
    "iv_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 0, time.dose = 0, last_sample_time = 24),
    "iv_bolus"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", NA_real_, time.dose = 0, last_sample_time = 24),
    "iv_bolus"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 24, time.dose = 0, last_sample_time = NULL),
    "iv_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 24, time.dose = NULL, last_sample_time = 24),
    "iv_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", 0.7, time.dose = 0.1, last_sample_time = 0.8),
    "iv_continuous_infusion"
  )
  expect_equal(
    dose_route_for_intervals("intravascular", Inf, time.dose = 0, last_sample_time = 24),
    "iv_continuous_infusion"
  )
  # Scalar duration or dose time is reused when multiple route entries are given
  expect_equal(
    dose_route_for_intervals(c("intravascular", "intravascular"), duration = 2),
    "iv_infusion"
  )
  expect_equal(
    dose_route_for_intervals(c("intravascular", "intravascular"), duration = 0),
    "iv_bolus"
  )
  expect_equal(
    dose_route_for_intervals(
      c("intravascular", "intravascular"),
      duration = 24,
      time.dose = 0,
      last_sample_time = 24
    ),
    "iv_continuous_infusion"
  )
  expect_equal(
    dose_route_for_intervals(
      c("intravascular", "intravascular"),
      duration = 1,
      time.dose = 0,
      last_sample_time = 24
    ),
    "iv_infusion"
  )
})

test_that("governing_dose_indices follows the CDISC preference and tie rules", {
  # Degenerate inputs
  expect_equal(governing_dose_indices(NULL, 0, 24), integer(0))
  expect_equal(governing_dose_indices(numeric(0), 0, 24), integer(0))
  expect_equal(governing_dose_indices(c(NA_real_, NA_real_), 0, 24), integer(0))
  expect_equal(governing_dose_indices(c(0, 12), NA_real_, 24), integer(0))
  expect_equal(governing_dose_indices(c(10, 20), 0, NA_real_), integer(0))
  # Prefers latest dose(s) at or before start over doses strictly inside (start, end)
  expect_equal(governing_dose_indices(c(0, 2, 12), start = 1, end = 12), 1L)
  expect_equal(governing_dose_indices(c(0, 2, 12), start = 0, end = 12), 1L)
  # Ties at the latest prior dose are all kept
  expect_equal(governing_dose_indices(c(0, 0, 2), start = 1, end = 12), c(1L, 2L))
  # Falls back to earliest dose(s) strictly before end when none is <= start
  expect_equal(governing_dose_indices(c(2, 4, 12), start = 0, end = 12), 1L)
  expect_equal(governing_dose_indices(c(2, 2, 4), start = 0, end = 12), c(1L, 2L))
  # Dose exactly at end is not included
  expect_equal(governing_dose_indices(c(12, 24), start = 0, end = 12), integer(0))
  # Missing dose times are ignored
  expect_equal(governing_dose_indices(c(NA_real_, 0, 12), start = 1, end = 12), 2L)
})

test_that("interval_last_sample_time finds the latest sample in [start, end] with time_same tolerance", {
  # Degenerate inputs
  expect_equal(interval_last_sample_time(NULL, 0, 24), NA_real_)
  expect_equal(interval_last_sample_time(numeric(0), 0, 24), NA_real_)
  expect_equal(interval_last_sample_time(c(NA_real_, NA_real_), 0, 24), NA_real_)
  expect_equal(interval_last_sample_time(c(0, 1, 2), NA_real_, 24), NA_real_)
  expect_equal(interval_last_sample_time(c(0, 1, 2), 0, NA_real_), NA_real_)
  # Single point and normal intervals
  expect_equal(interval_last_sample_time(4, 0, 24), 4)
  expect_equal(interval_last_sample_time(c(0, 1, 2, 4, 8, 24, 48), 0, 24), 24)
  expect_equal(interval_last_sample_time(c(0, 1, 2, 4, 8, 24, 48), 0, Inf), 48)
  # No samples inside the interval
  expect_equal(interval_last_sample_time(c(0, 1, 2), 24, 48), NA_real_)
  # Floating-point tolerance at start and end boundaries
  t_near_end <- 24 + 1e-12
  expect_equal(interval_last_sample_time(c(0, 1, t_near_end, 48), 0, 24), t_near_end)
  t_near_start <- 24 - 1e-12
  expect_equal(interval_last_sample_time(c(0, t_near_start), 24, 48), t_near_start)
  # NA sample times are ignored
  expect_equal(interval_last_sample_time(c(0, NA_real_, 12), 0, 24), 12)
})

test_that("governing_route resolves bolus, infusion, continuous infusion, and degenerate inputs", {
  # Degenerate inputs
  expect_equal(governing_route(NULL), "extravascular")
  expect_equal(governing_route(character(0)), "extravascular")
  expect_equal(governing_route(c(NA_character_, NA_character_)), "extravascular")
  expect_equal(
    governing_route(
      route = c("intravascular", NA_character_),
      duration = c(0, 0),
      time.dose = c(0, 24),
      start = 24,
      end = 48
    ),
    "extravascular"
  )
  # Missing start with dose times gives extravascular
  expect_equal(
    governing_route(
      route = "intravascular",
      duration = 0,
      time.dose = 0,
      start = NA_real_,
      end = 24
    ),
    "extravascular"
  )
  # Without dose times or without start, all non-NA routes govern
  expect_equal(governing_route("intravascular", duration = 0), "iv_bolus")
  expect_equal(governing_route("intravascular", duration = 1), "iv_infusion")
  # Continuous infusion vs short infusion vs bolus
  expect_equal(
    governing_route(
      route = "intravascular",
      duration = 24,
      time.dose = 0,
      start = 0,
      end = 24,
      last_sample_time = 24
    ),
    "iv_continuous_infusion"
  )
  expect_equal(
    governing_route(
      route = "intravascular",
      duration = 1,
      time.dose = 0,
      start = 0,
      end = 24,
      last_sample_time = 24
    ),
    "iv_infusion"
  )
  # A dose without a route (or without a time, when times are given) is not
  # counted as held, so a single bolus stays a bolus
  expect_equal(
    governing_route(
      route = c("intravascular", NA),
      duration = c(0, 0),
      time.dose = c(0, 6),
      start = 0,
      end = Inf
    ),
    "iv_bolus"
  )
  expect_equal(
    governing_route(route = c("intravascular", NA), duration = c(0, 0)),
    "iv_bolus"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, NA),
      start = 0,
      end = Inf
    ),
    "iv_bolus"
  )
  # Per-interval route switches across doses in one group
  expect_equal(
    governing_route(
      route = c("intravascular", "extravascular"),
      duration = c(0, 0),
      time.dose = c(0, 24),
      start = 24,
      end = 48,
      last_sample_time = 48
    ),
    "extravascular"
  )
  # Tied mixed-route doses warn and fall back from iv_bolus because the
  # interval holds more than one dose
  expect_warning(
    tied_route <- governing_route(
      route = c("intravascular", "extravascular"),
      duration = c(0, 0),
      time.dose = c(0, 0),
      start = 0,
      end = 24
    ),
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_equal(tied_route, "iv_infusion")
  # Single bolus in [0, Inf) stays iv_bolus
  expect_equal(
    governing_route(
      route = "intravascular",
      duration = 0,
      time.dose = 0,
      start = 0,
      end = Inf,
      last_sample_time = 24
    ),
    "iv_bolus"
  )
  # Two boluses inside [0, Inf) resolve to plain-basis iv_infusion (with or
  # without explicit duration)
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 12),
      start = 0,
      end = Inf,
      last_sample_time = 36
    ),
    "iv_infusion"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = NULL,
      time.dose = c(0, 12),
      start = 0,
      end = Inf,
      last_sample_time = 36
    ),
    "iv_infusion"
  )
  # Two boluses where the second starts at `end`: [0, 12) holds only one bolus
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 12),
      start = 0,
      end = 12,
      last_sample_time = 12
    ),
    "iv_bolus"
  )
  # Bolus at 0 and 2 h infusion at 168 in [0, Inf) resolves to iv_infusion
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 2),
      time.dose = c(0, 168),
      start = 0,
      end = Inf,
      last_sample_time = 192
    ),
    "iv_infusion"
  )
  # Without dose times, more than one bolus dose resolves to iv_infusion
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0)
    ),
    "iv_infusion"
  )
  # Loading bolus plus maintenance infusion inside [start, end) is an infusion
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 2),
      time.dose = c(0, 2),
      start = 0,
      end = Inf,
      last_sample_time = 24
    ),
    "iv_infusion"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 24),
      time.dose = c(0, 0),
      start = 0,
      end = 24,
      last_sample_time = 24
    ),
    "iv_continuous_infusion"
  )
  # An infusion starting at `end` belongs to the next interval, not [start, end)
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 2),
      time.dose = c(0, 24),
      start = 0,
      end = 24,
      last_sample_time = 24
    ),
    "iv_bolus"
  )
  # Scalar duration applies to every dose when multiple routes are given
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = 2,
      time.dose = c(0, 24),
      start = 0,
      end = 24,
      last_sample_time = 12
    ),
    "iv_infusion"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = 24,
      time.dose = c(0, 24),
      start = 0,
      end = 24,
      last_sample_time = 24
    ),
    "iv_continuous_infusion"
  )
  # Without a valid interval end, later doses are not counted as held in the
  # interval, so a bolus governing `start` remains iv_bolus
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 12),
      start = 0,
      end = NA_real_
    ),
    "iv_bolus"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 12),
      start = 0,
      end = NULL
    ),
    "iv_bolus"
  )
  # Multiple boluses inside [start, end) with scalar or mismatched-length
  # duration fall back to iv_infusion
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = 0,
      time.dose = c(0, 12),
      start = 0,
      end = 24
    ),
    "iv_infusion"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular", "intravascular"),
      duration = c(1, 2),
      time.dose = c(0, 12, 24),
      start = 0,
      end = 24
    ),
    "iv_infusion"
  )
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = numeric(0),
      time.dose = c(0, 12),
      start = 0,
      end = 24
    ),
    "iv_infusion"
  )
})

test_that("auto-generated intervals use each governing dose's recorded route in a mixed-route group", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24, 25, 26, 28, 32, 48),
    conc = c(100, 80, 64, 41, 17, 2, 10, 12, 8, 4, 1)
  )
  d_dose <- data.frame(
    id = 1,
    time = c(0, 24),
    dose = c(100, 100),
    route = c("intravascular", "extravascular"),
    duration = c(0, 0)
  )
  expect_warning(
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = "route", duration = "duration")
    ),
    regexp = "each interval uses the route of its governing dose",
    class = "pknca_warning_multiple_dose_routes"
  )
  ivls <- o_data$intervals
  # [0, 24] is governed by the IV bolus at t = 0
  ivl0 <- ivls[ivls$start == 0 & ivls$end == 24, setdiff(names(ivls), "id")]
  expect_equal(
    ivl0,
    pknca_interval_table(0, 24, dosing = "first_dose", route = "iv_bolus"),
    ignore_attr = TRUE
  )
  # [24, 48] is governed by the extravascular dose at t = 24 (no c0, auciv*, cl.iv*)
  ivl24 <- ivls[ivls$start == 24 & ivls$end == 48, setdiff(names(ivls), "id")]
  expect_equal(
    ivl24,
    pknca_interval_table(24, 48, dosing = "steady_state", route = "extravascular"),
    ignore_attr = TRUE
  )
  expect_equal(ivl0$c0, c(TRUE, FALSE))
  expect_false(any(ivl24$c0))

  # A factor route column gives the same intervals
  d_dose_factor <- d_dose
  d_dose_factor$route <- factor(d_dose_factor$route)
  expect_warning(
    o_data_factor <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(
        d_dose_factor, dose ~ time | id, route = "route", duration = "duration"
      )
    ),
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_equal(o_data_factor$intervals, ivls)

  # route.dosing length validation on choose.auc.intervals()
  expect_error(
    choose.auc.intervals(
      d_conc$time,
      c(0, 24),
      route = "iv_bolus",
      route.dosing = c("intravascular", "extravascular", "extravascular")
    ),
    class = "pknca_error_route_dosing_length"
  )
})

test_that("auto-generated intervals use continuous-infusion parameters when infusion lasts to last sample", {
  times <- c(0, 1, 2, 4, 8, 24)
  # choose.auc.intervals() directly with duration.dosing
  tbl_cont <- choose.auc.intervals(times, 0, route = "iv_infusion", duration.dosing = 24)
  tbl_inf <- choose.auc.intervals(times, 0, route = "iv_infusion", duration.dosing = 1)
  expect_equal(
    tbl_cont,
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_continuous_infusion")
  )
  expect_equal(
    tbl_inf,
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_infusion")
  )
  expect_false(tbl_cont$ceoi)
  expect_true(tbl_inf$ceoi)
  expect_error(
    choose.auc.intervals(times, c(0, 24), route = "iv_infusion", duration.dosing = c(1, 2, 3)),
    class = "pknca_error_duration_dosing_length"
  )

  # Through PKNCAdata() automatic interval generation
  d_conc <- data.frame(id = 1, time = times, conc = c(0, 2, 4, 6, 8, 10))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  d_cont <- PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
              route = "intravascular", duration = 24)
  )
  d_inf <- PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
              route = "intravascular", duration = 1)
  )
  expect_equal(
    d_cont$intervals[, setdiff(names(d_cont$intervals), "id")],
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_continuous_infusion"),
    ignore_attr = TRUE
  )
  expect_equal(
    d_inf$intervals[, setdiff(names(d_inf$intervals), "id")],
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_infusion"),
    ignore_attr = TRUE
  )
  expect_false(d_cont$intervals$ceoi)
  expect_true(d_inf$intervals$ceoi)

  # Repeated 24 h continuous infusions sampled over each 24 h dosing interval
  d_conc_md <- data.frame(
    id = 1,
    time = c(0, 4, 8, 12, 24, 48, 52, 56, 60, 72),
    conc = c(0, 2, 4, 6, 8, 9, 10, 10, 10, 10)
  )
  d_dose_md <- data.frame(id = 1, time = c(0, 24, 48), dose = 100, dur = 24)
  d_md <- PKNCAdata(
    PKNCAconc(d_conc_md, conc ~ time | id),
    PKNCAdose(d_dose_md, dose ~ time | id, route = "intravascular", duration = "dur")
  )
  expect_equal(d_md$intervals$start, c(0, 48))
  expect_equal(d_md$intervals$end, c(24, 72))
  expect_equal(d_md$intervals$ceoi, c(FALSE, FALSE))
})

test_that("choose.auc.intervals needs a sample at or before each boundary", {
  # Every two weeks, with the profile starting at the Cmax sample and no
  # predose sample.  A sample 4 hours after the dose is not the sample at the
  # dose, even though it falls inside a window that is 5% of 336 hours.
  ret_no_predose <-
    choose.auc.intervals(c(4, 8, 24, 48, 72, 336 + c(4, 8, 24, 48)), c(0, 336))
  expect_equal(ret_no_predose$start, 336)
  expect_equal(ret_no_predose$end, Inf)
  # The same design with a predose sample does get the first dose's interval
  ret_predose <-
    choose.auc.intervals(c(0, 4, 8, 24, 48, 72, 336 + c(0, 4, 8, 24, 48)), c(0, 336))
  expect_equal(ret_predose$start, c(0, 336))
  expect_equal(ret_predose$end, c(336, Inf))
  # Daily dosing whose first sample is an hour after the dose, with no predose
  # sample anywhere
  expect_equal(
    nrow(choose.auc.intervals(c(1, 2, 4, 8, 12, 25, 26, 28, 48), c(0, 24, 48))),
    0
  )
  # A trough drawn after the next dose is contaminated by it, so it does not
  # end the interval; one drawn a little early does
  dense <- c(0, 0.5, 1, 2, 4, 8, 12)
  doses <- seq(0, 144, by=24)
  conc_late <- sort(unique(c(dense, 24, 48, 72, 96, 120, 144 + dense, 168.05, 192)))
  ret_late <- choose.auc.intervals(conc_late, doses)
  expect_equal(ret_late$start, c(0, 144))
  expect_equal(ret_late$end, c(24, Inf))
  conc_early <- sort(unique(c(dense, 24, 48, 72, 96, 120, 144 + dense, 167.5, 192)))
  ret_early <- choose.auc.intervals(conc_early, doses)
  expect_equal(ret_early$start, c(0, 144, 144))
  expect_equal(ret_early$end, c(24, 168, Inf))
  # A predose sample drawn at -0.05 hours starts the interval at the dose
  ret_predose_early <-
    choose.auc.intervals(c(-0.05, 2, 23.95, 26, 47.95, 50, 72, 100), c(0, 24, 48))
  expect_equal(ret_predose_early$start, c(0, 24, 48, 48))
  expect_equal(ret_predose_early$end, c(24, 48, 72, Inf))
})

test_that("choose.auc.intervals reads a long empty stretch as a washout", {
  dense <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  # A steady-state profile whose last sample before the trough is at 8 hours is
  # still a dosing interval; two thirds of the interval with no samples in it
  # is ordinary for a daily regimen.
  conc_sparse <- sort(unique(c(outer(seq(0, 96, by=24), c(0, 1, 2, 4, 8), FUN="+"), 120, 144)))
  ret_sparse <- choose.auc.intervals(conc_sparse, seq(0, 96, by=24))
  expect_equal(ret_sparse$start, c(0, 24, 48, 72, 96, 96))
  expect_equal(ret_sparse$end, c(24, 48, 72, 96, 120, Inf))
  expect_equal(ret_sparse$aucint.inf.obs, c(rep(TRUE, 5), FALSE))
  # The first is a first dose and the ones after it are multiple doses
  expect_equal(ret_sparse$ctrough, c(FALSE, TRUE, TRUE, TRUE, TRUE, FALSE))
  expect_equal(
    ret_sparse$impute,
    c("start_predose_conc0", rep("start_cmin", 3), "start_predose", NA_character_)
  )
  # The last sample at exactly half the interval
  ret_half <-
    choose.auc.intervals(sort(unique(c(0, 1, 2, 4, 8, 12, 24, 25, 26, 28, 36, 48, 72))), c(0, 24, 48))
  expect_true(ret_half$aucint.inf.obs[1])
  # Twice daily with the last sample at 6 hours of a 12 hour interval
  ret_bid <-
    choose.auc.intervals(sort(unique(c(0, 1, 2, 4, 6, 12, 13, 14, 16, 18, 24, 36))), c(0, 12, 24))
  expect_true(ret_bid$aucint.inf.obs[1])
  # Two treatment periods, where nearly four fifths of the span is empty
  ret_washout <-
    choose.auc.intervals(sort(c(dense, 48, 72, 336 + dense, 336 + c(48, 72))), c(0, 336))
  expect_equal(ret_washout$auclast, c(TRUE, TRUE))
  expect_equal(ret_washout$aucint.inf.obs, c(FALSE, FALSE))
})

test_that("find.tau matches at the edges of its tolerance", {
  # Spacings that differ only in the last bits are the same spacing
  spacing <- 1/3
  doses <- c(0, spacing, 2*spacing, 3*spacing, 4*spacing)
  expect_equal(find_tau_not_hours(doses), spacing)
  expect_equal(find_tau_not_hours(cumsum(c(0, rep(spacing, 4)))), spacing)
  # A spacing half an hour long is scatter within the tolerance, and the
  # interval is the median spacing
  nudged <- c(0, 24, 48, 72.5, 96.5)
  expect_no_warning(tau_nudged <- find.tau(nudged))
  expect_equal(tau_nudged, 24)
  # A difference within the tolerance is not
  eps <- sqrt(.Machine$double.eps)
  expect_equal(find.tau(c(0, 24, 48 + 24*eps/2, 72)), 24)
  # Large times, where the representable spacing is coarser
  expect_equal(find_tau_not_hours(c(0, 1e6, 2e6, 3e6)), 1e6)
  # Very small times
  expect_equal(find_tau_not_hours(c(0, 1e-6, 2e-6, 3e-6)), 1e-6)
})

test_that("find.tau gives no interval for a missed dose in a short history", {
  # Two spacings, one of them twice the other, is not enough to say that a dose
  # was missed rather than that the regimen changed
  expect_equal(find.tau(c(0, 24, 72)), NA)
  expect_warning(
    tau <- resolve_dose_tau(interval=data.frame(start=48, end=72), time.dose=c(0, 24, 72)),
    class="pknca_warning_tau_undetermined"
  )
  expect_equal(tau, NA_real_)
  # Seeing the interval twice in a row is what makes the longer gap read as a
  # missed dose rather than a different regimen
  expect_warning(
    tau_ok <- resolve_dose_tau(interval=data.frame(start=48, end=72),
                               time.dose=c(0, 24, 48, 96)),
    class="pknca_warning_tau_irregular_dosing"
  )
  expect_equal(tau_ok, 24)
})

test_that("choose.auc.intervals handles a sparse design", {
  ret <- choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, sparse=TRUE)
  expect_equal(ret$start, 0)
  expect_equal(ret$end, Inf)
  # Sparse designs use the same default imputation as dense designs
  expect_equal(unique(ret$impute), "start_predose_conc0")
  expect_equal(ret, pknca_interval_table(0, Inf, dosing="single", sparse=TRUE))
  expect_equal(ret, choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0))
  # A repeated-dose sparse design gives the same default imputations as dense
  dense <- c(0, 1, 2, 4, 8, 12, 24)
  ret_two <- choose.auc.intervals(sort(unique(c(dense, 24 + dense))), c(0, 24), sparse = TRUE)
  expect_equal(ret_two$start, c(0, 24))
  expect_equal(ret_two$end, c(24, 48))
  expect_equal(ret_two$impute, c("start_predose_conc0", "start_predose"))
  expect_equal(
    ret_two[1, , drop = FALSE],
    pknca_interval_table(0, 24, dosing = "first_dose", sparse = TRUE),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_two[2, , drop = FALSE],
    pknca_interval_table(24, 48, dosing = "steady_state", sparse = TRUE),
    ignore_attr = "row.names"
  )
})

test_that("choose.auc.intervals gives first_dose for duplicate dose times, unequal intervals, and skips unsampled dose 1", {
  dense <- c(0, 1, 2, 4, 8, 12, 24)
  # Duplicate dose times: deduplicated first, so the first interval is first_dose
  ret_dup <- choose.auc.intervals(
    sort(unique(c(dense, 24 + dense, 48 + dense))),
    c(0, 0, 24, 48)
  )
  expect_equal(ret_dup$start, c(0, 24, 48))
  expect_equal(ret_dup$end, c(24, 48, 72))
  expect_equal(ret_dup$impute, c("start_predose_conc0", "start_cmin", "start_predose"))
  expect_equal(
    ret_dup[1, , drop = FALSE],
    pknca_interval_table(0, 24, dosing = "first_dose"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_dup[2, , drop = FALSE],
    pknca_interval_table(24, 48, dosing = "multiple"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_dup[3, , drop = FALSE],
    pknca_interval_table(48, 72, dosing = "steady_state"),
    ignore_attr = "row.names"
  )

  # Unequal dosing intervals (8 h and 16 h twice daily): the first interval is
  # still first_dose
  doses_unequal <- c(0, 8, 24, 32, 48, 56)
  conc_unequal <- sort(unique(c(0, 1, 2, 4, 8, 9, 10, 12, 16, 24, 25, 28, 32, 48, 56, 72)))
  expect_no_warning(ret_unequal <- choose.auc.intervals(conc_unequal, doses_unequal))
  expect_equal(ret_unequal$start, c(0, 8, 24, 48))
  expect_equal(ret_unequal$end, c(8, 24, 32, 72))
  expect_equal(ret_unequal$impute, c("start_predose_conc0", "start_cmin", "start_cmin", "start_predose"))
  expect_equal(
    ret_unequal[1, , drop = FALSE],
    pknca_interval_table(0, 8, dosing = "first_dose"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_unequal[2, , drop = FALSE],
    pknca_interval_table(8, 24, dosing = "multiple"),
    ignore_attr = "row.names"
  )

  # Dose 1 with no samples before dose 2: no interval for dose 1, and dose 2's
  # interval is multiple (not first_dose)
  ret_no_d1 <- choose.auc.intervals(
    sort(unique(c(24 + dense, 48 + dense))),
    c(0, 24, 48)
  )
  expect_equal(ret_no_d1$start, c(24, 48))
  expect_equal(ret_no_d1$end, c(48, 72))
  expect_equal(ret_no_d1$impute, c("start_cmin", "start_predose"))
  expect_equal(
    ret_no_d1[1, , drop = FALSE],
    pknca_interval_table(24, 48, dosing = "multiple"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_no_d1[2, , drop = FALSE],
    pknca_interval_table(48, 72, dosing = "steady_state"),
    ignore_attr = "row.names"
  )
})

test_that("PKNCAdata passes an infusion route and sparseness into the intervals", {
  d_conc <- data.frame(time=c(0, 1, 2, 4, 8, 24), conc=c(0, 5, 4, 3, 2, 1))
  d_dose_inf <- data.frame(time=0, dose=1, rt="intravascular", dur=2)
  ret_inf <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(d_dose_inf, dose~time, route="rt", duration="dur")
    )
  # An infusion is not back-extrapolated to C0, but a bolus is
  expect_false(any(ret_inf$intervals$c0))
  d_dose_bolus <- data.frame(time=0, dose=1, rt="intravascular", dur=0)
  ret_bolus <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(d_dose_bolus, dose~time, route="rt", duration="dur")
    )
  expect_true(any(ret_bolus$intervals$c0))
  # A sparse single dose uses the same default imputation as dense
  d_conc_sparse <-
    data.frame(
      id=rep(1:3, each=6),
      time=rep(c(0, 1, 2, 4, 8, 24), 3),
      conc=c(0, 5, 4, 3, 2, 1, 0, 6, 5, 3, 2, 1, 0, 4, 4, 2, 1, 0.5)
    )
  d_dose_sparse <- data.frame(id=1:3, time=0, dose=1)
  ret_sparse <-
    PKNCAdata(
      PKNCAconc(d_conc_sparse, conc~time|id, sparse=TRUE),
      PKNCAdose(d_dose_sparse, dose~time|id)
    )
  expect_equal(unique(ret_sparse$intervals$impute), "start_predose_conc0")
})

test_that("a two-day twice-daily regimen gives the intervals it should", {
  # Doses at 0, 12, 24, and 36 hours with a profile on the first and last
  # interval and troughs between
  doses <- c(0, 12, 24, 36)
  conc <-
    sort(unique(c(
      c(0, 0.5, 1, 2, 4, 8, 12),
      24, 36,
      36 + c(0, 0.5, 1, 2, 4, 8, 12),
      36 + c(24, 36)
    )))
  ret <- choose.auc.intervals(conc, doses)
  expect_equal(ret$start, c(0, 36, 36))
  expect_equal(ret$end, c(12, 48, Inf))
  # The first interval is a first dose, the last is at steady state, and the
  # terminal phase gives the half-life
  expect_equal(ret$aucint.inf.obs, c(TRUE, TRUE, FALSE))
  expect_equal(ret$impute, c("start_predose_conc0", "start_predose", NA_character_))
  expect_equal(ret$half.life, c(FALSE, TRUE, TRUE))
  # The 12 to 24 and 24 to 36 intervals have no samples between their doses
  expect_false(any(ret$start %in% c(12, 24)))
})

test_that("choose.auc.intervals matches tau to the nominal intervals for its time unit", {
  # Daily doses recorded up to half an hour late:  the median spacing is 24.5
  # hours, which snaps to the daily interval with the unit known or taken to be
  # hours, and is used as it is when the unit cannot be used
  doses <- c(0, 24.5, 49, 73, 97.5)
  conc <- sort(unique(c(doses, 97.5 + c(0.5, 1, 2, 4, 8, 12, 24, 36, 48))))
  expect_equal(choose.auc.intervals(conc, doses)$end, c(121.5, Inf))
  expect_equal(choose.auc.intervals(conc, doses, timeu = "hr")$end, c(121.5, Inf))
  expect_equal(choose.auc.intervals(conc, doses, timeu = NA)$end, c(122, Inf))
  # Dosing every hour matches no nominal interval, which is said unless the
  # unit cannot be used
  doses_hourly <- 0:5
  conc_hourly <- sort(unique(c(doses_hourly, 5 + c(0.25, 0.5, 1, 2, 4))))
  expect_no_warning(ret_hourly <- choose.auc.intervals(conc_hourly, doses_hourly, timeu = NA))
  expect_warning(
    ret_hourly_unit <- choose.auc.intervals(conc_hourly, doses_hourly, timeu = "hr"),
    class = "pknca_warning_tau_not_nominal"
  )
  expect_warning(
    ret_hourly_none <- choose.auc.intervals(conc_hourly, doses_hourly),
    class = "pknca_warning_tau_not_nominal"
  )
  expect_equal(ret_hourly_unit$start, ret_hourly$start)
  expect_equal(ret_hourly_unit$end, ret_hourly$end)
  expect_equal(ret_hourly_none$end, ret_hourly$end)
})

test_that("resolve_dose_tau matches tau to the nominal intervals for its time unit", {
  doses <- c(0, 24.5, 49, 73, 97.5)
  interval <- data.frame(start = 97.5, end = 121.5)
  expect_equal(resolve_dose_tau(interval = interval, time.dose = doses), 24)
  expect_equal(resolve_dose_tau(interval = interval, time.dose = doses, timeu = "hr"), 24)
  expect_equal(resolve_dose_tau(interval = interval, time.dose = doses, timeu = NA), 24.5)
})

test_that("pknca_group_timeu finds the time unit of a group", {
  d_conc <- data.frame(subject = rep(1:2, each = 3), time = rep(0:2, 2), conc = 1, tu = "hr")
  # A unit given as a value applies to every group
  o_value <- PKNCAconc(d_conc, conc~time|subject, timeu = "hr")
  expect_equal(pknca_group_timeu(o_value), "hr")
  # A unit given as a column is read from the group's rows
  o_column <- PKNCAconc(d_conc, conc~time|subject, timeu = "tu")
  expect_equal(pknca_group_timeu(o_column, data_conc = d_conc[1:3, ]), "hr")
  expect_equal(
    pknca_group_timeu(o_column, data_conc = NULL, data_sparse_conc = d_conc[1:3, ]),
    "hr"
  )
  # Rows that give more than one unit give a unit that cannot be used, and rows
  # that give none give no unit
  d_mixed <- d_conc[1:3, ]
  d_mixed$tu <- c("hr", "hr", "min")
  expect_equal(pknca_group_timeu(o_column, data_conc = d_mixed), NA_character_)
  expect_null(pknca_group_timeu(o_column, data_conc = d_conc[0, ]))
  # A unit column that is also a grouping column is read from the group
  o_group <- PKNCAconc(d_conc, conc~time|tu+subject, timeu = "tu")
  expect_equal(
    pknca_group_timeu(o_group, data_conc = d_conc[1:3, c("time", "conc")], group = data.frame(tu = "hr", subject = 1)),
    "hr"
  )
  # No unit at all gives no unit (taken to be hours), and a unit that is not a
  # time unit gives one that cannot be used.  Without the units package the
  # unit is passed on as given, and find.dose.regimen() says that it fell back.
  expect_null(pknca_group_timeu(PKNCAconc(d_conc, conc~time|subject)))
  expect_equal(
    pknca_group_timeu(PKNCAconc(d_conc, conc~time|subject, timeu = "not_a_unit")),
    if (pknca_has_package("units")) NA_character_ else "not_a_unit"
  )
})

test_that("pknca_group_timeu reads timeu column when timeu_pref is also set", {
  withr::local_options(warnPartialMatchDollar = TRUE)
  d_conc <- data.frame(
    subject = rep(1:2, each = 3L),
    time = rep(c(0, 60, 120), 2L),
    conc = c(0, 10, 5, 0, 12, 6),
    tu = "min",
    stringsAsFactors = FALSE
  )
  o_col_pref <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "tu",
    timeu_pref = "hr"
  )
  expect_identical(
    pknca_group_timeu(o_col_pref, data_conc = d_conc[1:3, ]),
    "min"
  )

  o_grp_pref <- PKNCAconc(
    d_conc,
    conc ~ time | tu + subject,
    timeu = "tu",
    timeu_pref = "hr"
  )
  expect_identical(
    pknca_group_timeu(
      o_grp_pref,
      data_conc = d_conc[1:3, c("time", "conc")],
      group = data.frame(tu = "min", subject = 1L, stringsAsFactors = FALSE)
    ),
    "min"
  )

  # Degenerate column inputs do not fall back to timeu_pref
  expect_null(pknca_group_timeu(o_col_pref, data_conc = d_conc[0L, ]))
  d_na <- d_conc[1:3, ]
  d_na$tu <- NA_character_
  expect_null(pknca_group_timeu(o_col_pref, data_conc = d_na))
  d_mixed <- d_conc[1:3, ]
  d_mixed$tu <- c("min", "min", "sec")
  expect_identical(
    pknca_group_timeu(o_col_pref, data_conc = d_mixed),
    NA_character_
  )

  # End-to-end auto intervals: 245 min spacing snaps to Q4H (240 min), not
  # non-nominal 245 hr
  d_conc_q4h <- data.frame(
    subject = 1L,
    time = c(0, 60, 120, 245, 490, 550, 610, 730),
    conc = c(0, 10, 5, 2, 2, 12, 6, 2),
    tu = "min",
    stringsAsFactors = FALSE
  )
  d_dose_q4h <- data.frame(
    subject = 1L,
    time = c(0, 245, 490),
    dose = 100
  )
  o_conc_q4h <- PKNCAconc(
    d_conc_q4h,
    conc ~ time | subject,
    timeu = "tu",
    timeu_pref = "hr"
  )
  o_dose_q4h <- PKNCAdose(d_dose_q4h, dose ~ time | subject)
  expect_no_warning(o_data_q4h <- PKNCAdata(o_conc_q4h, o_dose_q4h))
  expect_equal(o_data_q4h$intervals$start, c(0, 490))
  expect_equal(o_data_q4h$intervals$end, c(245, 730))
})

test_that("pknca_group_timeu and choose.auc.intervals handle min and day without the units package", {
  d_conc <- data.frame(
    subject = rep(1:2, each = 3),
    time = rep(0:2, 2),
    conc = 1,
    tu_min = "min",
    tu_day = "day"
  )
  o_min <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "min")
  o_day <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "day")
  o_min_col <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "tu_min")
  o_day_col <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "tu_day")
  o_ms <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "ms")
  o_bad <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "not_a_unit")

  with_units_min <- pknca_group_timeu(o_min)
  with_units_day <- pknca_group_timeu(o_day)
  with_units_min_col <- pknca_group_timeu(o_min_col, data_conc = d_conc[1:3, ])
  with_units_day_col <- pknca_group_timeu(o_day_col, data_conc = d_conc[1:3, ])

  doses_min <- c(0, 1470, 2940)
  conc_min <- sort(unique(c(
    doses_min,
    2940 + c(30, 60, 120, 240, 480, 1440, 2160)
  )))
  doses_day <- c(0, 1.02, 2.04, 3, 4.02)
  conc_day <- sort(unique(c(
    doses_day,
    4.02 + c(0.05, 0.1, 0.25, 0.5, 1, 1.5, 2)
  )))
  with_units_ivl_min <- choose.auc.intervals(conc_min, doses_min, timeu = "min")
  with_units_ivl_day <- choose.auc.intervals(conc_day, doses_day, timeu = "day")

  local_without_package("units")
  expect_identical(pknca_group_timeu(o_min), with_units_min)
  expect_identical(pknca_group_timeu(o_day), with_units_day)
  expect_identical(
    pknca_group_timeu(o_min_col, data_conc = d_conc[1:3, ]),
    with_units_min_col
  )
  expect_identical(
    pknca_group_timeu(o_day_col, data_conc = d_conc[1:3, ]),
    with_units_day_col
  )
  # Spellings outside pknca_difftime_unit_map are handed on for
  # find.dose.regimen() to emit pknca_message_tau_units_fallback
  expect_identical(pknca_group_timeu(o_ms), "ms")
  expect_identical(pknca_group_timeu(o_bad), "not_a_unit")

  expect_no_message(
    no_units_ivl_min <- choose.auc.intervals(conc_min, doses_min, timeu = "min")
  )
  expect_identical(no_units_ivl_min, with_units_ivl_min)
  expect_no_message(
    no_units_ivl_day <- choose.auc.intervals(conc_day, doses_day, timeu = "day")
  )
  expect_identical(no_units_ivl_day, with_units_ivl_day)
})

test_that("PKNCAdata matches tau to the nominal intervals for the concentration time unit", {
  doses <- c(0, 24.5, 49, 73, 97.5)
  d_conc <- data.frame(time = sort(unique(c(doses, 97.5 + c(0.5, 1, 2, 4, 8, 12, 24, 36, 48)))))
  d_conc$conc <- exp(-0.1 * d_conc$time) + 1
  o_dose <- PKNCAdose(data.frame(time = doses, dose = 1), dose~time)
  # Without a unit, the times are taken to be hours, and tau snaps to the daily
  # interval
  ret_none <- PKNCAdata(PKNCAconc(d_conc, conc~time), o_dose)
  expect_equal(ret_none$intervals$start, c(97.5, 97.5))
  expect_equal(ret_none$intervals$end, c(121.5, Inf))
  # With a unit that cannot be used, tau is the median spacing
  ret_unusable <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "not_a_unit"), o_dose)
  expect_equal(ret_unusable$intervals$end, c(122, Inf))
  # With hours, tau snaps to the daily interval
  ret_hr <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "hr"), o_dose)
  expect_equal(ret_hr$intervals$start, c(97.5, 97.5))
  expect_equal(ret_hr$intervals$end, c(121.5, Inf))
  # A unit given as a column is used the same way
  d_conc$tu <- "hr"
  ret_column <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "tu"), o_dose)
  expect_equal(ret_column$intervals$end, c(121.5, Inf))
})

test_that("PKNCAdata says when hourly dosing matches no nominal interval", {
  doses <- 0:5
  d_conc <- data.frame(time = sort(unique(c(doses, 5 + c(0.25, 0.5, 1, 2, 4)))))
  d_conc$conc <- exp(-0.3 * d_conc$time) + 1
  o_dose <- PKNCAdose(data.frame(time = doses, dose = 1), dose~time)
  # Without a unit the times are taken to be hours, so it is said then, too; a
  # unit that cannot be used leaves nothing to compare with
  expect_no_warning(ret_none <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "not_a_unit"), o_dose))
  expect_warning(
    PKNCAdata(PKNCAconc(d_conc, conc~time), o_dose),
    class = "pknca_warning_tau_not_nominal"
  )
  expect_warning(
    ret_hr <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "hr"), o_dose),
    class = "pknca_warning_tau_not_nominal"
  )
  # The interval found is the same; only the warning differs
  expect_equal(ret_hr$intervals$start, ret_none$intervals$start)
  expect_equal(ret_hr$intervals$end, ret_none$intervals$end)
  expect_equal(ret_hr$intervals$end, c(6, Inf))
})

test_that("PKNCAdata matches tau to the nominal intervals in days", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Daily doses in days, recorded a little late:  the median spacing is 1.02
  # days, and with the unit known it snaps to one day
  doses <- c(0, 1.02, 2.04, 3, 4.02)
  d_conc <- data.frame(time = sort(unique(c(doses, 4.02 + c(0.05, 0.1, 0.25, 0.5, 1, 1.5, 2)))))
  d_conc$conc <- exp(-2 * d_conc$time) + 1
  o_dose <- PKNCAdose(data.frame(time = doses, dose = 1), dose~time)
  # Without the unit, a day is taken to be an hour, which is no nominal interval
  expect_warning(
    ret_none <- PKNCAdata(PKNCAconc(d_conc, conc~time), o_dose),
    class = "pknca_warning_tau_not_nominal"
  )
  expect_equal(ret_none$intervals$end, c(5.04, Inf))
  ret_day <- PKNCAdata(PKNCAconc(d_conc, conc~time, timeu = "day"), o_dose)
  expect_equal(ret_day$intervals$end, c(5.02, Inf))
})

test_that("pknca_timeu_extra_col carries a unit column only when it is not carried already", {
  d_conc <- data.frame(subject = 1, time = 0:2, conc = 1, tu = "hr")
  expect_equal(pknca_timeu_extra_col(PKNCAconc(d_conc, conc~time|subject, timeu = "hr")), character(0))
  expect_equal(pknca_timeu_extra_col(PKNCAconc(d_conc, conc~time|subject, timeu = "tu")), "tu")
  expect_equal(pknca_timeu_extra_col(PKNCAconc(d_conc, conc~time|tu+subject, timeu = "tu")), character(0))
})

test_that("PKNCAdata uses a time unit column that is also a grouping column", {
  doses <- c(0, 24.5, 49, 73, 97.5)
  times <- sort(unique(c(doses, 97.5 + c(0.5, 1, 2, 4, 8, 12, 24, 36, 48))))
  d_conc <- data.frame(tu = "hr", subject = rep(1:2, each = length(times)), time = rep(times, 2))
  d_conc$conc <- exp(-0.1 * d_conc$time) + 1
  d_dose <- data.frame(tu = "hr", subject = rep(1:2, each = length(doses)), time = rep(doses, 2), dose = 1)
  expect_no_warning(
    ret <-
      PKNCAdata(
        PKNCAconc(d_conc, conc~time|tu+subject, timeu = "tu"),
        PKNCAdose(d_dose, dose~time|tu+subject)
      )
  )
  expect_equal(ret$intervals$end, c(121.5, Inf, 121.5, Inf))
})

test_that("PKNCAdata names the group in each dose regimen warning, once per group", {
  doses <- 0:5
  times <- sort(unique(c(doses, 5 + c(0.25, 0.5, 1, 2, 4))))
  d_conc <- data.frame(subject = rep(1:2, each = length(times)), time = rep(times, 2))
  d_conc$conc <- exp(-0.3 * d_conc$time) + 1
  d_dose <- data.frame(subject = rep(1:2, each = length(doses)), time = rep(doses, 2), dose = 1)
  warnings <-
    testthat::capture_warnings(
      PKNCAdata(PKNCAconc(d_conc, conc~time|subject, timeu = "hr"), PKNCAdose(d_dose, dose~time|subject))
    )
  expect_length(warnings, 2)
  expect_match(warnings[1], "^subject=1: The dosing interval is not one of the nominal intervals")
  expect_match(warnings[2], "^subject=2: The dosing interval is not one of the nominal intervals")
  # The class is kept, with the common parent class
  expect_warning(
    PKNCAdata(PKNCAconc(d_conc[d_conc$subject == 1, ], conc~time|subject, timeu = "hr"), PKNCAdose(d_dose[d_dose$subject == 1, ], dose~time|subject)),
    class = "pknca_warning_dose_regimen"
  )
})

test_that("PKNCAdata reads date-times without a unit as hours", {
  doses <- c(0, 24.5, 49, 73, 97.5)
  times <- sort(unique(c(doses, 97.5 + c(0.5, 1, 2, 4, 8, 12, 24, 36, 48))))
  first_dose <- as.POSIXct("2026-01-01 08:00", tz = "UTC")
  d_conc <- data.frame(time = first_dose + times * 3600, conc = exp(-0.1 * times) + 1)
  d_dose <- data.frame(time = first_dose + doses * 3600, dose = 1)
  ret <- PKNCAdata(PKNCAconc(d_conc, conc~time), PKNCAdose(d_dose, dose~time))
  expect_equal(ret$intervals$end, c(121.5, Inf))
})

# A group's interval selection that gives a dose regimen warning and then fails
regimen_warned_then_failed <- function() {
  rlang::warn("tau warning", class = c("pknca_warning_tau_not_nominal", "pknca_warning_dose_regimen"))
  rlang::abort("failed", class = "pknca_error_test_group")
}

# A group's interval selection that gives the same dose regimen warning twice
regimen_warned_twice <- function() {
  rlang::warn("tau warning", class = c("pknca_warning_tau_not_nominal", "pknca_warning_dose_regimen"))
  rlang::warn("tau warning", class = c("pknca_warning_tau_not_nominal", "pknca_warning_dose_regimen"))
  "value"
}

test_that("dose regimen warnings of a group are given even when the group errors", {
  # The warning is reported, prefixed, before the error
  expect_warning(
    expect_error(
      pknca_with_regimen_warnings(regimen_warned_then_failed(), prefix = "subject=1: "),
      class = "pknca_error_test_group"
    ),
    regexp = "^subject=1: tau warning$",
    class = "pknca_warning_tau_not_nominal"
  )
  # Without an error, each warning is given once
  warnings <- testthat::capture_warnings(ret <- pknca_with_regimen_warnings(regimen_warned_twice(), prefix = "g: "))
  expect_equal(warnings, "g: tau warning")
  expect_equal(ret, "value")
})

# Every warning raised while a group's intervals are chosen names the group, as
# the dose regimen warnings do
test_that("warnings from choosing a group's intervals name the group", {
  # No tau can be found from doses at 0, 5, and 17
  d_conc_irregular <-
    data.frame(
      subject = 1,
      time = c(0, 1, 2, 5, 6, 7, 17, 18, 20, 30),
      conc = c(0, 5, 3, 2, 6, 4, 2, 6, 4, 1)
    )
  d_dose_irregular <- data.frame(subject = 1, time = c(0, 5, 17), dose = 1)
  warnings_no_tau <-
    testthat::capture_warnings(
      PKNCAdata(
        PKNCAconc(d_conc_irregular, conc~time|subject),
        PKNCAdose(d_dose_irregular, dose~time|subject)
      )
    )
  expect_equal(
    warnings_no_tau,
    "subject=1: The dosing interval could not be determined from the dose times, so no interval was generated for one dosing interval after the last dose"
  )
  expect_warning(
    PKNCAdata(
      PKNCAconc(d_conc_irregular, conc~time|subject),
      PKNCAdose(d_dose_irregular, dose~time|subject)
    ),
    class = "pknca_warning_no_tau_for_intervals"
  )
  # A subject with concentrations but no doses
  d_conc_nodose <- rbind(d_conc_irregular, transform(d_conc_irregular, subject = 2))
  warnings_nodose <-
    testthat::capture_warnings(
      PKNCAdata(
        PKNCAconc(d_conc_nodose, conc~time|subject),
        PKNCAdose(d_dose_irregular, dose~time|subject)
      )
    )
  expect_equal(
    warnings_nodose,
    c(
      "subject=1: The dosing interval could not be determined from the dose times, so no interval was generated for one dosing interval after the last dose",
      "subject=2: No dose times are available, so no intervals can be generated",
      "subject=2: No intervals generated likely due to limited concentration data"
    )
  )
  # More than one route in the group
  d_conc_routes <-
    data.frame(subject = 1, time = c(0, 1, 2, 12, 13, 14, 24), conc = c(0, 5, 3, 2, 6, 4, 2))
  d_dose_routes <-
    data.frame(
      subject = 1, time = c(0, 12), dose = 1, route = c("intravascular", "extravascular")
    )
  expect_warning(
    PKNCAdata(
      PKNCAconc(d_conc_routes, conc~time|subject),
      PKNCAdose(d_dose_routes, dose~time|subject, route = "route")
    ),
    regexp = "^subject=1: More than one dosing route in a group \\(intravascular, extravascular\\); each interval uses the route of its governing dose$",
    class = "pknca_warning_multiple_dose_routes"
  )
})

# A group's interval selection giving a PKNCA warning outside the dose regimen
# class and a warning from outside PKNCA
group_warned_other <- function() {
  rlang::warn("other pknca warning", class = "pknca_warning_test_other")
  warning("base warning")
  "value"
}

test_that("only interval selection gathers every PKNCA warning of a group", {
  # Interval selection prefixes the PKNCA warning; the other passes unchanged
  warnings <-
    testthat::capture_warnings(
      ret <- pknca_with_regimen_warnings(group_warned_other(), prefix = "g: ")
    )
  expect_equal(warnings, c("base warning", "g: other pknca warning"))
  expect_equal(ret, "value")
  # The calculation (pk.nca()) gathers only the dose regimen warnings
  collector <- pknca_regimen_warning_collector()
  warnings <-
    testthat::capture_warnings(pknca_collect_regimen_warnings(group_warned_other(), collector))
  expect_equal(warnings, c("other pknca warning", "base warning"))
  expect_equal(length(collector$conditions), 0)
})

test_that("find.tau takes times without a unit to be hours", {
  # A dose two hours late is once-daily dosing, not a 25 hour interval
  expect_no_warning(tau_late <- find.tau(c(0, 24, 50)))
  expect_equal(tau_late, 24)
  expect_no_warning(tau_half <- find.tau(c(0, 24, 48.5)))
  expect_equal(tau_half, 24)
  # Multiple-dose cycles are unchanged
  expect_equal(find.tau(c(0, 10, 24, 34, 48, 58)), 24)
  expect_equal(find.tau(c(0, 6, 12, 24, 30, 36, 48, 54, 60)), 24)
  # Spacings that match no interval in hours give the interval found in the
  # data, and say so
  expect_warning(
    tau_100 <- find.tau(c(0, 100, 200, 300)),
    class = "pknca_warning_tau_not_nominal"
  )
  expect_equal(tau_100, 100)
  # A unit that cannot be used leaves the interval to the data
  expect_no_warning(tau_unusable <- find.tau(c(0, 24, 50), timeu = NA))
  expect_equal(tau_unusable, 25)
})

# Interval bounds, with the warnings that choosing them by segment gives muffled
segment_bounds <- function(...) {
  ret <-
    withCallingHandlers(
      choose.auc.intervals(...),
      pknca_warning_intervals_by_segment = function(w) invokeRestart("muffleWarning")
    )
  data.frame(start = ret$start, end = ret$end)
}

test_that("choose.auc.intervals chooses intervals for each segment of a regimen change", {
  # Once daily at 0 to 72 hours, then twice daily from 72 to 120, sampled
  # densely after the first dose, after the dose at 48, and after the last dose
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 48 + dense, 120 + c(dense, 12, 24, 36))))
  expect_warning(
    ret <- choose.auc.intervals(conc, doses),
    regexp = "Intervals chosen: 0 to 24; 48 to 72; 120 to 132; 120 to Inf$",
    class = "pknca_warning_intervals_by_segment"
  )
  # The first dose, the steady state of each segment (each at its own period),
  # and the half-life after the last dose
  expect_equal(ret$start, c(0, 48, 120, 120))
  expect_equal(ret$end, c(24, 72, 132, Inf))
  first_dose_cols <- names(pknca_interval_table(0, 24, dosing = "first_dose"))
  expect_equal(
    ret[1, first_dose_cols],
    pknca_interval_table(0, 24, dosing = "first_dose"),
    ignore_attr = TRUE
  )
  steady_state_cols <- names(pknca_interval_table(48, 72, dosing = "steady_state"))
  expect_equal(
    ret[2, steady_state_cols],
    pknca_interval_table(48, 72, dosing = "steady_state"),
    ignore_attr = TRUE
  )
  expect_equal(
    ret[3, steady_state_cols],
    pknca_interval_table(120, 132, dosing = "steady_state"),
    ignore_attr = TRUE
  )
  # The warning is a regimen-change warning, too
  expect_warning(choose.auc.intervals(conc, doses), class = "pknca_warning_tau_regimen_change")
  expect_warning(choose.auc.intervals(conc, doses), class = "pknca_warning_dose_regimen")
})

test_that("choose.auc.intervals uses the last segment's period for the last dose", {
  # Seven once-daily doses, then three twice-daily ones:  the earlier segment has
  # more doses, but the last dose is in the twice-daily one
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(seq(0, 144, by = 24), 156, 168)
  conc <- sort(unique(c(doses, dense, 168 + c(dense, 12, 24))))
  expect_equal(
    segment_bounds(conc, doses),
    data.frame(start = c(0, 120, 168, 168), end = c(24, 144, 180, Inf))
  )
})

test_that("choose.auc.intervals gives an intermediate dose an interval only when sampled densely", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc_base <- sort(unique(c(doses, dense, 120 + c(dense, 12))))
  # Three samples after the dose at 96 are dense; two are not, unless the
  # threshold is lowered
  conc_three <- sort(unique(c(conc_base, 96 + c(1, 2, 4))))
  conc_two <- sort(unique(c(conc_base, 96 + c(1, 2))))
  expect_true(any(segment_bounds(conc_three, doses)$start == 96))
  expect_false(any(segment_bounds(conc_two, doses)$start == 96))
  expect_true(any(segment_bounds(conc_two, doses, dense.samples = 2)$start == 96))
  expect_equal(
    segment_bounds(conc_three, doses),
    data.frame(start = c(0, 48, 96, 120), end = c(24, 72, 108, 132))
  )
  # The dose at 96 is not the first, so its interval is a multiple dose
  ret_three <-
    withCallingHandlers(
      choose.auc.intervals(conc_three, doses),
      pknca_warning_intervals_by_segment = function(w) invokeRestart("muffleWarning")
    )
  expect_equal(ret_three$impute, c("start_predose_conc0", "start_predose", "start_cmin", "start_predose"))
  expect_equal(ret_three$ctrough, c(FALSE, TRUE, TRUE, TRUE))
  expect_error(choose.auc.intervals(conc_two, doses, dense.samples = 0), regexp = "dense.samples")
})

test_that("choose.auc.intervals judges dense sampling from nominal times when given", {
  # After the dose at 96, two samples fall within twelve hours by the clock, but
  # the third was scheduled at 107.5 and drawn at 108.7; by nominal time there are
  # three
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 96 + c(1, 2), 108.7, 120 + c(dense, 12))))
  nominal <- conc
  nominal[conc == 108.7] <- 107.5
  expect_false(any(segment_bounds(conc, doses)$start == 96))
  expect_true(any(segment_bounds(conc, doses, time.conc.nominal = nominal)$start == 96))
  # The dose's nominal time is the reference when it is given:  a dose recorded
  # at 97 but scheduled at 96 still counts the sample scheduled at 107.5
  doses_late <- doses
  doses_late[doses == 96] <- 97
  expect_true(
    any(segment_bounds(conc, doses_late, time.conc.nominal = nominal, time.dosing.nominal = doses)$start == 97)
  )
  expect_error(
    choose.auc.intervals(conc, doses, time.conc.nominal = 1:2),
    regexp = "time.conc.nominal"
  )
})

test_that("choose.auc.intervals keeps today's intervals for sparse data with a regimen change", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 48 + dense, 120 + c(dense, 12, 24, 36))))
  # Only the regimen-change warning, not the one for intervals by segment
  warnings <- testthat::capture_warnings(ret <- choose.auc.intervals(conc, doses, sparse = TRUE))
  expect_length(warnings, 1)
  expect_match(warnings, "^The dosing regimen changes within the dose times:")
  expect_equal(ret$start, c(0, 48, 120, 120))
  expect_equal(ret$end, c(24, 72, 132, Inf))
})

test_that("PKNCAdata chooses intervals for each segment of a regimen change", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  times <- sort(unique(c(doses, dense, 96 + c(1, 2), 108.7, 120 + c(dense, 12, 24, 36))))
  d_conc <- data.frame(subject = 1, time = times, conc = exp(-0.1 * (times %% 12)) + 1)
  d_conc$nominal <- d_conc$time
  d_conc$nominal[d_conc$time == 108.7] <- 107.5
  d_dose <- data.frame(subject = 1, time = doses, dose = 1)
  expect_warning(
    ret <-
      PKNCAdata(
        PKNCAconc(d_conc, conc~time|subject, time.nominal = "nominal"),
        PKNCAdose(d_dose, dose~time|subject)
      ),
    regexp = "^subject=1: The dosing regimen changes within the dose times, so intervals are chosen",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(ret$intervals$start, c(0, 48, 96, 120, 120))
  expect_equal(ret$intervals$end, c(24, 72, 108, 132, Inf))
})

test_that("choose.auc.intervals says when a regimen change leaves no interval", {
  # A single sample an hour after the first dose bounds no interval
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  expect_warning(
    ret <- choose.auc.intervals(1, doses),
    regexp = "Intervals chosen: none$",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(nrow(ret), 0)
  expect_equal(names(ret), names(empty_interval_specification()))
})

test_that("a segment's steady-state interval ends at the dose that follows it", {
  dense <- c(0.5, 1, 2, 4, 8)
  # Once daily with the times as recorded, then twice daily:  the once-daily
  # cycle runs from 47.8 to the twice-daily dose at 72.4, and the last cycle
  # starts at the last dose (119.8), not at 108.3
  doses <- c(0, 24.3, 47.8, 72.4, 84.3, 96.1, 108.3, 119.8)
  conc <- sort(unique(c(doses, dense, 47.8 + dense, 119.8 + c(dense, 12, 24))))
  expect_equal(
    segment_bounds(conc, doses, timeu = "hr"),
    data.frame(start = c(0, 47.8, 119.8, 119.8), end = c(24.3, 72.4, 131.8, Inf))
  )
  # A dose missed before the next segment:  the cycle before the gap is the
  # steady state (48 to 72), and the gap from 72 to 120 gets no interval
  # because the dose at 72 is not sampled densely
  doses_missed <- c(0, 24, 48, 72, 120, 132, 144, 156)
  conc_missed <- sort(unique(c(doses_missed, dense, 48 + dense, 156 + c(dense, 12, 24))))
  expect_warning(
    ret_missed <- segment_bounds(conc_missed, doses_missed),
    class = "pknca_warning_tau_irregular_dosing"
  )
  expect_equal(ret_missed, data.frame(start = c(0, 48, 156, 156), end = c(24, 72, 168, Inf)))
})

test_that("the last cycle of a single regimen starts at the dose that begins it", {
  # Once daily with the times as recorded:  the last dose (47.8) starts the last
  # cycle, so no interval runs from 24.3 to 48.3 over it.  Without a sample one
  # period after the last dose, its profile is a single dose.
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24.3, 47.8)
  conc <- sort(unique(c(doses, dense, 24.3 + c(dense, 12), 48.3)))
  ret <- choose.auc.intervals(conc, doses)
  expect_equal(ret$start, c(0, 24.3, 47.8))
  expect_equal(ret$end, c(24.3, 47.8, Inf))
  # A sample one period after the last dose gives its steady-state interval
  ret_end <- choose.auc.intervals(sort(c(conc, 71.8)), doses)
  expect_equal(ret_end$start, c(0, 24.3, 47.8))
  expect_equal(ret_end$end, c(24.3, 47.8, 71.8))
})

test_that("intervals after a regimen change are not near-duplicates", {
  # Doses with irregular spacings, sampled densely after every dose:  two
  # intervals that start together end at different doses
  doses <- c(0, 23.34, 47.95, 71.72, 83.55, 95.65, 107.76, 119.38, 131.17, 143.25)
  conc <- sort(unique(c(doses, as.vector(outer(doses, c(0.5, 1, 2, 4, 8), "+")), 143.25 + c(12, 24))))
  ret <- segment_bounds(conc, doses)
  smallest_gap <- min(diff(conc))
  for (row_index in seq_len(nrow(ret) - 1L)) {
    same_start <- time_same(ret$start[-seq_len(row_index)], ret$start[row_index])
    end_gap <- abs(ret$end[-seq_len(row_index)] - ret$end[row_index])
    expect_true(all(!same_start | end_gap >= smallest_gap))
  }
  expect_equal(nrow(ret), 11)
})

test_that("choose.auc.intervals follows regimen changes in either direction and over three segments", {
  dense <- c(0.5, 1, 2, 4, 8)
  # Twice daily, then once daily
  doses_bid_qd <- c(0, 12, 24, 36, 48, 72, 96, 120)
  expect_equal(
    segment_bounds(
      sort(unique(c(doses_bid_qd, dense, 36 + dense[1:4], 120 + c(dense, 12, 24, 36)))),
      doses_bid_qd
    ),
    data.frame(start = c(0, 36, 120, 120), end = c(12, 48, 144, Inf))
  )
  # Once daily, twice daily, once daily
  doses_three <- c(0, 24, 48, 72, 84, 96, 108, 120, 144, 168, 192)
  expect_equal(
    segment_bounds(sort(unique(c(doses_three, dense, 192 + c(dense, 12, 24, 36)))), doses_three),
    data.frame(start = c(0, 48, 108, 192, 192), end = c(24, 72, 120, 216, Inf))
  )
  # One sample after a dose is dense when dense.samples is 1
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc_one <- sort(unique(c(doses, dense, 98, 120 + c(dense, 12))))
  expect_false(any(segment_bounds(conc_one, doses)$start == 96))
  expect_equal(
    segment_bounds(conc_one, doses, dense.samples = 1),
    data.frame(start = c(0, 48, 96, 120), end = c(24, 72, 108, 132))
  )
})

test_that("dense sampling counts each usable sample once", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 96 + c(1, 2, 4), 120 + c(dense, 12))))
  # A sample without a nominal time counts by its actual time
  nominal_missing <- conc
  nominal_missing[conc == 97] <- NA
  expect_true(any(segment_bounds(conc, doses, time.conc.nominal = nominal_missing)$start == 96))
  # Two samples at the same nominal time count once
  nominal_repeated <- conc
  nominal_repeated[conc == 100] <- 98
  expect_false(any(segment_bounds(conc, doses, time.conc.nominal = nominal_repeated)$start == 96))
  # A sample without a concentration does not count; one below the limit of
  # quantification (0) does
  concentration <- rep(1, length(conc))
  concentration[conc == 97] <- NA
  expect_false(any(segment_bounds(conc, doses, conc = concentration)$start == 96))
  concentration[conc == 97] <- 0
  expect_true(any(segment_bounds(conc, doses, conc = concentration)$start == 96))
})

test_that("restarting nominal times fall back to the actual times", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, as.vector(outer(doses, dense, "+")), 132)))
  actual_only <- segment_bounds(conc, doses)
  # Sample nominal times since the latest dose
  since_dose <- conc - doses[findInterval(conc, doses)]
  expect_warning(
    ret_samples <- segment_bounds(conc, doses, time.conc.nominal = since_dose),
    class = "pknca_warning_intervals_nominal_restart"
  )
  expect_equal(ret_samples, actual_only)
  expect_equal(nrow(actual_only), 8)
  # Dose nominal times that do not increase (all 0)
  conc_dose <- sort(unique(c(doses, 0.5, 1, 2, 25, 120 + c(dense, 12))))
  expect_warning(
    ret_doses <-
      segment_bounds(
        conc_dose, doses, time.conc.nominal = conc_dose,
        time.dosing.nominal = rep(0, length(doses)), dense.samples = 1
      ),
    class = "pknca_warning_intervals_nominal_restart"
  )
  expect_equal(ret_doses, segment_bounds(conc_dose, doses, dense.samples = 1))
  expect_true(inherits(
    tryCatch(
      choose.auc.intervals(conc, doses, time.conc.nominal = since_dose),
      pknca_warning_intervals_nominal_restart = function(w) w
    ),
    "pknca_warning_dose_regimen"
  ))
})

test_that("interval_nominal_restarts shares the pknca_nominal_restart_keys rule", {
  # Degenerate inputs
  expect_false(interval_nominal_restarts(numeric(), numeric()))
  expect_false(interval_nominal_restarts(0, 0))
  expect_false(interval_nominal_restarts(c(0, 1, 2), c(NA_real_, NA_real_, NA_real_)))
  expect_false(interval_nominal_restarts(c(0, 1, 2), c(NA_real_, 1, NA_real_)))
  expect_false(interval_nominal_restarts(c(0, NA, 2), c(0, 5, NA)))

  # Single dose, ties, and out-of-order late samples
  expect_false(interval_nominal_restarts(c(0, 0.5, 1, 2, 4), c(0, 0.5, 1, 2, 4)))
  expect_false(interval_nominal_restarts(c(0, 1, 1, 2), c(0, 2, 1, 3)))
  expect_false(interval_nominal_restarts(c(0, 1, 1.1, 2), c(0, 1, 1, 2)))
  expect_false(interval_nominal_restarts(c(0, 0.5, 1, 1.95, 2.05), c(0, 0.5, 1, 2, 1)))

  # Unequal intervals: cumulative vs restarting
  expect_false(interval_nominal_restarts(c(0, 1, 2, 12, 13, 36, 37), c(0, 1, 2, 12, 13, 36, 37)))
  expect_true(interval_nominal_restarts(c(0, 1, 2, 12, 13, 36, 37), c(0, 1, 2, 0, 1, 0, 1)))

  # All non-positive nominal times: schedule start is min(nominal), not 0
  expect_false(interval_nominal_restarts(c(1, 2, 3), c(-3, -1, -2)))
  expect_false(interval_nominal_restarts(c(1, 2, 3), c(-2, 0, -1)))
  expect_true(interval_nominal_restarts(c(1, 2, 3), c(-3, -1, -3)))
  expect_true(interval_nominal_restarts(c(1, 2), c(0, -1)))
})

test_that("choose.auc.intervals does not flag out-of-order non-positive nominal times as a restart", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 96 + c(1, 2, 4), 120 + c(dense, 12))))
  # Shift nominal times so all are non-positive, swap two middle samples, and
  # collapse the 100h sample onto the 98h nominal time so nominal times give
  # only 2 distinct samples after 96 (not dense) while actual times give 3
  conc_nom <- conc - 200
  idx_swap <- match(c(97, 98), conc)
  conc_nom[idx_swap] <- conc_nom[rev(idx_swap)]
  conc_nom[conc == 100] <- -102
  dose_nom <- doses - 200

  # Out-of-order middle samples on an all-negative nominal scale are not a
  # restart, so only the segment warning is emitted and nominal times are used
  expect_no_warning(
    expect_warning(
      res_swapped <-
        choose.auc.intervals(
          conc,
          doses,
          time.conc.nominal = conc_nom,
          time.dosing.nominal = dose_nom
        ),
      class = "pknca_warning_intervals_by_segment"
    ),
    class = "pknca_warning_intervals_nominal_restart"
  )
  expect_equal(
    res_swapped[, c("start", "end")],
    data.frame(start = c(0, 48, 120), end = c(24, 72, 132))
  )

  # Falling back to the earliest non-positive nominal time is a restart, so
  # actual times are used and the 96-108 interval is included
  conc_nom_restart <- conc_nom
  conc_nom_restart[conc == 98] <- min(conc_nom)
  expect_warning(
    res_restart <-
      segment_bounds(
        conc,
        doses,
        time.conc.nominal = conc_nom_restart,
        time.dosing.nominal = dose_nom
      ),
    class = "pknca_warning_intervals_nominal_restart"
  )
  expect_equal(
    res_restart,
    data.frame(start = c(0, 48, 96, 120), end = c(24, 72, 108, 132))
  )
})

test_that("nominal times are checked only when they are used", {
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, 0.5, 1, 2, 120 + c(0.5, 1, 2, 12))))
  # A single regimen does not use them, so a character column is accepted
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 24), c(0, 24, 48), time.conc.nominal = c("0", "1", "2", "24")),
    choose.auc.intervals(c(0, 1, 2, 24), c(0, 24, 48))
  )
  # A regimen change uses them, so they must be numeric and one per time
  expect_error(
    choose.auc.intervals(conc, doses, time.conc.nominal = as.character(conc)),
    regexp = "time.conc.nominal",
    class = "pknca_error_intervals_nominal_type"
  )
  expect_error(
    choose.auc.intervals(conc, doses, time.conc.nominal = 1:2),
    class = "pknca_error_intervals_nominal_length"
  )
  expect_error(
    choose.auc.intervals(conc, doses, time.dosing.nominal = 1:2),
    class = "pknca_error_intervals_nominal_length"
  )
})

test_that("PKNCAdata accepts a character nominal time column with a single regimen", {
  times <- c(0, 1, 2, 4, 8, 24, 48, 72)
  d_conc <- data.frame(subject = 1, time = times, conc = exp(-0.1 * times) + 1, nominal = as.character(times))
  d_dose <- data.frame(subject = 1, time = c(0, 24, 48), dose = 1)
  ret <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, time.nominal = "nominal"),
      PKNCAdose(d_dose, dose~time|subject)
    )
  expect_equal(ret$intervals$start, c(0, 48))
  # With a regimen change it is used, so it must be numeric
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  times_change <- sort(unique(c(doses, 0.5, 1, 2, 120 + c(0.5, 1, 2, 12))))
  d_conc_change <- data.frame(subject = 1, time = times_change, conc = 1, nominal = as.character(times_change))
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_change, conc~time|subject, time.nominal = "nominal"),
      PKNCAdose(data.frame(subject = 1, time = doses, dose = 1), dose~time|subject)
    ),
    class = "pknca_error_intervals_nominal_type"
  )
})

test_that("a segment's steady state is its last complete cycle", {
  # Twice daily at 0 and 10 hours, then once daily from 58:  the dose at 48
  # starts a cycle that the change of regimen cuts short, so the steady state is
  # the cycle from 24 to 48
  doses <- c(0, 10, 24, 34, 48, 58, 82, 106, 130, 154)
  conc <- sort(unique(c(doses, 0.5, 1, 2, 4, 8, 154 + c(0.5, 1, 2, 4, 8, 12, 24, 36))))
  expect_equal(
    segment_bounds(conc, doses),
    data.frame(start = c(0, 24, 154, 154), end = c(10, 48, 178, Inf))
  )
  # No cycle is followed by a dose one period later
  expect_null(interval_segment_cycle(c(0, 30), boundary = 90, period = 24, offsets = 0))
  expect_equal(
    interval_segment_cycle(c(0, 24, 48), boundary = 72, period = 24, offsets = 0),
    c(start = 48, end = 72)
  )
})

# Does any interval with a finite end contain a recorded dose strictly inside?
interval_contains_dose <- function(intervals, doses) {
  for (row_index in which(is.finite(intervals$end))) {
    start <- intervals$start[row_index]
    end <- intervals$end[row_index]
    if (any(doses > start & doses < end & !time_same(doses, start) & !time_same(doses, end))) {
      return(TRUE)
    }
  }
  FALSE
}

test_that("the last cycle never starts before a later dose at the same place", {
  # Two doses less than a period apart at the same place in the regimen are not
  # one cycle, so the last dose starts the last cycle
  expect_equal(last_cycle_start(c(0, 9.09, 24.78, 31.92, 41, 46.94), 9.08), 46.94)
  expect_equal(last_cycle_start(c(0, 7.03, 19.38, 29.89), 12), 29.89)
  expect_equal(last_cycle_start(c(0, 24, 48, 70, 71), 24), 71)
  expect_equal(last_cycle_start(c(0, 10, 24, 34, 48, 49), 24, offsets = c(0, 10)), 49)
  # A cycle with its doses at their own places still starts at its first dose
  expect_equal(last_cycle_start(c(0, 10, 24, 34, 48, 58, 72, 82, 96, 106), 24, offsets = c(0, 10)), 96)
  expect_equal(last_cycle_start(c(0, 24.3, 47.8), 24), 47.8)
  # The interval after the last dose then holds no recorded dose
  doses <- c(0, 7.03, 19.38, 29.89)
  conc <- sort(unique(c(doses, 0.5, 1, 2, 29.89 + c(0.5, 1, 2, 4, 8, 12, 24))))
  ret <- suppressWarnings(choose.auc.intervals(conc, doses, timeu = NA))
  expect_false(interval_contains_dose(ret, doses))
})

test_that("sparse data with a regimen change get no interval over a later dose", {
  # Once daily to 120, then twice daily:  the sparse path uses the period of the
  # segment with the most doses, and its last cycle starts at the last dose
  doses <- c(seq(0, 120, by = 24), 132, 144, 156)
  conc <- sort(unique(c(doses, 0.5, 1, 2, 4, 8, 156 + c(0.5, 1, 2, 4, 8, 12, 24, 36))))
  warnings <- testthat::capture_warnings(ret <- choose.auc.intervals(conc, doses, sparse = TRUE))
  expect_false(interval_contains_dose(ret, doses))
  expect_equal(ret$start, c(0, 156, 156))
  expect_equal(ret$end, c(24, 180, Inf))
  expect_match(warnings, "^The dosing regimen changes within the dose times:")
})

test_that("an all-NA nominal column counts samples by their actual times", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  times <- sort(unique(c(doses, dense, 48 + dense, 120 + c(dense, 12, 24, 36))))
  d_conc <- data.frame(subject = 1, time = times, conc = exp(-0.1 * (times %% 12)) + 1, nominal = NA)
  d_dose <- data.frame(subject = 1, time = doses, dose = 1)
  ret_na <-
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, time.nominal = "nominal"),
      PKNCAdose(d_dose, dose~time|subject)
    ))
  ret_none <-
    suppressWarnings(PKNCAdata(PKNCAconc(d_conc, conc~time|subject), PKNCAdose(d_dose, dose~time|subject)))
  expect_equal(ret_na$intervals, ret_none$intervals)
  expect_equal(ret_na$intervals$start, c(0, 48, 120, 120))
})

test_that("concentrations given for dense sampling are checked when used", {
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, 0.5, 1, 2, 120 + c(0.5, 1, 2, 12))))
  expect_error(
    choose.auc.intervals(conc, doses, conc = 1:2),
    regexp = "`conc` must have one value for each time",
    class = "pknca_error_intervals_conc_length"
  )
  expect_error(
    choose.auc.intervals(conc, doses, conc = rep("1", length(conc))),
    regexp = "`conc` \\(the concentrations\\) must be numeric",
    class = "pknca_error_intervals_conc_type"
  )
  # A single regimen does not use them
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 24), c(0, 24, 48), conc = "not used"),
    choose.auc.intervals(c(0, 1, 2, 24), c(0, 24, 48))
  )
})

# Parameter columns set to TRUE on one row of an interval specification
true_interval_params <- function(intervals, row) {
  pcols <- interval_param_cols(intervals)
  keep <- vapply(
    X = intervals[row, pcols, drop = FALSE],
    FUN = isTRUE,
    FUN.VALUE = logical(1)
  )
  sort(pcols[keep])
}

test_that("regimen-change intervals keep all imputation-split rows for iv_bolus", {
  td <- c(0, 24, 48, 72, 84, 96, 108, 120)
  tc <- c(
    0, 23.9, 24, 47.9, 48, 71.9, 72, 83.9, 84, 95.9, 96,
    107.9, 108, 119.9, 120, 121, 122, 124
  )
  expect_warning(
    ret_iv <- choose.auc.intervals(tc, td, route = "iv_bolus"),
    regexp = "Intervals chosen: 0 to 24; 48 to 72; 120 to Inf$",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(ret_iv$start, c(0, 0, 48, 48, 120, 120))
  expect_equal(ret_iv$end, c(24, 24, 72, 72, Inf, Inf))
  win_0_24 <- ret_iv$start == 0 & ret_iv$end == 24
  win_48_72 <- ret_iv$start == 48 & ret_iv$end == 72
  win_120_inf <- ret_iv$start == 120 & is.infinite(ret_iv$end)
  expect_setequal(ret_iv$impute[win_0_24], c(NA_character_, "start_predose_conc0"))
  expect_setequal(ret_iv$impute[win_48_72], c(NA_character_, "start_predose"))
  expect_setequal(ret_iv$impute[win_120_inf], c(NA_character_, "start_predose_conc0"))
  expect_equal(true_interval_params(ret_iv, which(win_0_24 & is.na(ret_iv$impute))), "c0")
  expect_equal(
    true_interval_params(ret_iv, which(win_0_24 & ret_iv$impute %in% "start_predose_conc0")),
    sort(c("cmax", "tmax", "count.conc", "aucivint.inf.obs"))
  )
  expect_equal(true_interval_params(ret_iv, which(win_48_72 & is.na(ret_iv$impute))), "c0")
  expect_equal(
    true_interval_params(ret_iv, which(win_48_72 & ret_iv$impute %in% "start_predose")),
    sort(c(
      "cmax", "tmax", "ctrough", "count.conc", "half.life",
      "aucivint.inf.obs", "cl.ivint.inf.obs"
    ))
  )
  expect_equal(true_interval_params(ret_iv, which(win_120_inf & is.na(ret_iv$impute))), "c0")
  expect_equal(
    true_interval_params(ret_iv, which(win_120_inf & ret_iv$impute %in% "start_predose_conc0")),
    sort(c(
      "cmax", "tmax", "count.conc", "aucivlast", "half.life",
      "aucivinf.obs", "aucivpbext.inf.obs", "aucivpext.inf.obs",
      "cl.iv.inf.obs"
    ))
  )
  expect_equal(
    ret_iv[win_0_24, , drop = FALSE],
    pknca_interval_table(0, 24, dosing = "first_dose", route = "iv_bolus"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_iv[win_48_72, , drop = FALSE],
    pknca_interval_table(48, 72, dosing = "steady_state", route = "iv_bolus"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_iv[win_120_inf, , drop = FALSE],
    pknca_interval_table(120, Inf, dosing = "single", route = "iv_bolus"),
    ignore_attr = "row.names"
  )

  # Extravascular version is unchanged
  expect_warning(
    ret_ev <- choose.auc.intervals(tc, td, route = "extravascular"),
    regexp = "Intervals chosen: 0 to 24; 48 to 72; 120 to Inf$",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(ret_ev$start, c(0, 48, 120))
  expect_equal(ret_ev$end, c(24, 72, Inf))
  expect_equal(
    ret_ev$impute,
    c("start_predose_conc0", "start_predose", "start_predose_conc0")
  )
  expect_equal(
    ret_ev[1, , drop = FALSE],
    pknca_interval_table(0, 24, dosing = "first_dose", route = "extravascular"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_ev[2, , drop = FALSE],
    pknca_interval_table(48, 72, dosing = "steady_state", route = "extravascular"),
    ignore_attr = "row.names"
  )
  expect_equal(
    ret_ev[3, , drop = FALSE],
    pknca_interval_table(120, Inf, dosing = "single", route = "extravascular"),
    ignore_attr = "row.names"
  )
})

test_that("regimen-change steady-state interval supersedes coinciding dosing interval for iv_bolus and extravascular", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  conc <- sort(unique(c(doses, dense, 48 + dense, 120 + c(dense, 12, 24, 36))))

  # Extravascular: 48-72 is one steady-state row (not duplicated with start_cmin)
  expect_warning(
    ret_ev <- choose.auc.intervals(conc, doses, route = "extravascular"),
    regexp = "Intervals chosen: 0 to 24; 48 to 72; 120 to 132; 120 to Inf$",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(ret_ev$start, c(0, 48, 120, 120))
  expect_equal(ret_ev$end, c(24, 72, 132, Inf))
  expect_equal(
    ret_ev$impute,
    c("start_predose_conc0", "start_predose", "start_predose", NA_character_)
  )
  expect_equal(ret_ev$cl.int.inf.obs, c(FALSE, TRUE, TRUE, FALSE))

  # IV bolus: 48-72 has its two steady-state rows (c0 and start_predose), not
  # a duplicate start_cmin row and without dropping c0
  expect_warning(
    ret_iv <- choose.auc.intervals(conc, doses, route = "iv_bolus"),
    regexp = "Intervals chosen: 0 to 24; 48 to 72; 120 to 132; 120 to Inf$",
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(ret_iv$start, c(0, 0, 48, 48, 120, 120, 120))
  expect_equal(ret_iv$end, c(24, 24, 72, 72, 132, 132, Inf))
  expect_equal(
    ret_iv$impute,
    c(
      NA_character_, "start_predose_conc0",
      NA_character_, "start_predose",
      NA_character_, "start_predose",
      NA_character_
    )
  )
  expect_equal(
    ret_iv[3:4, , drop = FALSE],
    pknca_interval_table(48, 72, dosing = "steady_state", route = "iv_bolus"),
    ignore_attr = "row.names"
  )
  expect_equal(true_interval_params(ret_iv, 7L), "half.life")

  # Washout between doses in the segment path keeps both IV bolus rows
  tc_washout <- c(
    0, 1, 2, 3, 24, 47.9, 48, 71.9, 72, 83.9, 84, 95.9, 96,
    107.9, 108, 119.9, 120, 121, 122, 124
  )
  expect_warning(
    ret_wash <- choose.auc.intervals(tc_washout, doses, route = "iv_bolus"),
    class = "pknca_warning_intervals_by_segment"
  )
  expect_equal(
    ret_wash[ret_wash$start == 0 & ret_wash$end == 24, , drop = FALSE],
    pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus"),
    ignore_attr = "row.names"
  )
})

test_that("pk.nca returns cmax and c0 for the last dose after an iv_bolus regimen change", {
  td <- c(0, 24, 48, 72, 84, 96, 108, 120)
  tc <- c(
    0, 23.9, 24, 47.9, 48, 71.9, 72, 83.9, 84, 95.9, 96,
    107.9, 108, 119.9, 120, 121, 122, 124
  )
  conc_vals <- c(
    0, 2.5, 2, 2.5, 2, 2.5, 2, 2.5, 2, 2.5, 2,
    2.5, 2, 2.5, 2, 80, 64, 40.96
  )
  d_conc <- data.frame(id = 1, time = tc, conc = conc_vals)
  d_dose <- data.frame(id = 1, time = td, dose = 100)
  expect_warning(
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
    ),
    class = "pknca_warning_intervals_by_segment"
  )
  res <- suppressWarnings(pk.nca(o_data))
  res_df <- as.data.frame(res)
  last_rows <- res_df[res_df$start == 120 & is.infinite(res_df$end), ]
  cmax_val <- last_rows$PPORRES[
    last_rows$PPTESTCD == "cmax" & last_rows$impute %in% "start_predose_conc0"
  ]
  c0_val <- last_rows$PPORRES[
    last_rows$PPTESTCD == "c0" & is.na(last_rows$impute)
  ]
  expect_equal(cmax_val, 80)
  expect_equal(c0_val, 100, tolerance = 1e-6)
  sum_df <- as.data.frame(summary(res))
  sum_last <- sum_df[sum_df$start == 120 & is.infinite(sum_df$end), ]
  expect_equal(nrow(sum_last), 2L)
  expect_equal(names(sum_last)[1:4], c("start", "end", "impute", "N"))
  expected_sum_params <- c(
    "c0", "cmax", "tmax", "ctrough", "count.conc", "aucivlast", "half.life",
    "aucivint.inf.obs", "aucivinf.obs", "aucivpbext.inf.obs",
    "aucivpext.inf.obs", "cl.iv.inf.obs", "cl.ivint.inf.obs"
  )
  expect_length(names(sum_last)[-(1:4)], length(expected_sum_params))
  expect_setequal(names(sum_last)[-(1:4)], expected_sum_params)
})

test_that("combine_segment_intervals and merge_interval_rows handle degenerate and duplicate rows", {
  # Degenerate empty inputs
  expect_equal(
    combine_segment_intervals(list(), list()),
    empty_interval_specification()
  )
  expect_equal(
    combine_segment_intervals(list(list()), list(empty_interval_specification())),
    empty_interval_specification()
  )
  expect_equal(
    merge_interval_rows(empty_interval_specification()),
    empty_interval_specification()
  )
  single_row <- check.interval.specification(
    data.frame(start = 0, end = 24, cmax = TRUE)
  )
  expect_equal(merge_interval_rows(single_row), single_row)

  # Duplicate (start, end, impute) rows OR their logical parameter requests
  # while distinct impute rows for the same (start, end) stay separate
  r1 <- check.interval.specification(
    data.frame(start = 0, end = 24, c0 = TRUE, impute = NA_character_)
  )
  r2 <- check.interval.specification(
    data.frame(start = 0, end = 24, half.life = TRUE, impute = NA_character_)
  )
  r3 <- check.interval.specification(
    data.frame(start = 0, end = 24, cmax = TRUE, impute = "start_predose")
  )
  merged <- merge_interval_rows(dplyr::bind_rows(r1, r2, r3))
  expect_equal(nrow(merged), 2L)
  expect_equal(merged$impute, c(NA_character_, "start_predose"))
  expect_equal(true_interval_params(merged, 1L), c("c0", "half.life"))
  expect_equal(true_interval_params(merged, 2L), "cmax")

  # Identical rows collapse to one
  expect_equal(merge_interval_rows(dplyr::bind_rows(r3, r3, r3)), r3)
  # Duplicate rows without parameter columns cannot be merged
  expect_error(
    merge_interval_rows(data.frame(start = c(0, 0), end = c(24, 24))),
    class = "pknca_error_interval_no_param_cols"
  )

  # combine_segment_intervals merges duplicate pieces in chosen and replaces
  # matching (start, end) pieces from between
  b1 <- check.interval.specification(
    data.frame(start = 0, end = 24, cmax = TRUE, impute = "start_cmin")
  )
  combined <- combine_segment_intervals(list(b1), list(r1, r2, r3))
  expect_equal(nrow(combined), 2L)
  expect_equal(combined$impute, c(NA_character_, "start_predose"))
  expect_equal(true_interval_params(combined, 1L), c("c0", "half.life"))
  expect_equal(true_interval_params(combined, 2L), "cmax")

  # Duplicate rows with no requested parameters collapse to one row per key
  all_false <- data.frame(
    start = c(0, 0, 24),
    end = c(24, 24, 48),
    cmax = c(FALSE, FALSE, FALSE),
    auclast = c(FALSE, FALSE, FALSE)
  )
  expect_equal(
    merge_interval_rows(all_false),
    all_false[c(1L, 3L), , drop = FALSE]
  )
})

test_that("time_has_boundary_sample handles empty concentration times and backward windows", {
  expect_false(time_has_boundary_sample(0, numeric(0)))
  expect_false(time_has_boundary_sample(24, numeric(0), window = 1))
  expect_true(time_has_boundary_sample(0, c(-0.05, 1), window = 0.1))
  expect_false(time_has_boundary_sample(0, c(0.05, 1), window = 0.1))
})

test_that("interval_route_for_build falls back to route when no dose governs the interval", {
  expect_equal(
    interval_route_for_build(
      route = "extravascular",
      time.conc = c(0, 4, 12),
      time_dosing = c(24, 48),
      duration.dosing = c(0, 0),
      start = 0,
      end = 12,
      route.dosing = c("intravascular", "intravascular")
    ),
    "extravascular"
  )
  expect_equal(
    interval_route_for_build(
      route = "iv_bolus",
      time.conc = c(0, 4, 12),
      time_dosing = c(24, 48),
      duration.dosing = c(0, 0),
      start = 0,
      end = 12
    ),
    "iv_bolus"
  )
})

test_that("interval_samples_reach_end returns FALSE when no sample falls strictly inside", {
  expect_false(interval_samples_reach_end(c(0, 24), start = 0, end = 24))
  expect_false(interval_samples_reach_end(numeric(0), start = 0, end = 24))
  expect_true(interval_samples_reach_end(c(0, 12, 24), start = 0, end = 24))
})

test_that("time_same matches equal infinite values and keeps NA as NA", {
  expect_true(time_same(Inf, Inf))
  expect_true(time_same(-Inf, -Inf))
  expect_false(time_same(Inf, -Inf))
  expect_false(time_same(-Inf, Inf))
  expect_false(time_same(24, Inf))
  expect_false(time_same(0, -Inf))
  expect_equal(time_same(NA_real_, NA_real_), NA)
  expect_equal(time_same(Inf, NA_real_), NA)
  expect_equal(time_same(24, NA_real_), NA)
  expect_equal(time_same(NaN, NaN), NA)
  expect_equal(time_same(numeric(0), numeric(0)), logical(0))
  expect_true(time_same(1, 1))
  expect_true(time_same(0.1 + 0.2, 0.3))
  expect_false(time_same(1, 2))
  expect_equal(
    time_same(
      c(0, 0.1 + 0.2, Inf, -Inf, Inf, 24, NA_real_),
      c(0, 0.3, Inf, -Inf, -Inf, Inf, Inf)
    ),
    c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, NA)
  )
})

test_that("choose.auc.intervals() handles empty multiple-dose and single-piece paths", {
  # Multiple doses where no interval has boundary/post-last-dose samples
  ret_empty <- choose.auc.intervals(time.conc = 12, time.dosing = c(0, 24))
  expect_equal(nrow(ret_empty), 0L)
  expect_identical(names(ret_empty), names(PKNCA:::empty_interval_specification()))

  # Multiple doses producing a single interval piece (steady state after last dose)
  ret_one <- choose.auc.intervals(
    time.conc = c(24, 30, 48),
    time.dosing = c(0, 24)
  )
  expect_identical(
    ret_one,
    pknca_interval_table(24, 48, dosing = "steady_state")
  )
})

test_that("canonical_time collapses floating-point-equivalent times and handles degenerate inputs", {
  # Degenerate inputs
  expect_identical(canonical_time(numeric(0)), numeric(0))
  expect_identical(canonical_time(24), 24)
  expect_identical(canonical_time(NA_real_), NA_real_)
  expect_identical(
    canonical_time(c(NA_real_, NA_real_)),
    c(NA_real_, NA_real_)
  )
  # Separated values stay untouched (preserving integer type)
  expect_identical(canonical_time(0:30), 0:30)
  expect_identical(
    canonical_time(c(-0.05, 0, 0.02, 12, 12.02)),
    c(-0.05, 0, 0.02, 12, 12.02)
  )
  # Subtraction rounding noise collapses to one value per group in input order
  noisy <- c(
    (8.2 + 24) - 8.2,
    (0.1 + 24) - 0.1,
    (8.2 + 120) - 8.2,
    (0.1 + 120) - 0.1
  )
  expect_identical(canonical_time(noisy), c(24, 24, 120, 120))
  # NA and infinite values alongside floating-point duplicates
  expect_identical(
    canonical_time(c(-Inf, NA_real_, (8.2 + 24) - 8.2, 24, Inf, Inf)),
    c(-Inf, NA_real_, 24, 24, Inf, Inf)
  )
})

test_that("snap_time snaps within time_same while keeping exact matches and distinct samples", {
  # Degenerate inputs
  expect_identical(snap_time(numeric(0), 0.3), numeric(0))
  expect_identical(snap_time(c(0.1 + 0.2, 1), numeric(0)), c(0.1 + 0.2, 1))
  expect_identical(snap_time(c(0.1 + 0.2, 1), c(NA_real_, Inf, -Inf)), c(0.1 + 0.2, 1))
  expect_identical(snap_time(c(NA_real_, NA_real_), 0.3), c(NA_real_, NA_real_))
  expect_identical(snap_time(0.1 + 0.2, 0.3), 0.3)

  # Single boundary rounding match snaps cleanly, preserving NA entries
  expect_identical(
    snap_time(c(NA_real_, 0.1 + 0.2, 1.3), c(0.3, 1.3)),
    c(NA_real_, 0.3, 1.3)
  )
  # Sparse replicates at the same timestamp move together
  expect_identical(
    snap_time(c(0.1 + 0.2, 0.1 + 0.2, 1.3), 0.3),
    c(0.3, 0.3, 1.3)
  )

  # Exact match wins: another sample within tolerance is untouched
  expect_identical(
    snap_time(c(0, 1e-9, 1, 2), 0),
    c(0, 1e-9, 1, 2)
  )
  expect_identical(
    snap_time(c(-1e-9, 0, 1, 2), 0),
    c(-1e-9, 0, 1, 2)
  )

  # Without an exact match, only the unique closest distinct time snaps;
  # distinct samples keep their strict order and are never made equal
  snapped_two <- snap_time(c(0.1 + 0.2, 0.3 + 1e-9, 1.3), 0.3)
  expect_identical(snapped_two, c(0.3, 0.3 + 1e-9, 1.3))
  expect_true(all(diff(snapped_two) > 0))

  # Symmetric tie on opposite sides of target: neither snaps
  expect_identical(
    snap_time(c(-1e-9, 1e-9, 1), 0),
    c(-1e-9, 1e-9, 1)
  )

  # Exact match locks that value so a nearby second target cannot move it
  expect_identical(
    snap_time(0.3, c(0.3, 0.3 + 1e-10)),
    0.3
  )

  # all_x context prevents snapping a subset sample when the full profile has
  # an exact match or a symmetric tie
  expect_identical(
    snap_time(c(1e-9, 1), 0, all_x = c(0, 1e-9, 1)),
    c(1e-9, 1)
  )
  expect_identical(
    snap_time(c(1e-9, 1), 0, all_x = c(-1e-9, 1e-9, 1)),
    c(1e-9, 1)
  )
})

test_that("snap_time snaps independently within each subject when `by` is given", {
  # Degenerate inputs with `by`
  expect_identical(snap_time(numeric(0), 0.3, by = integer(0)), numeric(0))
  expect_identical(
    snap_time(c(0.1 + 0.2, 1), numeric(0), by = c(1L, 2L)),
    c(0.1 + 0.2, 1)
  )
  expect_identical(
    snap_time(c(0.1 + 0.2, 1), c(NA_real_, Inf, -Inf), by = c(1L, 2L)),
    c(0.1 + 0.2, 1)
  )
  expect_identical(
    snap_time(c(NA_real_, NA_real_), 0.3, by = c(1L, 2L)),
    c(NA_real_, NA_real_)
  )
  expect_identical(snap_time(0.1 + 0.2, 0.3, by = 1L), 0.3)
  expect_identical(snap_time(c(0L, 1L, 2L), c(0, 2), by = c(1L, 2L, 3L)), c(0L, 1L, 2L))

  # Different subjects: one subject's exact 0.3 does not block another's 0.1 + 0.2
  expect_identical(
    snap_time(c(0.3, 0.3, 0.1 + 0.2), 0.3, by = c(7L, 8L, 9L)),
    c(0.3, 0.3, 0.3)
  )

  # Within one subject, exact match still wins and a second distinct sample
  # keeps its own time, while a different subject's noisy replicate snaps
  expect_identical(
    snap_time(
      c(0.3, 0.3 + 1e-9, 0.1 + 0.2),
      0.3,
      by = c(1L, 1L, 2L)
    ),
    c(0.3, 0.3 + 1e-9, 0.3)
  )

  # Missing, character "NA", and factor `by` levels stay separate
  expect_identical(
    snap_time(
      c(0.3, 0.1 + 0.2, 0.1 + 0.2),
      0.3,
      by = c("NA", NA_character_, "a")
    ),
    c(0.3, 0.3, 0.3)
  )
  expect_identical(
    snap_time(
      c(0.3, 0.3 + 1e-9, 0.1 + 0.2),
      0.3,
      by = factor(c("a", "a", NA))
    ),
    c(0.3, 0.3 + 1e-9, 0.3)
  )

  # Per-subject all_x context: subject 1's exact match in all_x blocks only
  # subject 1; subject 2 still snaps; subject 3 absent from all_by still snaps
  expect_identical(
    snap_time(
      x = c(1e-9, 1, 1e-9, 1, 1e-9),
      target = 0,
      all_x = c(0, 1e-9, 1, 1e-9, 1),
      by = c(1L, 1L, 2L, 2L, 3L),
      all_by = c(1L, 1L, 1L, 2L, 2L)
    ),
    c(1e-9, 1, 0, 1, 0)
  )

  # Mismatched `by` or `all_by` lengths signal pknca_error_snap_time_by_length
  expect_error(
    snap_time(c(0.1 + 0.2, 1), 0.3, by = 1L),
    class = "pknca_error_snap_time_by_length"
  )
  expect_error(
    snap_time(numeric(0), 0.3, by = 1L),
    class = "pknca_error_snap_time_by_length"
  )
  expect_error(
    snap_time(c(0.1 + 0.2, 1), 0.3, all_x = c(0.3, 1), by = c(1L, 2L)),
    class = "pknca_error_snap_time_by_length"
  )
  expect_error(
    snap_time(
      c(0.1 + 0.2, 1), 0.3,
      all_x = c(0.3, 1),
      by = c(1L, 2L),
      all_by = 1L
    ),
    class = "pknca_error_snap_time_by_length"
  )
})

test_that("governing_dose_indices and governing_route respect time_same rounding", {
  # Dose at start within floating-point noise (0.1 + 0.2 vs 0.3)
  expect_equal(governing_dose_indices(c(0, 0.1 + 0.2), start = 0.3, end = 1), 2L)
  # Tied doses differing only by floating-point noise are both kept
  expect_equal(
    governing_dose_indices(c(0.3, 0.1 + 0.2), start = 0.3, end = 1),
    c(1L, 2L)
  )
  # Dose at end within floating-point noise is not selected as inside [start, end)
  expect_equal(
    governing_dose_indices(24 - 1e-13, start = 0, end = 24),
    integer(0)
  )
  # Second bolus at end within floating-point noise is not counted as held
  expect_equal(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 24 - 1e-13),
      start = 0,
      end = 24
    ),
    "iv_bolus"
  )
  # Single bolus at start + noise is selected over an earlier oral dose
  expect_equal(
    governing_route(
      route = c("extravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(0, 0.1 + 0.2),
      start = 0.3,
      end = 1
    ),
    "iv_bolus"
  )
})

test_that("resolve_interval_governing_doses covers all governing-dose cases consistently", {
  # Degenerate: 0-row intervals and NULL/NA dose
  iv0 <- data.frame(ID = numeric(0), start = numeric(0), end = numeric(0))
  expect_equal(
    PKNCA:::resolve_interval_governing_doses(iv0, o_dose = NULL),
    data.frame(
      has_dose = logical(0),
      time = numeric(0),
      route = character(0),
      route_class = character(0),
      stringsAsFactors = FALSE
    )
  )
  expect_equal(
    PKNCA:::resolve_interval_governing_doses(
      data.frame(start = 0, end = 24),
      o_dose = NA
    ),
    data.frame(
      has_dose = FALSE,
      time = NA_real_,
      route = "extravascular",
      route_class = "extravascular",
      stringsAsFactors = FALSE
    )
  )

  # Single-point dose at start, between doses (prior and fallback), after end
  o_dose_one <- PKNCAdose(
    data.frame(ID = 1, time = 10, dose = 100),
    dose ~ time | ID,
    route = "intravascular",
    duration = 0
  )
  iv_pos <- data.frame(
    ID = 1,
    start = c(10, 14, 0, 0),
    end = c(24, 24, 24, 10)
  )
  res_pos <- PKNCA:::resolve_interval_governing_doses(
    intervals = iv_pos,
    o_dose = o_dose_one
  )
  expect_equal(res_pos$has_dose, c(TRUE, TRUE, TRUE, TRUE))
  expect_equal(res_pos$time, c(10, 10, NA_real_, NA_real_))
  expect_equal(
    res_pos$route_class,
    c("iv_bolus", "iv_bolus", "iv_bolus", "extravascular")
  )
  expect_equal(
    res_pos$route,
    c("intravascular", "intravascular", "intravascular", "extravascular")
  )

  # Tied mixed-route doses (within time_same) warn
  o_dose_tie <- PKNCAdose(
    data.frame(
      ID = c(1, 1),
      time = c(0.3, 0.1 + 0.2),
      dose = c(50, 50),
      route = c("intravascular", "extravascular"),
      dur = c(0, 0)
    ),
    dose ~ time | ID,
    route = "route",
    duration = "dur"
  )
  iv_tie <- data.frame(ID = 1, start = 0.3, end = 24)
  expect_warning(
    res_tie <- PKNCA:::resolve_interval_governing_doses(
      intervals = iv_tie,
      o_dose = o_dose_tie
    ),
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_equal(res_tie$route_class, "iv_infusion")

  # All-NA dose time in a timed PKNCAdose yields no governing dose
  o_dose_na_t <- PKNCAdose(
    data.frame(ID = 1, time = NA_real_, dose = 100),
    dose ~ time | ID,
    route = "intravascular",
    duration = 0
  )
  res_na_t <- PKNCA:::resolve_interval_governing_doses(
    intervals = iv_tie,
    o_dose = o_dose_na_t
  )
  expect_equal(res_na_t$has_dose, FALSE)
  expect_equal(res_na_t$time, NA_real_)
  expect_equal(res_na_t$route_class, "extravascular")

  # Mixed batch exercising both the exact one-dose-at-start fast path and
  # fallback rows (mid-interval second bolus, near-start noise, unmatched ID)
  o_dose_batch <- PKNCAdose(
    data.frame(
      ID = c(1, 1, 2, 2, 3, 4, 4),
      time = c(0, 24, 0, 24, 0, 0, 0.1 + 0.2),
      dose = 100,
      route = c(
        "intravascular", "extravascular",
        "intravascular", "intravascular",
        "intravascular",
        "extravascular", "intravascular"
      ),
      dur = c(0, 0, 2, 0, 0, 0, 0)
    ),
    dose ~ time | ID,
    route = "route",
    duration = "dur"
  )
  iv_batch <- data.frame(
    ID = c(1, 1, 2, 2, 3, 4, 5),
    start = c(0, 24, 0, 0, 0, 0.3, 0),
    end = c(24, 48, 24, Inf, Inf, 1, 24)
  )
  res_batch <- PKNCA:::resolve_interval_governing_doses(
    intervals = iv_batch,
    o_dose = o_dose_batch
  )
  expect_equal(res_batch$has_dose, c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE))
  expect_equal(res_batch$time, c(0, 24, 0, 0, 0, 0.1 + 0.2, NA_real_))
  expect_equal(
    res_batch$route_class,
    c(
      "iv_bolus", "extravascular", "iv_infusion",
      "iv_infusion", "iv_bolus", "iv_bolus", "extravascular"
    )
  )

  # Coarser intervals than dose groups (non-unique key in match_governing_groups)
  # including an unmatched treatment group
  o_dose_coarse <- PKNCAdose(
    data.frame(
      Trt = c("A", "A", "B", "B"),
      ID = 1:4,
      time = 0,
      dose = 100,
      route = c("intravascular", "intravascular", "intravascular", "extravascular"),
      dur = c(0, 0, 0, 0)
    ),
    dose ~ time | Trt + ID,
    route = "route",
    duration = "dur"
  )
  iv_coarse <- data.frame(
    Trt = c("A", "B", "C"),
    start = 0,
    end = 24
  )
  res_coarse <- PKNCA:::resolve_interval_governing_doses(
    intervals = iv_coarse,
    o_dose = o_dose_coarse
  )
  expect_equal(res_coarse$has_dose, c(TRUE, TRUE, FALSE))
  expect_equal(res_coarse$time, c(0, 0, NA_real_))
  expect_equal(res_coarse$route_class, c("iv_bolus", NA_character_, "extravascular"))
})

test_that("time_in_times matches within floating-point tolerance and handles degenerate inputs", {
  t_noisy <- 0.1 + 0.2
  expect_identical(time_in_times(numeric(0), 0.3), logical(0))
  expect_identical(time_in_times(0.3, numeric(0)), FALSE)
  expect_identical(time_in_times(c(0.3, 0.4), numeric(0)), c(FALSE, FALSE))
  expect_identical(time_in_times(0.3, c(0, t_noisy)), TRUE)
  expect_identical(time_in_times(t_noisy, c(0, 0.3)), TRUE)
  expect_identical(time_in_times(0.4, c(0, 0.3)), FALSE)
  expect_identical(time_in_times(NA_real_, c(0, 0.3, NA_real_)), FALSE)
  expect_identical(time_in_times(Inf, c(0, 0.3)), FALSE)
  expect_identical(time_in_times(Inf, c(0, Inf)), TRUE)
  expect_identical(
    time_in_times(c(0, 0.3, 0.4, NA_real_, Inf), c(t_noisy, NA_real_)),
    c(FALSE, TRUE, FALSE, FALSE, FALSE)
  )
})

test_that("snap_time skips snapping a time that would cross a locked target and invert order", {
  # 1 + 1e-14 is locked as an exact target match; snapping 1 + 2e-14 to 1
  # would cross 1 + 1e-14 and invert their order, so both values stay unchanged.
  x_close <- c(1 + 1e-14, 1 + 2e-14)
  expect_identical(
    PKNCA:::snap_time(x_close, target = c(1 + 1e-14, 1)),
    x_close
  )
})

test_that("governing_route handles a non-finite governing dose time with a later dose in the interval", {
  expect_identical(
    governing_route(
      route = c("intravascular", "intravascular"),
      duration = c(0, 0),
      time.dose = c(-Inf, 12),
      start = 0,
      end = 24
    ),
    "iv_infusion"
  )
})

test_that("user-set single.dose.aucs applies under default builder method", {
  local_pknca_options(.default = TRUE)

  i12 <- data.frame(start = 0, end = 12, auclast = TRUE, cmax = TRUE)
  i6 <- data.frame(start = 0, end = 6, cmax = TRUE)
  i4 <- data.frame(start = 0, end = 4, tmax = TRUE)
  i12_exp <- check.interval.specification(i12)
  i12_shift <- check.interval.specification(
    data.frame(start = 5, end = 17, auclast = TRUE, cmax = TRUE)
  )
  i6_exp <- check.interval.specification(i6)
  i4_exp <- check.interval.specification(i4)
  default_tbl <- PKNCA_options_defaults("single.dose.aucs")

  # Default is unchanged when single.dose.aucs is not set
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0),
    pknca_interval_table(0, Inf, dosing = "single")
  )

  # 1) Given as the argument (both custom and default value, shifted to dose)
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, single.dose.aucs = i12),
    i12_exp
  )
  expect_false(
    "impute" %in% names(
      choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0, single.dose.aucs = i12)
    )
  )
  expect_equal(
    choose.auc.intervals(c(5, 6, 8, 12, 29), 5, single.dose.aucs = i12),
    i12_shift
  )
  expect_equal(
    choose.auc.intervals(
      c(0, 1, 2, 4, 8, 24), 0,
      single.dose.aucs = default_tbl
    ),
    default_tbl
  )

  # 2) Given in options list (both custom and default value)
  expect_equal(
    choose.auc.intervals(
      c(0, 1, 2, 4, 8, 24), 0,
      options = list(single.dose.aucs = i12)
    ),
    i12_exp
  )
  expect_equal(
    choose.auc.intervals(
      c(0, 1, 2, 4, 8, 24), 0,
      options = list(single.dose.aucs = default_tbl)
    ),
    default_tbl
  )

  # 3) Set globally via PKNCA.options() to a non-default value
  PKNCA.options(single.dose.aucs = i12)
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0),
    i12_exp
  )
  expect_equal(
    choose.auc.intervals(c(5, 6, 8, 12, 29), 5),
    i12_shift
  )

  # Precedence: argument > options > global PKNCA.options()
  expect_equal(
    choose.auc.intervals(
      c(0, 1, 2, 4, 8, 24), 0,
      options = list(single.dose.aucs = i6)
    ),
    i6_exp
  )
  expect_equal(
    choose.auc.intervals(
      c(0, 1, 2, 4, 8, 24), 0,
      single.dose.aucs = i4,
      options = list(single.dose.aucs = i6)
    ),
    i4_exp
  )

  # All routes and sparse data alike: user's single.dose.aucs wins
  for (rt in pknca_routes()) {
    res_rt <- choose.auc.intervals(
      c(0.25, 1, 2, 4, 8, 24), 0,
      route = rt
    )
    expect_equal(res_rt, i12_exp)
    expect_false("impute" %in% names(res_rt))
  }
  res_sparse <- choose.auc.intervals(
    c(0.25, 1, 2, 4, 8, 24), 0,
    route = "iv_bolus",
    sparse = TRUE
  )
  expect_equal(res_sparse, i12_exp)

  # Multiple dosing ignores single.dose.aucs and keeps builder intervals
  res_md <- choose.auc.intervals(
    c(0, 1, 8, 24, 25, 32, 48),
    c(0, 24)
  )
  expect_equal(res_md$start, c(0, 24))
  expect_equal(res_md$end, c(24, 48))
  expect_equal(res_md$aucint.inf.obs, c(TRUE, TRUE))
  expect_equal(res_md$impute, c("start_predose_conc0", "start_predose"))

  # Degenerate inputs with user-set single.dose.aucs
  expect_warning(
    res_no_dose <- choose.auc.intervals(c(0, 1, 2), numeric(0)),
    class = "pknca_warning_no_dose_times_for_group"
  )
  expect_equal(nrow(res_no_dose), 0L)
  expect_equal(nrow(choose.auc.intervals(0, 0)), 0L)
  expect_equal(choose.auc.intervals(1, 0), i12_exp)
  expect_error(
    choose.auc.intervals(c(0, NA_real_), 0),
    class = "pknca_error_timeconc_na"
  )
  expect_error(
    choose.auc.intervals(c(0, 1), NA_real_),
    class = "pknca_error_timedosing_na"
  )

  # Setting global PKNCA.options() to the exact default cannot be told apart
  # from not setting it, so the builder applies
  PKNCA.options(single.dose.aucs = default_tbl)
  expect_equal(
    choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0),
    pknca_interval_table(0, Inf, dosing = "single")
  )
})

test_that("choose.auc.intervals errors when builder-only args are given with legacy", {
  local_pknca_options(.default = TRUE)
  legacy <- list(auto.interval.method = "legacy")
  tc <- c(0, 1, 2, 4, 8, 24)

  expect_error(
    choose.auc.intervals(tc, 0, route = "iv_bolus", options = legacy),
    regexp = "Argument `route` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(tc, 0, route = "extravascular", options = legacy),
    regexp = "Argument `route` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(tc, 0, impute = "start_conc0", options = legacy),
    regexp = "Argument `impute` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(tc, 0, impute = NA_character_, options = legacy),
    regexp = "Argument `impute` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(tc, 0, duration.dosing = 1, options = legacy),
    regexp = "Argument `duration.dosing` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(tc, 0, route.dosing = "intravascular", options = legacy),
    regexp = "Argument `route.dosing` cannot be used.*\"legacy\"",
    class = "pknca_error_legacy_interval_args"
  )
  expect_error(
    choose.auc.intervals(
      tc, 0,
      route = "iv_bolus",
      impute = "start_conc0",
      duration.dosing = 0,
      route.dosing = "intravascular",
      options = legacy
    ),
    regexp = "Arguments `route`, `impute`, `duration.dosing`, `route.dosing`",
    class = "pknca_error_legacy_interval_args"
  )

  # Also errors when auto.interval.method = "legacy" is set globally
  PKNCA.options(auto.interval.method = "legacy")
  expect_error(
    choose.auc.intervals(tc, 0, route = "iv_bolus"),
    class = "pknca_error_legacy_interval_args"
  )

  # sparse is used by regimen-change handling and remains accepted under legacy
  expect_equal(
    choose.auc.intervals(tc, 0, sparse = TRUE),
    PKNCA_options_defaults("single.dose.aucs")
  )
})

test_that("CDISC export resolves ungrouped IV infusion doses across multiple subjects", {
  # Ungrouped IV infusion (duration = 4) paired with two subjects: subject 1
  # ends at t = 4 (continuous infusion), subject 2 ends at t = 8 (infusion).
  d_conc <- data.frame(
    Subject = rep(1:2, each = 4L),
    time = c(0, 1, 2, 4, 0, 1, 2, 8),
    conc = c(0, 10, 20, 30, 0, 10, 20, 5)
  )
  d_dose <- data.frame(
    time = 0, dose = 100, route = "intravascular", dur = 4
  )
  o_res <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time, route = "route", duration = "dur"),
    intervals = data.frame(start = 0, end = 8, cl.last = TRUE),
    options = list(auc.method = "linear")
  ))
  d_cdisc <- as.data.frame(o_res, out_format = "cdisc")
  cl_rows <- d_cdisc[d_cdisc$pknca_parameter == "cl.last", , drop = FALSE]
  expect_identical(cl_rows$Subject, c(1L, 2L))
  expect_identical(cl_rows$PPTESTCD, c("CLLST", "CLLST"))
  expect_identical(
    cl_rows$PPTEST,
    c("CL (based on AUClast)", "CL (based on AUClast)")
  )
  expect_equal(cl_rows$PPORRES, c(100 / 70, 100 / 95), tolerance = 1e-12)
  expect_identical(cl_rows$PPSTINT, c("PT0H", "PT0H"))
  expect_identical(cl_rows$PPENINT, c("PT8H", "PT8H"))
  expect_identical(
    cl_rows$PPTPTREF,
    c("LAST DOSE PRIOR TO INTERVAL", "LAST DOSE PRIOR TO INTERVAL")
  )

  gov <- PKNCA:::resolve_interval_governing_doses(
    intervals = data.frame(Subject = 1:2, start = 0, end = 8),
    o_dose = as_PKNCAdose(o_res),
    o_conc = as_PKNCAconc(o_res),
    has_dose_time = TRUE
  )
  expect_identical(gov$route_class, c("iv_continuous_infusion", "iv_infusion"))
})

test_that("CDISC export defaults to extravascular when route column is absent from PKNCAdose", {
  d_conc <- data.frame(Subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  d_dose <- data.frame(Subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  o_dose <- dplyr::mutate(
    PKNCAdose(d_dose, dose ~ time | Subject),
    route = NULL
  )
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 2, cl.last = TRUE)
  )
  o_res <- PKNCAresults(
    result = data.frame(
      Subject = 1, start = 0, end = 2, PPTESTCD = "cl.last", PPORRES = 10
    ),
    data = o_data
  )
  d_cdisc <- as.data.frame(o_res, out_format = "cdisc")
  expect_identical(d_cdisc$PPTESTCD, "CLFLST")
  expect_identical(d_cdisc$PPTEST, "CL by F (based on AUClast)")
  expect_equal(d_cdisc$PPORRES, 10)
  expect_identical(d_cdisc$PPSTINT, "PT0H")
  expect_identical(d_cdisc$PPENINT, "PT2H")
  expect_identical(d_cdisc$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
})

# Counter and spy helper for check.interval.specification() in interval selection
pknca_test_choose_check_calls <- new.env(parent = emptyenv())
pknca_test_choose_check_orig <- check.interval.specification
pknca_test_choose_check_counting <- function(x, impute = NA_character_) {
  pknca_test_choose_check_calls$n <- pknca_test_choose_check_calls$n + 1L
  pknca_test_choose_check_orig(x = x, impute = impute)
}

test_that("legacy_interval_table reuses cached template and validates bounds", {
  local_interval_cols()
  PKNCA:::interval_cols_clear_caches()

  pknca_test_choose_check_calls$n <- 0L
  testthat::local_mocked_bindings(
    check.interval.specification = pknca_test_choose_check_counting,
    .package = "PKNCA"
  )

  t1 <- PKNCA:::legacy_interval_table(0, 24)
  t2 <- PKNCA:::legacy_interval_table(c(0, 24), c(24, 48))
  expect_identical(pknca_test_choose_check_calls$n, 1L)
  expect_identical(
    t1,
    pknca_test_choose_check_orig(
      data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE, tmax = TRUE)
    )
  )
  expect_identical(
    t2,
    pknca_test_choose_check_orig(
      data.frame(
        start = c(0, 24),
        end = c(24, 48),
        auclast = TRUE,
        cmax = TRUE,
        tmax = TRUE
      )
    )
  )

  # Degenerate and invalid bounds signal the same classed errors
  expect_error(
    PKNCA:::legacy_interval_table(numeric(0), numeric(0)),
    class = "pknca_error_interval_no_rows"
  )
  expect_error(
    PKNCA:::legacy_interval_table(NA_real_, 24),
    class = "pknca_error_interval_na_start"
  )
  expect_error(
    PKNCA:::legacy_interval_table("0", 24),
    class = "pknca_error_interval_start_end_not_numeric"
  )
  expect_error(
    PKNCA:::legacy_interval_table(24, 12),
    class = "pknca_error_interval_end_not_after_start"
  )

  # Adding a parameter rebuilds the cached legacy template once
  add.interval.col(
    name = "pknca_test_legacy_tmpl_param",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test col",
    desc = "Test col"
  )
  t3 <- PKNCA:::legacy_interval_table(0, 24)
  expect_identical(pknca_test_choose_check_calls$n, 2L)
  expect_true("pknca_test_legacy_tmpl_param" %in% names(t3))
  expect_identical(t3$pknca_test_legacy_tmpl_param, FALSE)
})

test_that("PKNCAdata avoids per-subject check.interval.specification for legacy and user single.dose.aucs", {
  local_interval_cols()
  local_pknca_options(.default = TRUE)
  PKNCA:::interval_cols_clear_caches()

  d_conc_1 <- data.frame(
    subject = rep(1:5, each = 5L),
    time = rep(c(0, 1, 2, 6, 12), 5L),
    conc = rep(c(0, 10, 8, 4, 1), 5L)
  )
  d_dose_1 <- data.frame(subject = 1:5, time = c(0, 2, 4, 0, 1), dose = 100)
  o_conc_1 <- PKNCAconc(d_conc_1, conc ~ time | subject)
  o_dose_1 <- PKNCAdose(d_dose_1, dose ~ time | subject)

  d_conc_3 <- data.frame(
    subject = rep(1:5, each = 10L),
    time = rep(c(0, 1, 8, 24, 25, 32, 48, 49, 56, 72), 5L),
    conc = rep(c(0, 10, 4, 1, 11, 5, 1.2, 12, 6, 1.3), 5L)
  )
  d_dose_3 <- expand.grid(subject = 1:5, time = c(0, 24, 48), dose = 100)
  o_conc_3 <- PKNCAconc(d_conc_3, conc ~ time | subject)
  o_dose_3 <- PKNCAdose(d_dose_3, dose ~ time | subject)

  custom_sd <- data.frame(start = 0, end = c(6, 12), cmax = c(TRUE, FALSE), auclast = c(FALSE, TRUE))

  # Warm up registry caches before counting
  invisible(PKNCA:::default_single_dose_aucs())
  invisible(PKNCA:::legacy_interval_template())

  pknca_test_choose_check_calls$n <- 0L
  testthat::local_mocked_bindings(
    check.interval.specification = pknca_test_choose_check_counting,
    .package = "PKNCA"
  )

  # Legacy 1-dose: no per-subject check.interval.specification calls
  o_leg1 <- PKNCAdata(
    o_conc_1, o_dose_1,
    options = list(auto.interval.method = "legacy")
  )
  expect_identical(pknca_test_choose_check_calls$n, 0L)
  expect_equal(o_leg1$intervals$start, rep(d_dose_1$time, each = 2L))
  expect_equal(o_leg1$intervals$end, rep(d_dose_1$time, each = 2L) + c(24, Inf))
  # Stored global default was not mutated by shifting
  expect_equal(PKNCA.options("single.dose.aucs")$start, c(0, 0))

  # Legacy 3-dose: no per-subject check.interval.specification calls
  o_leg3 <- PKNCAdata(
    o_conc_3, o_dose_3,
    options = list(auto.interval.method = "legacy")
  )
  expect_identical(pknca_test_choose_check_calls$n, 0L)
  expect_equal(nrow(o_leg3$intervals), 15L)

  # Builder 3-dose: no per-subject check.interval.specification calls
  o_bld3 <- PKNCAdata(o_conc_3, o_dose_3)
  expect_identical(pknca_test_choose_check_calls$n, 0L)
  expect_equal(nrow(o_bld3$intervals), 15L)

  # User single.dose.aucs via PKNCAdata(options = ): validated once, not per subject
  o_opt_sd <- PKNCAdata(
    o_conc_1, o_dose_1,
    options = list(single.dose.aucs = custom_sd)
  )
  expect_identical(pknca_test_choose_check_calls$n, 1L)
  expect_equal(o_opt_sd$intervals$start, rep(d_dose_1$time, each = 2L))
  expect_equal(o_opt_sd$intervals$end, rep(d_dose_1$time, each = 2L) + c(6, 12))

  # User single.dose.aucs via global PKNCA.options(): 0 per-subject calls
  PKNCA.options(single.dose.aucs = custom_sd)
  pknca_test_choose_check_calls$n <- 0L
  o_glob_sd <- PKNCAdata(o_conc_1, o_dose_1)
  expect_identical(pknca_test_choose_check_calls$n, 0L)
  expect_identical(o_glob_sd$intervals, o_opt_sd$intervals)

  # After add.interval.col(), stale global single.dose.aucs is normalized once
  add.interval.col(
    name = "pknca_test_stale_sd_param",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test col",
    desc = "Test col"
  )
  pknca_test_choose_check_calls$n <- 0L
  o_stale <- PKNCAdata(o_conc_1, o_dose_1)
  expect_identical(pknca_test_choose_check_calls$n, 2L)
  expect_true("pknca_test_stale_sd_param" %in% names(o_stale$intervals))
  expect_identical(o_stale$intervals$pknca_test_stale_sd_param, rep(FALSE, 10L))
})
