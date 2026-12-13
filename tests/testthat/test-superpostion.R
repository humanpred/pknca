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
  
  # steady.state.tol scalar
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=c(1, 2)),
               regexp="Must have length 1")
  # steady.state.tol numeric
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol="1"),
               regexp="Must be of type 'number'")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol="1"),
               regexp="Must be of type 'number'")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=factor("1")),
               regexp="Must be of type 'number'")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=NA),
               regexp="May not be NA")

  # steady.state.tol range
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=0),
               regexp="steady.state.tol must be between 0 and 1, exclusive.")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=1),
               regexp="steady.state.tol must be between 0 and 1, exclusive.")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=-1),
               regexp="steady.state.tol must be between 0 and 1, exclusive.")
  expect_error(superposition(conc=c(0, 2), time=c(0, 1), tau=24,
                             steady.state.tol=2),
               regexp="steady.state.tol must be between 0 and 1, exclusive.")
  suppressWarnings(
    expect_warning(
      superposition(conc=c(0, 2), time=c(0, 1), tau=24, steady.state.tol=0.1),
      regexp="steady.state.tol is usually <= 0.01",
      fixed=TRUE
    )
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
    fixed=TRUE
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
  # positive and steady-state is reached silently within steady.state.tol.
  expect_silent(
    v_aucinf <- superposition(conc=d_theoph_6$conc, time=d_theoph_6$Time, tau=24)
  )
  expect_equal(
    v_aucinf,
    data.frame(
      conc=c(1.03341891793282, 2.29920994631984, 4.06211301957492,
             7.37417409784126, 7.18471724566314, 6.28536201936919,
             5.60623950426031, 4.57894872451772, 3.91996536761872,
             3.13720129253031, 1.04731948046261, 1.03361737415698),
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

test_that("superposition errors instead of hanging when steady-state cannot be reached", {
  # A negligible lambda.z makes each added dosing interval contribute ~clast,
  # so the relative change shrinks only like 1/n.tau and steady.state.tol=1e-8
  # cannot be reached within the iteration cap.
  expect_error(
    superposition(
      conc=c(0, 1, 0.5), time=0:2, tau=1,
      lambda.z=1e-8, clast.pred=0.5, tlast=2,
      steady.state.tol=1e-8
    ),
    regexp="Superposition did not reach steady-state within 10000 dosing intervals",
    fixed=TRUE
  )
})

test_that("superposition warns about structural zeros for a single profile (issue 580)", {
  # superposition.PKNCAconc() runs each subject through parallel::mclapply(),
  # which forks everywhere except Windows, and a warning raised in a forked
  # worker never reaches the parent; the method collects them with
  # purrr::quietly() and re-emits them.  The PKNCAconc test above cannot show
  # that on Windows, where mclapply() falls back to lapply(), so pin the
  # underlying warning here where it is raised.
  d_theoph_6 <- datasets::Theoph[datasets::Theoph$Subject == 6, ]
  expect_warning(
    v_6 <-
      superposition(
        conc=d_theoph_6$conc, time=d_theoph_6$Time,
        tau=24, auc.type="AUClast", check.blq=FALSE
      ),
    regexp="Zero concentrations remain in the steady-state superposition profile",
    fixed=TRUE
  )
  expect_equal(nrow(v_6), 12)
  expect_true(all(is.finite(v_6$conc)))
})

test_that("superposition.PKNCAconc re-emits everything its workers produce (issue 580)", {
  # parallel::mclapply() forks everywhere except Windows, and conditions raised
  # in a forked worker never reach the parent.  purrr::quietly() collects the
  # warnings, messages, and printed output so the method can re-emit them.
  # Mock the calculation so all three are produced regardless of the data.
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
    166.7860832,
    tolerance = 1e-6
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

test_that("superposition steady-state stopping rule achieves steady.state.tol for long half-lives", {
  tau <- 24
  tt <- c(0, 1, 6, 12, 24)
  for (thalf in c(100, 500, 1200)) {
    k <- log(2) / thalf
    cc <- c(0, exp(-k * tt[-1]))
    analytic_tau <- exp(-k * tau) / (1 - exp(-k * tau))
    for (tol in c(1e-3, 1e-5)) {
      res <-
        superposition(
          conc = cc, time = tt, tau = tau, n.tau = Inf,
          steady.state.tol = tol,
          lambda.z = k, clast.pred = exp(-k * 24), tlast = 24,
          method = "linear"
        )
      obs_tau <- res$conc[res$time == tau]
      obs_zero <- res$conc[res$time == 0]
      expect_lt(abs(obs_tau - analytic_tau) / analytic_tau, tol)
      expect_lt(abs(obs_zero - analytic_tau) / analytic_tau, tol)
    }
  }
  # Also verify when lambda.z is estimated automatically rather than supplied
  k_100 <- log(2) / 100
  cc_100 <- c(0, exp(-k_100 * tt[-1]))
  analytic_100 <- exp(-k_100 * tau) / (1 - exp(-k_100 * tau))
  res_auto <-
    superposition(
      conc = cc_100, time = tt, tau = tau, n.tau = Inf,
      steady.state.tol = 1e-3, method = "linear"
    )
  expect_lt(
    abs(res_auto$conc[res_auto$time == tau] - analytic_100) / analytic_100,
    1e-3
  )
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
      steady.state.tol = 1e-3,
      lambda.z = k, clast.pred = exp(-k * 24), tlast = 24,
      method = "linear"
    )
  # The third interval (times 48 to 72 after the dose) is the first entirely
  # after Tlast (24)
  expect_equal(superposition_interp_calls$n, 3L)
  expect_lt(
    abs(res$conc[res$time == tau] - analytic_tau) / analytic_tau,
    1e-3
  )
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
  expect_equal(res_delay$conc[res_delay$time == 0], expected_delay, tolerance = 1e-3)
  expect_equal(res_delay$conc[res_delay$time == 2], expected_delay, tolerance = 1e-3)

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
    tolerance = 1e-3
  )

  # Direct degenerate checks on superposition_remaining_tol()
  expect_identical(
    superposition_remaining_tol(
      conc = numeric(0), inc.conc = numeric(0),
      lambda.z = 0.1, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    NA_real_
  )
  expect_identical(
    superposition_remaining_tol(
      conc = c(1, NA_real_), inc.conc = c(0.1, 0.1),
      lambda.z = 0.1, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    NA_real_
  )
  expect_identical(
    superposition_remaining_tol(
      conc = c(0, 0), inc.conc = c(0, 0),
      lambda.z = 0.1, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    0
  )
  expect_identical(
    superposition_remaining_tol(
      conc = 10, inc.conc = 1,
      lambda.z = 0.1, tau = 24, auc.type = "AUCinf", past.tail = FALSE
    ),
    Inf
  )
  expect_identical(
    superposition_remaining_tol(
      conc = 10, inc.conc = 1,
      lambda.z = NA_real_, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    Inf
  )
  expect_identical(
    superposition_remaining_tol(
      conc = 10, inc.conc = 1,
      lambda.z = Inf, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    0
  )
  expect_equal(
    superposition_remaining_tol(
      conc = 10, inc.conc = 1,
      lambda.z = 0.1, tau = 24, auc.type = "AUCinf", past.tail = TRUE
    ),
    0.1 / expm1(2.4)
  )
})
