# expected errors ####

## interpolate.conc expected errors ####

test_that("interpolate.conc expected errors", {
  # Ensure that it is an error to extrapolate past the last point.
  expect_error(
    interpolate.conc(
      conc=c(0, 1, 0.5, 1, 0),
      time=0:4,
      time.out=5,
      method="lin up/log down"
    ),
    regexp="`interpolate.conc()` does not extrapolate, use `interp.extrap.conc()`",
    fixed=TRUE
  )
  # Change documentation when this is not true
  expect_error(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=0:1
    ),
    regexp="Assertion on 'time.out' failed: Must have length 1."
  )

  expect_error(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=0.5,
      method="this doesn't work"
    ),
    regexp=tryCatch(expr={
      match.arg("foo", choices=c("lin up/log down", "linear"))
    },
    error=function(e) e)$message,
    fixed=TRUE,
    info="Confirm that invalid interpolation methods are an error."
  )

  expect_error(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=0.5,
      conc.origin=1:2
    ),
    regexp="Assertion on 'conc.origin' failed: Must have length 1."
  )
  expect_error(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=0.5,
      conc.origin="A"
    ),
    regexp="Assertion on 'conc.origin' failed: Must be of type 'number', not 'character'."
  )
  expect_error(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=0.5,
      conc.origin=factor("A")
    ),
    regexp="Assertion on 'conc.origin' failed: Must be of type 'number', not 'factor'."
  )

  expect_error(
    interpolate.conc(
      conc=c(NA, 1),
      time=c(0, 1),
      time.out=0.5,
      check=FALSE
    )
  )

  # When tlast is before the end of the data, do not extrapolate
  expect_error(
    interpolate.conc(
      conc=c(1, 2, 0),
      time=0:2,
      time.out=1.5
    ),
    regexp="`interpolate.conc()` only works through Tlast, please use `interp.extrap.conc()` to combine both interpolation and extrapolation.",
    fixed=TRUE
  )
})

## extrapolate.conc expected errors ####

test_that("extrapolate.conc expected errors", {
  # Confirm that the auc.type must be AUCinf, AUClast, AUCall
  expect_error(
    extrapolate.conc(
      conc=1,
      time=1,
      time.out=2,
      auc.type="wrong"
    ),
    regexp="`auc.type` must be one of 'AUCinf', 'AUClast', or 'AUCall'"
  )

  # Confirm that time.out may only be a scalar
  expect_error(
    extrapolate.conc(
      conc=1,
      time=1,
      time.out=c(2, 3),
      auc.type="AUCinf"
    ),
    regexp="Only one time.out value may be estimated at once."
  )
  # Confirm that it is an error to extrapolate at or before Tlast
  expect_error(
    extrapolate.conc(
      conc=1,
      time=1,
      time.out=0.5,
      auc.type="AUCinf"
    ),
    regexp="extrapolate.conc can only work beyond Tlast, please use interp.extrap.conc to combine both interpolation and extrapolation."
  )
  expect_error(
    extrapolate.conc(
      conc=1,
      time=1,
      time.out=1,
      auc.type="AUCinf"
    ),
    regexp="extrapolate.conc can only work beyond Tlast, please use interp.extrap.conc to combine both interpolation and extrapolation."
  )
})

## interp.extrap.conc expected errors ####

test_that("interp.extrap.conc expected errors", {
  # Check inputs
  expect_error(
    interp.extrap.conc(
      conc=c(0, 1, 0.5, 1, 0),
      time=0:4,
      time.out=numeric(),
      method="lin up/log down"
    ),
    regexp="time.out must be a vector with at least one element"
  )
})

## interp.extrap.conc.dose expected errors ####

test_that("interp.extrap.conc.dose expected errors", {
  # Check inputs
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose="foo",
      duration.dose=NA,
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="route.dose must be either 'extravascular' or 'intravascular'",
    info="Route must be valid"
  )
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose=factor("foo"),
      duration.dose=NA,
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="route.dose must be either 'extravascular' or 'intravascular'",
    info="Route must be valid (as a factor)"
  )
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose=c("extravascular", "extravascular"),
      duration.dose=NA,
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="route.dose must either be a scalar or the same length as time.dose",
    info="Route must have the correct length"
  )
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose="extravascular",
      duration.dose="A",
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="duration.dose must be NA or a number.",
    info="duration.dose must be NA or a number (character)."
  )
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose="extravascular",
      duration.dose=factor("A"),
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="duration.dose must be NA or a number.",
    info="duration.dose must be NA or a number (factor)."
  )
  expect_error(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      route.dose="extravascular",
      duration.dose=c(1, NA),
      time.out=c(-1, -0.1, 0, 0.1, 7),
      out.after=FALSE
    ),
    regexp="duration.dose must either be a scalar or the same length as time.dose",
    info="duration.dose must match the length of time.dose or be a scalar."
  )
})

# interpolate.conc ####

test_that("interpolate.conc", {
  # Confirm that interpolating between all zeros results in zero
  interp_method <- c("linear", "lin up/log down")
  for (n in interp_method) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 0),
        time=0:1,
        time.out=0,
        method=n
      ),
      0,
      info=paste("all zero", n)
    )
  }

  # Confirm that interpolating to a given point results in the point itself
  interpolations <-
    list(
      linear=0,
      "lin up/log down"=0
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1),
        time=0:1,
        time.out=0,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  interpolations <-
    list(
      linear=1,
      "lin up/log down"=1
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1),
        time=0:1,
        time.out=1,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  # Confirm that interpolating to a given point when that point is NA gives a
  # interpolates as expected.
  interpolations <-
    list(
      linear=1,
      "lin up/log down"=1
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, NA, 1),
        time=0:3,
        time.out=2,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  # Slightly less trivial tests
  interpolations <-
    list(
      linear=0.5,
      "lin up/log down"=0.5
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, 0),
        time=0:2,
        time.out=0.5,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  interpolations <-
    list(
      linear=1.75,
      "lin up/log down"=2^0.75
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 2, 1),
        time=0:2,
        time.out=1.25,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }
  # Relative time is the only thing that matters.  Negative time
  # values are fine.
  interpolations <-
    list(
      linear=1.75,
      "lin up/log down"=2^0.75
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 2, 1),
        time=seq(-10, -8, by=1),
        time.out=-8.75,
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }
  # Ensure that linear-up/log down interpolation works linearly for the "up"
  # even if it is after a down.
  interpolations <-
    list(
      linear=0.25,
      "lin up/log down"=0.25
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, 0, 1, 0),
        time=0:4,
        time.out=2.25,
        conc.blq="keep",
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  # Ensure that interpolation with linear works with a BLQ in the middle: going
  # down and up from that BLQ
  interpolations <-
    list(
      linear=0.5,
      "lin up/log down"=0.5
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, 0, 1, 0),
        time=0:4,
        time.out=1.5,
        conc.blq="keep",
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  interpolations <-
    list(
      linear=0.5,
      "lin up/log down"=0.5
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, 0, 1, 0),
        time=0:4,
        time.out=2.5,
        conc.blq="keep",
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }

  # Ensure that conc.blq is appropriately observed
  interpolations <-
    list(
      linear=1,
      "lin up/log down"=1
    )
  for (n in names(interpolations)) {
    expect_equal(
      interpolate.conc(
        conc=c(0, 1, 0, 1, 0),
        time=0:4,
        time.out=2.25,
        conc.blq="drop",
        method=n
      ),
      interpolations[[n]],
      info=n
    )
  }
  # Ensure that the "log down" part works, too.
  expect_equal(
    interpolate.conc(
      conc=c(0, 1, 0.5, 1, 0),
      time=0:4,
      time.out=1.5,
      method="lin up/log down"),
    exp(mean(log(c(1, 0.5))))
  )

  # Confirm that extrapolating before the first time uses conc.origin
  expect_equal(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=-1),
    0,
    info="conc.origin defaults to zero"
  )
  expect_equal(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=-1,
      conc.origin=NA),
    NA,
    info="conc.origin is honored as NA"
  )
  expect_equal(
    interpolate.conc(
      conc=0:1,
      time=0:1,
      time.out=-1,
      conc.origin=5
    ),
    5,
    info="conc.origin is honored as a number"
  )

  # expect_equal(
  #   interpolate.conc(
  #     conc=c(NA, 1, 2),
  #     time=c(0, 1, 2),
  #     time.out=1.5,
  #     check=FALSE
  #   ),
  #   1.5,
  #   info="Skipping the checks with an NA, but not bounding the interpolation gives the expected value."
  # )

  # by default, zeros in the middle are omitted
  expect_equal(
    interpolate.conc(
      conc=c(0, 1, 2, 0, 1, 0),
      time=0:5,
      time.out=3,
      conc.blq=NULL
    ),
    exp(mean(log(c(2, 1))))
  )
  # Zeros in the middle are accurately interpolated
  expect_equal(
    interpolate.conc(
      conc=c(0, 1, 2, 0, 1, 0),
      time=0:5,
      time.out=2.5,
      conc.blq=0
    ),
    1
  )
  # interpolation works with the "zero" method of interpolation
  expect_equal(
    interpolate.conc(
      conc=c(0, 1, 2, 0, 0, 1, 0),
      time=0:6,
      time.out=3.5,
      conc.blq=0
    ),
    0
  )
})

# extrapolate.conc ####

test_that("extrapolate.conc", {
  # Ensure that if Clast is NA that the extrapolated concentration is NA.
  expect_warning(
    v1 <-
      extrapolate.conc(
        conc=NA,
        time=1,
        time.out=2,
        auc.type="AUCinf"
      ),
    regexp="All concentration data are missing"
  )
  expect_equal(v1, NA)

  # Extrapolating AUClast is always 0
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 0),
      time=1:3,
      time.out=4,
      auc.type="AUClast"
      ),
    0
  )
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 0),
      time=1:3,
      time.out=2.5,
      auc.type="AUClast"
    ),
    0
  )

  # Extrapolating AUCall after the last value and it is 0 is 0
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 0),
      time=1:3,
      time.out=4,
      auc.type="AUCall"
    ),
    0
  )

  # Extrapolating AUCall after the last value and it is nonzero is 0
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 1),
      time=1:3,
      time.out=4,
      lambda.z=2,
      auc.type="AUCall"
    ),
    0
  )

  # Extrapolating AUCall between Tlast and the first BLQ is a linear
  # interpolation.
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 0),
      time=1:3,
      time.out=2.5,
      auc.type="AUCall"
    ),
    0.5
  )

  # Extrapolating AUCinf between the Clast value and a 0 ignores the
  # 0.
  expect_equal(
    extrapolate.conc(
      conc=c(0, 1, 0),
      time=1:3,
      time.out=2.5,
      lambda.z=1,
      auc.type="AUCinf"
    ),
    1*exp(-1*0.5)
  )

  # A slightly less trivial example
  expect_equal(
    extrapolate.conc(
      conc=c(0, 5, 0),
      time=1:3,
      time.out=2.5,
      lambda.z=3,
      auc.type="AUCinf"
    ),
    5*exp(-3*0.5)
  )

  # Extrapolating AUCinf with lambda.z=NA is NA.
  expect_equal(
    extrapolate.conc(
      conc=c(0, 5, 0),
      time=1:3,
      time.out=2.5,
      lambda.z=NA,
      auc.type="AUCinf"
    ),
    NA_real_
  )

  # Extrapolating with all NA is NA.
  expect_warning(
    expect_equal(
      extrapolate.conc(
        conc=rep(NA, 3),
        time=1:3,
        time.out=2.5,
        lambda.z=NA,
        auc.type="AUCinf"
      ),
      NA
    ),
    class = "pknca_warning_all_concentration_missing"
  )

  # Ensure that extrapolation beyond the last point works if the last point is 0
  extrapolations <-
    list(
      AUCinf=exp(-2),
      AUCall=0,
      AUClast=0
    )
  for (n in names(extrapolations)) {
    expect_equal(
      extrapolate.conc(
        conc=c(0, 1, 0.5, 1, 0),
        time=0:4, 5,
        lambda.z=1,
        auc.type=n
      ),
      extrapolations[[n]],
      info=n
    )
  }

  # Ensure that extrapolation to the last point of 0 works
  extrapolations <-
    list(
      AUCinf=exp(-1),
      AUCall=0,
      AUClast=0
    )
  for (n in names(extrapolations)) {
    expect_equal(
      extrapolate.conc(
        conc=c(0, 1, 0.5, 1, 0),
        time=0:4, 4,
        lambda.z=1,
        auc.type=n
      ),
      extrapolations[[n]],
      info=n
    )
  }

  # Ensure that extrapolation between the last points with the last point 0 works
  extrapolations <-
    list(
      AUCinf=exp(-0.5),
      AUCall=0.5,
      AUClast=0
    )
  for (n in names(extrapolations)) {
    expect_equal(
      extrapolate.conc(
        conc=c(0, 1, 0.5, 1, 0),
        time=0:4, 3.5,
        lambda.z=1,
        auc.type=n
      ),
      extrapolations[[n]],
      info=n
    )
  }
})

test_that("extrapolate.conc with AUCall goes down over time (#249)", {
  expect_equal(
    extrapolate.conc(
      conc = c(1, 0), time = 0:1,
      time.out = 0.75,
      clast = 1,
      auc.type = "AUCall"
    ),
    0.25
  )
})

# interp.extrap.conc ####

test_that("interp.extrap.conc", {
  # All zeros always interpolates to all zeros
  expect_equal(
    interp.extrap.conc(
      conc=c(0, 0, 0),
      time=0:2,
      time.out=c(0, 0.5, 2.5),
      method="lin up/log down"
    ),
    rep(0, 3)
  )

  # Ensure that data checking works correctly
  expect_equal(
    interp.extrap.conc(
      conc=c(0, 1, 0.5, 1, 0),
      time=0:4,
      time.out=1.5,
      method="lin up/log down"
    ),
    exp(mean(log(c(1, 0.5))))
  )

  # Ensure that NA for time.out results in NA output
  expect_warning(
    expect_equal(
      interp.extrap.conc(
        conc=c(0, 1, 0.5, 1, 0),
        time=0:4,
        time.out=c(1.5, NA),
        method="lin up/log down"
      ),
      c(exp(mean(log(c(1, 0.5)))), NA)
    )
  )

  # Ensure a warning with NA for time.out
  expect_warning(
    interp.extrap.conc(
      conc=c(0, 1, 0.5, 1, 0),
      time=0:4,
      time.out=c(1.5, NA),
      method="lin up/log down"
    ),
    regexp="An interpolation/extrapolation time is NA"
  )
})

# interp.extrap.conc.dose ####

test_that("interp.extrap.conc.dose handles all eventualities", {
  event_choices <- unlist(event_choices_interp.extrap.conc.dose, use.names=FALSE)
  eventualities <-
    expand.grid(
      event_before=setdiff(event_choices, "output_only"),
      event=setdiff(event_choices, "none"),
      event_after=setdiff(event_choices, "output_only")
    )
  eventualities$method <- NA_character_
  for (nm in names(interp.extrap.conc.dose.select)) {
    mask_selected <-
      do.call(
        interp.extrap.conc.dose.select[[nm]]$select,
        list(x=eventualities)
      )
    expect_true(
      any(mask_selected),
      info=sprintf("interp.extrap.conc.dose.select[[%s]] matched at least one eventuality", nm)
    )
    expect_true(
      !any(mask_selected & !is.na(eventualities$method)),
      info=sprintf("interp.extrap.conc.dose.select[[%s]] overlapped with another method.", nm)
    )
    eventualities$method[mask_selected] <- nm
    # if (interactive()) {
    #   cat(sprintf("%d/%d rows filled at %s\n", sum(!is.na(eventualities$method)), nrow(eventualities), nm))
    # }
  }
  expect_false(
    any(is.na(eventualities$method)),
    info="interp.extrap.conc.dose.select matched all eventualities"
  )
})

test_that("interp.extrap.conc.dose", {
  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=-2,
      check=FALSE
    ),
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=-2
    ),
    info="Check is respected"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=-2
    ),
    structure(0, Method="Before all events"),
    info="Interpolation before all events yields conc.origin which defaults to zero."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      conc.origin=NA,
      time.out=-2),
    structure(NA_real_, Method="Before all events"),
    info="Interpolation before all events yields conc.origin respecting its input."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=-1
    ),
    structure(0, Method="Observed concentration"),
    info="When there is a concentration measurement at a time point, it is returned."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=-0.1
    ),
    structure(0, Method="Extrapolation"),
    info="When the previous measurement is zero and there is no dose between, it is returned."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=0),
    structure(0, Method="Extrapolation"),
    info="When the previous measurement is zero it is at the time of the dose, zero is returned."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=0.1
    ),
    structure(0.1, Method="Dose before, concentration after without a dose"),
    info="Extrapolation to a dose then interpolation between the dose and the next time works."
  )

  # expect_equal(
  #   expect_warning(
  #       interp.extrap.conc.dose(
  #         conc=c(0, 1, 2, 1, 0.5, 0.25),
  #         time=c(-1, 1:5),
  #         time.dose=c(0, 0.1),
  #         time.out=0.2
  #       ),
  #       regexp="Cannot interpolate between two doses or after a dose without a concentration after the first dose.",
  #       fixed=TRUE,
  #       info="Two doses in a row generates a warning"
  #   ),
  #   structure(NA_real_, Method="Dose before, concentration after without a dose"),
  #   info="Extrapolation to a dose then interpolation between the dose and the next time gives NA when the dose is NA."
  # )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=5
    ),
    structure(0.25, Method="Observed concentration"),
    info="Copy from after the dose."
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=7
    ),
    structure(NA_real_, Method="Extrapolation"),
    info="Extrapolation without lambda.z gives NA result"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=7,
      lambda.z=log(2)
    ),
    structure(0.0625, Method="Extrapolation"),
    info="Extrapolation with lambda.z gives result"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=0:2,
      time=0:2,
      time.dose=0,
      time.out=0.5
    ),
    structure(0.5, Method="Interpolation"),
    info="Interpolation works"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0:2, 1),
      time=0:3,
      time.dose=0,
      time.out=2.5,
      method="linear"
    ),
    structure(1.5, Method="Interpolation"),
    info="Interpolation respects method"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=0:2,
      time=0:2,
      time.dose=0,
      route.dose="intravascular",
      time.out=0,
      duration.dose=0,
      out.after=FALSE
    ),
    structure(0, Method="Observed concentration"),
    info="Observed before IV bolus"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=0:2,
      time=0:2,
      time.dose=0,
      route.dose="intravascular",
      time.out=0,
      duration.dose=0,
      out.after=TRUE
    ),
    structure(1, Method="Immediately after an IV bolus with a concentration next"),
    info="Observed after IV bolus, one concentration"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 2, 1),
      time=0:2,
      time.dose=0,
      route.dose="intravascular",
      time.out=0,
      duration.dose=0,
      out.after=TRUE
    ),
    structure(4, Method="Immediately after an IV bolus with a concentration next"),
    info="Observed after IV bolus, two concentrations"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(2, 1),
      time=1:2,
      time.dose=0,
      route.dose="intravascular",
      time.out=0.5,
      duration.dose=0
    ),
    structure(2*sqrt(2), Method="After an IV bolus with a concentration next"),
    info="After IV bolus, two concentrations"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=2,
      time=1,
      time.dose=0,
      route.dose="intravascular",
      time.out=0.5,
      duration.dose=0
    ),
    structure(2, Method="After an IV bolus with a concentration next"),
    info="After IV bolus, one concentration"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=c(-2, 2)
      ),
    structure(
      c(0, 2),
      Method=c("Before all events", "Observed concentration")
    ),
    info="Outputs are in the same order as inputs (initially sorted)"
  )

  expect_equal(
    interp.extrap.conc.dose(
      conc=c(0, 1, 2, 1, 0.5, 0.25),
      time=c(-1, 1:5),
      time.dose=0,
      time.out=c(2, -2)
    ),
    structure(
      c(2, 0),
      Method=c("Observed concentration", "Before all events")
    ),
    info="Outputs are in the same order as inputs (reverse sorted time.out)"
  )
})

test_that("interp.extrap.conc.dose warns only about the requested times", {
  conc <- c(9, 8, 6, 4, 2.8)
  time <- c(0.5, 1, 2, 4, 6)
  # The IV bolus at 12 has no concentration after it, but only time 0 (before
  # the first dose) is requested
  expect_no_warning(
    v_before <-
      interp.extrap.conc.dose(
        conc = conc, time = time, time.dose = c(0, 12),
        route.dose = "intravascular", duration.dose = 0, time.out = 0
      )
  )
  expect_equal(v_before, structure(0, Method = "Before all events"))
  # Requesting the time immediately after that bolus still warns
  expect_warning(
    v_after <-
      interp.extrap.conc.dose(
        conc = conc, time = time, time.dose = c(0, 12),
        route.dose = "intravascular", duration.dose = 0,
        time.out = 12, out.after = TRUE
      ),
    regexp = "Cannot interpolate immediately after an IV bolus without a concentration next.: 1 data points",
    fixed = TRUE,
    class = "pknca_warning_interp_extrap_conc_dose"
  )
  expect_equal(
    v_after,
    structure(NA_real_, Method = "Immediately after an IV bolus without a concentration next")
  )
  # The count is of the requested times
  expect_warning(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(13, 14), out.after = TRUE
    ),
    regexp = "Cannot interpolate after an IV bolus without a concentration next.: 2 data points",
    fixed = TRUE,
    class = "pknca_warning_interp_extrap_conc_dose"
  )
})

test_that("extrapolation starts from a BLQ value after Tlast that conc.blq replaces with a number", {
  conc <- c(0, 5, 9, 12, 10, 5, 1.6, 0)
  time <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  o <- list(conc.blq = list(first = "keep", middle = "drop", last = 0.5))
  expect_equal(extrapolate.conc(conc, time, time.out = 30, lambda.z = 0.1, options = o), 0.5 * exp(-0.1 * 6))
  expect_equal(
    interp.extrap.conc(conc, time, time.out = c(6, 30), lambda.z = 0.1, options = o),
    c(interpolate.conc(conc, time, time.out = 6, options = o), 0.5 * exp(-0.1 * 6))
  )
  # With the default options, the extrapolation starts from 1.6 at 12
  expect_equal(extrapolate.conc(conc, time, time.out = 30, lambda.z = 0.1), 1.6 * exp(-0.1 * 18))
})

test_that("interpolation after a dose ignores earlier doses that have no concentration", {
  # The doses at 0 and 24 come before any concentration (at 0) or follow one
  # without a half-life to extrapolate with (at 24), so neither has a
  # concentration when the time just after the dose at 48 is interpolated
  args <-
    list(
      conc = c(4, 2, 1, 0.5, 3, 1.5), time = c(25, 28, 36, 47.9, 50, 54),
      route.dose = "extravascular", duration.dose = NA, time.out = 49
    )
  method <- "Dose before, concentration after without a dose"
  # The concentration at the dose at 48 is extrapolated from 47.9, then
  # interpolated (linear up) to 3 at 50
  expected <- structure((0.5 * exp(-0.1 * 0.1) + 3) / 2, Method = method)
  expect_equal(do.call(interp.extrap.conc.dose, c(args, list(time.dose = c(24, 48), lambda.z = 0.1))), expected)
  expect_equal(do.call(interp.extrap.conc.dose, c(args, list(time.dose = c(0, 24, 48), lambda.z = 0.1))), expected)
  # Without a half-life, the concentration at the dose at 48 is unknown
  expect_equal(
    do.call(interp.extrap.conc.dose, c(args, list(time.dose = c(0, 24, 48)))),
    structure(NA_real_, Method = method)
  )
  # With two doses at the same time, either may have the concentration
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(0, 0.8, 4.4, 1.1), time = c(3, 6, 7, 8), time.dose = c(4, 4),
      time.out = 4, out.after = TRUE, lambda.z = 0.1, check = FALSE
    ),
    structure(0, Method = method)
  )
  # Interpolation to a zero after the dose uses the whole profile's Tlast: the
  # concentration at the dose at 1 (2.8 extrapolated over 1 hour), then log
  # down to 0 at 5 is linear (a zero end)
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(2.8, 0, 2.9, 4.4), time = c(0, 5, 8, 12), time.dose = c(1, 6, 9),
      time.out = 4, lambda.z = 0.1, check = FALSE
    ),
    structure(2.8 * exp(-0.1) * (5 - 4) / (5 - 1), Method = method)
  )
})

test_that("interp.extrap.conc and interpolate.conc return NA for all-NA/empty and 0 for all-zero", {
  funs <- list(interp.extrap.conc, interpolate.conc)
  for (fun in funs) {
    # All-NA concentrations
    expect_warning(
      res_na <- fun(
        conc = c(NA_real_, NA_real_), time = c(0, 1), time.out = 0.5
      ),
      class = "pknca_warning_all_concentration_missing"
    )
    expect_identical(res_na, NA_real_)

    # Single NA point
    expect_warning(
      res_single_na <- fun(conc = NA_real_, time = 0, time.out = 0),
      class = "pknca_warning_all_concentration_missing"
    )
    expect_identical(res_single_na, NA_real_)

    # Empty concentrations
    expect_warning(
      expect_warning(
        res_empty <- fun(conc = numeric(0), time = numeric(0), time.out = 0.5),
        class = "pknca_warning_no_time"
      ),
      class = "pknca_warning_no_concentration"
    )
    expect_identical(res_empty, NA_real_)

    # All-BLQ dropped by conc.blq = "drop"
    expect_identical(
      fun(conc = c(0, 0), time = c(0, 1), time.out = 0.5, conc.blq = "drop"),
      NA_real_
    )

    # All-NA with check = FALSE
    expect_identical(
      fun(
        conc = c(NA_real_, NA_real_), time = c(0, 1), time.out = 0.5,
        check = FALSE
      ),
      NA_real_
    )

    # Controls: all-zero and single zero return 0
    expect_identical(
      fun(conc = c(0, 0), time = c(0, 1), time.out = 0.5),
      0
    )
    expect_identical(
      fun(conc = 0, time = 0, time.out = 0),
      0
    )
  }

  # Vector time.out for interp.extrap.conc preserves length
  expect_warning(
    res_vec_na <- interp.extrap.conc(
      conc = c(NA_real_, NA_real_), time = c(0, 1), time.out = c(0.5, 2)
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_identical(res_vec_na, c(NA_real_, NA_real_))
  expect_identical(
    interp.extrap.conc(conc = c(0, 0), time = c(0, 1), time.out = c(0.5, 2)),
    c(0, 0)
  )
})

test_that("interp.extrap.conc.dose() gives NA when no concentration is measured", {
  expected <- structure(c(NA_real_, NA_real_), Method = rep("No concentration data", 2))
  expect_warning(
    ret_na <-
      interp.extrap.conc.dose(
        conc = c(NA_real_, NA_real_), time = c(0, 1), time.dose = 0,
        time.out = c(0.5, 2), route.dose = "extravascular", duration.dose = NA
      ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(ret_na, expected)
  warnings_empty <-
    testthat::capture_warnings(
      ret_empty <-
        interp.extrap.conc.dose(
          conc = numeric(0), time = numeric(0), time.dose = 0,
          time.out = c(0.5, 2), route.dose = "extravascular", duration.dose = NA
        )
    )
  expect_equal(warnings_empty, c("No concentration data given", "No time data given"))
  expect_equal(ret_empty, expected)
})

test_that("interp.extrap.conc.dose includes the trough measured at the next dose", {
  # Log down from 5 at 2 to the trough of 2 at the next dose (12), at 6
  res_s01 <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 2, 12, 6),
      time = c(0, 1, 2, 12, 13, 14),
      time.dose = c(0, 12),
      time.out = 6,
      auc.type = "AUClast"
    )
  expect_equal(as.numeric(res_s01), 5 * (2 / 5)^(4 / 10), tolerance = 1e-10)
  expect_identical(attr(res_s01, "Method"), "Interpolation")

  # Linear interpolation uses the same right-hand trough
  res_lin <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 2, 12, 6),
      time = c(0, 1, 2, 12, 13, 14),
      time.dose = c(0, 12),
      time.out = 6,
      method = "linear",
      auc.type = "AUClast"
    )
  expect_equal(res_lin, structure(3.8, Method = "Interpolation"))

  # Multiple requested times in the same interval use observed concentrations
  res_multi <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 2, 12, 6),
      time = c(0, 1, 2, 12, 13, 14),
      time.dose = c(0, 12),
      time.out = c(4, 8),
      auc.type = "AUClast"
    )
  expect_equal(
    as.numeric(res_multi),
    c(5 * (2 / 5)^0.2, 5 * (2 / 5)^0.6),
    tolerance = 1e-6
  )
  expect_identical(attr(res_multi, "Method"), c("Interpolation", "Interpolation"))

  # BLQ trough at the next dose forms the AUCall triangle (both when it is the
  # last sample under default conc.blq and when kept mid-profile)
  res_aucall <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 0),
      time = c(0, 1, 2, 12),
      time.dose = c(0, 12),
      time.out = 7,
      auc.type = "AUCall"
    )
  expect_equal(res_aucall, structure(2.5, Method = "Interpolation"))
  res_aucall_keep <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 0, 12, 6),
      time = c(0, 1, 2, 12, 13, 14),
      time.dose = c(0, 12),
      time.out = 7,
      auc.type = "AUCall",
      conc.blq = "keep"
    )
  expect_equal(res_aucall_keep, structure(2.5, Method = "Interpolation"))

  # IV bolus interval includes the trough at the next dose and excludes predose
  res_iv <-
    interp.extrap.conc.dose(
      conc = c(3, 10, 4, 2, 15, 6),
      time = c(0, 1, 4, 8, 9, 12),
      time.dose = c(0, 8),
      route.dose = "intravascular",
      duration.dose = 0,
      time.out = 6,
      auc.type = "AUClast"
    )
  expect_equal(as.numeric(res_iv), 2 * sqrt(2), tolerance = 1e-6)
  expect_identical(attr(res_iv, "Method"), "Interpolation")

  # Interpolation before the first dose includes the sample at the first dose
  res_predose <-
    interp.extrap.conc.dose(
      conc = c(4, 2, 10),
      time = c(-2, 0, 1),
      time.dose = 0,
      time.out = -1,
      auc.type = "AUClast"
    )
  expect_equal(as.numeric(res_predose), 2 * sqrt(2), tolerance = 1e-6)
  expect_identical(attr(res_predose, "Method"), "Interpolation")

  # The next dose time itself returns the observed trough
  res_at_dose <-
    interp.extrap.conc.dose(
      conc = c(0, 10, 5, 2, 12, 6),
      time = c(0, 1, 2, 12, 13, 14),
      time.dose = c(0, 12),
      time.out = 12,
      auc.type = "AUClast"
    )
  expect_equal(res_at_dose, structure(2, Method = "Observed concentration"))

  # Degenerate single concentration at a dose time
  expect_equal(
    interp.extrap.conc.dose(
      conc = 3, time = 0, time.dose = 0, time.out = c(-1, 0),
      auc.type = "AUClast"
    ),
    structure(c(0, 3), Method = c("Before all events", "Observed concentration"))
  )
})

test_that("interpolate.conc uses linear interpolation across a negative endpoint", {
  conc <- c(0, 10, -2, 4, 2)
  time <- c(0, 1, 2, 4, 8)
  for (method in c("lin up/log down", "lin-log")) {
    # Decreasing step into a negative endpoint: linear midpoint of 10 and -2 is 4
    expect_warning(
      c_down <- interpolate.conc(
        conc = conc, time = time, time.out = 1.5, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(c_down, 4, info = method)

    # Rising step out of a negative endpoint: linear midpoint of -2 and 4 is 1
    expect_warning(
      c_up <- interpolate.conc(
        conc = conc, time = time, time.out = 3, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(c_up, 1, info = method)

    # Positive declining step on the same profile still uses log interpolation
    expect_warning(
      c_pos <- interpolate.conc(
        conc = conc, time = time, time.out = 6, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(c_pos, 2 * sqrt(2), tolerance = 1e-10, info = method)

    # All-negative profile interpolates linearly
    expect_warning(
      c_allneg <- interpolate.conc(
        conc = c(-1, -3), time = c(0, 1), time.out = 0.5, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(c_allneg, -2, info = paste(method, "all negative"))
  }
})

iecd_event_trace <- new.env(parent = emptyenv())
iecd_observed_select_orig <- iecd_observed_select
iecd_observed_select_tracing <- function(x) {
  iecd_event_trace$events <- c(iecd_event_trace$events, as.character(x$event))
  iecd_event_trace$before <- c(
    iecd_event_trace$before, as.character(x$event_before)
  )
  iecd_event_trace$after <- c(
    iecd_event_trace$after, as.character(x$event_after)
  )
  iecd_observed_select_orig(x)
}

test_that("interp.extrap.conc.dose produces only the reachable event labels", {
  iecd_event_trace$events <- character()
  iecd_event_trace$before <- character()
  iecd_event_trace$after <- character()
  local_mocked_bindings(iecd_observed_select = iecd_observed_select_tracing)

  # Verifier scenarios (conc at both dose times, duration 0, crossing route,
  # out.after, and output times).  For IV bolus, t = 0 is the earliest event
  # (no earlier dose or sample), and (12, 2) is below previous (2, 3) so it
  # stays predose rather than post-bolus.
  s14_expected <- list(
    "intravascular|FALSE|4" = structure(
      c(5, 4, 2, 1),
      Method = c(
        "Observed concentration", "Observed concentration",
        "Observed concentration",
        "After an IV bolus with a concentration next"
      )
    ),
    "intravascular|FALSE|2" = structure(
      c(5, 2),
      Method = c("Observed concentration", "Observed concentration")
    ),
    "extravascular|FALSE|4" = structure(
      c(5, 4, 2, sqrt(2)),
      Method = c(
        "Observed concentration", "Observed concentration",
        "Observed concentration", "Interpolation"
      )
    ),
    "extravascular|FALSE|2" = structure(
      c(5, 2),
      Method = c("Observed concentration", "Observed concentration")
    ),
    "intravascular|TRUE|4" = structure(
      c(16 / 3, 4, 1, 1),
      Method = c(
        "Immediately after an IV bolus with a concentration next",
        "Interpolation",
        "Immediately after an IV bolus with a concentration next",
        "After an IV bolus with a concentration next"
      )
    ),
    "intravascular|TRUE|2" = structure(
      c(16 / 3, 1),
      Method = c(
        "Immediately after an IV bolus with a concentration next",
        "Immediately after an IV bolus with a concentration next"
      )
    ),
    "extravascular|TRUE|4" = structure(
      c(5, 4, 2, sqrt(2)),
      Method = rep("Interpolation", 4)
    ),
    "extravascular|TRUE|2" = structure(
      c(5, 2),
      Method = rep("Interpolation", 2)
    )
  )

  for (oa in c(FALSE, TRUE)) {
    for (rt in c("intravascular", "extravascular")) {
      for (tout in list(c(0, 1, 12, 12.5), c(0, 12))) {
        key <- paste(rt, oa, length(tout), sep = "|")
        res <- interp.extrap.conc.dose(
          conc = c(5, 4, 3, 2, 1),
          time = c(0, 1, 2, 12, 13),
          time.dose = c(0, 12),
          route.dose = rt,
          duration.dose = 0,
          time.out = tout,
          out.after = oa,
          lambda.z = 0.1
        )
        expect_equal(res, s14_expected[[key]], tolerance = 1e-12, info = key)
      }
    }
  }

  # Exhaustive small grid crossing conc/dose overlap, route, duration, and
  # out.after so every reachable event type appears on the timeline
  profiles <- list(
    overlap = list(conc = c(5, 4, 3, 2, 1), time = c(0, 1, 2, 12, 13)),
    disjoint = list(conc = c(4, 3, 1), time = c(1, 2, 13))
  )
  time_out_grid <- c(-2, 0, 0.5, 1, 6, 12, 12.5, 15)

  grid_expected <- list(
    "overlap|FALSE|FALSE" = structure(
      c(0, 5, sqrt(20), 4, 3 * (2 / 3)^0.4, 2, sqrt(2), exp(-0.2)),
      Method = c(
        "Before all events", "Observed concentration", "Interpolation",
        "Observed concentration", "Interpolation", "Observed concentration",
        "Interpolation", "Extrapolation"
      )
    ),
    "overlap|FALSE|TRUE" = structure(
      c(0, 5, sqrt(20), 4, 3 * (2 / 3)^0.4, 2, sqrt(2), exp(-0.2)),
      Method = c("Before all events", rep("Interpolation", 6), "Extrapolation")
    ),
    "overlap|TRUE|FALSE" = structure(
      c(0, 5, 8 / sqrt(3), 4, 3 * (2 / 3)^0.4, 2, 1, exp(-0.2)),
      Method = c(
        "Before all events", "Observed concentration",
        "After an IV bolus with a concentration next",
        "Observed concentration", "Interpolation", "Observed concentration",
        "After an IV bolus with a concentration next", "Extrapolation"
      )
    ),
    "overlap|TRUE|TRUE" = structure(
      c(0, 16 / 3, 8 / sqrt(3), 4, 3 * (2 / 3)^0.4, 1, 1, exp(-0.2)),
      Method = c(
        "Before all events",
        "Immediately after an IV bolus with a concentration next",
        "After an IV bolus with a concentration next",
        "Interpolation", "Interpolation",
        "Immediately after an IV bolus with a concentration next",
        "After an IV bolus with a concentration next", "Extrapolation"
      )
    ),
    "disjoint|FALSE|FALSE" = structure(
      c(0, 0, 2, 4, 3 * exp(-0.4), 3 * exp(-1), sqrt(3 * exp(-1)), exp(-0.2)),
      Method = c(
        "Before all events", "Before all events",
        "Dose before, concentration after without a dose",
        "Observed concentration", "Extrapolation", "Extrapolation",
        "Dose before, concentration after without a dose", "Extrapolation"
      )
    ),
    "disjoint|FALSE|TRUE" = structure(
      c(0, 0, 2, 4, 3 * exp(-0.4), 3 * exp(-1), sqrt(3 * exp(-1)), exp(-0.2)),
      Method = c(
        "Before all events",
        "Dose before, concentration after without a dose",
        "Dose before, concentration after without a dose",
        "Interpolation", "Extrapolation",
        "Dose before, concentration after without a dose",
        "Dose before, concentration after without a dose",
        "Extrapolation"
      )
    ),
    "disjoint|TRUE|FALSE" = structure(
      c(0, 0, 8 / sqrt(3), 4, 3 * exp(-0.4), 3 * exp(-1), 1, exp(-0.2)),
      Method = c(
        "Before all events", "Before all events",
        "After an IV bolus with a concentration next",
        "Observed concentration", "Extrapolation", "Extrapolation",
        "After an IV bolus with a concentration next", "Extrapolation"
      )
    ),
    "disjoint|TRUE|TRUE" = structure(
      c(0, 16 / 3, 8 / sqrt(3), 4, 3 * exp(-0.4), 1, 1, exp(-0.2)),
      Method = c(
        "Before all events",
        "Immediately after an IV bolus with a concentration next",
        "After an IV bolus with a concentration next",
        "Interpolation", "Extrapolation",
        "Immediately after an IV bolus with a concentration next",
        "After an IV bolus with a concentration next",
        "Extrapolation"
      )
    )
  )

  for (p_name in names(profiles)) {
    prof <- profiles[[p_name]]
    for (rt in c("extravascular", "intravascular")) {
      for (dur in c(NA_real_, 0, 1)) {
        is_bolus <- identical(rt, "intravascular") && identical(dur, 0)
        for (oa in c(FALSE, TRUE)) {
          key <- paste(p_name, is_bolus, oa, sep = "|")
          res <- interp.extrap.conc.dose(
            conc = prof$conc,
            time = prof$time,
            time.dose = c(0, 12),
            route.dose = rt,
            duration.dose = dur,
            time.out = time_out_grid,
            out.after = oa,
            lambda.z = 0.1
          )
          expect_equal(
            res,
            grid_expected[[key]],
            tolerance = 1e-12,
            info = paste(p_name, rt, dur, oa, sep = "/")
          )
        }
      }
    }
  }

  # Degenerate single concentration at an IV bolus dose with out.after = TRUE
  expect_warning(
    res_single <- interp.extrap.conc.dose(
      conc = 5,
      time = 0,
      time.dose = 0,
      route.dose = "intravascular",
      duration.dose = 0,
      time.out = 0,
      out.after = TRUE
    ),
    class = "pknca_warning_interp_extrap_conc_dose"
  )
  expect_equal(
    res_single,
    structure(
      NA_real_,
      Method = "Immediately after an IV bolus without a concentration next"
    )
  )

  expected_events <- c(
    "conc", "conc_dose", "dose", "dose_iv_bolus_after", "output_only"
  )
  expected_neighbor_events <- c(
    "conc", "conc_dose", "dose", "dose_iv_bolus_after", "none"
  )
  expect_identical(sort(unique(iecd_event_trace$events)), expected_events)
  expect_identical(
    sort(unique(iecd_event_trace$before)),
    expected_neighbor_events
  )
  expect_identical(
    sort(unique(iecd_event_trace$after)),
    expected_neighbor_events
  )
  expect_identical(
    sort(unlist(event_choices_interp.extrap.conc.dose, use.names = FALSE)),
    c("conc", "conc_dose", "dose", "dose_iv_bolus_after", "none", "output_only")
  )
})

test_that("interp.extrap.conc() forwards options to lin-log interpolation and handles check = FALSE degenerate inputs", {
  # Tied Cmax at t = 1 and t = 3: first.tmax = TRUE makes [1, 3] post-tmax
  # (and equal concs -> linear, then [3, 5] log); test with a dip between two
  # equal peaks at t = 1 and t = 3 so [1, 2] is linear if first.tmax = FALSE
  # (tmax = 3) and log if first.tmax = TRUE (tmax = 1).
  conc <- c(0, 10, 4, 10, 2)
  time <- c(0, 1, 2, 3, 4)
  res_first <- interp.extrap.conc(
    conc = conc, time = time, time.out = 1.5,
    method = "lin-log", options = list(first.tmax = TRUE)
  )
  res_last <- interp.extrap.conc(
    conc = conc, time = time, time.out = 1.5,
    method = "lin-log", options = list(first.tmax = FALSE)
  )
  expect_equal(res_first, exp((log(10) + log(4)) / 2), tolerance = 1e-12)
  expect_equal(res_last, (10 + 4) / 2, tolerance = 1e-12)

  # Degenerate check = FALSE inputs: empty and single point
  expect_identical(
    interp.extrap.conc(
      conc = numeric(0), time = numeric(0), time.out = 1, check = FALSE
    ),
    NA_real_
  )
  expect_identical(
    interpolate.conc(
      conc = numeric(0), time = numeric(0), time.out = 1, check = FALSE
    ),
    NA_real_
  )
  expect_identical(
    interp.extrap.conc(conc = 5, time = 1, time.out = 1, check = FALSE),
    5
  )
  expect_identical(
    interpolate.conc(conc = 5, time = 1, time.out = 1, check = FALSE),
    5
  )
})

test_that("interp.extrap.conc forwards conc.origin including on all-zero profiles", {
  expect_identical(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5),
    0
  )
  expect_identical(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.origin = NA),
    NA_real_
  )
  expect_equal(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.origin = 5),
    5
  )
  # Mixed interpolation and extrapolation with conc.origin
  expect_equal(
    interp.extrap.conc(
      c(1, 2, 1), 1:3,
      time.out = c(0.5, 1.5, 4),
      lambda.z = log(2),
      conc.origin = NA
    ),
    c(NA_real_, 1.5, 0.5),
    tolerance = 1e-12
  )
  # Extrapolation-only time.out still accepts valid conc.origin
  expect_equal(
    interp.extrap.conc(
      c(1, 2, 1), 1:3,
      time.out = 4,
      lambda.z = log(2),
      conc.origin = NA
    ),
    0.5,
    tolerance = 1e-12
  )
  # Single-point profile before and after the observation
  expect_equal(
    interp.extrap.conc(
      2, 1,
      time.out = c(0.5, 1, 2),
      lambda.z = log(2),
      conc.origin = 5
    ),
    c(5, 2, 1),
    tolerance = 1e-12
  )
  # All-zero profile honors conc.origin before the first measurement and warns
  # on NA time.out
  expect_identical(
    interp.extrap.conc(
      c(0, 0), 1:2,
      time.out = c(0.5, 1.5, 2.5),
      conc.origin = NA
    ),
    c(NA_real_, 0, 0)
  )
  expect_equal(
    interp.extrap.conc(
      c(0, 0), 1:2,
      time.out = c(0.5, 1.5, 2.5),
      conc.origin = 5
    ),
    c(5, 0, 0)
  )
  expect_warning(
    res_zero_na <- interp.extrap.conc(
      c(0, 0), 1:2,
      time.out = c(0.5, NA, 1.5),
      conc.origin = 5
    ),
    class = "pknca_warning_timeout_na"
  )
  expect_equal(res_zero_na, c(5, NA_real_, 0))
})

test_that("interpolation and extrapolation functions honor options by argument and globally", {
  local_pknca_options(.default = TRUE)

  cc <- c(1, 5, 3, 5, 1)
  tt <- 1:5

  # Default first.tmax = TRUE gives tmax = 2, so [2, 3] is log under lin-log
  expect_equal(
    interp.extrap.conc(cc, tt, time.out = 2.5, method = "lin-log"),
    sqrt(15),
    tolerance = 1e-12
  )
  expect_equal(
    interpolate.conc(cc, tt, time.out = 2.5, method = "lin-log"),
    sqrt(15),
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(
      interp.extrap.conc.dose(
        cc, tt, time.dose = 0, time.out = 2.5, method = "lin-log"
      )
    ),
    sqrt(15),
    tolerance = 1e-12
  )

  # Per-call options = list(first.tmax = FALSE) gives tmax = 4, so [2, 3] is
  # linear (4) across interpolate.conc, interp.extrap.conc, and
  # interp.extrap.conc.dose
  opt_last_tmax <- list(first.tmax = FALSE)
  expect_equal(
    interpolate.conc(
      cc, tt, time.out = 2.5, method = "lin-log", options = opt_last_tmax
    ),
    4
  )
  expect_equal(
    interp.extrap.conc(
      cc, tt, time.out = 2.5, method = "lin-log", options = opt_last_tmax
    ),
    4
  )
  expect_equal(
    interp.extrap.conc.dose(
      cc, tt, time.dose = 0, time.out = 2.5,
      method = "lin-log", options = opt_last_tmax
    ),
    structure(4, Method = "Interpolation")
  )
  # Per-call auc.method in options (without method argument) also reaches
  # after-IV-bolus and dose-before-conc paths
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(5, 3, 5, 1), time = 1:4, time.dose = 0,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 0.5, options = list(auc.method = "linear")
    ),
    structure((25 / 3 + 5) / 2, Method = "After an IV bolus with a concentration next"),
    tolerance = 1e-12
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(10, 2), time = c(0, 2), time.dose = 1,
      time.out = 1.5, lambda.z = 0.1, options = list(auc.method = "linear")
    ),
    structure(
      (10 * exp(-0.1) + 2) / 2,
      Method = "Dose before, concentration after without a dose"
    ),
    tolerance = 1e-12
  )

  # Boundary interpolation in pk.calc.auc.last() uses C(2.5) = 4 (linear) under
  # options = list(first.tmax = FALSE) with lin-log:
  # [1, 2.5]: [1, 2] linear (3) + [2, 2.5] log from 5 to 4 (0.5 / log(5/4))
  # [2.5, 5]: [2.5, 3] linear (1.75) + [3, 4] linear (4) + [4, 5] log (4 / log(5))
  auc_whole <- as.numeric(
    pk.calc.auc.last(
      cc, tt, interval = c(1, 5), method = "lin-log", options = opt_last_tmax
    )
  )
  auc_left <- as.numeric(
    pk.calc.auc.last(
      cc, tt, interval = c(1, 2.5), method = "lin-log", options = opt_last_tmax
    )
  )
  auc_right <- as.numeric(
    pk.calc.auc.last(
      cc, tt, interval = c(2.5, 5), method = "lin-log", options = opt_last_tmax
    )
  )
  expect_equal(auc_whole, 3 + 4 + 4 + 4 / log(5), tolerance = 1e-12)
  expect_equal(auc_left, 3 + 0.5 / log(5 / 4), tolerance = 1e-12)
  expect_equal(auc_right, 1.75 + 4 + 4 / log(5), tolerance = 1e-12)

  # Global PKNCA.options(first.tmax = FALSE) applies when options is omitted,
  # and per-call options = list(first.tmax = TRUE) overrides it
  PKNCA.options(first.tmax = FALSE)
  expect_equal(
    interp.extrap.conc(cc, tt, time.out = 2.5, method = "lin-log"),
    4
  )
  expect_equal(
    interp.extrap.conc.dose(
      cc, tt, time.dose = 0, time.out = 2.5, method = "lin-log"
    ),
    structure(4, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc(
      cc, tt, time.out = 2.5, method = "lin-log",
      options = list(first.tmax = TRUE)
    ),
    sqrt(15),
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(
      interp.extrap.conc.dose(
        cc, tt, time.dose = 0, time.out = 2.5,
        method = "lin-log", options = list(first.tmax = TRUE)
      )
    ),
    sqrt(15),
    tolerance = 1e-12
  )

  # extrapolate.conc() honors conc.blq given in options and globally
  PKNCA.options(default = TRUE)
  blq_last <- list(first = "keep", middle = "drop", last = 0.5)
  expect_equal(
    extrapolate.conc(
      c(0, 5, 2, 0), 0:3, time.out = 5, lambda.z = 0.1,
      options = list(conc.blq = blq_last)
    ),
    0.5 * exp(-0.2),
    tolerance = 1e-12
  )
  PKNCA.options(conc.blq = blq_last)
  expect_equal(
    extrapolate.conc(c(0, 5, 2, 0), 0:3, time.out = 5, lambda.z = 0.1),
    0.5 * exp(-0.2),
    tolerance = 1e-12
  )
  expect_equal(
    extrapolate.conc(
      c(0, 5, 2, 0), 0:3, time.out = 5, lambda.z = 0.1,
      options = list(conc.blq = "drop")
    ),
    2 * exp(-0.3),
    tolerance = 1e-12
  )
})

test_that("interpolation and extrapolation functions reject unknown arguments and invalid conc.origin", {
  # Misspelled, cross-function, and partial-match arguments abort
  err_ie_typo <- expect_error(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.orign = NA),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ie_typo),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_ie_pref <- expect_error(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.or = NA),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ie_pref),
    "Unknown argument(s): conc.or (did you mean conc.na?)."
  )
  err_ie_orig <- expect_error(
    interp.extrap.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.orig = NA),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ie_orig),
    "Unknown argument(s): conc.orig (did you mean conc.origin?)."
  )
  err_ie_extrap <- expect_error(
    interp.extrap.conc(
      c(1, 2, 1), 1:3, time.out = 4, lambda.z = 0.5, conc.orign = NA
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ie_extrap),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_interp_typo <- expect_error(
    interpolate.conc(c(1, 2, 1), 1:3, time.out = 0.5, conc.orign = NA),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_interp_typo),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_interp_other <- expect_error(
    interpolate.conc(c(1, 2, 1), 1:3, time.out = 0.5, auc.type = "AUClast"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_interp_other),
    "Unknown argument(s): auc.type."
  )
  err_extrap_typo <- expect_error(
    extrapolate.conc(
      c(1, 2, 1), 1:3, time.out = 4, lambda.z = 0.5, lambdaz = 0.1
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_extrap_typo),
    "Unknown argument(s): lambdaz (did you mean lambda.z?)."
  )
  err_extrap_other <- expect_error(
    extrapolate.conc(
      c(1, 2, 1), 1:3, time.out = 4, lambda.z = 0.5, method = "linear"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_extrap_other),
    "Unknown argument(s): method."
  )
  err_dose_typo <- expect_error(
    interp.extrap.conc.dose(
      c(1, 2, 1), 1:3, time.dose = 0, time.out = 1, conc.orign = NA
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dose_typo),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )

  # Unnamed and duplicate arguments in `...` abort too
  err_dose_unnamed <- expect_error(
    interp.extrap.conc.dose(
      conc = c(1, 2, 1), time = 1:3, time.dose = 0,
      route.dose = "extravascular", duration.dose = NA,
      time.out = 1, out.after = FALSE, options = list(),
      conc.blq = NULL, conc.na = NULL, 99
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dose_unnamed),
    "Unknown argument(s): (unnamed)."
  )
  err_dots_unnamed <- expect_error(
    assert_unknown_dots(NULL, 99),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dots_unnamed),
    "Unknown argument(s): (unnamed)."
  )
  err_dots_mixed <- expect_error(
    assert_unknown_dots(NULL, conc.origin = 1, 99, allowed = "conc.origin"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dots_mixed),
    "Unknown argument(s): (unnamed)."
  )
  err_ie_dup <- expect_error(
    interp.extrap.conc(
      c(1, 2, 1), 1:3, time.out = 0.5, conc.origin = 1, conc.origin = 2
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ie_dup),
    "Duplicate argument(s): conc.origin."
  )
  err_dose_dup <- expect_error(
    interp.extrap.conc.dose(
      c(1, 2, 1), 1:3, time.dose = 0, time.out = 1,
      conc.origin = 1, conc.origin = 2
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dose_dup),
    "Duplicate argument(s): conc.origin."
  )

  # Degenerate inputs (empty, all-NA, all-zero) still reject unknown arguments
  err_empty <- expect_error(
    interp.extrap.conc(numeric(0), numeric(0), time.out = 0.5, bad_arg = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(conditionMessage(err_empty), "Unknown argument(s): bad_arg.")
  expect_error(
    interp.extrap.conc(c(NA_real_, NA_real_), 1:2, time.out = 0.5, bad_arg = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    interp.extrap.conc(c(0, 0), 1:2, time.out = 0.5, bad_arg = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    interp.extrap.conc.dose(
      numeric(0), numeric(0), time.dose = 0, time.out = 0.5, bad_arg = 1
    ),
    class = "pknca_error_unknown_argument"
  )

  # Invalid conc.origin aborts with pknca_error_conc_origin_invalid
  expect_error(
    interpolate.conc(c(1, 2), 1:2, time.out = 0.5, conc.origin = "A"),
    class = "pknca_error_conc_origin_invalid"
  )
  expect_error(
    interp.extrap.conc(c(1, 2), 1:2, time.out = 0.5, conc.origin = "A"),
    class = "pknca_error_conc_origin_invalid"
  )
  expect_error(
    interp.extrap.conc(
      c(1, 2), 1:2, time.out = 3, lambda.z = 0.5, conc.origin = 1:2
    ),
    class = "pknca_error_conc_origin_invalid"
  )
  expect_error(
    interp.extrap.conc.dose(
      c(1, 2), 1:2, time.dose = 0, time.out = 0.5, conc.origin = "A"
    ),
    class = "pknca_error_conc_origin_invalid"
  )
})

test_that("interp.extrap.conc.dose cleans BLQ per dose profile", {
  # Two doses at 0 and 24 with washout zeros at 12 and 24
  conc <- c(0, 8, 2, 0, 0, 8, 4, 2, 1)
  time <- c(0, 1, 4, 12, 24, 25, 28, 36, 48)
  doses <- c(0, 24)
  lz <- log(2) / 8

  # Under AUCall (linear), (12, 0) is kept so t = 8 interpolates linearly from
  # (4, 2) to (12, 0) -> 1; t = 18 is 0; t = 24 is observed 0; t = 24.5 is 4.
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall"
    ),
    structure(1, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 18, method = "linear", auc.type = "AUCall"
    ),
    structure(0, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 24, method = "linear", auc.type = "AUCinf", lambda.z = lz
    ),
    structure(0, Method = "Observed concentration")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 24.5, method = "linear", auc.type = "AUClast"
    ),
    structure(4, Method = "Interpolation")
  )

  # Three doses with washout after each: AUCall linear midpoints in each tail
  time_3d <- c(0, 1, 4, 12, 24, 25, 28, 36, 48, 49, 52, 60, 72)
  conc_3d <- c(0, 8, 2, 0, 0, 8, 4, 2, 0, 8, 4, 0, 0)
  doses_3d <- c(0, 24, 48)
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_3d, time = time_3d, time.dose = doses_3d,
      time.out = c(8, 42, 56), method = "linear", auc.type = "AUCall"
    ),
    structure(c(1, 1, 2), Method = rep("Interpolation", 3))
  )

  # IV bolus with washout before dose 2: AUCall at 6 h = 1, observed 0 before
  # bolus at 12 h, and back-extrapolated C0 = 32 immediately after bolus at 12 h.
  time_iv <- c(0, 1, 4, 8, 12, 12.5, 13)
  conc_iv <- c(10, 5, 2, 0, 0, 16, 8)
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_iv, time = time_iv, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = 6, method = "linear", auc.type = "AUCall"
    ),
    structure(1, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_iv, time = time_iv, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, out.after = FALSE
    ),
    structure(0, Method = "Observed concentration")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_iv, time = time_iv, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, out.after = TRUE
    ),
    structure(32, Method = "Immediately after an IV bolus with a concentration next")
  )

  # Each conc.blq form on t = 8 (AUCall, linear)
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall", conc.blq = "keep"
    ),
    structure(1, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall", conc.blq = "drop"
    ),
    structure(0, Method = "Extrapolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall", conc.blq = 0.5
    ),
    structure(1.25, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall",
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    ),
    structure(0, Method = "Extrapolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall",
      conc.blq = list(first = 0.1, middle = 0.2, last = 0.4)
    ),
    structure(1.2, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall",
      conc.blq = list(before.tmax = "drop", after.tmax = "keep")
    ),
    structure(1, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.dose = doses,
      time.out = 8, method = "linear", auc.type = "AUCall",
      conc.blq = list(before.tmax = "keep", after.tmax = "drop")
    ),
    structure(0, Method = "Extrapolation")
  )
})

test_that("interp.extrap.conc.dose treats a post-bolus IV sample as belonging only to the new dose", {
  time <- c(0, 2, 4, 20, 24, 26, 30)
  conc_zero <- c(100, 50, 25, 0, 90, 45, 20)
  conc_pos <- c(100, 50, 25, 4, 90, 45, 20)
  doses <- c(0, 24)
  lz <- log(2) / 4

  # Example 1 (conc = 0 at 20 h): at 22 h, extrapolate from dose 1 -> 0 for all
  # AUC types rather than interpolating up to post-bolus (24, 90).
  for (at in c("AUClast", "AUCall", "AUCinf")) {
    expect_equal(
      interp.extrap.conc.dose(
        conc = conc_zero, time = time, time.dose = doses,
        route.dose = "intravascular", duration.dose = 0,
        time.out = 22, method = "linear", auc.type = at, lambda.z = lz
      ),
      structure(0, Method = "Extrapolation"),
      info = paste("ex1", at)
    )
  }
  # At 12 h (between (4, 25) and (20, 0)): AUClast is 0, AUCall is 12.5
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_zero, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, method = "linear", auc.type = "AUClast"
    ),
    structure(0, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_zero, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, method = "linear", auc.type = "AUCall"
    ),
    structure(12.5, Method = "Interpolation")
  )

  # Example 2 (conc = 4 at 20 h): at 22 h, extrapolate from (20, 4)
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 22, method = "linear", auc.type = "AUClast"
    ),
    structure(0, Method = "Extrapolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 22, method = "linear", auc.type = "AUCall"
    ),
    structure(0, Method = "Extrapolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 22, method = "linear", auc.type = "AUCinf", lambda.z = lz
    ),
    structure(4 * exp(-2 * lz), Method = "Extrapolation"),
    tolerance = 1e-10
  )
  # Same with check = FALSE
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 22, method = "linear", auc.type = "AUCinf",
      lambda.z = lz, check = FALSE
    ),
    structure(4 * exp(-2 * lz), Method = "Extrapolation"),
    tolerance = 1e-10
  )

  # At dose time 24 h: out.after = FALSE extrapolates from dose 1;
  # out.after = TRUE returns the observed post-bolus concentration 90.
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 24, out.after = FALSE, method = "linear",
      auc.type = "AUCinf", lambda.z = lz
    ),
    structure(4 * exp(-4 * lz), Method = "Extrapolation"),
    tolerance = 1e-10
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = 24, out.after = TRUE, method = "linear", auc.type = "AUClast"
    ),
    structure(90, Method = "Observed concentration")
  )

  # IV infusion (duration.dose = 1): post-bolus rule does not apply, so 22 h
  # interpolates linearly to (24, 90).
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 1,
      time.out = 22, method = "linear", auc.type = "AUClast"
    ),
    structure(47, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_zero, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 1,
      time.out = 22, method = "linear", auc.type = "AUClast"
    ),
    structure(83.5, Method = "Interpolation")
  )

  # Falling metabolite and equal-to-previous samples at an IV bolus stay
  # predose, so times before the bolus interpolate to them rather than
  # extrapolating from the earlier sample.
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(0, 5, 12, 20, 14, 13.5, 17),
      time = c(0, 1, 4, 12, 24, 24.5, 30),
      time.dose = doses, route.dose = "intravascular", duration.dose = 0,
      time.out = 18, method = "linear", auc.type = "AUClast"
    ),
    structure(17, Method = "Interpolation")
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(0, 5, 12, 14, 14, 13.5, 10),
      time = c(0, 1, 4, 12, 24, 24.5, 30),
      time.dose = doses, route.dose = "intravascular", duration.dose = 0,
      time.out = 18, method = "linear", auc.type = "AUClast"
    ),
    structure(14, Method = "Interpolation")
  )

  # Single IV bolus dose at or before the first sample: no earlier dose exists
  expect_equal(
    interp.extrap.conc.dose(
      conc = c(100, 50, 25), time = 0:2, time.dose = 0,
      route.dose = "intravascular", duration.dose = 0, time.out = 0
    ),
    structure(100, Method = "Observed concentration")
  )

  # Duplicated IV bolus dose times deduplicate cleanly (no impossible combination)
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = c(0, 24, 24),
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(12, 24, 25), out.after = FALSE, lambda.z = lz
    ),
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = c(0, 24),
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(12, 24, 25), out.after = FALSE, lambda.z = lz
    )
  )
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos[-5L], time = time[-5L], time.dose = c(0, 24, 24),
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(12, 24, 25), out.after = TRUE, lambda.z = lz
    ),
    interp.extrap.conc.dose(
      conc = conc_pos[-5L], time = time[-5L], time.dose = c(0, 24),
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(12, 24, 25), out.after = TRUE, lambda.z = lz
    )
  )

  # Duplicate time.out and NA time.out use the merge fallback cleanly
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc_pos, time = time, time.dose = doses,
      route.dose = "intravascular", duration.dose = 0,
      time.out = c(22, 22), method = "linear", auc.type = "AUCinf", lambda.z = lz
    ),
    structure(
      rep(4 * exp(-2 * lz), 2L),
      Method = c("Extrapolation", "Extrapolation")
    ),
    tolerance = 1e-10
  )
})

test_that("interp.extrap.conc.dose sorts timeline numerically for unsorted or duplicated time.out and time.dose", {
  # Extravascular doses at 9 and 12 with conc 8, 10 at 3, 9: time.out = 12 has
  # no concentrations between doses 9 and 12, so it must be NA (not 0 from
  # character sorting "12" before "3").
  expect_warning(
    res_single <- interp.extrap.conc.dose(
      conc = c(8, 10), time = c(3, 9),
      time.dose = c(9, 12), route.dose = "extravascular",
      time.out = 12, out.after = FALSE
    ),
    class = "pknca_warning_interp_extrap_conc_dose",
    regexp = "1 data points"
  )
  expect_identical(
    res_single,
    structure(NA_real_, Method = "Doses with no concentrations between")
  )

  expect_warning(
    res_vec <- interp.extrap.conc.dose(
      conc = c(8, 10), time = c(3, 9),
      time.dose = c(9, 12), route.dose = "extravascular",
      time.out = c(3, 9, 12), out.after = FALSE
    ),
    class = "pknca_warning_interp_extrap_conc_dose",
    regexp = "1 data points"
  )
  expect_identical(
    res_vec,
    structure(
      c(8, 10, NA_real_),
      Method = c(
        "Observed concentration",
        "Observed concentration",
        "Doses with no concentrations between"
      )
    )
  )

  # Unsorted and duplicated time.out and time.dose match scalar evaluations.
  expect_warning(
    res_dup <- interp.extrap.conc.dose(
      conc = c(8, 10), time = c(3, 9),
      time.dose = c(12, 9, 9), route.dose = "extravascular",
      time.out = c(12, 9, 3, 12), out.after = FALSE
    ),
    class = "pknca_warning_interp_extrap_conc_dose",
    regexp = "2 data points"
  )
  expect_identical(
    res_dup,
    structure(
      c(NA_real_, 10, 8, NA_real_),
      Method = c(
        "Doses with no concentrations between",
        "Observed concentration",
        "Observed concentration",
        "Doses with no concentrations between"
      )
    )
  )

  # Duplicated time.out at an IV bolus with out.after = TRUE works without
  # creating duplicate dose_iv_bolus_after timeline rows.
  res_iv_dup <- interp.extrap.conc.dose(
    conc = c(10, 5), time = c(1, 2),
    time.dose = 0, route.dose = "intravascular", duration.dose = 0,
    time.out = c(0, 0), out.after = TRUE
  )
  expect_equal(
    res_iv_dup,
    structure(
      c(20, 20),
      Method = rep(
        "Immediately after an IV bolus with a concentration next", 2L
      )
    ),
    tolerance = 1e-12
  )

  # NA in time.out falls back to merge(), which must still sort numerically.
  expect_warning(
    expect_warning(
      res_na <- interp.extrap.conc.dose(
        conc = c(8, 10), time = c(3, 9),
        time.dose = c(9, 12), route.dose = "extravascular",
        time.out = c(12, 9, 3, NA_real_), out.after = FALSE
      ),
      class = "pknca_warning_interp_extrap_conc_dose",
      regexp = "Cannot interpolate between two doses"
    ),
    class = "pknca_warning_interp_extrap_conc_dose",
    regexp = "Cannot extrapolate from a dose"
  )
  expect_identical(as.numeric(res_na), c(NA_real_, 10, 8, NA_real_))
})

test_that("interp.extrap.conc.dose matches post-bolus samples across rounded times", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  lz <- 2

  for (ts in vals) {
    for (td in vals) {
      for (tout in vals) {
        tag <- sprintf("ts=%a td=%a tout=%a", ts, td, tout)
        time_vec <- c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5)
        res_before <- interp.extrap.conc.dose(
          conc = conc_base,
          time = time_vec,
          time.dose = c(0, td),
          route.dose = "intravascular",
          duration.dose = 0,
          time.out = tout,
          out.after = FALSE,
          auc.type = "AUCinf",
          lambda.z = lz
        )
        expect_equal(
          res_before,
          structure(40 * exp(-0.1 * lz), Method = "Extrapolation"),
          tolerance = 1e-12,
          info = tag
        )
        res_after <- interp.extrap.conc.dose(
          conc = conc_base,
          time = time_vec,
          time.dose = c(0, td),
          route.dose = "intravascular",
          duration.dose = 0,
          time.out = tout,
          out.after = TRUE,
          auc.type = "AUClast"
        )
        expect_equal(
          res_after,
          structure(95, Method = "Observed concentration"),
          info = tag
        )
      }
    }
  }

  # Two distinct samples within tolerance: exact match wins.
  res_two <- interp.extrap.conc.dose(
    conc = c(100, 40, 20, 95, 70),
    time = c(0, 0.2, 0.3 - 1e-9, 0.3, 0.4),
    time.dose = c(0, 0.3),
    route.dose = "intravascular",
    duration.dose = 0,
    time.out = 0.3,
    out.after = FALSE,
    auc.type = "AUCinf",
    lambda.z = lz
  )
  expect_equal(
    res_two,
    structure(20 * exp(-1e-9 * lz), Method = "Extrapolation"),
    tolerance = 1e-12
  )
})

test_that("interp.extrap.conc.dose snaps times across all routes and decides post-bolus on measured values", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(10, 100, 80, 60, 40, 95, 70, 50)
  lz <- 2
  cases <- data.frame(
    route = c("extravascular", "intravascular", "intravascular"),
    duration = c(0, 0.05, 0),
    expected_before = c(95, 95, 40 * exp(-0.05 * lz)),
    method_before = c(
      "Observed concentration", "Observed concentration", "Extrapolation"
    ),
    stringsAsFactors = FALSE
  )

  for (i in seq_len(nrow(cases))) {
    for (ts in vals) {
      for (td in vals) {
        for (tout in vals) {
          tag <- sprintf(
            "%s dur=%g ts=%a td=%a tout=%a",
            cases$route[i], cases$duration[i], ts, td, tout
          )
          res <- interp.extrap.conc.dose(
            conc = conc_base,
            time = c(0, 0.1, 0.15, 0.2, 0.25, ts, 0.4, 0.5),
            time.dose = c(0, 0.1, td),
            route.dose = cases$route[i],
            duration.dose = cases$duration[i],
            time.out = tout,
            out.after = FALSE,
            auc.type = "AUCinf",
            lambda.z = lz
          )
          expect_equal(
            res,
            structure(cases$expected_before[i], Method = cases$method_before[i]),
            tolerance = 1e-12,
            info = tag
          )
        }
      }
    }
  }

  # Mid-interval interpolation before dose d matches across (ts, td) for
  # extravascular and infusion dosing too (linear midpoint of 40 and 95 = 67.5)
  for (i in 1:2) {
    for (ts in vals) {
      for (td in vals) {
        res_mid <- interp.extrap.conc.dose(
          conc = conc_base,
          time = c(0, 0.1, 0.15, 0.2, 0.25, ts, 0.4, 0.5),
          time.dose = c(0, 0.1, td),
          route.dose = cases$route[i],
          duration.dose = cases$duration[i],
          time.out = 0.275,
          method = "linear",
          auc.type = "AUClast"
        )
        expect_equal(
          res_mid, structure(67.5, Method = "Interpolation"), tolerance = 1e-12
        )
      }
    }
  }

  # Direct call decides post-bolus on measured values even with conc.blq = "drop"
  # or conc.na = 0
  t_blq <- c(0, 1, 11, 12, 13, 14)
  c_blq <- c(100, 50, 0, 30, 10, 5)
  expect_equal(
    interp.extrap.conc.dose(
      conc = c_blq, time = t_blq, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, out.after = FALSE, auc.type = "AUClast",
      conc.blq = "drop"
    ),
    structure(0, Method = "Extrapolation")
  )
  c_na_before <- c(100, 50, NA_real_, 30, 10, 5)
  expect_equal(
    interp.extrap.conc.dose(
      conc = c_na_before, time = t_blq, time.dose = c(0, 12),
      route.dose = "intravascular", duration.dose = 0,
      time.out = 12, out.after = FALSE, auc.type = "AUClast",
      conc.na = 0
    ),
    structure(30, Method = "Observed concentration")
  )
})
