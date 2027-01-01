# The requirements for superposition are defined below to enable
# test-driven development.

#' Dosing must be single dose
#' * A single dose within the time period
#'   * Time period may be a subset of the data from a multi-dose study
#' * Concentrations must be BLQ at the beginning of the interval
#'   * User can over-ride the requirement of BLQ at the beginning of the interval
#' * Half-life
#'   * If the number of dosing intervals times the duration of the dosing interval is less than the observed data, half-life is not required.  (This will likely be rare.)
#'   * Half-life can be specified on input.
#'   * Half-life can be sufficiently determined from the data given (see the half-life cleaning functions for the definition of "sufficient")
#'   * Mixing methods of half-life determination are supported.
#' * Extrapolation can occur via either Clast,obs or Clast,pred.
#'   * If using Clast,pred, it must be given if the half-life is given.
#' * Dosing interval can be specified as either a simple number for dosing interval (tau) or multiple doses within the interval
#'   * Example: Daily dosing would be: 24
#'   * Example: Breakfast/dinner dosing would be: c(10, 24)
#' * How many times to repeat the dosing interval can either be given as a number of taus to repeat or "steady-state"
#'   * If steady-state, then a relative tolerance will be provided to confirm that no concentration changes by a greater ratio from the previous to the current dose.
#' * Doses amount may be provided
#'   * If doses are not given, they are assumed to be the same as the input dose.
#'   * If doses are given, linear dose-proportionality will be assumed.
#'   * Dose amount can be given either as a scalar which will apply to all intervals or a vector which will apply to each interval.
#'     * If dose amount is given as a vector, it must be the same length as the number of intervals input.
#' * User can specify either integration as either linear or linear-up/log-down
#' * Time points in the output are automatically selected as all observed points modulo the dosing interval.
#'   * More time points can be added by user specification, but points cannot be removed.  (Note that this will ensure the highest possible Cmax in the output data.)
#' * The functions work with either individual or grouped data.

test_that("superposition inputs", {
  # FIXME: Enforce single dose

  # Enforce BLQ checking for the first data point
  expect_error(superposition(conc=c(1, 2), time=c(0, 1), tau=24),
               regexp="The first concentration must be 0")
  expect_error(superposition(conc=c(NA, 2), time=c(0, 1), tau=24),
               regexp="The first concentration must be 0")

  # dose.input must be scalar
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=c(0, 1)),
    regexp="Assertion on 'dose.input' failed: Must have length 1."
  )
  # Ensure that dose.input must be a number
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=NA),
    regexp = "Assertion on 'dose.input' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=factor("1")),
    regexp="Assertion on 'dose.input' failed: Must be of type 'numeric' (or 'NULL'), not 'factor'.",
    fixed = TRUE
  )
  # dose.input must be > 0
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=-1),
    regexp="Assertion on 'dose.input' failed: Element 1 is not > 0"
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=0),
    regexp="Assertion on 'dose.input' failed: Element 1 is not > 0"
  )

  # tau must be scalar
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=c(0, 1)),
    regexp="Assertion on 'tau' failed: Must have length 1, but has length 2."
  )
  # Ensure that tau must be a number
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=NA),
    regexp="Assertion on 'tau' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=factor("1")),
    regexp="Assertion on 'tau' failed: Must be of type 'numeric', not 'factor'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau="1"),
    regexp="Assertion on 'tau' failed: Must be of type 'numeric', not 'character'."
  )
  # tau must be > 0
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=-1),
    regexp="Assertion on 'tau' failed: Element 1 is not > 0"
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=0),
    regexp="Assertion on 'tau' failed: Element 1 is not > 0"
  )

  # >= 1 dose time
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=numeric()),
    regexp="Assertion on 'dose.times' failed: Must have length >= 1, but has length 0."
  )
  # Dose times must be a number
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times="1"),
    regexp = "Assertion on 'dose.times' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=factor("1")),
    regexp="Assertion on 'dose.times' failed: Must be of type 'numeric', not 'factor'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=NA),
    regexp = "Assertion on 'dose.times' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  # Dose times nonnegative
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=c(-1, 0)),
    regexp="Assertion on 'dose.times' failed: Element 1 is not >= 0."
  )
  # Dose times <= tau
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=c(0, 25)),
    regexp = "Assertion on 'dose.times' failed: Element 2 is not < 24"
  )

  # dose.amount without dose.input
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, dose.times=0, dose.amount=1),
    regexp="must give dose.input to give dose.amount"
  )
  # dose.amount same length as dose.times
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), dose.input=1,
                             tau=24, dose.times=0, dose.amount=c(1, 2)),
               regexp="dose.amount must either be a scalar or match the length of dose.times")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), dose.input=1,
                             tau=24, dose.times=c(0, 1), dose.amount=c(1, 2, 3)),
               regexp="dose.amount must either be a scalar or match the length of dose.times")
  # dose.amount numeric
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount="1"),
    regexp = "Assertion on 'dose.amount' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount=factor("1")),
    regexp = "Assertion on 'dose.amount' failed: Must be of type 'numeric', not 'factor'."
  )
  # dose.amount finite/NA
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount=NA_real_),
    regexp = "Assertion on 'dose.amount' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount=Inf),
    regexp = "Assertion on 'dose.amount' failed: Must be finite."
  )
  # dose.amount non-negative
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount=-1),
    regexp = "Assertion on 'dose.amount' failed: Element 1 is not > 0"
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), dose.input=1, tau=24, dose.times=0, dose.amount=0),
    regexp="Assertion on 'dose.amount' failed: Element 1 is not > 0"
  )

  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=c(1, 2)),
    regexp="Assertion on 'n.tau' failed: Must have length 1."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau="1"),
    regexp = "Assertion on 'n.tau' failed: Must be of type 'number', not 'character'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=NA),
    regexp="Assertion on 'n.tau' failed: May not be NA."
  )
  # n.tau >= 1
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=0),
    regexp="Assertion on 'n.tau' failed: Element 1 is not >= 1."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=-Inf),
    regexp = "Assertion on 'n.tau' failed: Element 1 is not >= 1."
  )
  # n.tau integer
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=1.1),
    regexp = "Assertion on 'n.tau' failed: Must be of type 'integerish', but element 1 is not close to an integer."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=1.0000001),
    regexp = "Assertion on 'n.tau' failed: Must be of type 'integerish', but element 1 is not close to an integer."
  )

  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, n.tau=Inf, lambda.z=c(1, 2)),
    regexp="Assertion on 'lambda.z' failed: Must have length 1, but has length 2."
  )

  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, lambda.z="1"),
    regexp="Assertion on 'lambda.z' failed: Must be of type 'numeric', not 'character'."
  )

  expect_equal(
    superposition(
      conc=c(4, 2, 1, 0.5),
      time=0:3,
      tau=24,
      n.tau=Inf,
      check.blq=FALSE
    ),
    superposition(
      conc=c(4, 2, 1, 0.5),
      time=0:3,
      tau=24,
      clast.pred=TRUE,
      n.tau=Inf,
      check.blq=FALSE
    ),
    info="clast.pred may be provided as 'TRUE'"
  )

  expect_equal(
    superposition(
      conc=c(4, 2, 1, 0.5),
      time=0:3,
      tau=24,
      clast.pred=NA,
      n.tau=Inf,
      check.blq=FALSE
    ),
    superposition(
      conc=c(4, 2, 1, 0.5),
      time=0:3,
      tau=24,
      clast.pred=FALSE,
      n.tau=Inf,
      check.blq=FALSE
    ),
    info="clast.pred NA is the same as FALSE"
  )

  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, clast.pred=c(1, 2)),
    regexp = "Assertion on 'clast.pred' failed: One of the following must apply:.*Must have length 1"
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, clast.pred=-1),
    regexp = "Assertion on 'clast.pred' failed: One of the following must apply:.*Element 1 is not >= 0"
  )

  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, clast.pred="1"),
    regexp="Must be of type"
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, clast.pred=factor("1")),
    regexp="Must be of type"
  )

  # tlast given and not a scalar
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, tlast=c(1, 2)),
    regexp="Assertion on 'tlast' failed: Must have length 1."
  )
  # tlast given and not a number
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, tlast="1"),
    regexp="Assertion on 'tlast' failed: Must be of type 'number', not 'character'."
  )
  expect_error(
    superposition(conc=c(0, 2), time=c(0, 1), tau=24, tlast=NA),
    regexp="Assertion on 'tlast' failed: May not be NA."
  )
  # TODO: test mixing clast.pred and lambda.z

  # additional.times NA
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=NA),
               regexp="No additional.times may be NA \\(to not include any additional.times, enter c\\(\\) as the function argument\\)")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=c(2, NA)),
               regexp="No additional.times may be NA \\(to not include any additional.times, enter c\\(\\) as the function argument\\)")

  # additional.times nonnumeric
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times="1"),
               regexp="Must be of type 'numeric'")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=factor("1")),
               regexp="Must be of type 'numeric'")
  # additional times < 0
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=-1),
               regexp="Element 1 is not >= 0")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=c(-1, 0)),
               regexp="Element 1 is not >= 0")
  # Additional times > tau
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=25),
               regexp="Element 1 is not <= 24")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             additional.times=c(0, 25)),
               regexp="Element 2 is not <= 24")
  
  # steady.state.tol has no effect and is deprecated as of 1.0.0
  lifecycle::expect_deprecated(
    v_tol <-
      superposition(
        conc = c(0, 2, 1), time = 0:2, tau = 24,
        lambda.z = 0.1, clast.pred = 1, tlast = 2, steady.state.tol = 0.1
      ),
    regexp = "deprecated as of PKNCA 1\\.0\\.0"
  )
  expect_equal(
    v_tol,
    superposition(conc = c(0, 2, 1), time = 0:2, tau = 24, lambda.z = 0.1, clast.pred = 1, tlast = 2)
  )

  # Combinations of lambda.z, clast.pred, tlast
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             clast.pred=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             lambda.z=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             tlast=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             clast.pred=1, lambda.z=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             clast.pred=1, tlast=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             lambda.z=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             lambda.z=1, tlast=1),
               regexp="Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast")

})

test_that("superposition math", {
  # Superposition without half-life needed and no
  # interpolation/extrapolation
  c1 <- c(0, 1, 2, 3, 2, 1, 0.5)
  t1 <- 0:6
  expect_equal(superposition(conc=c1, time=t1, tau=3, n.tau=2),
               data.frame(conc=c(3, 3, 3, 3.5),
                          time=0:3))
  # With half-life extrapolation
  v1 <- superposition(conc=c1, time=t1, tau=3, n.tau=3)
  expect_equal(v1,
               data.frame(conc=c(3.5, 3.25, 3.125, 3.5625),
                          time=0:3))
  # To steady-state
  v2 <- superposition(conc=c1, time=t1, tau=3, n.tau=Inf)
  expect_equal(v2,
               data.frame(conc=c(3.571, 3.286, 3.143, 3.571),
                          time=0:3),
               tolerance=0.001)

  # all zeros input gives all zeros output
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=24),
               data.frame(conc=0, time=c(0:5, 24)))

  # Times for output are a collation of 0, tau, dose.times, and
  # additional.times with time included and shifted for all the
  # dose.times.
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=24,
                             additional.times=2.5),
               data.frame(conc=0, time=c(0, 1, 2, 2.5, 3, 4, 5, 24)))
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=25,
                             additional.times=2.5),
               data.frame(conc=0, time=c(0, 1, 2, 2.5, 3, 4, 5, 25)))
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=24,
                             additional.times=c(2.5, 3.5)),
               data.frame(conc=0, time=c(0, 1, 2, 2.5, 3, 3.5, 4, 5, 24)))
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=24, dose.times=c(0, 1),
                             additional.times=c(2.5, 3.5)),
               data.frame(conc=0, time=c(0, 1, 2, 2.5, 3, 3.5, 4, 5, 6, 24)))
  expect_equal(superposition(conc=rep(0, 6), time=0:5, tau=24,
                             dose.times=c(0, 0.5),
                             additional.times=c(2.5, 3.5)),
               data.frame(conc=0,
                          time=c(0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5,
                            5, 5.5, 24)))

  # Dose scaling
  v1 <-
    superposition(
      conc=c1, time=t1, dose.input=1, tau=24,
      dose.times=c(0, 0.5),
      dose.amount=1,
      additional.times=c(2.5, 3.5)
    )
  v1_trough <- 0.5 * 2^(-18) + 0.5 * 2^(-17.5)
  expect_equal(
    v1,
    data.frame(
      conc=c(
        v1_trough,
        0.5,
        1.5,
        2.5,
        3.5,
        4.5,
        5.5,
        5.44949,
        4.44949,
        3.414214,
        2.414214,
        1.707107,
        1.207107,
        0.8535534,
        v1_trough
      ),
      time=c(0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 24)
    ),
    tolerance=1e-5,
    info="Dose scaling with matching input and output doses"
  )
  # Check the small troughs separately so replacing them with zero fails.
  expect_equal(
    v1$conc[c(1, 15)],
    rep(v1_trough, 2),
    tolerance=1e-6,
    info="Dose scaling troughs with matching input and output doses"
  )

  v2 <-
    superposition(
      conc=c1, time=t1, dose.input=1, tau=24,
      dose.times=c(0, 0.5),
      dose.amount=c(0.5, 5),
      additional.times=c(2.5, 3.5)
    )
  v2_trough <- 0.5 * (0.5 * 2^(-18)) + 5 * (0.5 * 2^(-17.5))
  expect_equal(
    v2,
    data.frame(
      conc=c(
        v2_trough,
        0.2500102,
        3.000007,
        5.750005,
        8.500004,
        11.25000,
        14.00000,
        16.22475,
        13.24745,
        10.70711,
        7.571068,
        5.353554,
        3.785534,
        2.676777,
        v2_trough
      ),
      time=c(0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 24)
    ),
    tolerance=1e-5,
    info="Dose scaling with different input and output doses"
  )
  expect_equal(
    v2$conc[c(1, 15)],
    rep(v2_trough, 2),
    tolerance=1e-6,
    info="Dose scaling troughs with different input and output doses"
  )

  expect_warning(v3 <- superposition(conc=c(0, 2, 3, 5, 6, 3, 1, 0),
                                     time=c(0, 0.5, 1, 1.5, 2, 8, 12, 24),
                                     tau=24),
                 regexp="Too few points for half-life calculation \\(min.hl.points=3 with only 2 points\\)")
  expect_equal(v3,
               data.frame(conc=NA, time=c(0, 0.5, 1, 1.5, 2, 8, 12, 24)),
               info="Uncalculable lambda.z with extrapolation to steady-state gives NA conc")

  v4 <-
    superposition(
      conc=c(0, 2, 3, 5, 6, 3, 1, 0),
      time=c(0, 0.5, 1, 1.5, 2, 8, 12, 24),
      tau=24,
      lambda.z=1, clast.pred=1, tlast=12
    )
  v4_trough <- exp(-12)
  expect_equal(
    v4,
    data.frame(
      conc=c(v4_trough, 2.000004, 3.000002, 5.000001, 6.000001, 3, 1, v4_trough),
      time=c(0, 0.5, 1, 1.5, 2, 8, 12, 24)
    ),
    tolerance=1e-5,
    info="Uncalculable lambda.z with extrapolation to steady-state with lambda.z given, gives conc values"
  )
  expect_equal(
    v4$conc[c(1, 8)],
    rep(v4_trough, 2),
    tolerance=1e-6,
    info="Troughs with lambda.z given are verified directly"
  )
})

# A profile with a dip before tmax (t=3) and a perfectly log-linear terminal
# phase (4, 2, 1 at t=4, 5, 6 so lambda.z=log(2)), then a BLQ at t=7.  The dip
# separates "lin up/log down" (log through any decrease) from "lin-log" (linear
# before tmax), and the trailing BLQ separates AUCall from AUClast.
d_method_conc <- c(0, 4, 2, 8, 4, 2, 1, 0)
d_method_time <- 0:7

test_that("superposition interpolates with the requested method (#247)", {
  # tau=4 with n.tau=2 makes each output concentration the sum of an
  # interpolation in each of the two dosing intervals: conc(t) = f(t) + f(t+4).
  # Only t=1.5 differs by method: f(1.5) interpolates the pre-tmax decrease from
  # 4 to 2, and f(5.5) interpolates the post-tmax decrease from 2 to 1.
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "linear"
    ),
    # f(1.5)=3, f(5.5)=1.5
    data.frame(conc = c(4, 6, 4.5, 3, 8.5, 4.25), time = c(0, 1, 1.5, 2, 3, 4))
  )
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "lin up/log down"
    ),
    # both decreases are log: f(1.5)=2*sqrt(2), f(5.5)=sqrt(2)
    data.frame(conc = c(4, 6, 3*sqrt(2), 3, 8.5, 4.25), time = c(0, 1, 1.5, 2, 3, 4))
  )
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "lin-log"
    ),
    # linear before tmax and log after: f(1.5)=3, f(5.5)=sqrt(2)
    data.frame(conc = c(4, 6, 3+sqrt(2), 3, 8.5, 4.25), time = c(0, 1, 1.5, 2, 3, 4))
  )
  # The default is the auc.method option, "lin up/log down"
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5
    ),
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "lin up/log down"
    )
  )
  # The method may also be set through the options, and the argument wins over
  # the option.
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, options = list(auc.method = "lin-log")
    ),
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "lin-log"
    )
  )
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "linear",
      options = list(auc.method = "lin-log")
    ),
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 4, n.tau = 2,
      additional.times = 1.5, method = "linear"
    )
  )
})

test_that("superposition extrapolates with the requested auc.type (#247)", {
  # tau=8 with n.tau=1 leaves the observed concentrations through tlast=6 alone
  # and extrapolates at t=6.5, 7, and 8, where the three auc.type values differ.
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 8, n.tau = 1,
      additional.times = 6.5, auc.type = "AUCinf"
    ),
    # clast=1 at tlast=6 decaying with lambda.z=log(2)
    data.frame(
      conc = c(0, 4, 2, 8, 4, 2, 1, 1/sqrt(2), 0.5, 0.25),
      time = c(0:6, 6.5, 7, 8)
    )
  )
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 8, n.tau = 1,
      additional.times = 6.5, auc.type = "AUClast"
    ),
    # everything after tlast is zero
    data.frame(conc = c(0, 4, 2, 8, 4, 2, 1, 0, 0, 0), time = c(0:6, 6.5, 7, 8))
  )
  expect_equal(
    superposition(
      conc = d_method_conc, time = d_method_time, tau = 8, n.tau = 1,
      additional.times = 6.5, auc.type = "AUCall"
    ),
    # the triangle from clast=1 at t=6 down to the BLQ at t=7, then zero
    data.frame(conc = c(0, 4, 2, 8, 4, 2, 1, 0.5, 0, 0), time = c(0:6, 6.5, 7, 8))
  )
  # Without a BLQ measurement after tlast there is no triangle, so AUCall
  # extrapolates as zero just like AUClast.
  expect_equal(
    superposition(
      conc = d_method_conc[1:7], time = d_method_time[1:7], tau = 8, n.tau = 1,
      additional.times = 6.5, auc.type = "AUCall"
    ),
    superposition(
      conc = d_method_conc[1:7], time = d_method_time[1:7], tau = 8, n.tau = 1,
      additional.times = 6.5, auc.type = "AUClast"
    )
  )
})

test_that("superposition.PKNCAconc passes method and auc.type to each group (#247)", {
  o_conc <-
    PKNCAconc(
      data.frame(
        ID = rep(1:2, each = length(d_method_conc)),
        conc = rep(d_method_conc, 2),
        time = rep(d_method_time, 2)
      ),
      conc~time|ID
    )
  expect_equal(
    superposition(o_conc, tau = 4, n.tau = 2, additional.times = 1.5, method = "lin-log"),
    tibble::tibble(
      ID = rep(1:2, each = 6),
      conc = rep(c(4, 6, 3+sqrt(2), 3, 8.5, 4.25), 2),
      time = rep(c(0, 1, 1.5, 2, 3, 4), 2)
    )
  )
  expect_equal(
    superposition(o_conc, tau = 8, n.tau = 1, additional.times = 6.5, auc.type = "AUCall"),
    tibble::tibble(
      ID = rep(1:2, each = 10),
      conc = rep(c(0, 4, 2, 8, 4, 2, 1, 0.5, 0, 0), 2),
      time = rep(c(0:6, 6.5, 7, 8), 2)
    )
  )
})

test_that("superposition rejects invalid method and auc.type (#247)", {
  expect_error(
    superposition(conc = d_method_conc, time = d_method_time, tau = 4, method = "foo"),
    regexp = 'should be one of .*lin up/log down'
  )
  expect_error(
    superposition(conc = d_method_conc, time = d_method_time, tau = 4, method = "foo", n.tau = 1),
    regexp = 'should be one of .*lin up/log down'
  )
  expect_error(
    superposition(conc = d_method_conc, time = d_method_time, tau = 4, auc.type = "foo"),
    regexp = 'Must be element of set'
  )
  # tau*n.tau <= tlast requires no extrapolation, and all-zero concentrations
  # return before any interpolation, so neither reaches interp.extrap.conc()
  expect_error(
    superposition(conc = d_method_conc, time = d_method_time, tau = 4, auc.type = "foo", n.tau = 1),
    regexp = 'Must be element of set'
  )
  expect_error(
    superposition(conc = rep(0, 4), time = 0:3, tau = 4, auc.type = "foo"),
    regexp = 'Must be element of set'
  )
  expect_error(
    superposition(conc = rep(0, 4), time = 0:3, tau = 4, method = "foo"),
    regexp = 'should be one of .*lin up/log down'
  )
  # The documented values are case-sensitive
  expect_error(
    superposition(conc = d_method_conc, time = d_method_time, tau = 4, auc.type = "aucinf"),
    regexp = 'Must be element of set'
  )
})

test_that("PKNCAconc superposition", {
  myconc <- PKNCAconc(conc~time|ID,
                      data=data.frame(ID=rep(1:2, each=7),
                                      conc=rep(c(0, 1, 2, 3, 2, 1, 0.5), 2),
                                      time=rep(0:6, 2)))
  expect_equal(
    superposition(myconc, tau=3, n.tau=2),
    tibble::tibble(
      ID=rep(1:2, each=4),
      conc=rep(c(3, 3, 3, 3.5), 2),
      time=rep(0:3, 2)
    )
  )
})

test_that("superposition reaches steady-state despite structural zero concentrations (issue 580)", {
  # Theoph subjects 6 and 10 have tlast < tau=24, so with auc.type="AUClast"
  # the concentrations after tlast extrapolate as exactly zero and stay zero at
  # steady-state.  This formerly looped forever with n.tau=Inf because the
  # zero-concentration guard reset the steady-state tolerance every interval.
  d_theoph_6 <- datasets::Theoph[datasets::Theoph$Subject == 6, ]
  expect_warning(
    v_ss <-
      superposition(
        conc=d_theoph_6$conc, time=d_theoph_6$Time, tau=24, auc.type="AUClast"
      ),
    regexp='Zero concentrations remain in the steady-state superposition profile.  They come from concentrations extrapolated as zero after tlast (23.85) with auc.type="AUClast".',
    fixed=TRUE,
    class = "pknca_warning_superposition_zero_conc"
  )
  # No accumulation is possible because every concentration one or more
  # dosing intervals after dosing is zero, so the steady-state profile is
  # exactly the single-dose profile with structural zeros at times 0 and tau.
  expect_identical(
    v_ss,
    data.frame(conc=c(d_theoph_6$conc, 0), time=c(d_theoph_6$Time, 24))
  )
  # A finite n.tau with the same input gave the same concentrations before the
  # fix (all added dosing intervals contribute zero); that is preserved, and
  # partial accumulation with a finite n.tau does not warn.
  expect_silent(
    v_1 <-
      superposition(
        conc=d_theoph_6$conc, time=d_theoph_6$Time, tau=24, n.tau=1, auc.type="AUClast"
      )
  )
  expect_identical(v_ss, v_1)

  # With auc.type="AUCinf" on the same subject, all concentrations become
  # positive and the exact steady state is reached silently; it is periodic,
  # so the concentrations at 0 and tau are equal.
  expect_silent(
    v_aucinf <- superposition(conc=d_theoph_6$conc, time=d_theoph_6$Time, tau=24)
  )
  expect_equal(
    v_aucinf,
    data.frame(
      conc=c(1.0336448446649362, 2.299430580470458, 4.0623277297773663,
             7.3743783276047132, 7.1849062907233074, 6.2855271571169498,
             5.606385157984465, 4.5790709222601427, 3.9200659255537391,
             3.1372793841147915, 1.047347315132227, 1.0336448446649362),
      time=c(0, 0.27, 0.58, 1.15, 2.03, 3.57, 5, 7, 9.22, 12.1, 23.85, 24)
    )
  )

  # AUClast with tlast > tau converges without a warning: the time-zero
  # concentration is zero after the first dosing interval, becomes nonzero on
  # the second, and no zeros remain at steady-state.
  d_theoph_1 <- datasets::Theoph[datasets::Theoph$Subject == 1, ]
  expect_silent(
    v_s1 <-
      superposition(
        conc=d_theoph_1$conc, time=d_theoph_1$Time, tau=24, auc.type="AUClast",
        check.blq=FALSE
      )
  )
  expect_true(all(v_s1$conc > 0))

  # The PKNCAconc method (the form reported in issue 580) returns with one
  # warning per affected subject (check.blq=FALSE because subject 10 has a
  # nonzero concentration at time 0)
  d_theoph_6_10 <-
    datasets::Theoph[datasets::Theoph$Subject %in% c(6, 10), ]
  conc_obj <- PKNCAconc(conc~Time|Subject, data=d_theoph_6_10)
  w_obj <-
    capture_warnings(
      v_obj <- superposition(conc_obj, tau=24, auc.type="AUClast", check.blq=FALSE)
    )
  expect_length(w_obj, 2)
  expect_match(
    w_obj,
    regexp="Zero concentrations remain in the steady-state superposition profile",
    fixed=TRUE,
    all=TRUE
  )
  expect_true(all(is.finite(v_obj$conc)))
})

test_that("superposition sums the steady-state tail exactly for a negligible lambda.z", {
  # Each dose adds 1 at one interval, 0.5 at two, and 0.5 * r^(k - 2) after,
  # with r = exp(-1e-8), so the steady state is 1 + 0.5 / (1 - r)
  res <-
    superposition(
      conc = c(0, 1, 0.5), time = 0:2, tau = 1,
      lambda.z = 1e-8, clast.pred = 0.5, tlast = 2
    )
  expect_equal(res$conc[res$time == 0], 1 + 0.5 / -expm1(-1e-8), tolerance = 1e-10)
  expect_equal(res$conc[res$time == 1], 1 + 0.5 / -expm1(-1e-8), tolerance = 1e-10)
})

test_that("superposition warns about structural zeros for a single profile (issue 580)", {
  # superposition.PKNCAconc() runs each subject through parallel::mclapply()
  # with superposition_run_worker(), which captures conditions from forked
  # workers so superposition_unwrap_results() can re-signal them in the
  # parent.  Pin the underlying structural-zero warning directly on
  # superposition.numeric(), where it is raised.
  d_theoph_6 <- datasets::Theoph[datasets::Theoph$Subject == 6, ]
  expect_warning(
    v_6 <-
      superposition(
        conc=d_theoph_6$conc, time=d_theoph_6$Time,
        tau=24, auc.type="AUClast", check.blq=FALSE
      ),
    regexp="Zero concentrations remain in the steady-state superposition profile",
    fixed=TRUE,
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_warning(
    v_conc_one <-
      superposition(
        PKNCAconc(conc ~ Time | Subject, data = d_theoph_6),
        tau = 24, auc.type = "AUClast", check.blq = FALSE
      ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(nrow(v_conc_one), 12)
  expect_equal(nrow(v_6), 12)
  expect_true(all(is.finite(v_6$conc)))
})

test_that("superposition.PKNCAconc re-emits everything its workers produce (issue 580)", {
  # parallel::mclapply() forks everywhere except Windows, and conditions raised
  # in a forked worker never reach the parent.  superposition_run_worker()
  # captures worker warnings, messages, and printed output so
  # superposition_unwrap_results() can re-emit them in the parent.  Mock
  # superposition.numeric() so all three are produced regardless of the data.
  d_theoph_6_10 <-
    datasets::Theoph[datasets::Theoph$Subject %in% c(6, 10), ]
  conc_obj <- PKNCAconc(conc~Time|Subject, data=d_theoph_6_10)
  local_mocked_bindings(
    superposition.numeric=function(conc, time, ...) {
      warning("mocked warning")
      message("mocked message")
      cat("mocked output", fill=TRUE)
      data.frame(conc=c(1, 2), time=c(0, 1))
    }
  )
  printed <- NULL
  warned <-
    capture_warnings(
      messaged <-
        capture_messages(
          # Assign the result so capture.output() does not also see it printed.
          printed <- capture.output(v_obj <- superposition(conc_obj, tau=24))
        )
    )
  # One of each per subject, and messages are not given an extra blank line.
  expect_length(warned, 2)
  expect_equal(unique(warned), "mocked warning")
  expect_length(messaged, 2)
  expect_equal(unique(trimws(messaged)), "mocked message")
  expect_equal(unique(printed), "mocked output")
})

test_that("superposition drops missing concentrations before calculating (#308)", {
  conc <-
    c(0, 0, 10, 31, 54, 73, 79, 62, 55, 31, 21, 10, 4, 5, 5, 5, 5, 6, 5, 8, 45,
      92, 124, 116, 106, 93, 72, 50, 29, 15, 6, 5, 3, 2, NA, NA, 0)
  time <-
    c(0, 0.25, 0.5, 0.75, 1, 1.5, 2, 3, 4, 6, 8, 12, 24, 48, 72, 144, 192, 240,
      312, 312.25, 312.5, 312.75, 313, 313.5, 314, 315, 316, 318, 320, 324, 330,
      336, 348, 360, 384, 432, 504)
  keep <- !is.na(conc)
  expect_equal(
    superposition(conc = conc, time = time, tau = 12),
    superposition(conc = conc[keep], time = time[keep], tau = 12)
  )
  expect_equal(
    superposition(conc = conc, time = time, tau = 12)$conc[1],
    166.9380116,
    tolerance = 1e-9
  )
  # An NA among otherwise-zero concentrations reached `all(conc == 0)` as NA
  expect_equal(
    superposition(conc = c(0, 0, NA, 0), time = c(0, 1, 2, 3), tau = 12),
    data.frame(conc = rep(0, 4), time = c(0, 1, 3, 12))
  )
  # conc.na is still honored, substituting the value rather than dropping the row
  expect_equal(
    suppressWarnings(
      superposition(
        conc = c(0, 5, NA, 1), time = c(0, 1, 2, 3), tau = 12,
        options = list(conc.na = 0)
      )
    ),
    suppressWarnings(
      superposition(conc = c(0, 5, 0, 1), time = c(0, 1, 2, 3), tau = 12)
    )
  )
})

test_that("superposition errors on all-NA or empty concentrations and keeps all-zero", {
  # All-NA with check.blq = FALSE
  expect_warning(
    expect_error(
      superposition(
        conc = c(NA_real_, NA_real_), time = c(0, 1), tau = 24,
        check.blq = FALSE
      ),
      class = "pknca_error_superposition_no_data"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # All-NA with default check.blq = TRUE
  expect_warning(
    expect_error(
      superposition(conc = c(NA_real_, NA_real_), time = c(0, 1), tau = 24),
      class = "pknca_error_superposition_no_data"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # Single NA point
  expect_warning(
    expect_error(
      superposition(conc = NA_real_, time = 0, tau = 24, check.blq = FALSE),
      class = "pknca_error_superposition_no_data"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # Empty input
  expect_warning(
    expect_warning(
      expect_error(
        superposition(
          conc = numeric(0), time = numeric(0), tau = 24, check.blq = FALSE
        ),
        class = "pknca_error_superposition_no_data"
      ),
      class = "pknca_warning_no_time"
    ),
    class = "pknca_warning_no_concentration"
  )
  # Control: partial NA with missing first conc still fails check.blq
  expect_error(
    superposition(conc = c(NA_real_, 2), time = c(0, 1), tau = 24),
    class = "pknca_error_superposition_blq"
  )
  # Controls: all-zero and single zero return all-zero profiles
  expect_equal(
    superposition(conc = c(0, 0), time = c(0, 1), tau = 24),
    data.frame(conc = c(0, 0, 0), time = c(0, 1, 24))
  )
  expect_equal(
    superposition(conc = 0, time = 0, tau = 24),
    data.frame(conc = c(0, 0), time = c(0, 24))
  )
})

test_that("superposition gives the exact steady state for long half-lives", {
  tau <- 24
  tt <- c(0, 1, 6, 12, 24)
  for (thalf in c(100, 500, 1200)) {
    k <- log(2) / thalf
    cc <- c(0, exp(-k * tt[-1]))
    analytic_tau <- exp(-k * tau) / (1 - exp(-k * tau))
    res <-
      superposition(
        conc = cc, time = tt, tau = tau, n.tau = Inf,
        lambda.z = k, clast.pred = exp(-k * 24), tlast = 24,
        method = "linear"
      )
    expect_equal(res$conc[res$time == tau], analytic_tau, tolerance = 1e-10, info = thalf)
    expect_equal(res$conc[res$time == 0], analytic_tau, tolerance = 1e-10, info = thalf)
  }
  # Also verify when lambda.z is estimated automatically rather than supplied
  k_100 <- log(2) / 100
  cc_100 <- c(0, exp(-k_100 * tt[-1]))
  analytic_100 <- exp(-k_100 * tau) / (1 - exp(-k_100 * tau))
  res_auto <-
    superposition(
      conc = cc_100, time = tt, tau = tau, n.tau = Inf, method = "linear"
    )
  expect_equal(res_auto$conc[res_auto$time == tau], analytic_100, tolerance = 1e-10)
})

# Counts the calls to interp.extrap.conc(), one per dose per dosing interval
superposition_interp_calls <- new.env(parent = emptyenv())
superposition_interp_original <- interp.extrap.conc
superposition_interp_counting <- function(...) {
  superposition_interp_calls$n <- superposition_interp_calls$n + 1L
  superposition_interp_original(...)
}

test_that("superposition with a short half-life stops at the first interval in the tail", {
  tau <- 24
  thalf <- 2
  k <- log(2) / thalf
  tt <- c(0, 1, 6, 12, 24)
  cc <- c(0, exp(-k * tt[-1]))
  analytic_tau <- exp(-k * tau) / (1 - exp(-k * tau))

  superposition_interp_calls$n <- 0L
  local_mocked_bindings(interp.extrap.conc = superposition_interp_counting)

  res <-
    superposition(
      conc = cc, time = tt, tau = tau, n.tau = Inf,
      lambda.z = k, clast.pred = exp(-k * 24), tlast = 24,
      method = "linear"
    )
  # The third interval (times 48 to 72 after the dose) is the first entirely
  # after Tlast (24)
  expect_equal(superposition_interp_calls$n, 3L)
  expect_equal(res$conc[res$time == tau], analytic_tau, tolerance = 1e-10)
})

test_that("superposition covers delayed peaks, AUCall triangles, finite n.tau, and degenerate inputs", {
  # Delayed peak after tau with fast terminal decay is not skipped before tlast
  res_delay <-
    superposition(
      conc = c(0, 0.1, 0.2, 10, 1, 0.01),
      time = c(0, 2, 4, 6, 8, 10),
      tau = 2, n.tau = Inf,
      lambda.z = log(1000) / 2, clast.pred = 0.01, tlast = 10
    )
  expected_delay <- 0.1 + 0.2 + 10 + 1 + 0.01 / (1 - 0.001)
  expect_equal(res_delay$conc[res_delay$time == 0], expected_delay, tolerance = 1e-10)
  expect_equal(res_delay$conc[res_delay$time == 2], expected_delay, tolerance = 1e-10)

  # AUCall with a post-tlast BLQ spans multiple dosing intervals across the
  # linear triangle from t=4 (conc=1) to t=11 (conc=0).
  res_aucall <-
    superposition(
      conc = c(0, 8, 4, 2, 1, 0),
      time = c(0, 1, 2, 3, 4, 11),
      tau = 2, n.tau = Inf, auc.type = "AUCall"
    )
  expect_equal(
    res_aucall,
    data.frame(conc = c(44 / 7, 82 / 7, 44 / 7), time = c(0, 1, 2)),
    tolerance = 1e-12
  )

  # Finite n.tau within observed data (lambda.z is NA) runs all n.tau intervals
  res_finite <-
    superposition(
      conc = c(0, 1, 2, 1, 0.5, 0.25, 0.125),
      time = 0:6, tau = 2, n.tau = 3
    )
  expect_equal(
    res_finite,
    data.frame(conc = c(2.5, 2.25, 2.625), time = c(0, 1, 2))
  )

  # Single positive observation with check.blq = FALSE converges to closed form
  k_single <- log(2) / 100
  res_single <-
    superposition(
      conc = 10, time = 0, tau = 24, n.tau = Inf,
      check.blq = FALSE,
      lambda.z = k_single, clast.pred = 10, tlast = 0
    )
  expect_equal(
    res_single$conc,
    c(10 / (1 - exp(-k_single * 24)), 10 * exp(-k_single * 24) / (1 - exp(-k_single * 24))),
    tolerance = 1e-10
  )
})

test_that("superposition reaches steady state for a half-life far longer than tau", {
  # Thousands of dosing intervals would be needed to add the accumulation one
  # at a time; the tail is summed instead
  k <- log(2) / 15000
  tt <- c(0, 1, 6, 12)
  res <-
    superposition(
      conc = c(0, exp(-k * tt[-1])), time = tt, tau = 12,
      lambda.z = k, clast.pred = exp(-k * 12), tlast = 12, method = "linear"
    )
  expect_equal(res$conc[res$time == 12], exp(-k * 12) / -expm1(-k * 12), tolerance = 1e-10)
})

superposition_mock_classed_conditions <- function(conc, time, ...) {
  rlang::warn("mocked classed warning", class = "pknca_warning_superposition_mock")
  rlang::inform("mocked classed message", class = "pknca_message_superposition_mock")
  cat("mocked output", fill = TRUE)
  data.frame(conc = c(1, 2), time = c(0, 1))
}

superposition_mock_worker_abort <- function(profile, dots) {
  rlang::abort("escaped worker error", class = "pknca_error_superposition_mock")
}

description_field_packages <- function(dcf, field) {
  if (!(field %in% colnames(dcf))) {
    return(character())
  }
  raw <- dcf[1L, field]
  if (is.na(raw) || !nzchar(raw)) {
    return(character())
  }
  parts <- trimws(unlist(strsplit(raw, ",", fixed = TRUE)))
  pkgs <- trimws(sub("\\s*\\(.*\\)$", "", parts))
  pkgs[nzchar(pkgs)]
}

r_file_namespace_packages <- function(path) {
  pd <- utils::getParseData(parse(path, keep.source = TRUE))
  if (is.null(pd) || nrow(pd) == 0L) {
    return(character())
  }
  pd$text[pd$token == "SYMBOL_PACKAGE"]
}

undeclared_namespace_packages <- function(r_files, description_path) {
  dcf <- read.dcf(description_path)
  declared <- c(
    description_field_packages(dcf, "Imports"),
    description_field_packages(dcf, "Suggests"),
    "base",
    "PKNCA"
  )
  used <- sort(unique(unlist(
    lapply(r_files, FUN = r_file_namespace_packages),
    use.names = FALSE
  )))
  if (length(used) == 0L) {
    return(character())
  }
  setdiff(used, declared)
}

test_that("superposition.PKNCAconc re-raises worker errors with their original class", {
  conc_theoph <- PKNCAconc(datasets::Theoph, conc ~ Time | Subject)
  err_default <- expect_no_warning(
    expect_error(
      superposition(conc_theoph, tau = 24),
      class = "pknca_error_superposition_blq"
    )
  )
  call_default <- conditionCall(err_default)
  expect_true(is.call(call_default))
  expect_lt(nchar(paste(deparse(call_default), collapse = "\n")), 200L)

  err_serial <- withr::with_options(
    list(mc.cores = 1L),
    expect_no_warning(
      expect_error(
        superposition(conc_theoph, tau = 24),
        class = "pknca_error_superposition_blq"
      )
    )
  )
  call_serial <- conditionCall(err_serial)
  expect_true(is.call(call_serial))
  expect_lt(nchar(paste(deparse(call_serial), collapse = "\n")), 200L)

  if (.Platform$OS.type != "windows") {
    err_forked <- withr::with_options(
      list(mc.cores = 2L),
      expect_no_warning(
        expect_error(
          superposition(conc_theoph, tau = 24),
          class = "pknca_error_superposition_blq"
        )
      )
    )
    call_forked <- conditionCall(err_forked)
    expect_true(is.call(call_forked))
    expect_lt(nchar(paste(deparse(call_forked), collapse = "\n")), 200L)
  }

  # Degenerate all-NA profile emits its warning and error classes intact
  expect_warning(
    conc_na <- PKNCAconc(
      data.frame(ID = c(1, 1), conc = c(NA_real_, NA_real_), time = c(0, 1)),
      conc ~ time | ID
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_warning(
    expect_error(
      superposition(conc_na, tau = 24, check.blq = FALSE),
      class = "pknca_error_superposition_no_data"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  withr::with_options(
    list(mc.cores = 1L),
    expect_warning(
      expect_error(
        superposition(conc_na, tau = 24, check.blq = FALSE),
        class = "pknca_error_superposition_no_data"
      ),
      class = "pknca_warning_all_concentration_missing"
    )
  )
})

test_that("superposition.PKNCAconc preserves worker warning and message classes", {
  conc_warn <- PKNCAconc(
    data.frame(
      ID = rep(1:2, each = 8),
      conc = rep(c(0, 2, 3, 5, 6, 3, 1, 0), 2),
      time = rep(c(0, 0.5, 1, 1.5, 2, 8, 12, 24), 2)
    ),
    conc ~ time | ID
  )
  expect_warning(
    expect_warning(
      res_default <- superposition(conc_warn, tau = 24),
      class = "pknca_warning_halflife_too_few_points"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(nrow(res_default), 16L)
  expect_true(all(is.na(res_default$conc)))

  withr::with_options(
    list(mc.cores = 1L),
    {
      expect_warning(
        expect_warning(
          res_serial <- superposition(conc_warn, tau = 24),
          class = "pknca_warning_halflife_too_few_points"
        ),
        class = "pknca_warning_halflife_too_few_points"
      )
    }
  )
  expect_equal(res_serial, res_default)

  # Classed warnings, classed messages, and printed output survive both paths
  conc_mock <- PKNCAconc(
    data.frame(ID = c(1, 1, 2, 2), conc = c(0, 1, 0, 1), time = c(0, 1, 0, 1)),
    conc ~ time | ID
  )
  local_mocked_bindings(
    superposition.numeric = superposition_mock_classed_conditions
  )
  expect_warning(
    expect_warning(
      expect_message(
        expect_message(
          out_default <- utils::capture.output(
            res_mock <- superposition(conc_mock, tau = 24)
          ),
          class = "pknca_message_superposition_mock"
        ),
        class = "pknca_message_superposition_mock"
      ),
      class = "pknca_warning_superposition_mock"
    ),
    class = "pknca_warning_superposition_mock"
  )
  expect_equal(out_default, c("mocked output", "mocked output"))
  expect_equal(
    res_mock,
    tibble::tibble(ID = c(1, 1, 2, 2), conc = c(1, 2, 1, 2), time = c(0, 1, 0, 1))
  )

  withr::with_options(
    list(mc.cores = 1L),
    {
      expect_warning(
        expect_warning(
          expect_message(
            expect_message(
              out_serial <- utils::capture.output(
                res_mock_serial <- superposition(conc_mock, tau = 24)
              ),
              class = "pknca_message_superposition_mock"
            ),
            class = "pknca_message_superposition_mock"
          ),
          class = "pknca_warning_superposition_mock"
        ),
        class = "pknca_warning_superposition_mock"
      )
    }
  )
  expect_equal(out_serial, c("mocked output", "mocked output"))
  expect_equal(res_mock_serial, res_mock)
})

test_that("superposition_unwrap_results reports unexpected worker failures", {
  # Degenerate empty list
  expect_equal(superposition_unwrap_results(list()), list())

  # NULL element from a killed forked worker
  err_null <- expect_error(
    superposition_unwrap_results(list(NULL)),
    class = "pknca_error_superposition_worker"
  )
  expect_null(err_null$parent)

  # try-error with a classed condition attribute
  worker_try_err <- try(
    rlang::abort("worker crash", class = "pknca_error_superposition_mock"),
    silent = TRUE
  )
  err_try <- expect_error(
    superposition_unwrap_results(list(worker_try_err)),
    class = "pknca_error_superposition_worker"
  )
  expect_s3_class(err_try$parent, "pknca_error_superposition_mock")

  # try-error without a condition attribute
  bare_try_err <- structure("Error: bare try-error", class = "try-error")
  err_bare <- expect_error(
    superposition_unwrap_results(list(bare_try_err)),
    class = "pknca_error_superposition_worker"
  )
  expect_null(err_bare$parent)

  # Forked mclapply worker failure propagates pknca_error_superposition_worker
  if (.Platform$OS.type != "windows") {
    conc_two <- PKNCAconc(
      data.frame(ID = c(1, 1, 2, 2), conc = c(0, 1, 0, 1), time = c(0, 1, 0, 1)),
      conc ~ time | ID
    )
    local_mocked_bindings(
      superposition_run_worker = superposition_mock_worker_abort
    )
    err_fork <- withr::with_options(
      list(mc.cores = 2L),
      suppressWarnings(
        expect_error(
          superposition(conc_two, tau = 24),
          class = "pknca_error_superposition_worker"
        )
      )
    )
    expect_s3_class(err_fork$parent, "pknca_error_superposition_mock")
  }
})

test_that("every pkg:: namespace used in R/ is declared in DESCRIPTION", {
  pkg_dir <- skip_if_no_package_source()
  desc_path <- file.path(pkg_dir, "DESCRIPTION")
  dcf <- read.dcf(desc_path)
  imports <- description_field_packages(dcf, "Imports")
  r_files <- list.files(
    file.path(pkg_dir, "R"),
    pattern = "\\.[Rr]$",
    full.names = TRUE
  )
  used_pkgs <- sort(unique(unlist(lapply(r_files, FUN = r_file_namespace_packages))))
  expect_true("parallel" %in% imports)
  expect_true("parallel" %in% used_pkgs)
  expect_equal(undeclared_namespace_packages(r_files, desc_path), character())

  # Verify the helper flags undeclared namespaces while ignoring comments,
  # strings, and declared packages.
  sample_r <- withr::local_tempfile(fileext = ".R")
  writeLines(
    c(
      "# commentpkg::ignored()",
      "x <- 'stringpkg::ignored()'",
      "y <- parallel::mclapply(list(), identity)",
      "z <- fabricatedpkg::fun(otherfabricated:::internal())"
    ),
    con = sample_r
  )
  expect_equal(
    r_file_namespace_packages(sample_r),
    c("parallel", "fabricatedpkg", "otherfabricated")
  )
  expect_equal(
    undeclared_namespace_packages(sample_r, desc_path),
    c("fabricatedpkg", "otherfabricated")
  )
  expect_equal(
    undeclared_namespace_packages(c(r_files, sample_r), desc_path),
    c("fabricatedpkg", "otherfabricated")
  )
  expect_equal(
    undeclared_namespace_packages(character(), desc_path),
    character()
  )
})

test_that("superposition() signals classed errors for invalid numeric arguments", {
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, n.tau = 0),
    class = "pknca_error_superposition_ntau_invalid"
  )
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, n.tau = 1.5),
    class = "pknca_error_superposition_ntau_invalid"
  )
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, clast.pred = -1),
    class = "pknca_error_superposition_clast_pred_invalid"
  )
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, clast.pred = "bad"),
    class = "pknca_error_superposition_clast_pred_invalid"
  )
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, tlast = "bad"),
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(conc = c(0, 2), time = c(0, 1), tau = 24, auc.type = "bad"),
    class = "pknca_error_superposition_auc_type_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 2),
      time = c(0, 1),
      tau = 24,
      additional.times = -1
    ),
    class = "pknca_error_superposition_additional_times_invalid"
  )
})

test_that("superposition.PKNCAconc() matches superposition.numeric() with mc.cores = 1", {
  withr::local_options(list(mc.cores = 1L))
  d_conc <- data.frame(
    subject = rep(c(1, 2), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 8, 4, 2, 1, 0, 16, 8, 4, 2)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  res <- superposition(o_conc, tau = 8, n.tau = 2)
  exp_1 <- superposition(
    conc = d_conc$conc[d_conc$subject == 1],
    time = d_conc$time[d_conc$subject == 1],
    tau = 8,
    n.tau = 2
  )
  exp_2 <- superposition(
    conc = d_conc$conc[d_conc$subject == 2],
    time = d_conc$time[d_conc$subject == 2],
    tau = 8,
    n.tau = 2
  )
  expect_equal(
    as.data.frame(res[res$subject == 1, c("conc", "time")]),
    exp_1,
    ignore_attr = "row.names"
  )
  expect_equal(
    as.data.frame(res[res$subject == 2, c("conc", "time")]),
    exp_2,
    ignore_attr = "row.names"
  )
})

superposition_unexpected_halflife <- function(...) {
  rlang::abort("pk.calc.half.life() should not be called")
}

test_that("superposition() does not require half-life for AUClast or AUCall", {
  # Profile with only one point after tmax: lambda.z is not estimable, so
  # AUClast and AUCall extrapolate without fitting a half-life.
  expect_silent(
    res_auclast_1 <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUClast", n.tau = 1
    )
  )
  expect_equal(res_auclast_1, data.frame(conc = c(0, 2, 1, 0), time = c(0, 1, 2, 4)))

  expect_silent(
    res_auclast_2 <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUClast", n.tau = 2
    )
  )
  expect_equal(res_auclast_2, data.frame(conc = c(0, 2, 1, 0), time = c(0, 1, 2, 4)))

  expect_warning(
    res_auclast_ss <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUClast", n.tau = Inf
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(res_auclast_ss, data.frame(conc = c(0, 2, 1, 0), time = c(0, 1, 2, 4)))

  # AUClast with tau == tlast accumulates at time 0 and reaches steady state
  # without zeros or warnings.
  expect_silent(
    res_auclast_accum_2 <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 2, auc.type = "AUClast", n.tau = 2
    )
  )
  expect_equal(res_auclast_accum_2, data.frame(conc = c(1, 2, 1), time = c(0, 1, 2)))

  expect_silent(
    res_auclast_accum_ss <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 2, auc.type = "AUClast", n.tau = Inf
    )
  )
  expect_equal(res_auclast_accum_ss, data.frame(conc = c(1, 2, 1), time = c(0, 1, 2)))

  # Trailing BLQ with tau > tlast for AUClast
  expect_warning(
    res_auclast_blq <- superposition(
      conc = c(0, 10, 5, 0), time = c(0, 1, 2, 4),
      tau = 24, n.tau = Inf, auc.type = "AUClast"
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(
    res_auclast_blq,
    data.frame(conc = c(0, 10, 5, 0, 0), time = c(0, 1, 2, 4, 24))
  )

  # AUCall without a trailing BLQ matches AUClast
  expect_silent(
    res_aucall_no_blq <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUCall", n.tau = 1
    )
  )
  expect_equal(
    res_aucall_no_blq,
    data.frame(conc = c(0, 2, 1, 0), time = c(0, 1, 2, 4))
  )

  # AUCall with a trailing BLQ interpolates linearly from (2, 5) to (6, 0):
  # f(4) = 2.5, f(5) = 1.25, f(6) = 0, and 0 thereafter.
  expect_silent(
    res_aucall_1 <- superposition(
      conc = c(0, 10, 5, 0), time = c(0, 1, 2, 6),
      tau = 4, n.tau = 1, auc.type = "AUCall"
    )
  )
  expect_equal(
    res_aucall_1,
    data.frame(conc = c(0, 10, 5, 2.5), time = c(0, 1, 2, 4))
  )

  expect_silent(
    res_aucall_2 <- superposition(
      conc = c(0, 10, 5, 0), time = c(0, 1, 2, 6),
      tau = 4, n.tau = 2, auc.type = "AUCall"
    )
  )
  expect_equal(
    res_aucall_2,
    data.frame(conc = c(2.5, 11.25, 5, 2.5), time = c(0, 1, 2, 4))
  )

  expect_silent(
    res_aucall_ss <- superposition(
      conc = c(0, 10, 5, 0), time = c(0, 1, 2, 6),
      tau = 4, n.tau = Inf, auc.type = "AUCall"
    )
  )
  expect_equal(
    res_aucall_ss,
    data.frame(conc = c(2.5, 11.25, 5, 2.5), time = c(0, 1, 2, 4))
  )

  expect_warning(
    res_aucall_ss_zero <- superposition(
      conc = c(0, 10, 5, 0), time = c(0, 1, 2, 6),
      tau = 8, n.tau = Inf, auc.type = "AUCall"
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(
    res_aucall_ss_zero,
    data.frame(conc = c(0, 10, 5, 0, 0), time = c(0, 1, 2, 6, 8))
  )

  # AUCinf without an estimable half-life stays NA with its warning
  expect_warning(
    res_aucinf_1 <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUCinf", n.tau = 1
    ),
    regexp = "Too few points for half-life calculation",
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_aucinf_1, data.frame(conc = NA, time = c(0, 1, 2, 4)))

  expect_warning(
    res_aucinf_ss <- superposition(
      conc = c(0, 2, 1), time = 0:2, tau = 4, auc.type = "AUCinf", n.tau = Inf
    ),
    regexp = "Too few points for half-life calculation",
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_aucinf_ss, data.frame(conc = NA, time = c(0, 1, 2, 4)))

  # Degenerate single positive point with check.blq = FALSE
  expect_silent(
    res_single_last <- superposition(
      conc = 10, time = 0, tau = 4, n.tau = 1,
      check.blq = FALSE, auc.type = "AUClast"
    )
  )
  expect_equal(res_single_last, data.frame(conc = c(10, 0), time = c(0, 4)))

  expect_silent(
    res_single_all <- superposition(
      conc = 10, time = 0, tau = 4, n.tau = 1,
      check.blq = FALSE, auc.type = "AUCall"
    )
  )
  expect_equal(res_single_all, data.frame(conc = c(10, 0), time = c(0, 4)))

  expect_warning(
    res_single_ss <- superposition(
      conc = 10, time = 0, tau = 4, n.tau = Inf,
      check.blq = FALSE, auc.type = "AUClast"
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(res_single_ss, data.frame(conc = c(10, 0), time = c(0, 4)))

  expect_warning(
    res_single_inf <- superposition(
      conc = 10, time = 0, tau = 4, n.tau = 1,
      check.blq = FALSE, auc.type = "AUCinf"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_single_inf, data.frame(conc = NA, time = c(0, 4)))
})

test_that("superposition() skips pk.calc.half.life() for AUClast and AUCall", {
  local_mocked_bindings(pk.calc.half.life = superposition_unexpected_halflife)

  # Even when half-life would be estimable (and with clast.pred = TRUE),
  # pk.calc.half.life() is not called for AUClast or AUCall.
  expect_equal(
    superposition(
      conc = c(0, 8, 4, 2, 1, 0), time = 0:5, tau = 8,
      n.tau = 1, auc.type = "AUClast"
    ),
    data.frame(conc = c(0, 8, 4, 2, 1, 0, 0), time = c(0:5, 8))
  )
  expect_warning(
    res_ss_last <- superposition(
      conc = c(0, 8, 4, 2, 1, 0), time = 0:5, tau = 8,
      n.tau = Inf, auc.type = "AUClast", clast.pred = TRUE
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(
    res_ss_last,
    data.frame(conc = c(0, 8, 4, 2, 1, 0, 0), time = c(0:5, 8))
  )
  expect_equal(
    superposition(
      conc = c(0, 8, 4, 2, 1, 0), time = 0:5, tau = 8,
      n.tau = 1, additional.times = 4.5, auc.type = "AUCall",
      clast.pred = TRUE
    ),
    data.frame(conc = c(0, 8, 4, 2, 1, 0.5, 0, 0), time = c(0:4, 4.5, 5, 8))
  )
  expect_warning(
    res_ss_all <- superposition(
      conc = c(0, 8, 4, 2, 1, 0), time = 0:5, tau = 8,
      n.tau = Inf, additional.times = 4.5, auc.type = "AUCall"
    ),
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(
    res_ss_all,
    data.frame(conc = c(0, 8, 4, 2, 1, 0.5, 0, 0), time = c(0:4, 4.5, 5, 8))
  )

  # PKNCAconc grouped method also skips half-life for AUClast
  withr::local_options(list(mc.cores = 1L))
  o_conc <- PKNCAconc(
    data.frame(
      ID = rep(1:2, each = 3),
      conc = rep(c(0, 2, 1), 2),
      time = rep(0:2, 2)
    ),
    conc ~ time | ID
  )
  expect_equal(
    superposition(o_conc, tau = 4, n.tau = 1, auc.type = "AUClast"),
    tibble::tibble(
      ID = rep(1:2, each = 4),
      conc = rep(c(0, 2, 1, 0), 2),
      time = rep(c(0, 1, 2, 4), 2)
    )
  )
})

test_that("superposition() honors a given tlast and ignores later samples", {
  # Exact mono-exponential decay from t = 2: C(t) = 10 * exp(-k * (t - 2))
  # with k = log(2) / 2, so C(2) = 10, C(4) = 5, C(8) = 1.25, C(12) = 0.3125.
  k <- log(2) / 2
  tt <- c(0, 2, 4, 8, 12)
  cc_exact <- c(0, 10, 5, 1.25, 0.3125)
  # Perturb samples after tlast = 4 so any use of them changes the output
  # (including making t = 8 the peak for method = "lin-log").
  cc_deviate <- c(0, 10, 5, 999, 888)
  cc_other <- c(0, 10, 5, 0.01, 0.001)

  # Finite n.tau = 1 with tau = 6 (> tlast = 4, < max(time) = 12):
  # only t = 6 extrapolates: 5 * exp(-k * (6 - 4)) = 2.5
  res_n1 <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = 1,
    lambda.z = k, clast.pred = 5, tlast = 4
  )
  expect_equal(
    res_n1,
    data.frame(conc = c(0, 10, 5, 2.5), time = c(0, 2, 4, 6)),
    tolerance = 1e-12
  )
  expect_equal(
    res_n1,
    superposition(
      conc = cc_other, time = tt, tau = 6, n.tau = 1,
      lambda.z = k, clast.pred = 5, tlast = 4
    ),
    tolerance = 1e-12
  )

  # Finite n.tau = 2 with tau = 6: adds f(6) = 2.5, f(8) = 1.25, f(10) = 0.625,
  # f(12) = 0.3125.
  res_n2 <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = 2,
    lambda.z = k, clast.pred = 5, tlast = 4
  )
  expect_equal(
    res_n2,
    data.frame(conc = c(2.5, 11.25, 5.625, 2.8125), time = c(0, 2, 4, 6)),
    tolerance = 1e-12
  )

  # Exact steady state (n.tau = Inf) with tau = 6, r = exp(-6 * k) = 1/8:
  # C_ss(0) = 2.5 / (1 - 1/8) = 20/7
  # C_ss(2) = 10 + 1.25 / (1 - 1/8) = 80/7
  # C_ss(4) = 5 + 0.625 / (1 - 1/8) = 40/7
  # C_ss(6) = 20/7
  res_ss <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = Inf,
    lambda.z = k, clast.pred = 5, tlast = 4
  )
  expect_equal(
    res_ss,
    data.frame(conc = c(20, 80, 40, 20) / 7, time = c(0, 2, 4, 6)),
    tolerance = 1e-12
  )
  expect_equal(
    res_ss,
    superposition(
      conc = cc_other, time = tt, tau = 6, n.tau = Inf,
      lambda.z = k, clast.pred = 5, tlast = 4
    ),
    tolerance = 1e-12
  )

  # Under method = "lin-log", a huge deviating concentration after tlast must
  # not shift Tmax or change interpolation before tlast (at t = 3, between
  # (2, 10) and (4, 5), log interpolation gives sqrt(50), not linear 7.5).
  res_linlog <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = 1,
    additional.times = 3, method = "lin-log",
    lambda.z = k, clast.pred = 5, tlast = 4
  )
  expect_equal(
    res_linlog,
    data.frame(conc = c(0, 10, sqrt(50), 5, 2.5), time = c(0, 2, 3, 4, 6)),
    tolerance = 1e-12
  )

  # Different tlast values with a custom clast.pred produce distinct profiles.
  cc_rep <- c(0, 10, 5, 2.5, 1.25)
  res_tl4 <- superposition(
    cc_rep, tt, tau = 6, n.tau = Inf,
    lambda.z = 0.2, clast.pred = 5, tlast = 4
  )
  res_tl8 <- superposition(
    cc_rep, tt, tau = 6, n.tau = Inf,
    lambda.z = 0.2, clast.pred = 5, tlast = 8
  )
  res_tl12 <- superposition(
    cc_rep, tt, tau = 6, n.tau = Inf,
    lambda.z = 0.2, clast.pred = 5, tlast = 12
  )
  denom <- 1 - exp(-0.2 * 6)
  expect_equal(
    res_tl4$conc,
    c(
      5 * exp(-0.4) / denom,
      10 + 5 * exp(-0.8) / denom,
      5 + 5 * exp(-1.2) / denom,
      5 * exp(-0.4) / denom
    ),
    tolerance = 1e-12
  )
  expect_equal(
    res_tl8$conc[1],
    sqrt(5 * 2.5) + 5 * exp(-0.8) / denom,
    tolerance = 1e-12
  )
  expect_equal(res_tl8$conc[1], res_tl8$conc[4], tolerance = 1e-12)
  expect_false(isTRUE(all.equal(res_tl4$conc, res_tl8$conc)))
  expect_false(isTRUE(all.equal(res_tl8$conc, res_tl12$conc)))

  # Given tlast equal to the data's Tlast matches automatic calculation on the
  # exact mono-exponential profile.
  res_auto <- superposition(conc = cc_exact, time = tt, tau = 6, n.tau = Inf)
  res_tlast_data <- superposition(
    conc = cc_exact, time = tt, tau = 6, n.tau = Inf,
    lambda.z = k, clast.pred = 0.3125, tlast = 12
  )
  expect_equal(res_tlast_data, res_auto, tolerance = 1e-12)
})

test_that("superposition() honors a given tlast with AUClast and AUCall", {
  tt <- c(0, 2, 4, 8, 12)
  cc_deviate <- c(0, 10, 5, 999, 0)

  # AUClast with tlast = 4 ignores samples at 8 and 12 (extrapolates as 0).
  res_last_n1 <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = 1,
    auc.type = "AUClast", lambda.z = 0.2, clast.pred = 5, tlast = 4
  )
  expect_equal(res_last_n1, data.frame(conc = c(0, 10, 5, 0), time = c(0, 2, 4, 6)))

  expect_warning(
    res_last_ss <- superposition(
      conc = cc_deviate, time = tt, tau = 6, n.tau = Inf,
      auc.type = "AUClast", lambda.z = 0.2, clast.pred = 5, tlast = 4
    ),
    regexp = "after tlast \\(4\\) with auc.type=\"AUClast\"",
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(res_last_ss, data.frame(conc = c(0, 10, 5, 0), time = c(0, 2, 4, 6)))

  # AUCall with an earlier tlast = 4 also ignores samples after tlast.
  res_all_n1 <- superposition(
    conc = cc_deviate, time = tt, tau = 6, n.tau = 1,
    auc.type = "AUCall", lambda.z = 0.2, clast.pred = 5, tlast = 4
  )
  expect_equal(res_all_n1, data.frame(conc = c(0, 10, 5, 0), time = c(0, 2, 4, 6)))

  expect_warning(
    res_all_ss <- superposition(
      conc = cc_deviate, time = tt, tau = 6, n.tau = Inf,
      auc.type = "AUCall", lambda.z = 0.2, clast.pred = 5, tlast = 4
    ),
    regexp = "after tlast \\(4\\) with auc.type=\"AUCall\"",
    class = "pknca_warning_superposition_zero_conc"
  )
  expect_equal(res_all_ss, data.frame(conc = c(0, 10, 5, 0), time = c(0, 2, 4, 6)))

  # AUCall with tlast equal to the observed Tlast keeps the trailing BLQ triangle.
  res_all_obs <- superposition(
    conc = d_method_conc, time = d_method_time, tau = 8, n.tau = 1,
    additional.times = 6.5, auc.type = "AUCall",
    lambda.z = log(2), clast.pred = 1, tlast = 6
  )
  expect_equal(
    res_all_obs,
    data.frame(conc = c(0, 4, 2, 8, 4, 2, 1, 0.5, 0, 0), time = c(0:6, 6.5, 7, 8))
  )

  # A middle BLQ followed by a later positive sample is dropped when tlast is
  # before it, while trailing BLQ samples after the last positive sample stay.
  res_mid_blq_early <- superposition(
    conc = c(0, 10, 0, 5, 0), time = 0:4, tau = 6, n.tau = 1,
    additional.times = 1.5, auc.type = "AUCall",
    lambda.z = 0.2, clast.pred = 10, tlast = 1
  )
  expect_equal(
    res_mid_blq_early,
    data.frame(conc = c(0, 10, 0, 0, 0, 0, 0), time = c(0, 1, 1.5, 2, 3, 4, 6))
  )
  res_mid_blq_last <- superposition(
    conc = c(0, 10, 0, 5, 0), time = 0:4, tau = 6, n.tau = 1,
    additional.times = 3.5, auc.type = "AUCall",
    lambda.z = 0.2, clast.pred = 5, tlast = 3
  )
  expect_equal(
    res_mid_blq_last,
    data.frame(conc = c(0, 10, 0, 5, 2.5, 0, 0), time = c(0, 1, 2, 3, 3.5, 4, 6))
  )
})

test_that("superposition() validates tlast against positive samples and clast.pred combinations", {
  # tlast between samples raises pknca_error_superposition_tlast_invalid for
  # every auc.type, naming only the supplied value.
  for (auc_type in c("AUCinf", "AUClast", "AUCall")) {
    expect_error(
      superposition(
        conc = c(0, 10, 5, 2), time = c(0, 1, 2, 4), tau = 12, n.tau = 1,
        auc.type = auc_type, lambda.z = 0.3, clast.pred = 3, tlast = 3
      ),
      regexp = "^`tlast` \\(3\\) must be the time of a sample with a concentration above 0\\.$",
      class = "pknca_error_superposition_tlast_invalid"
    )
  }

  # tlast on a BLQ sample (predose, middle, or trailing) or a dropped NA sample
  # raises pknca_error_superposition_tlast_invalid.
  expect_error(
    superposition(
      conc = c(0, 10, 5), time = c(0, 1, 2), tau = 4, n.tau = 1,
      lambda.z = 0.5, clast.pred = 8, tlast = 0
    ),
    regexp = "^`tlast` \\(0\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 0, 5), time = c(0, 1, 2, 4), tau = 12, n.tau = 1,
      lambda.z = 0.2, clast.pred = 1, tlast = 2
    ),
    regexp = "^`tlast` \\(2\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5, 0, 0), time = c(0, 1, 2, 4, 8), tau = 12, n.tau = 1,
      lambda.z = 0.2, clast.pred = 1, tlast = 4
    ),
    regexp = "^`tlast` \\(4\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5, NA), time = c(0, 1, 2, 4), tau = 12, n.tau = 1,
      lambda.z = 0.3, clast.pred = 5, tlast = 4
    ),
    regexp = "^`tlast` \\(4\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )

  # tlast outside the sample times or non-finite raises the same error class.
  expect_error(
    superposition(
      conc = c(0, 10, 5), time = c(0, 1, 2), tau = 6,
      lambda.z = 0.5, clast.pred = 5, tlast = -0.5
    ),
    regexp = "^`tlast` \\(-0\\.5\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5), time = c(0, 1, 2), tau = 6,
      lambda.z = 0.5, clast.pred = 5, tlast = 3
    ),
    regexp = "^`tlast` \\(3\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5), time = c(0, 1, 2), tau = 6,
      lambda.z = 0.5, clast.pred = 5, tlast = Inf
    ),
    class = "pknca_error_superposition_tlast_invalid"
  )
  expect_error(
    superposition(
      conc = 10, time = 0, tau = 6, check.blq = FALSE,
      lambda.z = 0.5, clast.pred = 10, tlast = 1
    ),
    class = "pknca_error_superposition_tlast_invalid"
  )

  # tlast matching a positive sample within floating-point time tolerance is
  # accepted (both above and below the exact sample time); just outside
  # tolerance is rejected.
  tt_fp <- c(0, 0.1, 0.3, 0.5)
  cc_fp <- c(0, 10, 5, 2)
  res_fp_exact <- superposition(
    conc = cc_fp, time = tt_fp, tau = 1, n.tau = 1,
    lambda.z = 1, clast.pred = 5, tlast = 0.3
  )
  expect_equal(
    superposition(
      conc = cc_fp, time = tt_fp, tau = 1, n.tau = 1,
      lambda.z = 1, clast.pred = 5, tlast = 0.1 + 0.2
    ),
    res_fp_exact,
    tolerance = 1e-12
  )
  expect_equal(
    superposition(
      conc = cc_fp, time = tt_fp, tau = 1, n.tau = 1,
      lambda.z = 1, clast.pred = 5, tlast = 0.3 - 1e-12
    ),
    res_fp_exact,
    tolerance = 1e-12
  )
  expect_equal(
    superposition(
      conc = c(0, 10, 5, 0), time = tt_fp, tau = 1, n.tau = 1,
      additional.times = 0.4, auc.type = "AUCall",
      lambda.z = 1, clast.pred = 5, tlast = 0.1 + 0.2
    ),
    data.frame(conc = c(0, 10, 5, 2.5, 0, 0), time = c(0, 0.1, 0.3, 0.4, 0.5, 1)),
    tolerance = 1e-12
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5), time = c(0, 1, 2), tau = 6,
      lambda.z = 0.5, clast.pred = 5, tlast = 2 + 1e-6
    ),
    regexp = "^`tlast` \\(2\\.000001\\) must be the time of a sample with a concentration above 0\\.$",
    class = "pknca_error_superposition_tlast_invalid"
  )

  # All-zero profiles still return 0 regardless of the finite numeric tlast,
  # while non-finite tlast still raises pknca_error_superposition_tlast_invalid.
  for (tl_zero in c(-1, 0, 1.5, 2, 99)) {
    expect_equal(
      superposition(
        conc = c(0, 0, 0), time = 0:2, tau = 4,
        lambda.z = 0.3, clast.pred = 1, tlast = tl_zero
      ),
      data.frame(conc = c(0, 0, 0, 0), time = c(0, 1, 2, 4))
    )
  }
  expect_error(
    superposition(
      conc = c(0, 0, 0), time = 0:2, tau = 4,
      lambda.z = 0.3, clast.pred = 1, tlast = Inf
    ),
    class = "pknca_error_superposition_tlast_invalid"
  )

  # PKNCAconc propagates pknca_error_superposition_tlast_invalid from workers.
  o_conc_tlast <- PKNCAconc(
    data.frame(
      id = rep(1:2, each = 4),
      time = rep(c(0, 1, 2, 4), 2),
      conc = c(0, 10, 5, 2, 0, 20, 10, 4)
    ),
    conc ~ time | id
  )
  expect_error(
    superposition(
      o_conc_tlast, tau = 6, n.tau = 1,
      lambda.z = 0.3, clast.pred = 5, tlast = 3
    ),
    class = "pknca_error_superposition_tlast_invalid"
  )

  # Logical clast.pred (TRUE, FALSE, NA) cannot be combined with lambda.z.
  expect_error(
    superposition(
      conc = c(0, 10, 5, 2), time = c(0, 1, 2, 4), tau = 12,
      lambda.z = 0.3, clast.pred = TRUE, tlast = 4
    ),
    class = "pknca_error_superposition_lambdaz_clast_tlast_incomplete"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5, 2), time = c(0, 1, 2, 4), tau = 12,
      lambda.z = 0.3, clast.pred = FALSE, tlast = 4
    ),
    class = "pknca_error_superposition_lambdaz_clast_tlast_incomplete"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5, 2), time = c(0, 1, 2, 4), tau = 12,
      lambda.z = 0.3, clast.pred = TRUE
    ),
    class = "pknca_error_superposition_lambdaz_clast_tlast_incomplete"
  )
  expect_error(
    superposition(
      conc = c(0, 10, 5, 2), time = c(0, 1, 2, 4), tau = 12,
      lambda.z = 0.3, clast.pred = NA, tlast = 4
    ),
    class = "pknca_error_superposition_lambdaz_clast_tlast_incomplete"
  )

  # clast.pred = TRUE without lambda.z uses the predicted Clast from half.life,
  # differing from clast.pred = FALSE (observed Clast) on a noisy tail.
  cc_noisy <- c(0, 10, 6, 3.2, 2.1, 1.0)
  tt_noisy <- c(0, 1, 2, 4, 6, 8)
  hl_noisy <- pk.calc.half.life(cc_noisy, tt_noisy)
  res_obs <- superposition(
    conc = cc_noisy, time = tt_noisy, tau = 12, n.tau = 1, clast.pred = FALSE
  )
  res_pred <- superposition(
    conc = cc_noisy, time = tt_noisy, tau = 12, n.tau = 1, clast.pred = TRUE
  )
  expect_equal(
    res_obs$conc[res_obs$time == 12],
    1.0 * exp(-hl_noisy$lambda.z * 4),
    tolerance = 1e-12
  )
  expect_equal(
    res_pred$conc[res_pred$time == 12],
    hl_noisy$clast.pred * exp(-hl_noisy$lambda.z * 4),
    tolerance = 1e-12
  )
  expect_false(isTRUE(all.equal(res_obs$conc[7], res_pred$conc[7])))
})
