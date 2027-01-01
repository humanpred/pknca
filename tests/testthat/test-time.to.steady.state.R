test_that("pk.tss.data.prep", {
  conc.test <- 1:5
  time.test <- 0:4
  subject.test <- letters[1:5]
  treatment.test <- LETTERS[1:5]
  time.dosing.test <- 0
  # Confirm that any NAs in time.dosing are an error
  expect_error(
    pk.tss.data.prep(
      conc=conc.test,
      time=time.test,
      subject=subject.test,
      treatment=treatment.test,
      time.dosing=NA
    ),
    regexp="time.dosing may not contain any NA values"
  )
  expect_error(
    pk.tss.data.prep(
      conc=conc.test,
      time=time.test,
      subject.dosing=subject.test,
      treatment=treatment.test,
      time.dosing=NA
    ),
    regexp="Cannot give subject.dosing without subject"
  )
  expect_equal(
    pk.tss.data.prep(
      conc=conc.test,
      time=time.test,
      time.dosing=0
    ),
    data.frame(conc=1, time=0)
  )
  
  expect_error(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                treatment=treatment.test,
                                time.dosing=c(0, NA)),
               regexp="time.dosing may not contain any NA values")

  # Confirm that conc and subject must be the same length
  expect_error(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test[-1],
                                treatment=treatment.test,
                                time.dosing=time.dosing.test),
               regexp="arguments imply differing number of rows: 5, 4")

  # Confirm that conc and treatment must be the same length
  expect_error(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                treatment=treatment.test[-1],
                                time.dosing=time.dosing.test),
               regexp="arguments imply differing number of rows: 5, 4")

  # If removed down to one treatment, treatment is not a column of
  # the output.
  expect_equal(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                treatment=treatment.test,
                                time.dosing=time.dosing.test),
               data.frame(conc=1, time=0))

  # If no treatment is given, it still works.
  expect_equal(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                time.dosing=time.dosing.test),
               data.frame(conc=1, time=0))

  # If no subject is given, it still works
  expect_equal(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                treatment=treatment.test,
                                time.dosing=time.dosing.test),
               data.frame(conc=1, time=0))
  
  # What do we actually expect to get out?
  # Check a single row output dropping treatment
  expect_equal(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                treatment=treatment.test,
                                time.dosing=time.dosing.test,
                                subject.dosing=subject.test),
               data.frame(time=0, conc=1))

  # Check a single row output with no treatment given
  expect_equal(pk.tss.data.prep(conc=conc.test,
                                time=time.test,
                                subject=subject.test,
                                time.dosing=time.dosing.test),
               data.frame(conc=1, time=0))

  # Check a multi-row output with treatments kept
  conc.test <- 1:10
  time.test <- rep(0:4, 2)
  subject.test <- letters[1:10]
  treatment.test <- LETTERS[1:10]
  time.dosing.test <- 0
  expect_equal(
    pk.tss.data.prep(
      conc=conc.test,
      time=time.test,
      subject=subject.test,
      treatment=treatment.test,
      time.dosing=time.dosing.test
    ),
    data.frame(
      conc=c(1, 6), time=c(0, 0),
      subject=factor(c("a", "f")),
      treatment=factor(c("A", "F"))
    ),
    ignore_attr = TRUE
  )

  # Check a multi-row output with treatments dropped
  conc.test <- 1:10
  time.test <- rep(0:4, 2)
  subject.test <- letters[1:10]
  treatment.test <- rep(LETTERS[1:5], 2)
  time.dosing.test <- 0
  expect_equal(
    pk.tss.data.prep(
      conc=conc.test,
      time=time.test,
      subject=subject.test,
      treatment=treatment.test,
      time.dosing=time.dosing.test
    ),
    data.frame(
      conc=c(1, 6),
      time=c(0, 0),
      subject=factor(c("a", "f"))
    ),
    ignore_attr = TRUE
  )
})

# This data will be used multiple times in testing, and it is
# nontrivial to create.
generate.data <- function() {
  set.seed(5)
  tmpdata <-
    merge(
      data.frame(
        subject=factor(1:10),
        css.re=rnorm(10, sd=0.2),
        tss.re=rnorm(10, sd=0.2),
        treatment=rep(c("A", "B"), each=5)
      ),
      data.frame(
        treatment=c("A", "B"),
        css.mean=c(5, 10),
        tss.mean=5
      )
    )
  tmpdata <- merge(tmpdata, data.frame(time=0:14))
  tmpdata$conc.resid <- rnorm(nrow(tmpdata), sd=0.05)
  tmpdata$conc <- with(tmpdata,
                       css.mean*exp(css.re+conc.resid)*
                       (1-exp(log(1-0.9)*time/(tss.mean*exp(tss.re)))))
  tmpdata
}

# Note that this graphically represents the test
# library(latticeExtra)
# (xyplot(conc~time|treatment,
#         groups=subject,
#         data=generate.data(),
#         type="l") +
#  layer(panel.abline(h=5, col="gray", lty=2), packets=1) +
#  layer(panel.abline(h=10, col="gray", lty=2), packets=2))

test_that("pk.tss.stepwise.linear", {
  tmpdata <- generate.data()
  expect_equal(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           verbose=FALSE),
    data.frame(tss.stepwise.linear=7),
    ignore_attr = "estimates"
  )

  expect_warning(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           min.points=c(3, 4),
                           time.dosing=0:14,
                           verbose=FALSE),
    regexp="Only first value of min.points is used"
  )

  expect_error(
    pk.tss.stepwise.linear(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:14,
      min.points="A",
      level="A",
      verbose=FALSE
    ),
    class="pknca_error_tss_min_points_invalid",
    regexp="Must be of type 'single integerish value'"
  )
  expect_error(
    pk.tss.stepwise.linear(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:14,
      min.points=1,
      level="A",
      verbose=FALSE
    ),
    regexp="Element 1 is not >= 3"
  )
  
  expect_error(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level="A",
                           verbose=FALSE),
    regexp="Must be of type 'number'",
    class="pknca_error_tss_argument_invalid"
  )

  expect_error(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=2,
                           verbose=FALSE),
    regexp="level must be between 0 and 1, exclusive"
  )
  
  expect_error(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=-1,
                           verbose=FALSE),
    regexp="level must be between 0 and 1, exclusive"
  )
  expect_error(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=0,
                           verbose=FALSE),
    regexp="level must be between 0 and 1, exclusive"
  )
  expect_error(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=1,
                           verbose=FALSE),
    regexp="level must be between 0 and 1, exclusive"
  )

  expect_warning(
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=c(0.95, 0.99),
                           verbose=FALSE),
    regexp="Only first value of level is being used"
  )

  # Check outputs
  suppressMessages(
    withr::with_options(
      list(try.outFile=nullfile()),
      expect_message(
        pk.tss.stepwise.linear(
          conc=tmpdata$conc,
          time=tmpdata$time,
          subject=tmpdata$subject,
          treatment=tmpdata$treatment,
          time.dosing=0:14,
          level=0.8,
          verbose=TRUE
        ),
        regexp="Trying 0"
      )
    )
  )
  suppressMessages(
    withr::with_options(
      list(try.outFile=nullfile()),
      expect_message(
        pk.tss.stepwise.linear(
          conc=tmpdata$conc,
          time=tmpdata$time,
          subject=tmpdata$subject,
          treatment=tmpdata$treatment,
          time.dosing=0:14,
          level=0.8,
          verbose=TRUE
        ),
        regexp="Current interval"
      )
    )
  )
  
  # Ensure that the first value really is used
  expect_warning(v1 <-
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           level=c(0.8, 0.99),
                           verbose=FALSE))
  expect_equal(
    v1,
    pk.tss.stepwise.linear(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:14,
      level=0.8,
      verbose=FALSE
    )
  )

  # Confirm testing for minimum number of data points
  expect_warning(
    v1 <- pk.tss.stepwise.linear(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:1,
      min.points=3,
      level=0.99,
      verbose=FALSE
    ),
    regexp="After removing non-dosing time points, insufficient data remains for tss calculation"
  )
  expect_equal(v1, data.frame(tss.stepwise.linear=NA_real_), ignore_attr = "estimates")

  # Confirm the linear model works when subject-level data is not given.
  suppressMessages(
    expect_equal(
      pk.tss.stepwise.linear(conc=tmpdata$conc,
                             time=tmpdata$time,
                             treatment=tmpdata$treatment,
                             time.dosing=0:14,
                             verbose=FALSE),
      data.frame(tss.stepwise.linear=5),
      info="pk.tss.stepwise.linear no subject",
      ignore_attr = "estimates"
    )
  )
})

test_that("pk.tss.monoexponential", {
  tmpdata <- generate.data()
  expect_equal(
    pk.tss.monoexponential(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:14,
      verbose=FALSE
    ),
    data.frame(
      subject=factor(c(1, 10, 2:9), levels=1:10),
      treatment=
        factor(c("A", "B", "A", "A", "A", "A", "B", "B", "B", "B")),
      tss.monoexponential.population=4.57618156812974,
      tss.monoexponential.popind=c(
        5.14156352865421, 4.64862524830397, 4.45956707917941,
        4.41492203844343, 4.6782583033301, 4.0823047621517,
        4.96242115751172, 4.52424147509819, 3.70338406668837,
        5.1465280219363),
      tss.monoexponential.individual=c(
        5.87784329336254, 4.71066285661623, 4.51882509145954,
        3.91269286106442, 4.74475071729459, 3.99341726779716,
        5.08737230904342, 4.50068650719192, 3.4876172020751,
        5.35051537086801),
      # Each treatment's own fit
      tss.monoexponential.single=
        rep(c(4.49364717175, 4.59871031113), c(1, 1))[c(1, 2, 1, 1, 1, 1, 2, 2, 2, 2)]
    ),
    tolerance=1e-4,
    ignore_attr = "estimates"
  )
  expect_warning(
    expect_equal(
      pk.tss.monoexponential(
        conc=c(0, 0, 0, 0),
        time=0:3,
        subject=c(1, 1, 1, 1),
        treatment=c("A", "A", "A", "A"),
        time.dosing=0:3,
        tss.fraction=0.9,
        output="single"
      ),
      data.frame(tss.monoexponential.single=NA_real_),
      info="Single-subject data fitting works when it does not converge.",
      ignore_attr = "estimates"
    ),
    regexp = "approximate covariance matrix for parameter estimates not of full rank",
    class = "pknca_warning_tss_individual_fit_failed"
  )
})

test_that("pk.tss.monoexponential without treatment", {
  tmpdata <- generate.data()
    expect_equal(
      pk.tss.monoexponential(
        conc=tmpdata$conc,
        time=tmpdata$time,
        subject=tmpdata$subject,
        time.dosing=0:14,
        verbose=FALSE
      ),
      data.frame(
        # The levels are those of the subject given
        subject=factor(c(1, 10, 2:9), levels=1:10),
        tss.monoexponential.population=4.561580,
        tss.monoexponential.popind=c(
          5.028357, 4.672555, 4.536178,
          4.295758, 4.660561, 4.158700,
          4.940674, 4.507900, 3.676531,
          5.138583),
        tss.monoexponential.individual=c(
          5.87784329336254, 4.71066285661623, 4.51882509145954,
          3.91269286106442, 4.74475071729459, 3.99341726779716,
          5.08737230904342, 4.50068650719192, 3.4876172020751,
          5.35051537086801),
        tss.monoexponential.single=4.56067603534
      ),
      tolerance=1e-4,
      ignore_attr = "estimates"
    )
})

test_that("pk.tss.monoexponential corner case tests", {
  tmpdata <- generate.data()
  # population output, only:  one row per subject, with its treatment
  expect_equal(
    pk.tss.monoexponential(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      treatment=tmpdata$treatment,
      time.dosing=0:14,
      output = "population",
      verbose=FALSE
    ),
    data.frame(
      subject=factor(seq_len(10)),
      treatment=factor(rep(c("A", "B"), each=5)),
      tss.monoexponential.population=4.57618156812974
    ),
    tolerance=1e-4,
    ignore_attr = "estimates"
  )
  # (Pseudo) single treatment, only
  expect_equal(
    pk.tss.monoexponential(
      conc=tmpdata$conc,
      time=tmpdata$time,
      subject=tmpdata$subject,
      time.dosing=0:14,
      output = "population",
      verbose=FALSE
    ),
    data.frame(
      subject=factor(seq_len(10)),
      tss.monoexponential.population=4.56157960341961
    ),
    tolerance=1e-4,
    ignore_attr = "estimates"
  )
})

test_that("pk.tss.monoexponential expected warnings and errors", {
  tmpdata <- generate.data()
  expect_error(
    pk.tss.monoexponential(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           tss.fraction=factor(1)),
    regexp="Must be of type 'number'"
  )
  suppressWarnings(
    expect_warning(
      pk.tss.monoexponential(
        conc=tmpdata$conc,
        time=tmpdata$time,
        subject=tmpdata$subject,
        treatment=tmpdata$treatment,
        time.dosing=0:14,
        tss.fraction=c(0.5, 0.8)
      ),
      regexp="Only first value of tss.fraction is being used"
    )
  )
  expect_error(
    pk.tss.monoexponential(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           tss.fraction=0),
    regexp="tss.fraction must be between 0 and 1, exclusive")
  expect_error(
    pk.tss.monoexponential(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           tss.fraction=1),
    regexp="tss.fraction must be between 0 and 1, exclusive")
  expect_error(
    pk.tss.monoexponential(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           tss.fraction=-1),
    regexp="tss.fraction must be between 0 and 1, exclusive")
  expect_error(
    pk.tss.monoexponential(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           tss.fraction=2),
    regexp="tss.fraction must be between 0 and 1, exclusive")
  suppressWarnings(
    expect_warning(
      pk.tss.monoexponential(conc=tmpdata$conc,
                             time=tmpdata$time,
                             subject=tmpdata$subject,
                             treatment=tmpdata$treatment,
                             time.dosing=0:14,
                             tss.fraction=0.5),
      regexp="tss.fraction is usually >= 0.8"
    )
  )
  tmpdata_single_subject <- tmpdata[tmpdata$subject == 1 & tmpdata$treatment == "A", ]
  expect_warning(
    tss_single_subject <-
      pk.tss.monoexponential(
        conc=tmpdata_single_subject$conc,
        time=tmpdata_single_subject$time,
        subject=tmpdata_single_subject$subject,
        treatment=tmpdata_single_subject$treatment,
        time.dosing=0:14,
        tss.fraction=0.8
      ),
    regexp="Cannot give 'population', 'popind', or 'individual' output without multiple subjects of data",
    fixed=TRUE
  )
  expect_equal(
    tss_single_subject,
    data.frame(tss.monoexponential.single=4.108541),
    tolerance=1e-5,
    ignore_attr = "estimates"
  )
})

test_that("pk.tss", {
  # Ensure that pk.tss will go to the correct type of model
  tmpdata <- generate.data()
  suppressWarnings(
    expect_equal(
      pk.tss(
        conc=tmpdata$conc,
        time=tmpdata$time,
        subject=tmpdata$subject,
        treatment=tmpdata$treatment,
        time.dosing=0:14,
        verbose=FALSE,
        type="monoexponential"
      ),
      pk.tss.monoexponential(
        conc=tmpdata$conc,
        time=tmpdata$time,
        subject=tmpdata$subject,
        treatment=tmpdata$treatment,
        time.dosing=0:14,
        verbose=FALSE
      )
    )
  )

  expect_equal(
    pk.tss(conc=tmpdata$conc,
           time=tmpdata$time,
           subject=tmpdata$subject,
           treatment=tmpdata$treatment,
           time.dosing=0:14,
           verbose=FALSE,
           type="stepwise.linear"),
    pk.tss.stepwise.linear(conc=tmpdata$conc,
                           time=tmpdata$time,
                           subject=tmpdata$subject,
                           treatment=tmpdata$treatment,
                           time.dosing=0:14,
                           verbose=FALSE))

  # pk.tss will calculate both if requested
  suppressWarnings(
    expect_equal(
      pk.tss(
        conc=tmpdata$conc,
        time=tmpdata$time,
        subject=tmpdata$subject,
        treatment=tmpdata$treatment,
        time.dosing=0:14,
        verbose=FALSE,
        type=c("monoexponential", "stepwise.linear")
      ),
      merge(
        pk.tss.monoexponential(
          conc=tmpdata$conc,
          time=tmpdata$time,
          subject=tmpdata$subject,
          treatment=tmpdata$treatment,
          time.dosing=0:14,
          verbose=FALSE
        ),
        pk.tss.stepwise.linear(
          conc=tmpdata$conc,
          time=tmpdata$time,
          subject=tmpdata$subject,
          treatment=tmpdata$treatment,
          time.dosing=0:14,
          verbose=FALSE
        ),
        all=TRUE
      ),
      ignore_attr = "estimates"
    )
  )
})

test_that("pk.tss.monoexponential with single-subject data", {
  d_prep <- datasets::Theoph[datasets::Theoph$Subject %in% 2, ]
  dose_times <- seq(0, 96-1, by=6)
  d_multidose <-
    superposition(
      conc=d_prep$conc,
      time=d_prep$Time,
      tau=96, # 48 hours
      n.tau=1, # One tau interval (0 to 48 hours)
      dose.times=dose_times
    )
  expect_equal(
    pk.tss.monoexponential(
      conc=d_multidose$conc, time=d_multidose$time, subject=rep(1, nrow(d_multidose)),
      time.dosing=dose_times, subject.dosing=rep(1, length(dose_times)),
      output="single"
    ),
    data.frame(tss.monoexponential.single=22.53),
    tolerance=0.001,
    ignore_attr = "estimates"
  )
})

test_that("verbose being TRUE", {
  d_prep <- datasets::Theoph[datasets::Theoph$Subject %in% 2, ]
  dose_times <- seq(0, 96-1, by=6)
  d_multidose <-
    superposition(
      conc=d_prep$conc,
      time=d_prep$Time,
      tau=96, # 48 hours
      n.tau=1, # One tau interval (0 to 48 hours)
      dose.times=dose_times
    )
  expect_equal(
    pk.tss.monoexponential(
      conc=d_multidose$conc, time=d_multidose$time, subject=rep(1, nrow(d_multidose)),
      time.dosing=dose_times, subject.dosing=rep(1, length(dose_times)),
      output="single", verbose = TRUE
    ),
    data.frame(tss.monoexponential.single=22.53),
    tolerance=0.001,
    ignore_attr = "estimates"
  )
})

test_that("tss Monoexponential no models converged", {
  bad_data <- data.frame(subject=rep(1:2, each = 4), time=0, conc=0, tss.constant=0.9)
  expect_warning(pk.tss.monoexponential.population(data = bad_data, output = "population"),
  regexp = "No population model for monoexponential Tss converged, no results given")
})

test_that("tss Monoexponential no models converged with verbose = TRUE", {
  bad_data <- data.frame(subject=rep(1:2, each = 4), time=0, conc=0, tss.constant=0.9)
  expect_warning(pk.tss.monoexponential.population(data = bad_data, output = "population", verbose = TRUE),
                 regexp = "No population model for monoexponential Tss converged, no results given")
})

test_that("pk.tss.stepwise.linear without subject uses the exact lm t interval", {
  # Fixed 5-point dataset: df = 3, exact t interval is coef +/- qt(0.975, 3) * se
  d5 <- data.frame(conc = c(10.2, 9.8, 10.3, 10.1, 9.9), time = 0:4)
  fit5 <- stats::lm(conc ~ time, data = d5)
  coef_row <- summary(fit5)$coefficients["time", ]
  half_width_t <- stats::qt(0.975, df = 3) * coef_row[["Std. Error"]]
  expected_t <- coef_row[["Estimate"]] + c(-1, 1) * half_width_t
  interval5 <-
    pk.tss.stepwise.linear_interval(
      modeldata = d5,
      formula.to.fit = conc ~ time,
      level = 0.95
    )
  expect_equal(interval5[c(1, 3)], expected_t, tolerance = 1e-10)
  expect_equal(interval5[c(1, 3)], c(-0.2645817705, 0.2045817705), tolerance = 1e-9)
  expect_equal(interval5[2], -0.03, tolerance = 1e-10)

  # Null-hypothesis width ratio t/z for n = 5 (df = 3) equals qt / qnorm
  z_width <- 2 * stats::qnorm(0.975) * coef_row[["Std. Error"]]
  t_width <- interval5[3] - interval5[1]
  expect_equal(
    t_width / z_width,
    stats::qt(0.975, df = 3) / stats::qnorm(0.975),
    tolerance = 1e-10
  )

  # Exact t interval across start times and confidence levels with treatment
  tmpdata <- generate.data()
  for (start_time in 0:10) {
    current_data <- tmpdata[tmpdata$time >= start_time, ]
    fit <- stats::lm(conc ~ time + treatment, data = current_data)
    for (level in c(0.9, 0.95, 0.99)) {
      expected <- as.vector(stats::confint(fit, "time", level = level))
      interval <-
        pk.tss.stepwise.linear_interval(
          modeldata = current_data[, c("conc", "time", "treatment")],
          formula.to.fit = conc ~ time + treatment,
          level = level
        )
      expect_equal(interval[c(1, 3)], expected, tolerance = 1e-10)
      expect_equal(interval[2], unname(stats::coef(fit)[["time"]]))
    }
  }
})

test_that("pk.tss.stepwise.linear boundary profile differs between t and z quantiles", {
  # At start = 0 (df = 5, t = 3.234 > 2.571) and start = 1 (df = 4, t = 2.941 >
  # 2.776), slope is significant under both t and z.  At start = 2 (n = 5, df =
  # 3, t = 2.093), 1.960 < t < 3.182, so the t interval includes 0 (Tss = 2)
  # whereas a z interval would exclude 0 and delay Tss to 3.
  conc <- c(0, 6, 8.5, 10, 9.8, 10.2, 10.1)
  time <- 0:6
  res <-
    pk.tss.stepwise.linear(
      conc = conc,
      time = time,
      time.dosing = time,
      level = 0.95
    )
  expect_equal(res, data.frame(tss.stepwise.linear = 2), ignore_attr = "estimates")
  expect_equal(attr(res, "estimates")$status, "estimated")
})

test_that("pk.tss.stepwise.linear handles zero residual df and degenerate inputs", {
  # 3 observations with 3 parameters (intercept, time, treatment) -> df = 0
  expect_warning(
    res_df0 <-
      pk.tss.stepwise.linear(
        conc = 1:3,
        time = 0:2,
        treatment = c("A", "A", "B"),
        time.dosing = 0:2,
        min.points = 3
      ),
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(res_df0, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  est_df0 <- tss_test_check_estimates(res_df0)
  expect_equal(est_df0$status, "insufficient_data")

  # Direct interval helper signals classed errors for zero df and non-finite CI
  expect_error(
    pk.tss.stepwise.linear_interval(
      modeldata = data.frame(conc = 1:3, time = 0:2, treatment = factor(c("A", "A", "B"))),
      formula.to.fit = conc ~ time + treatment,
      level = 0.95
    ),
    class = "pknca_error_tss_stepwise_insufficient_df"
  )
  expect_error(
    pk.tss.stepwise.linear_interval(
      modeldata = data.frame(conc = 5, time = 0),
      formula.to.fit = conc ~ time,
      level = 0.95
    ),
    class = "pknca_error_tss_stepwise_insufficient_df"
  )
  expect_error(
    pk.tss.stepwise.linear_interval(
      modeldata = data.frame(conc = c(5, 6, 7), time = c(0, 0, 0)),
      formula.to.fit = conc ~ time,
      level = 0.95
    ),
    class = "pknca_error_tss_stepwise_nonfinite_ci"
  )

  # All-NA concentrations and single-point input give insufficient_data
  res_na <-
    suppressWarnings(
      pk.tss.stepwise.linear(
        conc = c(NA_real_, NA_real_, NA_real_),
        time = 0:2,
        time.dosing = 0:2
      )
    )
  expect_equal(res_na, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_equal(tss_test_check_estimates(res_na)$status, "insufficient_data")

  expect_warning(
    res_one <- pk.tss.stepwise.linear(conc = 5, time = 0, time.dosing = 0),
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(res_one, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_equal(tss_test_check_estimates(res_one)$status, "insufficient_data")
})

test_that("pk.tss.stepwise.linear treats an exact plateau as steady state at time 0", {
  for (n in c(4, 6)) {
    expect_no_warning(
      res <-
        pk.tss.stepwise.linear(
          conc = rep(5, n),
          time = seq_len(n) - 1,
          time.dosing = seq_len(n) - 1
        )
    )
    expect_equal(res, data.frame(tss.stepwise.linear = 0), ignore_attr = "estimates")
    expect_equal(tss_test_check_estimates(res)$status, "estimated")
  }

  # All-zero plateau is also steady state at time 0
  expect_no_warning(
    res_zero <- pk.tss.stepwise.linear(conc = rep(0, 4), time = 0:3, time.dosing = 0:3)
  )
  expect_equal(res_zero, data.frame(tss.stepwise.linear = 0), ignore_attr = "estimates")

  # Exact nonzero linear rise (including tiny scale) stays not_reached
  expect_no_warning(
    res_line <- pk.tss.stepwise.linear(conc = 1:5, time = 0:4, time.dosing = 0:4)
  )
  expect_equal(res_line, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_equal(tss_test_check_estimates(res_line)$status, "not_reached")

  expect_no_warning(
    res_tiny <- pk.tss.stepwise.linear(conc = 1e-9 * (0:4), time = 0:4, time.dosing = 0:4)
  )
  expect_equal(res_tiny, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_equal(tss_test_check_estimates(res_tiny)$status, "not_reached")
})

test_that(
  "pk.tss.stepwise.linear exact fits skip confint under any locale",
  {
  withr::local_envvar(LANGUAGE = "fr")

  # Exact plateau gives [0, 0] and Tss = 0 without warning
  expect_no_warning(
    iv_plateau <-
      pk.tss.stepwise.linear_interval(
        modeldata = data.frame(conc = rep(5, 4), time = 0:3),
        formula.to.fit = conc ~ time,
        level = 0.95
      )
  )
  expect_identical(iv_plateau[1], iv_plateau[2])
  expect_identical(iv_plateau[3], iv_plateau[2])
  expect_equal(iv_plateau, c(0, 0, 0))

  expect_no_warning(
    res_plateau <-
      pk.tss.stepwise.linear(
        conc = rep(5, 5),
        time = 0:4,
        time.dosing = 0:4
      )
  )
  expect_equal(
    res_plateau,
    data.frame(tss.stepwise.linear = 0),
    ignore_attr = "estimates"
  )

  # Exact linear rise gives [slope, slope] and NA (not_reached) without warning
  expect_no_warning(
    iv_line <-
      pk.tss.stepwise.linear_interval(
        modeldata = data.frame(conc = 1:5, time = 0:4),
        formula.to.fit = conc ~ time,
        level = 0.95
      )
  )
  expect_identical(iv_line[1], iv_line[2])
  expect_identical(iv_line[3], iv_line[2])
  expect_equal(iv_line, c(1, 1, 1))

  expect_no_warning(
    res_line <-
      pk.tss.stepwise.linear(
        conc = 1:5,
        time = 0:4,
        time.dosing = 0:4
      )
  )
  expect_equal(
    res_line,
    data.frame(tss.stepwise.linear = NA_real_),
    ignore_attr = "estimates"
  )
  expect_equal(tss_test_check_estimates(res_line)$status, "not_reached")

  # Exact plateau across two treatments gives Tss = 0 without warning
  expect_no_warning(
    res_trt <-
      pk.tss.stepwise.linear(
        conc = c(rep(5, 4), rep(10, 4)),
        time = rep(0:3, 2),
        treatment = rep(c("A", "B"), each = 4),
        time.dosing = 0:3
      )
  )
  expect_equal(
    res_trt,
    data.frame(tss.stepwise.linear = 0),
    ignore_attr = "estimates"
  )

  # Aliased time with zero residuals still aborts as non-finite CI without
  # raising a perfect-fit warning
  expect_no_warning(
    expect_error(
      pk.tss.stepwise.linear_interval(
        modeldata = data.frame(conc = c(5, 5, 5), time = c(0, 0, 0)),
        formula.to.fit = conc ~ time,
        level = 0.95
      ),
      class = "pknca_error_tss_stepwise_nonfinite_ci"
    )
  )

  # Degenerate inputs to concentration tolerance helper return 0 without warning
  expect_no_warning(
    expect_identical(tss_conc_tol(data.frame(conc = numeric(0))), 0)
  )
  expect_no_warning(
    expect_identical(
      tss_conc_tol(data.frame(conc = c(NA_real_, NA_real_))),
      0
    )
  )
  expect_no_warning(
    expect_identical(tss_conc_tol(data.frame(conc = c(1, Inf))), 0)
  )

  # Non-finite concentration on a row dropped by lm() (check = FALSE) falls
  # back to zero concentration tolerance without warning
  expect_no_warning(
    res_inf_conc <- pk.tss.stepwise.linear(
      conc = c(10, 12, 10, 11, 9, 11, Inf),
      time = c(0, 1, 2, 0, 1, 2, 2),
      treatment = c("A", "A", "A", "B", "B", "B", NA),
      time.dosing = c(0, 1, 2),
      check = FALSE
    )
  )
  expect_equal(
    res_inf_conc,
    data.frame(tss.stepwise.linear = 0),
    ignore_attr = "estimates"
  )
  expect_identical(attr(res_inf_conc, "estimates")$status, "estimated")

  # Finite times whose range overflows to Inf fall back to zero slope tolerance
  d_wide <- data.frame(
    conc = c(10, 10, 10, 10),
    time = c(-1e308, -1e307, 1e307, 1e308)
  )
  expect_no_warning(
    expect_true(tss_interval_includes_zero(c(0, 0, 0), d_wide))
  )
  expect_no_warning(
    expect_false(tss_interval_includes_zero(c(1e-320, 1e-320, 1e-320), d_wide))
  )
  expect_no_warning(
    expect_true(tss_interval_includes_zero(c(-1, 0, 1), d_wide))
  )

  # Zero time span (single point) also falls back to zero slope tolerance
  d_one <- data.frame(conc = 10, time = 0)
  expect_true(tss_interval_includes_zero(c(0, 0, 0), d_one))
  expect_false(tss_interval_includes_zero(c(1e-20, 1e-20, 1e-20), d_one))

  # Exported calls whose first-dose shift overflows abort with a classed error
  expect_error(
    pk.tss.stepwise.linear(
      conc = d_wide$conc,
      time = d_wide$time,
      time.dosing = d_wide$time
    ),
    class = "pknca_error_tss_time_overflow"
  )
  expect_error(
    pk.tss.data.prep(
      conc = d_wide$conc,
      time = d_wide$time,
      time.dosing = d_wide$time
    ),
    class = "pknca_error_tss_time_overflow"
  )
  expect_error(
    pk.tss.data.prep(
      conc = d_wide$conc,
      time = d_wide$time,
      subject = rep("1", 4L),
      subject.dosing = rep("1", 4L),
      time.dosing = d_wide$time
    ),
    class = "pknca_error_tss_time_overflow"
  )
  expect_identical(
    tss_time_since_first_dose(numeric(0), numeric(0)),
    numeric(0)
  )
})

test_that("pk.tss.stepwise.linear subject branch uses nlme::intervals unchanged", {
  tmpdata <- generate.data()
  current_data <- tmpdata[tmpdata$time >= 7, ]
  lme_fit <-
    nlme::lme(
      conc ~ time + treatment,
      random = ~ time | subject,
      data = current_data
    )
  expected <- nlme::intervals(lme_fit, level = 0.95, which = "fixed")$fixed["time", ]
  actual <-
    pk.tss.stepwise.linear_interval(
      modeldata = current_data,
      formula.to.fit = conc ~ time + treatment,
      level = 0.95
    )
  expect_equal(actual, expected, tolerance = 1e-10)
})

test_that("pk.tss.stepwise.linear warns when model failures may explain no steady state", {
  tmpdata <- generate.data()
  local_mocked_bindings(
    pk.tss.stepwise.linear_interval = function(...) stop("the model did not converge")
  )
  expect_warning(
    res <-
      pk.tss.stepwise.linear(
        conc = tmpdata$conc, time = tmpdata$time, treatment = tmpdata$treatment,
        time.dosing = 0:14, verbose = FALSE
      ),
    regexp = "from time 0: the model did not converge",
    class = "pknca_warning_tss_stepwise_fit_failed"
  )
  expect_equal(res, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
})

test_that("pk.tss.stepwise.linear does not warn for failures when steady state is found", {
  # The early start times of the mixed-effects model do not converge with
  # these data, and the later ones find steady state
  tmpdata <- generate.data()
  expect_no_warning(
    res <-
      pk.tss.stepwise.linear(
        conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject,
        treatment = tmpdata$treatment, time.dosing = 0:14, verbose = FALSE
      )
  )
  expect_equal(res, data.frame(tss.stepwise.linear = 7), ignore_attr = "estimates")
})

# Single-estimate path, warnings, and NA meanings ####

test_that("nca.reporter's per-treatment estimates: population and stepwise for each treatment", {
  d <- tss_test_theoph()
  ret <- list()
  for (trt in c("A", "B")) {
    d_trt <- d[d$treatment == trt, ]
    args <-
      list(
        conc = d_trt$conc, time = d_trt$time, subject = d_trt$Subject,
        subject.dosing = rep(unique(d_trt$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 6)
      )
    fit_mono <- suppressWarnings(do.call(pk.tss, c(args, list(type = "monoexponential", output = "population"))))
    fit_step <- suppressWarnings(do.call(pk.tss, c(args, list(type = "stepwise.linear"))))
    ret[[trt]] <-
      c(unique(fit_mono$tss.monoexponential.population), unique(fit_step$tss.stepwise.linear))
  }
  # The selected population model of treatment A does not converge (nlme warns
  # that an inner step did not), so its estimate is pinned only to the
  # precision that holds on every platform; see tss_test_tolerance_unconverged
  expect_equal(ret$A, c(27.064, NA), tolerance = tss_test_tolerance_unconverged)
  expect_equal(ret$B, c(25.9513099761, 60), tolerance = tss_test_tolerance_converged)
})

test_that("only the selected population model's nlme warnings are given, as one classed warning", {
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]
  fit_a <-
    collect_warnings(
      pk.tss(
        conc = d_a$conc, time = d_a$time, subject = d_a$Subject,
        subject.dosing = rep(unique(d_a$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 6),
        type = "monoexponential", output = "population"
      )
    )
  # A Tss random effect is selected, so there is one row per subject
  expect_equal(
    fit_a$value,
    data.frame(subject = factor(as.character(1:6)), tss.monoexponential.population = 27.064),
    tolerance = tss_test_tolerance_unconverged,
    ignore_attr = "estimates"
  )
  # The selected model warned (in an inner step of an outer loop that
  # converged), and the warnings are given as one classed warning that names
  # the model and quotes them, as the estimates attribute does.  nlme's own
  # text is not pinned:  how many inner steps do not converge differs between
  # platforms.
  expect_equal(tss_test_warning_classes(fit_a), "pknca_warning_tss_population_fit_warning")
  prefix_a <-
    paste(
      "The selected population model for monoexponential Tss",
      "(Fixed effects of Single Ctrough.ss and Single value for Tss; random effects of Ctrough.ss and Tss)",
      "gave warnings while fitting: "
    )
  msg_a <- conditionMessage(fit_a$warnings[[1]])
  expect_true(startsWith(msg_a, prefix_a))
  expect_equal(attr(fit_a$value, "estimates")$fit_warning, substring(msg_a, nchar(prefix_a) + 1))

  d_b <- d[d$treatment == "B", ]
  fit_b <-
    collect_warnings(
      pk.tss(
        conc = d_b$conc, time = d_b$time, subject = d_b$Subject,
        subject.dosing = rep(unique(d_b$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 6),
        type = "monoexponential", output = "population"
      )
    )
  # No Tss random effect is selected, and there is still one row per subject
  expect_equal(
    fit_b$value,
    data.frame(subject = factor(as.character(c(10:12, 7:9))), tss.monoexponential.population = 25.9513099761),
    tolerance = tss_test_tolerance_converged,
    ignore_attr = "estimates"
  )
  # Only a candidate that is not selected warned (see the next test); its
  # warnings do not bear on the estimate, so none is given
  expect_length(fit_b$warnings, 0)
})

test_that("nlme warns for candidate population models that are not selected", {
  # In each treatment the candidate with random effects on both parameters does
  # not converge:  nlme warns (how often differs between platforms), and its
  # AIC and Tss are pinned only to the precision that holds on every platform.
  # The other candidates converge without a warning.
  # Treatment A: the selected candidate (lowest AIC) is the one that warns
  cand_a <- tss_test_candidates("A")
  expect_equal(cand_a$ranef, c("Ctrough.ss and Tss", "Tss", "Ctrough.ss"))
  expect_equal(cand_a$AIC[1], 235.918, tolerance = tss_test_tolerance_unconverged)
  expect_equal(cand_a$tss[1], 27.064, tolerance = tss_test_tolerance_unconverged)
  expect_gt(cand_a$n_warnings[1], 0)
  expect_equal(cand_a$AIC[2:3], c(365.855715464, 237.871937182), tolerance = tss_test_tolerance_converged)
  expect_equal(cand_a$tss[2:3], c(337.7406623001, 32.4765305943), tolerance = tss_test_tolerance_converged)
  expect_equal(cand_a$n_warnings[2:3], c(0L, 0L))
  expect_equal(which.min(cand_a$AIC), 1L)
  # Treatment B: only a candidate that is not selected warns
  cand_b <- tss_test_candidates("B")
  expect_equal(cand_b$ranef, c("Ctrough.ss and Tss", "Tss", "Ctrough.ss"))
  expect_equal(cand_b$AIC[1], 170.255, tolerance = tss_test_tolerance_unconverged)
  expect_equal(cand_b$tss[1], 26.388, tolerance = tss_test_tolerance_unconverged)
  expect_gt(cand_b$n_warnings[1], 0)
  expect_equal(cand_b$AIC[2:3], c(331.967162491, 166.466076310), tolerance = tss_test_tolerance_converged)
  expect_equal(cand_b$tss[2:3], c(86.8843944195, 25.9513099761), tolerance = tss_test_tolerance_converged)
  expect_equal(cand_b$n_warnings[2:3], c(0L, 0L))
  expect_equal(which.min(cand_b$AIC), 3L)
})

test_that("one call with two treatments gives the population value with each subject's treatment", {
  d <- tss_test_theoph()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, treatment = d$treatment,
        subject.dosing = rep(unique(d$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 12),
        type = "monoexponential", output = "population"
      )
    )
  # The selected model has one Tss for both treatments.  It does not converge
  # (nlme warns), so its estimate is pinned only to the precision that holds
  # on every platform.
  expect_equal(
    fit,
    data.frame(
      subject = factor(as.character(c(1, 10:12, 2:9))),
      treatment = factor(c("A", "B", "B", "B", "A", "A", "A", "A", "A", "B", "B", "B")),
      tss.monoexponential.population = 26.416
    ),
    tolerance = tss_test_tolerance_unconverged,
    ignore_attr = "estimates"
  )
})

test_that("the single output per treatment fits each treatment and joins the population rows of the treatment", {
  d <- tss_test_theoph()
  args <-
    list(
      conc = d$conc, time = d$time, subject = d$Subject,
      subject.dosing = rep(unique(d$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 12),
      type = "monoexponential"
    )
  fit <-
    suppressWarnings(do.call(pk.tss, c(args, list(treatment = d$treatment, output = c("population", "single")))))
  # Each subject is in its own treatment only:  the single rows join the
  # population rows by treatment, so a subject is not paired with another
  # treatment's estimate.  The population model does not converge (see the
  # previous test), so its estimate has the looser tolerance.
  expect_equal(
    fit[, c("treatment", "subject", "tss.monoexponential.single")],
    data.frame(
      treatment = factor(rep(c("A", "B"), each = 6)),
      subject = factor(as.character(c(1, 3:5, 2, 6, 10:12, 7:9)), levels = as.character(c(1, 10:12, 2:9))),
      tss.monoexponential.single = rep(c(29.5184173115, 26.1732211957), each = 6)
    ),
    tolerance = tss_test_tolerance_converged,
    ignore_attr = "estimates"
  )
  expect_equal(fit$tss.monoexponential.population, rep(26.416, 12), tolerance = tss_test_tolerance_unconverged)
  expect_equal(names(fit), c("treatment", "subject", "tss.monoexponential.population", "tss.monoexponential.single"))
  # ... which are the fits of each treatment alone (the fit of all the data is
  # 27.87592)
  for (trt in c("A", "B")) {
    d_trt <- d[d$treatment == trt, ]
    fit_trt <-
      suppressWarnings(
        pk.tss(
          conc = d_trt$conc, time = d_trt$time, subject = d_trt$Subject, time.dosing = tss_test_dose_times(),
          type = "monoexponential", output = "single"
        )
      )
    expect_equal(
      fit_trt$tss.monoexponential.single,
      unique(fit$tss.monoexponential.single[fit$treatment == trt]),
      tolerance = 1e-6
    )
  }
  fit_no_treatment <- suppressWarnings(do.call(pk.tss, c(args, list(output = "single"))))
  expect_equal(fit_no_treatment, data.frame(tss.monoexponential.single = 27.87592), tolerance = 1e-6, ignore_attr = "estimates")
})

test_that("the stepwise estimate, common to the treatments, repeats on every monoexponential row", {
  d <- tss_test_theoph()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, treatment = d$treatment,
        subject.dosing = rep(unique(d$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 12),
        type = c("monoexponential", "stepwise.linear"), output = "population"
      )
    )
  expect_equal(
    fit,
    data.frame(
      subject = factor(as.character(c(1, 10:12, 2:9))),
      treatment = factor(c("A", "B", "B", "B", "A", "A", "A", "A", "A", "B", "B", "B")),
      tss.monoexponential.population = 26.416,
      tss.stepwise.linear = 108
    ),
    tolerance = tss_test_tolerance_unconverged,
    ignore_attr = "estimates"
  )
})

test_that("stepwise with too few troughs returns a data frame with NA", {
  d <- tss_test_theoph()
  keep <- d$time %in% c(0, 12)
  expect_warning(
    fit_step <-
      pk.tss(conc = d$conc[keep], time = d$time[keep], subject = d$Subject[keep], time.dosing = c(0, 12), type = "stepwise.linear"),
    class = "pknca_warning_tss_insufficient_data"
  )
  # A data frame with the estimate's column, so that pk.tss() merges it as
  # that column
  expect_equal(fit_step, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  fit_both <-
    suppressWarnings(
      pk.tss(
        conc = d$conc[keep], time = d$time[keep], subject = d$Subject[keep], time.dosing = c(0, 12),
        type = c("monoexponential", "stepwise.linear"), output = "single"
      )
    )
  expect_equal(fit_both, data.frame(tss.monoexponential.single = NA_real_, tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
})

test_that("a treatment column with one level is dropped from the result", {
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d_a$conc, time = d_a$time, subject = d_a$Subject, treatment = d_a$treatment,
        time.dosing = tss_test_dose_times(), type = "monoexponential", output = c("population", "single")
      )
    )
  expect_equal(
    fit[, c("subject", "tss.monoexponential.single")],
    data.frame(subject = factor(as.character(1:6)), tss.monoexponential.single = 29.51842),
    tolerance = tss_test_tolerance_converged,
    ignore_attr = "estimates"
  )
  # The selected population model of treatment A does not converge (nlme warns
  # that an inner step did not), so its estimate is pinned only to the
  # precision that holds on every platform; see tss_test_tolerance_unconverged
  expect_equal(fit$tss.monoexponential.population, rep(27.064, 6), tolerance = tss_test_tolerance_unconverged)
  expect_equal(names(fit), c("subject", "tss.monoexponential.population", "tss.monoexponential.single"))
})

test_that("when the Tss-by-treatment model is selected, each treatment has its own population Tss", {
  # The model with a Tss by treatment has no coefficient named "tss":  each
  # treatment's Tss is its own coefficient
  d <- tss_test_two_tss()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment,
        time.dosing = 0:30, type = "monoexponential", output = c("population", "popind")
      )
    )
  # The true Tss are 5 and 15; the individual estimates add the subject's
  # random effect to the Tss of its treatment
  expect_equal(
    fit,
    data.frame(
      subject = factor(1:10),
      treatment = factor(rep(c("A", "B"), each = 5)),
      tss.monoexponential.population = rep(c(4.55515409582, 13.65350210893), each = 5),
      tss.monoexponential.popind =
        c(
          5.90625086071, 4.40940947938, 3.99206337780, 4.61448083346, 3.85356592774,
          14.21690725051, 14.06000708786, 10.32522534867, 15.47027499399, 14.19509586364
        )
    ),
    tolerance = tss_test_tolerance_converged,
    ignore_attr = "estimates"
  )
})

test_that("when the troughs are still rising, monoexponential gives an extrapolated estimate with no flag", {
  d <- tss_test_rising()
  fit <-
    collect_warnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$subject, time.dosing = 0:14,
        type = c("monoexponential", "stepwise.linear"), output = c("population", "single")
      )
    )
  # The last trough is at 14; both monoexponential estimates are past it
  expect_equal(
    fit$value,
    data.frame(
      subject = factor(1:8),
      tss.monoexponential.population = 54.7548037064,
      tss.monoexponential.single = 56.2803272907,
      tss.stepwise.linear = NA_real_
    ),
    tolerance = tss_test_tolerance_converged,
    ignore_attr = "estimates"
  )
  # The nlme warning came from a candidate population model that is not
  # selected, so it is not given
  expect_equal(tss_test_warning_classes(fit), "pknca_warning_tss_stepwise_fit_failed")
})

test_that("a failed single fit is NA with a classed warning that names the fit, and prints nothing", {
  # All the troughs are zero, so gnls cannot estimate the curve
  expect_silent(
    expect_warning(
      fit <-
        pk.tss(conc = c(0, 0, 0, 0), time = 0:3, subject = rep(1, 4), time.dosing = 0:3, type = "monoexponential", output = "single"),
      regexp = "A monoexponential gnls fit for Tss failed, so its estimate is NA:\nsingle: approximate covariance matrix for parameter estimates not of full rank",
      fixed = TRUE,
      class = "pknca_warning_tss_individual_fit_failed"
    )
  )
  expect_equal(fit, data.frame(tss.monoexponential.single = NA_real_), ignore_attr = "estimates")
})

test_that("a group with fewer than three troughs is not fit and has insufficient data, like one subject", {
  # Subject 2 has two troughs, too few for the two parameters of the curve and
  # its residual error
  d <- tss_test_theoph()
  d <- d[d$treatment == "A" & (d$Subject != "2" | d$time %in% c(0, 12)), ]
  expect_warning(
    fit <-
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        type = "monoexponential", output = "individual"
      ),
    regexp =
      paste0(
        "Too few troughs for a monoexponential gnls fit for Tss, so its estimate is NA:\n",
        "individual (subject 2): 2 trough(s), fewer than the 3 needed for the two parameters of the monoexponential curve and its residual error"
      ),
    fixed = TRUE,
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(is.na(fit$tss.monoexponential.individual), as.character(fit$subject) == "2")
  est <- tss_test_check_estimates(fit)
  expect_equal(est$status[est$subject == "2"], "insufficient_data")
  expect_equal(unique(est$status[est$subject != "2"]), "estimated")
  # A single fit with two troughs
  expect_warning(
    fit <-
      pk.tss(conc = c(0, 1000), time = 0:1, subject = c(1, 1), time.dosing = 0:1, type = "monoexponential", output = "single"),
    regexp = "single: 2 trough(s), fewer than the 3 needed",
    fixed = TRUE,
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(attr(fit, "estimates")$status, "insufficient_data")
})

test_that("the warnings of a gnls fit that gives an estimate are one classed warning", {
  local_mocked_bindings(
    tss_try_gnls = function(data, verbose, collector) {
      tss_collect_warnings(
        {
          warning("a gnls warning")
          nlme::gnls(
            conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
            params = list(ctrough.ss ~ 1, tss ~ 1),
            start = c(mean(data$conc), stats::median(unique(data$time))),
            data = data
          )
        },
        collector
      )
    }
  )
  d <- tss_test_theoph()
  d <- d[d$Subject %in% "1", ]
  expect_warning(
    fit <-
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        type = "monoexponential", output = "single"
      ),
    regexp = "A monoexponential gnls fit for Tss gave warnings while fitting:\nsingle: a gnls warning",
    fixed = TRUE,
    class = "pknca_warning_tss_individual_fit_warning"
  )
  expect_false(is.na(fit$tss.monoexponential.single))
})

test_that("stepwise NA when every start time fails to fit looks like steady state not reached", {
  d <- tss_test_linear_rise()
  expect_warning(
    fit <- pk.tss(conc = d$conc, time = d$time, subject = d$subject, time.dosing = 0:14, type = "stepwise.linear"),
    class = "pknca_warning_tss_stepwise_fit_failed"
  )
  expect_equal(fit, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
})

# Repeated records ####

test_that("repeated subject-time records are an error", {
  d <- tss_test_theoph()
  plasma <- d[d$treatment == "A", ]
  blood <- plasma
  blood$conc <- blood$conc * 0.4
  both <- rbind(plasma, blood)
  fit_plasma <-
    suppressWarnings(
      pk.tss(
        conc = plasma$conc, time = plasma$time, subject = plasma$Subject, time.dosing = tss_test_dose_times(),
        type = c("monoexponential", "stepwise.linear"), output = "population"
      )
    )
  # The selected population model of treatment A does not converge (nlme warns
  # that an inner step did not), so its estimate is pinned only to the
  # precision that holds on every platform; see tss_test_tolerance_unconverged
  expect_equal(unique(fit_plasma$tss.monoexponential.population), 27.064, tolerance = tss_test_tolerance_unconverged)
  expect_equal(unique(fit_plasma$tss.stepwise.linear), NA_real_)
  # Plasma and blood rows that no group separates would give one estimate from
  # both matrices (31.6 and 84 here, where plasma alone gives 27.1 and NA), so
  # they are refused
  err <-
    expect_error(
      pk.tss(
        conc = both$conc, time = both$time, subject = both$Subject, time.dosing = tss_test_dose_times(),
        type = c("monoexponential", "stepwise.linear"), output = "population"
      ),
      regexp =
        sprintf(
          "Rows that are not unique per group and time (column names: subject, time) found within time to steady-state concentration data.  Row numbers: %d, %d,",
          nrow(plasma) + 1L, nrow(plasma) + 2L
        ),
      fixed = TRUE,
      class = "pknca_error_tss_duplicate_rows"
    )
  expect_s3_class(err, "pknca_error_duplicate_rows")
  expect_equal(err$rows, nrow(plasma) + seq_len(nrow(plasma)))
  # The check is part of `check`
  expect_equal(
    nrow(pk.tss.data.prep(conc = both$conc, time = both$time, subject = both$Subject, time.dosing = 0, check = FALSE)),
    12L
  )
})

test_that("every record is checked for repeats, before cleaning and trough selection", {
  # At a time that is not a dose time, and with a missing concentration
  expect_error(
    pk.tss.data.prep(conc = c(1, 2, 3, 4), time = c(0, 0.5, 0.5, 1), subject = 1, time.dosing = 0:1),
    regexp = "Row numbers: 3",
    class = "pknca_error_tss_duplicate_rows"
  )
  expect_error(
    pk.tss.data.prep(conc = c(1, 2, NA, 4), time = c(0, 1, 1, 2), subject = 1, time.dosing = 0:2),
    regexp = "Row numbers: 3",
    class = "pknca_error_tss_duplicate_rows"
  )
})

test_that("a missing subject or treatment is an error, not a repeated record", {
  # Two missing subjects at one time would otherwise look like a repeat
  expect_error(
    pk.tss.data.prep(conc = c(1, 2, 3, 4), time = c(0, 0, 1, 1), subject = c(NA, NA, 1, 1), time.dosing = 0:1),
    regexp = "subject may not contain any NA values",
    class = "pknca_error_tss_subject_na"
  )
  expect_error(
    pk.tss.data.prep(
      conc = c(1, 2, 3, 4), time = c(0, 0, 1, 1), subject = c(1, 1, 1, 1), treatment = c(NA, NA, "A", "A"),
      time.dosing = 0:1
    ),
    regexp = "treatment may not contain any NA values",
    class = "pknca_error_tss_treatment_na"
  )
  # A missing time is the assertion of the times
  expect_error(
    pk.tss.data.prep(conc = c(1, 2), time = c(NA, NA), subject = c(1, 1), time.dosing = 0),
    regexp = "Assertion on 'time' failed: Contains missing values"
  )
})

test_that("repeated subject-time records are allowed when the treatment tells them apart", {
  # A crossover with times relative to each period
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 2, 3, 4), time = c(0, 1, 0, 1), subject = c(1, 1, 1, 1), treatment = c("A", "A", "B", "B"),
      time.dosing = 0:1
    ),
    data.frame(conc = c(1, 2, 3, 4), time = c(0, 1, 0, 1), treatment = factor(c("A", "A", "B", "B")))
  )
  expect_error(
    pk.tss.data.prep(
      conc = c(1, 2, 3, 4), time = c(0, 1, 0, 1), subject = c(1, 1, 1, 1), treatment = c("A", "A", "A", "B"),
      time.dosing = 0:1
    ),
    regexp = "(column names: subject, treatment, time) found within time to steady-state concentration data.  Row numbers: 3",
    fixed = TRUE,
    class = "pknca_error_tss_duplicate_rows"
  )
})

test_that("without subject, repeated times are a classed error without treatment and accepted with it", {
  err <-
    expect_error(
      pk.tss(conc = c(1, 2, 2, 3, 3), time = c(0, 1, 1, 2, 2), time.dosing = 0:2, type = "stepwise.linear"),
      regexp = "Contains duplicated values",
      class = "pknca_error_time_invalid"
    )
  expect_false(inherits(err, "pknca_error_tss_duplicate_rows"))
  # Pooled data with a treatment and no subject repeat times legitimately
  expect_equal(
    pk.tss.data.prep(conc = c(1, 2, 2, 3), time = c(0, 0, 1, 1), treatment = c("A", "B", "A", "B"), time.dosing = 0:1),
    data.frame(conc = c(1, 2, 2, 3), time = c(0, 0, 1, 1), treatment = factor(c("A", "B", "A", "B")))
  )
})

test_that("a repeated dose record selects its trough once", {
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]
  once <-
    pk.tss.data.prep(
      conc = d_a$conc, time = d_a$time, subject = d_a$Subject,
      subject.dosing = rep(unique(d_a$Subject), each = 14), time.dosing = rep(tss_test_dose_times(), 6)
    )
  twice <-
    pk.tss.data.prep(
      conc = d_a$conc, time = d_a$time, subject = d_a$Subject,
      subject.dosing = rep(unique(d_a$Subject), each = 28), time.dosing = rep(rep(tss_test_dose_times(), each = 2), 6)
    )
  expect_equal(nrow(once), 84L)
  expect_equal(twice, once)
})

# The "estimates" attribute ####

test_that("the estimates attribute is on every return path and agrees with the result", {
  tmpdata <- generate.data()
  args_trt <-
    list(conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject, treatment = tmpdata$treatment, time.dosing = 0:14)
  args_no_trt <- args_trt[names(args_trt) != "treatment"]
  for (current_output in c("population", "popind", "individual", "single")) {
    for (args in list(args_trt, args_no_trt)) {
      fit <- suppressWarnings(do.call(pk.tss, c(args, list(type = "monoexponential", output = current_output))))
      est <- tss_test_check_estimates(fit)
      expect_equal(unique(est$output), current_output)
    }
  }
  # Every output at once, and both types
  est <- tss_test_check_estimates(suppressWarnings(do.call(pk.tss, args_trt)))
  expect_equal(unique(est$output), c("population", "popind", "single", "individual", NA))
  expect_equal(unique(est$type), c("monoexponential", "stepwise.linear"))
  # The methods called directly
  tss_test_check_estimates(suppressWarnings(do.call(pk.tss.monoexponential, args_trt)))
  est <- tss_test_check_estimates(do.call(pk.tss.stepwise.linear, args_trt))
  expect_equal(
    est,
    data.frame(
      type = "stepwise.linear", output = NA_character_, treatment = NA_character_, subject = NA_character_,
      estimate = 7, lower = NA_real_, upper = NA_real_, level = 0.95, status = "estimated", fit_warning = NA_character_,
      message = "No confidence interval: the estimate is the earliest dose time of a sequence of tests, which has no derived sampling distribution"
    )
  )
})

test_that("the estimates attribute says when steady state is not reached and when a fit failed", {
  d <- tss_test_rising()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$subject, time.dosing = 0:14,
        type = c("monoexponential", "stepwise.linear"), output = c("population", "single")
      )
    )
  est <- tss_test_check_estimates(fit)
  expect_equal(est$status, c("not_reached", "not_reached", "fit_failed"))
  expect_equal(est$estimate, c(54.7548037064, 56.2803272907, NA), tolerance = tss_test_tolerance_converged)
  # The population interval is reported for an estimate that is not reached
  expect_equal(est$lower, c(46.436731877, NA, NA), tolerance = tss_test_tolerance_converged)
  expect_equal(est$upper, c(63.0728755358, NA, NA), tolerance = tss_test_tolerance_converged)
  expect_equal(
    est$message[1:2],
    c(
      "The estimate is later than the last trough (time 14), so steady state was not observed",
      paste(
        "The estimate is later than the last trough (time 14), so steady state was not observed;",
        "No confidence interval: the troughs of several subjects are pooled, and the troughs of a subject are correlated"
      )
    )
  )
  expect_match(
    est$message[3],
    "^Steady state was not found, and the stepwise linear model could not be fit for 8 start time\\(s\\), which were skipped:\nfrom time 0: "
  )

  # A gnls fit that failed
  fit <-
    suppressWarnings(
      pk.tss(conc = c(0, 0, 0, 0), time = 0:3, subject = rep(1, 4), time.dosing = 0:3, type = "monoexponential", output = "single")
    )
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "monoexponential", output = "single", treatment = NA_character_, subject = NA_character_,
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95, status = "fit_failed", fit_warning = NA_character_,
      message = "approximate covariance matrix for parameter estimates not of full rank"
    )
  )

  # No population model converges
  bad_data <- data.frame(subject = factor(rep(1:2, each = 4)), time = 0, conc = 0, tss.constant = 0.9)
  expect_warning(
    fit <- pk.tss.monoexponential.population(data = bad_data, output = c("population", "popind")),
    class = "pknca_warning_tss_population_no_convergence"
  )
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "monoexponential", output = c("population", "popind", "popind"),
      treatment = NA_character_, subject = c(NA, "1", "2"),
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95, status = "fit_failed", fit_warning = NA_character_,
      message = "No population model for monoexponential Tss converged, no results given"
    )
  )
})

test_that("the estimates attribute of stepwise linear separates not reached, too few troughs, and failed fits", {
  # Without subjects, the linear model fits from every start time, and the
  # slope stays significant
  d <- tss_test_linear_rise()
  expect_no_warning(
    fit <- pk.tss(conc = d$conc, time = d$time, treatment = rep("A", nrow(d)), time.dosing = 0:14, type = "stepwise.linear")
  )
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "stepwise.linear", output = NA_character_, treatment = NA_character_, subject = NA_character_,
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95, status = "not_reached", fit_warning = NA_character_,
      message = "The slope of the troughs is significant from every start time, so steady state was not observed"
    )
  )
  # With subjects, every mixed-effects fit fails
  fit <- suppressWarnings(pk.tss(conc = d$conc, time = d$time, subject = d$subject, time.dosing = 0:14, type = "stepwise.linear"))
  expect_equal(tss_test_check_estimates(fit)$status, "fit_failed")
  # Too few troughs
  fit <- suppressWarnings(pk.tss(conc = d$conc, time = d$time, subject = d$subject, time.dosing = 0:1, type = "stepwise.linear"))
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "stepwise.linear", output = NA_character_, treatment = NA_character_, subject = NA_character_,
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95, status = "insufficient_data", fit_warning = NA_character_,
      message = "After removing non-dosing time points, insufficient data remains for tss calculation (fewer than 3 dose times)"
    )
  )
})

test_that("the estimates attribute gives the selected model's warnings and the reason popind is missing", {
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]
  fit_a <-
    collect_warnings(
      pk.tss(conc = d_a$conc, time = d_a$time, subject = d_a$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "population")
    )
  est_a <- tss_test_check_estimates(fit_a$value)
  expect_equal(
    est_a[, c("type", "output", "treatment", "subject", "level", "status", "message")],
    data.frame(
      type = "monoexponential", output = "population", treatment = NA_character_, subject = NA_character_,
      level = 0.95, status = "estimated", message = NA_character_
    )
  )
  # The selected population model of treatment A does not converge (nlme warns
  # that an inner step did not), so its estimate and interval are pinned only to the
  # precision that holds on every platform; see tss_test_tolerance_unconverged
  expect_equal(
    est_a[, c("estimate", "lower", "upper")],
    data.frame(estimate = 27.064, lower = 19.464, upper = 34.664),
    tolerance = tss_test_tolerance_unconverged
  )
  # fit_warning is nlme's warnings of the selected model, which the classed
  # warning quotes (their text is nlme's, and how many there are differs
  # between platforms)
  expect_equal(tss_test_warning_classes(fit_a), "pknca_warning_tss_population_fit_warning")
  expect_false(is.na(est_a$fit_warning))
  expect_true(endsWith(conditionMessage(fit_a$warnings[[1]]), paste("gave warnings while fitting:", est_a$fit_warning)))
  d_b <- d[d$treatment == "B", ]
  expect_warning(
    fit_b <-
      pk.tss(conc = d_b$conc, time = d_b$time, subject = d_b$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = c("population", "popind")),
    class = "pknca_warning_tss_popind_no_random_effect"
  )
  est_b <- tss_test_check_estimates(fit_b)
  expect_equal(est_b$output, c("population", rep("popind", 6)))
  expect_equal(est_b$status, c("estimated", rep("no_random_effect", 6)))
  expect_equal(est_b$fit_warning, rep(NA_character_, 7))
  expect_equal(
    est_b$message,
    c(NA, rep("The selected population model has no random effect on Tss, so there are no individual estimates", 6))
  )
})

test_that("the estimates attribute has one population row per treatment when the model has a Tss by treatment", {
  d <- tss_test_two_tss()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment,
        time.dosing = 0:30, type = "monoexponential", output = "population"
      )
    )
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "monoexponential", output = "population", treatment = c("A", "B"), subject = NA_character_,
      estimate = c(4.55515409582, 13.65350210893),
      lower = c(3.24165300657, 12.30140056707), upper = c(5.86865518507, 15.00560365080), level = 0.95,
      status = "estimated", fit_warning = NA_character_,
      message = NA_character_
    ),
    tolerance = tss_test_tolerance_converged
  )
})

# Confidence intervals ####

test_that("the population interval is the Wald interval of the selected nlme model's Tss", {
  # Fit the selected model (Tss by treatment, random effects on Ctrough,ss and
  # Tss) and compute the interval from its estimate, standard error, and
  # degrees of freedom
  d <- tss_test_two_tss()
  modeldata <- pk.tss.data.prep(conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment, time.dosing = 0:30)
  modeldata$tss.constant <- log(0.1)
  model <-
    nlme::nlme(
      conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
      fixed = list(ctrough.ss ~ treatment - 1, tss ~ treatment - 1),
      random = ctrough.ss + tss ~ 1 | subject,
      start = c(tapply(modeldata$conc, modeldata$treatment, mean), rep(stats::median(unique(modeldata$time)), 2)),
      data = modeldata
    )
  name <- c("tss.treatmentA", "tss.treatmentB")
  tss <- unname(nlme::fixef(model)[name])
  # The standard error is from vcov() (the summary() standard errors of a
  # maximum likelihood fit are larger by sqrt(N/(N - p)))
  half_width <- unname(stats::qt(0.95, df = model$fixDF$X[name]) * sqrt(diag(stats::vcov(model))[name]))
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment,
        time.dosing = 0:30, type = "monoexponential", output = "population", level = 0.9
      )
    )
  est <- attr(fit, "estimates")
  expect_equal(est$estimate, tss, tolerance = 1e-6)
  expect_equal(est$lower, tss - half_width, tolerance = 1e-6)
  expect_equal(est$upper, tss + half_width, tolerance = 1e-6)
  expect_equal(est$lower, c(3.45388614086, 12.51987069280), tolerance = tss_test_tolerance_converged)
  expect_equal(est$level, c(0.9, 0.9))
})

test_that("the individual interval is the Wald interval of the subject's gnls fit, and single has one only for one subject", {
  d <- tss_test_theoph()
  d_one <- d[d$Subject %in% "1", ]
  modeldata <- pk.tss.data.prep(conc = d_one$conc, time = d_one$time, time.dosing = tss_test_dose_times())
  modeldata$tss.constant <- log(0.1)
  model <-
    nlme::gnls(
      conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
      params = list(ctrough.ss ~ 1, tss ~ 1),
      start = c(mean(modeldata$conc), stats::median(unique(modeldata$time))),
      data = modeldata
    )
  tss <- stats::coef(model)[["tss"]]
  half_width <- stats::qt(0.975, df = nrow(modeldata) - 2) * sqrt(stats::vcov(model)["tss", "tss"])
  # The estimate (40.65) is before the last trough (156)
  expected_one <-
    data.frame(
      type = "monoexponential", output = "single", treatment = NA_character_, subject = NA_character_,
      estimate = tss, lower = tss - half_width, upper = tss + half_width, level = 0.95,
      status = "estimated", fit_warning = NA_character_, message = NA_character_
    )
  # Single with one subject
  fit <- pk.tss(conc = d_one$conc, time = d_one$time, subject = d_one$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "single")
  expect_equal(attr(fit, "estimates"), expected_one, tolerance = 1e-6)
  # Individual within a group of subjects
  d_a <- d[d$treatment == "A", ]
  fit <- pk.tss(conc = d_a$conc, time = d_a$time, subject = d_a$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "individual")
  est <- tss_test_check_estimates(fit)
  expected_individual <- expected_one
  expected_individual$output <- "individual"
  expected_individual$subject <- "1"
  expect_equal(est[est$subject == "1", ], expected_individual, tolerance = 1e-6, ignore_attr = "row.names")
  expect_true(all(est$lower < est$estimate & est$estimate < est$upper))

  # The subject counts however it is given:  by position, through pk.tss() or
  # pk.tss.monoexponential()
  fit <- pk.tss(d_one$conc, d_one$time, d_one$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "single")
  expect_equal(attr(fit, "estimates"), expected_one, tolerance = 1e-6)
  fit <- pk.tss.monoexponential(d_one$conc, d_one$time, d_one$Subject, time.dosing = tss_test_dose_times(), output = "single")
  expect_equal(attr(fit, "estimates"), expected_one, tolerance = 1e-6)
  # (A partial name cannot match subject:  it also matches subject.dosing.)
  expect_error(
    pk.tss.monoexponential(conc = d_one$conc, time = d_one$time, subj = d_one$Subject, time.dosing = tss_test_dose_times(), output = "single"),
    regexp = "matches multiple formal arguments"
  )

  # Single without subject:  the number of subjects is not known
  fit <- pk.tss(conc = d_one$conc, time = d_one$time, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "single")
  expect_equal(attr(fit, "estimates")$estimate, tss, tolerance = 1e-6)
  expect_equal(attr(fit, "estimates")$lower, NA_real_)
  expect_equal(
    attr(fit, "estimates")$message,
    "No confidence interval: without subject, the troughs may come from several subjects, and the troughs of a subject are correlated"
  )
  # Single with several subjects:  pooled
  fit <- pk.tss(conc = d_a$conc, time = d_a$time, subject = d_a$Subject, time.dosing = tss_test_dose_times(), type = "monoexponential", output = "single")
  expect_equal(attr(fit, "estimates")$upper, NA_real_)
  expect_equal(
    attr(fit, "estimates")$message,
    "No confidence interval: the troughs of several subjects are pooled, and the troughs of a subject are correlated"
  )
})

test_that("popind and stepwise linear estimates have no interval, and level goes to both methods", {
  tmpdata <- generate.data()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject, treatment = tmpdata$treatment,
        time.dosing = 0:14, output = "popind", level = 0.8
      )
    )
  est <- tss_test_check_estimates(fit)
  expect_equal(est$type, c(rep("monoexponential", 10), "stepwise.linear"))
  expect_equal(est$status, rep("estimated", 11))
  expect_equal(est$lower, rep(NA_real_, 11))
  expect_equal(est$upper, rep(NA_real_, 11))
  expect_equal(est$level, rep(0.8, 11))
  expect_equal(
    unique(est$message[1:10]),
    "No confidence interval: individual estimates of a mixed-effects model are predictions of random effects, for which nlme gives no standard errors"
  )
  expect_equal(
    est$message[11],
    "No confidence interval: the estimate is the earliest dose time of a sequence of tests, which has no derived sampling distribution"
  )
  # The level is the level of the stepwise linear test, too
  expect_equal(
    est$estimate[11],
    pk.tss.stepwise.linear(
      conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject, treatment = tmpdata$treatment,
      time.dosing = 0:14, level = 0.8
    )$tss.stepwise.linear
  )
})

test_that("nlme's degrees of freedom for the Tss of the population model count troughs, not subjects", {
  # The numbers in the documentation of the population interval:  troughs,
  # less subjects, less the fixed effects other than the first
  d <- tss_test_theoph()
  d <- d[d$Subject %in% c("1", "2", "3", "4"), ]
  modeldata <- pk.tss.data.prep(conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times())
  modeldata$tss.constant <- log(0.1)
  # nlme warns for an inner step of this fit, which does not change its
  # degrees of freedom
  model <-
    suppressWarnings(
      nlme::nlme(
        conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
        fixed = list(ctrough.ss ~ 1, tss ~ 1), random = ctrough.ss + tss ~ 1 | subject,
        start = c(mean(modeldata$conc), stats::median(unique(modeldata$time))), data = modeldata
      )
    )
  expect_equal(nrow(modeldata), 56L)
  expect_equal(unname(model$fixDF$X[["tss"]]), 56 - 4 - 1)

  d <- tss_test_two_tss()
  modeldata <- pk.tss.data.prep(conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment, time.dosing = 0:30)
  modeldata$tss.constant <- log(0.1)
  model <-
    nlme::nlme(
      conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
      fixed = list(ctrough.ss ~ treatment - 1, tss ~ treatment - 1),
      random = ctrough.ss + tss ~ 1 | subject,
      start = c(tapply(modeldata$conc, modeldata$treatment, mean), rep(stats::median(unique(modeldata$time)), 2)),
      data = modeldata
    )
  expect_equal(nrow(modeldata), 310L)
  expect_equal(unname(model$fixDF$X[c("tss.treatmentA", "tss.treatmentB")]), rep(310 - 10 - 3, 2))
})

test_that("pk.tss() warns once for more than one level and uses the first for both methods", {
  d <- tss_test_theoph()
  d <- d[d$Subject %in% "1", ]
  fit <-
    collect_warnings(
      pk.tss(conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(), output = "single", level = c(0.9, 0.8))
    )
  expect_equal(tss_test_warning_classes(fit), "pknca_warning_tss_level_multiple")
  expect_equal(attr(fit$value, "estimates")$level, c(0.9, 0.9))
})

test_that("with verbose, the warnings of each candidate population model are shown with the model", {
  d <- tss_test_theoph()
  d <- d[d$treatment == "B", ]
  # The second candidate (random effects of Tss), which converges and is not
  # selected, is given a known warning; whether nlme itself warns for a
  # candidate differs between platforms
  tss_test_local_candidate_warning(2)
  utils::capture.output(
    fit <-
      tss_test_with_messages(
        pk.tss.monoexponential(
          conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
          output = "population", verbose = TRUE
        )
      )
  )
  candidate_messages <- tss_test_messages_of_class(fit, "pknca_message_tss_candidate_warnings")
  desc_warned <- "Fixed effects of Single Ctrough.ss and Single value for Tss; random effects of Tss"
  # One message names the candidate and gives its warnings, the known one first
  # (nlme's own, if any, follow it)
  message_warned <- candidate_messages[grepl(paste0(desc_warned, ":"), candidate_messages, fixed = TRUE)]
  expect_length(message_warned, 1)
  expect_true(startsWith(message_warned, paste0("Warnings while fitting ", desc_warned, ":\nA candidate's test warning")))
  # The candidate is not selected, so its warning bears on nothing
  expect_equal(attr(fit$value, "estimates")$fit_warning, NA_character_)
  # Without verbose, the candidates' warnings are not shown
  tss_test_local_candidate_warning(2)
  fit_quiet <-
    tss_test_with_messages(
      pk.tss.monoexponential(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        output = "population"
      )
    )
  expect_equal(tss_test_messages_of_class(fit_quiet, "pknca_message_tss_candidate_warnings"), character(0))
})

test_that("with options(warn = 2), candidates fit despite their warnings, and the selected model's warning is the error", {
  withr::local_options(warn = 2)
  d <- tss_test_theoph()
  d_b <- d[d$treatment == "B", ]
  # The candidates of treatment B are given a known warning (whether nlme
  # itself warns differs between platforms):  the second candidate warns and
  # is fitted, and it is not selected
  tss_test_local_candidate_warning(2)
  fit_b <-
    pk.tss(
      conc = d_b$conc, time = d_b$time, subject = d_b$Subject, time.dosing = tss_test_dose_times(),
      type = "monoexponential", output = "population"
    )
  expect_equal(unique(fit_b$tss.monoexponential.population), 25.95131, tolerance = 1e-6)
  # The third candidate, which is selected, warns, and warn = 2 makes that an
  # error
  tss_test_local_candidate_warning(3)
  expect_error(
    pk.tss(
      conc = d_b$conc, time = d_b$time, subject = d_b$Subject, time.dosing = tss_test_dose_times(),
      type = "monoexponential", output = "population"
    ),
    regexp =
      paste(
        "The selected population model for monoexponential Tss",
        "(Fixed effects of Single Ctrough.ss and Single value for Tss; random effects of Ctrough.ss)",
        "gave warnings while fitting: A candidate's test warning"
      ),
    fixed = TRUE
  )
})

test_that("an interval that nlme cannot compute gives a classed warning and says why", {
  local_mocked_bindings(intervals = function(...) stop("no interval here"), .package = "nlme")
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]
  expect_warning(
    fit <-
      suppressWarnings(
        pk.tss(
          conc = d_a$conc, time = d_a$time, subject = d_a$Subject, time.dosing = tss_test_dose_times(),
          type = "monoexponential", output = "population"
        ),
        classes = "pknca_warning_tss_population_fit_warning"
      ),
    regexp = "The confidence interval of the population Tss could not be computed: no interval here",
    fixed = TRUE,
    class = "pknca_warning_tss_interval_failed"
  )
  est <- attr(fit, "estimates")
  expect_equal(c(est$lower, est$upper), c(NA_real_, NA_real_))
  expect_equal(est$message, "The confidence interval could not be computed: no interval here")

  expect_warning(
    fit <-
      pk.tss(
        conc = d_a$conc, time = d_a$time, subject = d_a$Subject, time.dosing = tss_test_dose_times(),
        type = "monoexponential", output = "individual"
      ),
    regexp = "The confidence interval of a monoexponential gnls fit for Tss could not be computed:\nindividual (subject 1): no interval here\n",
    fixed = TRUE,
    class = "pknca_warning_tss_interval_failed"
  )
  expect_equal(
    unique(attr(fit, "estimates")$message),
    "The confidence interval could not be computed: no interval here"
  )
})

test_that("level is checked, and an interval that cannot be computed says why", {
  d <- tss_test_theoph()
  d <- d[d$Subject %in% "1", ]
  args <- list(conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(), output = "single")
  expect_error(do.call(pk.tss.monoexponential, c(args, list(level = 1))), class = "pknca_error_tss_level_range")
  expect_error(do.call(pk.tss.monoexponential, c(args, list(level = "A"))), regexp = "Must be of type 'number'")
  expect_warning(
    fit <- do.call(pk.tss.monoexponential, c(args, list(level = c(0.9, 0.8)))),
    class = "pknca_warning_tss_level_multiple"
  )
  expect_equal(attr(fit, "estimates")$level, 0.9)
  expect_equal(
    tss_model_interval(structure(list(), class = "gnls"), name = "tss", level = 0.95)[c("lower", "upper")],
    list(lower = NA_real_, upper = NA_real_)
  )
  expect_match(
    tss_model_interval(structure(list(), class = "gnls"), name = "tss", level = 0.95)$message,
    "^The confidence interval could not be computed: "
  )
})

test_that("later data frame operations drop the estimates attribute or keep it unchanged", {
  d <- tss_test_theoph()
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, treatment = d$treatment,
        time.dosing = tss_test_dose_times(), type = "monoexponential", output = "single"
      )
    )
  est <- attr(fit, "estimates")
  expect_equal(est$treatment, c("A", "B"))
  # Dropped
  expect_null(attr(merge(fit, data.frame(x = 1)), "estimates"))
  expect_null(attr(fit[, "tss.monoexponential.single", drop = FALSE], "estimates"))
  # Kept unchanged, so it still describes the rows that are gone
  expect_identical(attr(fit[fit$treatment == "A", , drop = FALSE], "estimates"), est)
})

test_that("a population, popind, or individual request with one subject is NA with insufficient data", {
  # One subject cannot give these outputs:  the data are valid but too few, so
  # this is a status (as for too few troughs), not an error
  d <- tss_test_theoph()
  d <- d[d$Subject %in% "1", ]
  msg <- "Cannot give 'population', 'popind', or 'individual' output without multiple subjects of data"
  expect_warning(
    fit <-
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        type = "monoexponential", output = c("population", "popind")
      ),
    regexp = msg, fixed = TRUE,
    class = "pknca_warning_tss_output_no_subjects"
  )
  expect_equal(
    fit,
    data.frame(tss.monoexponential.population = NA_real_, tss.monoexponential.popind = NA_real_),
    ignore_attr = "estimates"
  )
  expect_equal(
    tss_test_check_estimates(fit),
    data.frame(
      type = "monoexponential", output = c("population", "popind"), treatment = NA_character_, subject = NA_character_,
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95,
      status = "insufficient_data", fit_warning = NA_character_, message = msg
    )
  )
  # With stepwise linear, its estimate is still given
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        output = "individual"
      )
    )
  est <- tss_test_check_estimates(fit)
  expect_equal(est$output, c("individual", NA))
  expect_equal(est$status, c("insufficient_data", "estimated"))
  # With single, the outputs that need several subjects are not columns of the
  # result, and the estimates say why they are missing
  fit <-
    suppressWarnings(
      pk.tss(
        conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
        type = "monoexponential", output = c("population", "single")
      )
    )
  expect_named(fit, "tss.monoexponential.single")
  est <- tss_test_check_estimates(fit)
  expect_equal(est$output, c("single", "population"))
  expect_equal(est$status, c("estimated", "insufficient_data"))
})

test_that("several dosed subjects with troughs for only one are NA with insufficient data", {
  # Every subject of treatment A is dosed at each dose time, but only subject 1
  # is sampled at the dose times (the others an hour later), so one subject is
  # left after the troughs are selected
  d <- tss_test_theoph()
  d <- d[d$treatment == "A", ]
  other <- d$Subject != "1"
  d$time[other] <- d$time[other] + 1
  dose_subjects <- unique(d$Subject)
  msg <- "Cannot give 'population', 'popind', or 'individual' output without multiple subjects of data"
  expected_est <-
    data.frame(
      type = "monoexponential", output = "population", treatment = NA_character_, subject = NA_character_,
      estimate = NA_real_, lower = NA_real_, upper = NA_real_, level = 0.95,
      status = "insufficient_data", fit_warning = NA_character_, message = msg
    )
  # With subject.dosing for every subject, and with time.dosing only
  fits <-
    list(
      collect_warnings(
        pk.tss(
          conc = d$conc, time = d$time, subject = d$Subject,
          subject.dosing = rep(dose_subjects, each = 14),
          time.dosing = rep(tss_test_dose_times(), length(dose_subjects)),
          type = "monoexponential", output = "population"
        )
      ),
      collect_warnings(
        pk.tss(
          conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(),
          type = "monoexponential", output = "population"
        )
      )
    )
  for (current in fits) {
    expect_equal(tss_test_warning_classes(current), "pknca_warning_tss_output_no_subjects")
    expect_equal(vapply(current$warnings, conditionMessage, ""), msg)
    expect_equal(current$value, data.frame(tss.monoexponential.population = NA_real_), ignore_attr = "estimates")
    expect_equal(tss_test_check_estimates(current$value), expected_est)
  }
  # With both types, stepwise linear is still estimated from subject 1's
  # troughs
  both <-
    collect_warnings(
      pk.tss(conc = d$conc, time = d$time, subject = d$Subject, time.dosing = tss_test_dose_times(), output = "population")
    )
  expect_equal(tss_test_warning_classes(both), "pknca_warning_tss_output_no_subjects")
  expect_equal(
    both$value,
    data.frame(tss.monoexponential.population = NA_real_, tss.stepwise.linear = 36),
    ignore_attr = "estimates"
  )
  est <- tss_test_check_estimates(both$value)
  expect_equal(est[1, ], expected_est)
  expect_equal(est$type[2], "stepwise.linear")
  expect_equal(est$estimate[2], 36)
  expect_equal(est$status[2], "estimated")
})

# BLQ rules ####


test_that("BLQ rules are applied to each subject's troughs", {
  # Subject 2's zeros are before its own first positive trough, so they are
  # "first" and kept, though subject 1 has positive troughs at those times
  expect_equal(
    pk.tss.data.prep(conc = c(0, 3, 5, 6, 0, 0, 0, 6), time = rep(0:3, 2), subject = rep(1:2, each = 4), time.dosing = 0:3),
    data.frame(conc = c(0, 3, 5, 6, 0, 0, 0, 6), time = rep(0:3, 2), subject = factor(rep(1:2, each = 4)))
  )
  # Subject 2 alone gives the same rows
  expect_equal(
    pk.tss.data.prep(conc = c(0, 0, 0, 6), time = 0:3, subject = rep(2, 4), time.dosing = 0:3),
    data.frame(conc = c(0, 0, 0, 6), time = 0:3)
  )
  # With rules by Tmax, each subject's zeros are classed by its own Tmax within
  # each dose profile, whatever the order of the rows:  subject 1 peaks at 0 h
  # and subject 2 at 12 h inside the [0, 24] dose profile.
  rule <- list(before.tmax = "drop", after.tmax = "keep")
  conc <- c(6, 0, 0, 0, 6, 0)
  time <- c(0, 12, 24, 0, 12, 24)
  subject <- rep(1:2, each = 3)
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = subject,
      time.dosing = c(0, 24),
      conc.blq = rule
    ),
    structure(
      data.frame(
        conc = c(6, 0, 0),
        time = c(0, 24, 24),
        subject = factor(c(1, 1, 2))
      ),
      row.names = c(1L, 3L, 6L)
    )
  )
  idx <- c(4:6, 3:1)
  expect_equal(
    pk.tss.data.prep(
      conc = conc[idx],
      time = time[idx],
      subject = subject[idx],
      time.dosing = c(0, 24),
      conc.blq = rule
    ),
    structure(
      data.frame(
        conc = c(0, 0, 6),
        time = c(24, 24, 0),
        subject = factor(c(2, 1, 1))
      ),
      row.names = c(3L, 4L, 6L)
    )
  )
})

test_that("BLQ rules are applied to each subject's troughs in each treatment", {
  # A crossover subject:  positive troughs from time 1 with treatment A and
  # from time 3 with treatment B, so B's zeros at times 1 and 2 are "first" in
  # their own profile (the pooled data would make them "middle" and drop them)
  d <-
    data.frame(
      subject = 1, treatment = rep(c("A", "B"), each = 4), time = rep(0:3, 2),
      conc = c(0, 3, 5, 6, 0, 0, 0, 6)
    )
  expect_equal(
    pk.tss.data.prep(conc = d$conc, time = d$time, subject = d$subject, treatment = d$treatment, time.dosing = 0:3),
    data.frame(conc = d$conc, time = d$time, treatment = factor(d$treatment))
  )
  # A zero trough at time 2 ends dose 2's profile (1, 2] and is kept under the
  # default rules rather than dropped as "middle".
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 3, 0, 6, 0, 0, 0, 6), time = d$time, subject = d$subject, treatment = d$treatment, time.dosing = 0:3
    ),
    data.frame(
      conc = c(0, 3, 0, 6, 0, 0, 0, 6),
      time = d$time,
      treatment = factor(d$treatment)
    )
  )
  # With last = "drop", a post-dose peak in treatment A makes its 24 h trough
  # "last" (dropped) while treatment B's all-BLQ dose keeps its 24 h trough.
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 50, 0, 0, 0, 0),
      time = c(0, 2, 24, 0, 2, 24),
      subject = rep(1, 6),
      treatment = rep(c("A", "B"), each = 3),
      time.dosing = c(0, 24),
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    ),
    structure(
      data.frame(
        conc = c(0, 0, 0),
        time = c(0, 0, 24),
        treatment = factor(c("A", "B", "B"))
      ),
      row.names = c(1L, 4L, 6L)
    )
  )
})

test_that("BLQ rules are applied to each treatment's troughs without subject, and to all troughs without either", {
  # Without subject, the troughs of a treatment are one profile
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 3, 5, 6, 0, 0, 0, 6), time = rep(0:3, 2), treatment = rep(c("A", "B"), each = 4), time.dosing = 0:3
    ),
    data.frame(conc = c(0, 3, 5, 6, 0, 0, 0, 6), time = rep(0:3, 2), treatment = factor(rep(c("A", "B"), each = 4)))
  )
  # Without subject or treatment, each dose profile is cleaned on its own, so a
  # zero trough at dose time 2 is kept rather than dropped as "middle".
  expect_equal(
    pk.tss.data.prep(conc = c(0, 3, 0, 6), time = 0:3, time.dosing = 0:3),
    data.frame(conc = c(0, 3, 0, 6), time = 0:3)
  )
})

test_that("the BLQ rules per profile keep the input order of the rows", {
  # Times out of order within a subject:  each dose profile is sorted by time
  # for BLQ cleaning, and kept rows come back in input order with input row
  # names.  Subject 1 has a post-dose peak at 2 h, so its 24 h trough is "last"
  # and dropped under last = "drop", while subject 2's all-BLQ dose keeps it.
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 50, 0, 0, 0, 0),
      time = c(24, 2, 0, 0, 24, 2),
      subject = rep(1:2, each = 3),
      time.dosing = c(0, 24),
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    ),
    structure(
      data.frame(
        conc = c(0, 0, 0),
        time = c(0, 0, 24),
        subject = factor(c(1, 2, 2))
      ),
      row.names = c(3L, 4L, 5L)
    )
  )
})

test_that("subject and treatment values that paste to the same label are separate profiles", {
  # Subject "1.A" in treatment "B" and subject "1" in treatment "A.B" would both
  # be "1.A.B":  pooled, the first profile's zero at time 2 would be "middle"
  # and dropped; on its own, it is "first" and kept
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 0, 0, 6, 0, 3, 5, 6), time = rep(0:3, 2),
      subject = rep(c("1.A", "1"), each = 4), treatment = rep(c("B", "A.B"), each = 4),
      time.dosing = 0:3
    ),
    data.frame(
      conc = c(0, 0, 0, 6, 0, 3, 5, 6), time = rep(0:3, 2),
      subject = factor(rep(c("1.A", "1"), each = 4)), treatment = factor(rep(c("B", "A.B"), each = 4))
    )
  )
  # The same with a numeric subject (1.1 in treatment "2" and 1 in "1.2")
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 0, 0, 6, 0, 3, 5, 6), time = rep(0:3, 2),
      subject = rep(c(1.1, 1), each = 4), treatment = rep(c("2", "1.2"), each = 4),
      time.dosing = 0:3
    ),
    data.frame(
      conc = c(0, 0, 0, 6, 0, 3, 5, 6), time = rep(0:3, 2),
      subject = factor(rep(c("1.1", "1"), each = 4)), treatment = factor(rep(c("2", "1.2"), each = 4))
    )
  )
})

test_that("BLQ rules per profile with a factor subject and with a profile whose rows are all dropped", {
  # A factor subject is kept as given, with its unused levels; subject 3's
  # concentrations are all missing, so its profile is dropped
  subject <- factor(rep(c("1", "2", "3"), each = 4), levels = c("1", "2", "3", "4"))
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 3, 5, 6, 0, 0, 0, 6, NA, NA, NA, NA), time = rep(0:3, 3), subject = subject, time.dosing = 0:3
    ),
    data.frame(
      conc = c(0, 3, 5, 6, 0, 0, 0, 6), time = rep(0:3, 2),
      subject = factor(rep(c("1", "2"), each = 4), levels = c("1", "2", "3", "4"))
    )
  )
  # Subject 3's troughs are all BLQ:  dropped with conc.blq = "drop", and kept
  # with the default rules, as clean.conc.blq() gives them for that subject
  # alone
  conc <- c(1, 3, 5, 6, 2, 1, 1, 6, 0, 0, 0, 0)
  expect_equal(
    pk.tss.data.prep(conc = conc, time = rep(0:3, 3), subject = subject, time.dosing = 0:3, conc.blq = "drop"),
    data.frame(conc = conc[1:8], time = rep(0:3, 2), subject = factor(rep(c("1", "2"), each = 4), levels = c("1", "2", "3", "4")))
  )
  expect_equal(
    pk.tss.data.prep(conc = conc, time = rep(0:3, 3), subject = subject, time.dosing = 0:3),
    data.frame(conc = conc, time = rep(0:3, 3), subject = subject)
  )
  expect_equal(clean.conc.blq(conc = c(0, 0, 0, 0), time = 0:3)$time, 0:3)
})

test_that("zero rows of input give zero rows with the columns given", {
  expect_equal(
    pk.tss.data.prep(conc = numeric(0), time = numeric(0), time.dosing = 0:3, check = FALSE),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = numeric(0), time = numeric(0), subject = character(0), treatment = character(0), time.dosing = 0:3,
      check = FALSE
    ),
    data.frame(conc = numeric(0), time = numeric(0), subject = factor(character(0)), treatment = factor(character(0)))
  )
  # With check = TRUE, the empty data are warned about and then give the same
  ret <-
    collect_warnings(
      pk.tss.data.prep(conc = numeric(0), time = numeric(0), subject = character(0), time.dosing = 0:3)
    )
  expect_equal(
    vapply(ret$warnings, conditionMessage, ""),
    c("No concentration data given", "No time data given")
  )
  expect_equal(ret$value, data.frame(conc = numeric(0), time = numeric(0), subject = factor(character(0))))
  # pk.tss() has insufficient data
  fit <-
    suppressWarnings(
      pk.tss(conc = numeric(0), time = numeric(0), time.dosing = 0:3, type = "stepwise.linear")
    )
  expect_equal(fit, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_equal(tss_test_check_estimates(fit)$status, "insufficient_data")
})

test_that("with check = FALSE, a missing subject is a value of its own for the BLQ rules", {
  # The rows without a subject (times 1 and 2) are one profile, of zeros only,
  # so they are kept; subjects 1 and 2 have no zero between positive troughs
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 3, 0, 6, 0, 0, 0, 6), time = rep(0:3, 2), subject = c(1, 1, NA, 1, 2, NA, 2, 2),
      time.dosing = 0:3, check = FALSE
    ),
    data.frame(conc = c(0, 3, 0, 6, 0, 0, 0, 6), time = rep(0:3, 2), subject = factor(c(1, 1, NA, 1, 2, NA, 2, 2)))
  )
  # A missing treatment likewise:  subject 1 in treatment A has a post-dose
  # peak at 2 h so its 24 h zero is "last" (dropped under last = "drop"), while
  # subject 2 in treatment NA is all-BLQ and keeps its 24 h zero.
  rule_drop_last <- list(first = "keep", middle = "drop", last = "drop")
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 50, 0, 0, 0, 0),
      time = c(0, 2, 24, 0, 2, 24),
      subject = rep(1:2, each = 3),
      treatment = rep(c("A", NA), each = 3),
      time.dosing = c(0, 24),
      conc.blq = rule_drop_last,
      check = FALSE
    ),
    structure(
      data.frame(
        conc = c(0, 0, 0),
        time = c(0, 0, 24),
        subject = factor(c(1, 2, 2)),
        treatment = factor(c("A", NA, NA))
      ),
      row.names = c(1L, 4L, 6L)
    )
  )
  # The rows without a subject in treatment A (all BLQ) and in treatment B
  # (post-dose peak at 2 h) are two profiles, so A keeps its 24 h zero while B
  # drops it under last = "drop".
  d <-
    data.frame(
      subject = rep(c(1, 1, 1, NA, NA, NA), 2),
      treatment = rep(c("A", "B"), each = 6),
      time = rep(c(0, 2, 24), 4),
      conc = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 7, 0)
    )
  expect_equal(
    pk.tss.data.prep(
      conc = d$conc,
      time = d$time,
      subject = d$subject,
      treatment = d$treatment,
      time.dosing = c(0, 24),
      conc.blq = rule_drop_last,
      check = FALSE
    ),
    structure(
      data.frame(
        conc = rep(0, 7),
        time = c(0, 24, 0, 24, 0, 24, 0),
        subject = factor(c(1, 1, NA, NA, 1, 1, NA)),
        treatment = factor(c("A", "A", "A", "A", "B", "B", "B"))
      ),
      row.names = c(1L, 3L, 4L, 6L, 7L, 9L, 10L)
    )
  )
  # NaN is missing as NA is:  the rows with NA and NaN subjects share one
  # profile, so the NaN row's peak at 2 h makes the NA row's 24 h zero "last"
  # and dropped under last = "drop".
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 0, 0, 0, 7, 0),
      time = c(0, 2, 24, 0, 2, 24),
      subject = rep(c(NA, NaN), each = 3),
      time.dosing = c(0, 24),
      conc.blq = rule_drop_last,
      check = FALSE
    ),
    structure(
      data.frame(
        conc = c(0, 0),
        time = c(0, 0),
        subject = factor(c(NA, NaN))
      ),
      row.names = c(1L, 4L)
    )
  )
})

test_that("pk.tss.data.prep() cleans BLQ per dose profile and keeps true zero troughs", {
  # Full profile with a true zero trough at 24 h between positive peaks at 2 h
  # and 26 h:  the 24 h trough ends dose 1's profile ("last"), not "middle".
  conc <- c(0, 50, 0, 60, 4, 6)
  time <- c(0, 2, 24, 26, 48, 72)
  doses <- c(0, 24, 48, 72)
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses
    ),
    structure(
      data.frame(conc = c(0, 0, 4, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )

  # All-zero troughs with positive post-dose peaks keep every zero trough
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 50, 0, 60, 0, 70, 0),
      time = c(0, 2, 24, 26, 48, 50, 72),
      subject = rep(1, 7),
      time.dosing = doses
    ),
    structure(
      data.frame(conc = c(0, 0, 0, 0), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 7L)
    )
  )

  # With subject.dosing and staggered schedules across subjects
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 50, 0, 60, 4, 6, 0, 40, 0, 55, 5, 7),
      time = c(0, 2, 24, 26, 48, 72, 12, 14, 36, 38, 60, 84),
      subject = rep(c("1", "2"), each = 6),
      subject.dosing = rep(c("1", "2"), each = 4),
      time.dosing = c(0, 24, 48, 72, 12, 36, 60, 84)
    ),
    data.frame(
      time = c(0, 0, 24, 24, 48, 48, 72, 72),
      subject = factor(c("1", "2", "1", "2", "1", "2", "1", "2")),
      conc = c(0, 0, 0, 0, 4, 5, 6, 7)
    )
  )

  # First, middle, and last BLQ inside one dose profile:  predose at 0 h and
  # 1 h are "first", 6 h is "middle", 24 h ends dose 1 as "last"; in dose 2,
  # 25 h is "first", 30 h is "middle", and 48 h ends dose 2 as "last".
  conc_fml <- c(0, 0, 50, 0, 20, 0, 0, 60, 0, 30, 0, 6)
  time_fml <- c(0, 1, 2, 6, 12, 24, 25, 26, 30, 36, 48, 72)
  expect_equal(
    pk.tss.data.prep(
      conc = conc_fml,
      time = time_fml,
      subject = rep(1, length(conc_fml)),
      time.dosing = doses
    ),
    structure(
      data.frame(conc = c(0, 0, 0, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 6L, 11L, 12L)
    )
  )

  # All conc.blq forms on the full-profile example
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = "keep"
    ),
    structure(
      data.frame(conc = c(0, 0, 4, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = "drop"
    ),
    structure(
      data.frame(conc = c(4, 6), time = c(48, 72)),
      row.names = c(5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = 0.5
    ),
    structure(
      data.frame(conc = c(0.5, 0.5, 4, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    ),
    structure(
      data.frame(conc = c(0, 4, 6), time = c(0, 48, 72)),
      row.names = c(1L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = list(first = "drop", middle = "drop", last = "keep")
    ),
    structure(
      data.frame(conc = c(0, 4, 6), time = c(24, 48, 72)),
      row.names = c(3L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = list(first = 0.1, middle = 0.2, last = 0.3)
    ),
    structure(
      data.frame(conc = c(0.1, 0.3, 4, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = list(before.tmax = "drop", after.tmax = "keep")
    ),
    structure(
      data.frame(conc = c(0, 4, 6), time = c(24, 48, 72)),
      row.names = c(3L, 5L, 6L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = conc,
      time = time,
      subject = rep(1, 6),
      time.dosing = doses,
      conc.blq = list(before.tmax = 0.1, after.tmax = 0.2)
    ),
    structure(
      data.frame(conc = c(0.1, 0.2, 4, 6), time = c(0, 24, 48, 72)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )

  # Degenerate: single dose at 0 h with zero trough, and all-NA full profile
  expect_equal(
    pk.tss.data.prep(conc = 0, time = 0, time.dosing = 0),
    data.frame(conc = 0, time = 0)
  )
  expect_equal(
    suppressWarnings(
      pk.tss.data.prep(
        conc = c(NA_real_, NA_real_, NA_real_),
        time = c(0, 2, 24),
        time.dosing = c(0, 24)
      )
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )

  # Subject matching by value across integer/double, factor, character, and NA
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 5, 3),
      time = c(0, 1, 24, 25, 48),
      subject = rep(200000L, 5),
      subject.dosing = rep(200000, 3),
      time.dosing = c(0, 24, 48)
    ),
    data.frame(time = c(0, 24, 48), conc = c(1, 0, 3))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 5, 3),
      time = c(0, 1, 24, 25, 48),
      subject = rep(200000, 5),
      subject.dosing = rep(200000L, 3),
      time.dosing = c(0, 24, 48)
    ),
    data.frame(time = c(0, 24, 48), conc = c(1, 0, 3))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 5, 3),
      time = c(0, 1, 24, 25, 48),
      subject = factor(rep("200000", 5), levels = c("300000", "200000")),
      subject.dosing = rep("200000", 3),
      time.dosing = c(0, 24, 48)
    ),
    data.frame(time = c(0, 24, 48), conc = c(1, 0, 3))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 5, 3),
      time = c(0, 1, 24, 25, 48),
      subject = rep("200000", 5),
      subject.dosing = factor(rep("200000", 3), levels = c("300000", "200000")),
      time.dosing = c(0, 24, 48)
    ),
    data.frame(time = c(0, 24, 48), conc = c(1, 0, 3))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 5, 3),
      time = c(0, 1, 24, 25, 48),
      subject = rep(NA_integer_, 5),
      subject.dosing = rep(NA_real_, 3),
      time.dosing = c(0, 24, 48),
      check = FALSE
    ),
    data.frame(time = c(0, 24, 48), conc = c(1, 0, 3))
  )

  # Trough-only data: the predose sample at 24 h starts the profile after the
  # 24 h dose, so the zero trough at 48 h is its last sample and follows the
  # "last" rule (dropped under last = "drop", kept under last = "keep" and
  # under the default conc.blq).
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 3),
      time = c(0, 24, 48, 72),
      subject = rep(1L, 4),
      time.dosing = c(0, 24, 48, 72),
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    ),
    structure(
      data.frame(conc = c(1, 5, 3), time = c(0, 24, 72)),
      row.names = c(1L, 2L, 4L)
    )
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 3),
      time = c(0, 24, 48, 72),
      subject = rep(1L, 4),
      time.dosing = c(0, 24, 48, 72),
      conc.blq = list(first = "drop", middle = "keep", last = "keep")
    ),
    data.frame(conc = c(1, 5, 0, 3), time = c(0, 24, 48, 72))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 5, 0, 3),
      time = c(0, 24, 48, 72),
      subject = rep(1L, 4),
      time.dosing = c(0, 24, 48, 72)
    ),
    data.frame(conc = c(1, 5, 0, 3), time = c(0, 24, 48, 72))
  )
})

test_that("the time to steady state refuses a zero-length tss.fraction, min.points, or level", {
  tmpdata <- data.frame(conc = c(0, 5, 8, 9, 9.5, 9.7, 9.8), time = 0:6, subject = 1, treatment = "A")
  expect_error(
    pk.tss.monoexponential(conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject,
                           treatment = tmpdata$treatment, time.dosing = 0:6, tss.fraction = numeric(0)),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    pk.tss.stepwise.linear(conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject,
                           treatment = tmpdata$treatment, time.dosing = 0:6, min.points = numeric(0)),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    pk.tss.stepwise.linear(conc = tmpdata$conc, time = tmpdata$time, subject = tmpdata$subject,
                           treatment = tmpdata$treatment, time.dosing = 0:6, level = numeric(0)),
    class = "pknca_error_tss_argument_invalid"
  )
})

test_that("pk.tss.check_arguments validates scalar and choice arguments uniformly across TSS entry points", {
  d <- data.frame(
    conc = c(0, 5, 8, 9, 9.5, 9.7, 9.8),
    time = 0:6,
    subject = rep(1, 7),
    treatment = rep("A", 7)
  )
  base_args <- list(
    conc = d$conc,
    time = d$time,
    subject = d$subject,
    treatment = d$treatment,
    time.dosing = 0:6
  )

  # level: identical condition class across pk.tss, monoexponential, and stepwise
  level_cases <- list(
    list(val = numeric(0), cls = "pknca_error_tss_argument_invalid"),
    list(val = NULL, cls = "pknca_error_tss_argument_invalid"),
    list(val = "A", cls = "pknca_error_tss_argument_invalid"),
    list(val = factor(0.95), cls = "pknca_error_tss_argument_invalid"),
    list(val = NA_real_, cls = "pknca_error_tss_argument_invalid"),
    list(val = NaN, cls = "pknca_error_tss_argument_invalid"),
    list(val = 0, cls = "pknca_error_tss_level_range"),
    list(val = 1, cls = "pknca_error_tss_level_range"),
    list(val = -0.5, cls = "pknca_error_tss_level_range"),
    list(val = 1.5, cls = "pknca_error_tss_level_range"),
    list(val = Inf, cls = "pknca_error_tss_level_range"),
    list(val = -Inf, cls = "pknca_error_tss_level_range")
  )
  for (case in level_cases) {
    args <- c(base_args, list(level = case$val))
    expect_error(
      do.call(pk.tss, c(args, list(output = "single"))),
      class = case$cls
    )
    expect_error(
      do.call(pk.tss.monoexponential, c(args, list(output = "single"))),
      class = case$cls
    )
    expect_error(
      do.call(pk.tss.stepwise.linear, args),
      class = case$cls
    )
  }

  # tss.fraction: identical condition class across pk.tss and monoexponential
  frac_cases <- list(
    list(val = numeric(0), cls = "pknca_error_tss_argument_invalid"),
    list(val = NULL, cls = "pknca_error_tss_argument_invalid"),
    list(val = "A", cls = "pknca_error_tss_argument_invalid"),
    list(val = factor(0.9), cls = "pknca_error_tss_argument_invalid"),
    list(val = NA_real_, cls = "pknca_error_tss_argument_invalid"),
    list(val = 0, cls = "pknca_error_tss_fraction_range"),
    list(val = 1, cls = "pknca_error_tss_fraction_range"),
    list(val = -0.1, cls = "pknca_error_tss_fraction_range"),
    list(val = 1.5, cls = "pknca_error_tss_fraction_range"),
    list(val = Inf, cls = "pknca_error_tss_fraction_range"),
    list(val = -Inf, cls = "pknca_error_tss_fraction_range")
  )
  for (case in frac_cases) {
    args <- c(base_args, list(tss.fraction = case$val, output = "single"))
    expect_error(do.call(pk.tss, args), class = case$cls)
    expect_error(
      do.call(pk.tss, c(args, list(type = "monoexponential"))),
      class = case$cls
    )
    expect_error(do.call(pk.tss.monoexponential, args), class = case$cls)
  }

  # min.points: identical condition class across pk.tss and stepwise.linear
  mp_cases <- list(
    list(val = numeric(0), cls = "pknca_error_tss_argument_invalid"),
    list(val = NULL, cls = "pknca_error_tss_argument_invalid"),
    list(val = "A", cls = "pknca_error_tss_argument_invalid"),
    list(val = NA_real_, cls = "pknca_error_tss_argument_invalid"),
    list(val = 0, cls = "pknca_error_tss_argument_invalid"),
    list(val = 2, cls = "pknca_error_tss_argument_invalid"),
    list(val = -1, cls = "pknca_error_tss_argument_invalid")
  )
  for (case in mp_cases) {
    args <- c(base_args, list(min.points = case$val))
    expect_error(
      do.call(pk.tss, c(args, list(output = "single"))),
      class = case$cls
    )
    expect_error(
      do.call(pk.tss, c(args, list(type = "stepwise.linear"))),
      class = case$cls
    )
    expect_error(do.call(pk.tss.stepwise.linear, args), class = case$cls)
  }

  # output: identical condition class across pk.tss and monoexponential
  output_cases <- list("invalid", character(0), NA_character_, 1)
  for (val in output_cases) {
    args <- c(base_args, list(output = val))
    expect_error(
      do.call(pk.tss, args),
      class = "pknca_error_tss_argument_invalid"
    )
    expect_error(
      do.call(pk.tss.monoexponential, args),
      class = "pknca_error_tss_argument_invalid"
    )
  }

  # Direct helper checks for degenerate and valid inputs
  expect_identical(pk.tss.check_arguments(), list())
  expect_identical(
    pk.tss.check_arguments(
      level = 0.95,
      tss.fraction = 0.9,
      min.points = 3,
      output = NULL
    ),
    list(min.points = 3, level = 0.95, tss.fraction = 0.9, output = "population")
  )
})

test_that("pk.tss warns once for multi-value or small arguments and rejects unselected method args", {
  d <- tss_test_theoph()
  d_one <- d[d$Subject %in% "1", ]
  fit <-
    collect_warnings(
      pk.tss(
        conc = d_one$conc,
        time = d_one$time,
        subject = d_one$Subject,
        time.dosing = tss_test_dose_times(),
        output = "single",
        level = c(0.9, 0.8),
        tss.fraction = c(0.5, 0.8),
        min.points = c(3, 4)
      )
    )
  expect_equal(
    tss_test_warning_classes(fit),
    c(
      "pknca_warning_min_points_length",
      "pknca_warning_tss_level_multiple",
      "pknca_warning_tss_fraction_multiple",
      "pknca_warning_tss_fraction_small"
    )
  )
  # Unselected method arguments abort with pknca_error_unknown_argument
  expect_error(
    pk.tss(
      conc = d_one$conc,
      time = d_one$time,
      subject = d_one$Subject,
      time.dosing = tss_test_dose_times(),
      type = "stepwise.linear",
      tss.fraction = 0.5
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.tss(
      conc = d_one$conc,
      time = d_one$time,
      subject = d_one$Subject,
      time.dosing = tss_test_dose_times(),
      type = "monoexponential",
      output = "single",
      min.points = c(3, 4)
    ),
    class = "pknca_error_unknown_argument"
  )
})

test_that("TSS argument errors are reported before data preparation errors", {
  # Duplicate subject-time rows would abort in pk.tss.data.prep()
  d_dup <- list(
    conc = c(1, 2, 3, 4),
    time = c(0, 0, 1, 2),
    subject = c(1, 1, 1, 1),
    time.dosing = 0:2
  )
  expect_error(
    do.call(pk.tss.data.prep, d_dup),
    class = "pknca_error_tss_duplicate_rows"
  )

  # Invalid level errors before duplicate-row check in all three functions
  expect_error(
    do.call(pk.tss, c(d_dup, list(level = 2, output = "single"))),
    class = "pknca_error_tss_level_range"
  )
  expect_error(
    do.call(pk.tss.monoexponential, c(d_dup, list(level = 2, output = "single"))),
    class = "pknca_error_tss_level_range"
  )
  expect_error(
    do.call(pk.tss.stepwise.linear, c(d_dup, list(level = 2))),
    class = "pknca_error_tss_level_range"
  )
  expect_error(
    do.call(pk.tss, c(d_dup, list(level = numeric(0), output = "single"))),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    do.call(pk.tss.monoexponential, c(d_dup, list(level = numeric(0), output = "single"))),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    do.call(pk.tss.stepwise.linear, c(d_dup, list(level = numeric(0)))),
    class = "pknca_error_tss_argument_invalid"
  )

  # Invalid tss.fraction, min.points, and output also error before data prep
  expect_error(
    do.call(pk.tss, c(d_dup, list(tss.fraction = 2, output = "single"))),
    class = "pknca_error_tss_fraction_range"
  )
  expect_error(
    do.call(pk.tss.monoexponential, c(d_dup, list(tss.fraction = 2, output = "single"))),
    class = "pknca_error_tss_fraction_range"
  )
  expect_error(
    do.call(pk.tss, c(d_dup, list(min.points = 1, output = "single"))),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    do.call(pk.tss.stepwise.linear, c(d_dup, list(min.points = 1))),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    do.call(pk.tss, c(d_dup, list(output = "invalid"))),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    do.call(pk.tss.monoexponential, c(d_dup, list(output = "invalid"))),
    class = "pknca_error_tss_argument_invalid"
  )

  # Degenerate empty/NA/single-point data still hit argument errors first
  expect_error(
    pk.tss(conc = numeric(0), time = numeric(0), time.dosing = 0:2, level = 2),
    class = "pknca_error_tss_level_range"
  )
  expect_error(
    pk.tss(conc = NA_real_, time = 0, time.dosing = 0, min.points = 1),
    class = "pknca_error_tss_argument_invalid"
  )
})

tss_test_model_df <- function(model) {
  as.numeric(attr(stats::logLik(model), "df"))
}

test_that("pk.tss.monoexponential.population AIC.list selection and outputs are unchanged", {
  tmpdata <- generate.data()
  modeldata <- pk.tss.data.prep(
    conc = tmpdata$conc,
    time = tmpdata$time,
    subject = tmpdata$subject,
    treatment = tmpdata$treatment,
    time.dosing = 0:14
  )
  modeldata$tss.constant <- log(1 - 0.9)
  test_formula <- tss.monoexponential.generate.formula(modeldata)
  cand_models <- list()
  cand_descs <- character()
  for (myctrough in names(test_formula$ctrough.by)) {
    for (mytss in names(test_formula$tss.by)) {
      for (myranef in names(test_formula$ranef.by)) {
        cand_descs <- c(
          cand_descs,
          sprintf(
            "Fixed effects of %s and %s; random effects of %s",
            myctrough, mytss, myranef
          )
        )
        cand_models[[length(cand_models) + 1L]] <-
          nlme::nlme(
            conc ~ ctrough.ss * (1 - exp(tss.constant * time / tss)),
            fixed = list(
              test_formula$ctrough.by[[myctrough]]$formula,
              test_formula$tss.by[[mytss]]$formula
            ),
            random = test_formula$ranef.by[[myranef]]$formula,
            start = c(
              test_formula$ctrough.by[[myctrough]]$start,
              test_formula$tss.by[[mytss]]$start
            ),
            data = modeldata
          )
      }
    }
  }
  expected_aic <- vapply(cand_models, stats::AIC, numeric(1))
  expected_df <- vapply(cand_models, tss_test_model_df, numeric(1))
  best_idx <- which.min(expected_aic)
  best_model <- cand_models[[best_idx]]
  expect_identical(best_idx, 1L)
  expect_identical(
    cand_descs[best_idx],
    "Fixed effects of Ctrough.ss by treatment and Single value for Tss; random effects of Ctrough.ss and Tss"
  )
  expect_true(all(stats::AIC(best_model) < expected_aic[-best_idx]))

  aic_tbl <- AIC.list(cand_models)
  rownames(aic_tbl) <- cand_descs
  expect_equal(
    aic_tbl,
    data.frame(
      AIC = expected_aic,
      df = expected_df,
      indentation = rep(0, length(cand_models)),
      isBest = ifelse(seq_along(cand_models) == best_idx, "Best Model", ""),
      row.names = cand_descs
    ),
    tolerance = 1e-12
  )

  # Call pk.tss.monoexponential.population() and verify it selects best_model
  # and returns the exact population, popind, and interval outputs of that fit.
  pop_res <- pk.tss.monoexponential.population(
    modeldata,
    output = c("population", "popind"),
    verbose = FALSE,
    level = 0.95
  )
  expected_rows <- unique(modeldata[, c("subject", "treatment"), drop = FALSE])
  expected_rows <- expected_rows[
    order(expected_rows$subject, expected_rows$treatment), , drop = FALSE
  ]
  rownames(expected_rows) <- NULL
  best_tss <- unname(nlme::fixef(best_model)[["tss"]])
  expected_pop <- rep(best_tss, nrow(expected_rows))
  expected_popind <- best_tss + unname(
    nlme::ranef(best_model)[as.character(expected_rows$subject), "tss"]
  )
  expect_identical(pop_res[, c("subject", "treatment")], expected_rows)
  expect_equal(
    pop_res$tss.monoexponential.population,
    expected_pop,
    tolerance = 1e-12
  )
  expect_equal(
    pop_res$tss.monoexponential.popind,
    expected_popind,
    tolerance = 1e-12
  )

  est <- tss_test_check_estimates(pop_res)
  pop_est <- est[est$output == "population", , drop = FALSE]
  ci <- nlme::intervals(best_model, level = 0.95, which = "fixed")$fixed["tss", ]
  expect_identical(nrow(pop_est), 1L)
  expect_equal(pop_est$estimate, best_tss, tolerance = 1e-12)
  expect_equal(pop_est$lower, unname(ci[["lower"]]), tolerance = 1e-12)
  expect_equal(pop_est$upper, unname(ci[["upper"]]), tolerance = 1e-12)
})

tss_test_intervals_fail <- function(...) {
  stop("no interval here")
}

test_that("pk.tss.monoexponential.population computes population estimates only when requested", {
  local_mocked_bindings(
    intervals = tss_test_intervals_fail,
    .package = "nlme"
  )
  d <- tss_test_theoph()
  d_a <- d[d$treatment == "A", ]

  # Requesting only popind never computes population intervals and emits no
  # pknca_warning_tss_interval_failed warning
  fit_popind <- collect_warnings(
    pk.tss(
      conc = d_a$conc,
      time = d_a$time,
      subject = d_a$Subject,
      time.dosing = tss_test_dose_times(),
      type = "monoexponential",
      output = "popind"
    )
  )
  expect_false(
    "pknca_warning_tss_interval_failed" %in% tss_test_warning_classes(fit_popind)
  )
  expect_identical(
    names(fit_popind$value),
    c("subject", "tss.monoexponential.popind")
  )
  est_popind <- tss_test_check_estimates(fit_popind$value)
  expect_true(all(est_popind$output == "popind"))

  # Requesting population still computes intervals and warns when they fail
  expect_warning(
    suppressWarnings(
      pk.tss(
        conc = d_a$conc,
        time = d_a$time,
        subject = d_a$Subject,
        time.dosing = tss_test_dose_times(),
        type = "monoexponential",
        output = "population"
      ),
      classes = "pknca_warning_tss_population_fit_warning"
    ),
    class = "pknca_warning_tss_interval_failed"
  )
})

test_that("min.points requires a finite whole number >= 3 with pknca_error_tss_min_points_invalid", {
  d <- tss_test_theoph()
  d_one <- d[d$Subject %in% "1", ]
  base_args <- list(
    conc = d_one$conc,
    time = d_one$time,
    subject = d_one$Subject,
    time.dosing = tss_test_dose_times()
  )

  invalid_min_points <- list(
    fractional = 3.5,
    pos_inf = Inf,
    neg_inf = -Inf,
    nan_val = NaN,
    na_val = NA_real_,
    below_three = 2,
    below_three_frac = 2.9,
    zero_val = 0,
    empty_val = numeric(0),
    null_val = NULL,
    char_val = "3"
  )

  for (nm in names(invalid_min_points)) {
    val <- invalid_min_points[[nm]]
    expect_error(
      pk.tss.check_arguments(min.points = val),
      class = "pknca_error_tss_min_points_invalid",
      info = paste(nm, "pk.tss.check_arguments")
    )
    expect_error(
      pk.tss.check_arguments(min.points = val),
      class = "pknca_error_tss_argument_invalid",
      info = paste(nm, "inherits pknca_error_tss_argument_invalid")
    )
    args <- c(base_args, list(min.points = val))
    expect_error(
      do.call(pk.tss.stepwise.linear, args),
      class = "pknca_error_tss_min_points_invalid",
      info = paste(nm, "pk.tss.stepwise.linear")
    )
    expect_error(
      do.call(pk.tss, c(args, list(type = "stepwise.linear"))),
      class = "pknca_error_tss_min_points_invalid",
      info = paste(nm, "pk.tss")
    )
  }

  # Whole numbers >= 3 (double or integer) are accepted
  expect_identical(pk.tss.check_arguments(min.points = 3), list(min.points = 3))
  expect_identical(pk.tss.check_arguments(min.points = 3L), list(min.points = 3L))
  expect_identical(pk.tss.check_arguments(min.points = 5), list(min.points = 5))

  # Multiple values starting with a non-integer warn then abort
  expect_warning(
    expect_error(
      pk.tss.check_arguments(min.points = c(3.5, 4)),
      class = "pknca_error_tss_min_points_invalid"
    ),
    class = "pknca_warning_min_points_length"
  )
})

test_that("tss_gnls_messages formats non-missing entries for any fit field", {
  fits <- list(
    groups = data.frame(treatment = c("A", "B", "C"), subject = c("1", "2", "3")),
    failure = c(NA_character_, "did not converge", NA_character_),
    insufficient = c("2 trough(s)", NA_character_, "1 trough(s)")
  )
  expect_identical(
    tss_gnls_messages(fits, output = "individual", field = "failure"),
    "individual (treatment B, subject 2): did not converge"
  )
  expect_identical(
    tss_gnls_messages(fits, output = "individual", field = "insufficient"),
    c(
      "individual (treatment A, subject 1): 2 trough(s)",
      "individual (treatment C, subject 3): 1 trough(s)"
    )
  )

  # Single group with no grouping columns
  fits_one <- list(
    groups = data.frame(row.names = 1L),
    failure = "singular gradient",
    insufficient = NA_character_
  )
  expect_identical(
    tss_gnls_messages(fits_one, output = "single", field = "failure"),
    "single: singular gradient"
  )
  expect_identical(
    tss_gnls_messages(fits_one, output = "single", field = "insufficient"),
    character(0)
  )

  # Degenerate: empty groups and all-NA field
  fits_empty <- list(
    groups = data.frame(subject = character(0)),
    failure = character(0),
    insufficient = character(0)
  )
  expect_identical(
    tss_gnls_messages(fits_empty, output = "individual", field = "failure"),
    character(0)
  )
})

test_that("tss_check_unit_interval validates scalar (0, 1) arguments", {
  expect_identical(
    tss_check_unit_interval(
      x = 0.95,
      name = "level",
      multiple_class = "pknca_warning_tss_level_multiple",
      range_class = "pknca_error_tss_level_range"
    ),
    0.95
  )
  expect_warning(
    val <- tss_check_unit_interval(
      x = c(0.9, 0.8),
      name = "level",
      multiple_class = "pknca_warning_tss_level_multiple",
      range_class = "pknca_error_tss_level_range"
    ),
    regexp = "Only first value of level is being used",
    class = "pknca_warning_tss_level_multiple"
  )
  expect_identical(val, 0.9)

  # Degenerate and invalid inputs
  expect_error(
    tss_check_unit_interval(
      x = numeric(0),
      name = "level",
      multiple_class = "pknca_warning_tss_level_multiple",
      range_class = "pknca_error_tss_level_range"
    ),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    tss_check_unit_interval(
      x = NA_real_,
      name = "tss.fraction",
      multiple_class = "pknca_warning_tss_fraction_multiple",
      range_class = "pknca_error_tss_fraction_range"
    ),
    class = "pknca_error_tss_argument_invalid"
  )
  expect_error(
    tss_check_unit_interval(
      x = 0,
      name = "tss.fraction",
      multiple_class = "pknca_warning_tss_fraction_multiple",
      range_class = "pknca_error_tss_fraction_range"
    ),
    regexp = "tss.fraction must be between 0 and 1, exclusive",
    class = "pknca_error_tss_fraction_range"
  )
  expect_error(
    tss_check_unit_interval(
      x = 1,
      name = "level",
      multiple_class = "pknca_warning_tss_level_multiple",
      range_class = "pknca_error_tss_level_range"
    ),
    regexp = "level must be between 0 and 1, exclusive",
    class = "pknca_error_tss_level_range"
  )
})

# Time since each subject's first dose ####

test_that("pk.tss() gives identical estimates, intervals, and status when dosing starts at 0, 24, or 168", {
  d <- tss_test_two_tss()
  subs <- unique(d$subject)
  dose_times <- 0:30
  fit_0 <-
    suppressWarnings(
      pk.tss(
        conc = d$conc,
        time = d$time,
        subject = d$subject,
        treatment = d$treatment,
        subject.dosing = rep(subs, each = length(dose_times)),
        time.dosing = rep(dose_times, length(subs))
      )
    )
  est_0 <- tss_test_check_estimates(fit_0)
  pop_0 <- est_0[est_0$output %in% "population", ]
  expect_equal(
    pop_0$estimate,
    c(4.55515409582, 13.65350210893),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    pop_0$lower,
    c(3.24165300657, 12.30140056707),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    pop_0$upper,
    c(5.86865518507, 15.00560365080),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(unique(fit_0$tss.stepwise.linear), 21)
  expect_true(all(est_0$status == "estimated"))

  for (shift in c(24, 168)) {
    # With subject.dosing
    fit_sd <-
      suppressWarnings(
        pk.tss(
          conc = d$conc,
          time = d$time + shift,
          subject = d$subject,
          treatment = d$treatment,
          subject.dosing = rep(subs, each = length(dose_times)),
          time.dosing = rep(dose_times + shift, length(subs))
        )
      )
    expect_equal(fit_sd, fit_0, tolerance = tss_test_tolerance_converged)
    expect_equal(
      tss_test_check_estimates(fit_sd),
      est_0,
      tolerance = tss_test_tolerance_converged
    )

    # First dose taken from time.dosing alone
    fit_td <-
      suppressWarnings(
        pk.tss(
          conc = d$conc,
          time = d$time + shift,
          subject = d$subject,
          treatment = d$treatment,
          time.dosing = dose_times + shift
        )
      )
    expect_equal(fit_td, fit_0, tolerance = tss_test_tolerance_converged)
    expect_equal(
      tss_test_check_estimates(fit_td),
      est_0,
      tolerance = tss_test_tolerance_converged
    )
  }
})

test_that("pk.tss() aligns staggered cohorts 168 h apart and handles small first-dose differences", {
  d_all <- tss_test_theoph()
  dose_times <- tss_test_dose_times()

  # Full dataset shifted by 24 h: stepwise returns 108 (time since first dose)
  fit_step_24 <-
    pk.tss.stepwise.linear(
      conc = d_all$conc,
      time = d_all$time + 24,
      subject = d_all$Subject,
      treatment = d_all$treatment,
      time.dosing = dose_times + 24
    )
  expect_equal(
    fit_step_24,
    data.frame(tss.stepwise.linear = 108),
    ignore_attr = "estimates"
  )
  expect_equal(tss_test_check_estimates(fit_step_24)$status, "estimated")

  # Treatment B aligned baseline
  d_b <- d_all[d_all$treatment == "B", ]
  subs_b <- unique(d_b$Subject)
  fit_aligned <-
    suppressWarnings(
      pk.tss(
        conc = d_b$conc,
        time = d_b$time,
        subject = d_b$Subject,
        subject.dosing = rep(subs_b, each = length(dose_times)),
        time.dosing = rep(dose_times, length(subs_b)),
        output = c("population", "single", "individual")
      )
    )
  est_aligned <- tss_test_check_estimates(fit_aligned)
  expect_equal(
    unique(fit_aligned$tss.monoexponential.population),
    25.9513098545,
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    est_aligned$lower[est_aligned$output %in% "population"],
    21.8201181759,
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    est_aligned$upper[est_aligned$output %in% "population"],
    30.0825015331,
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    unique(fit_aligned$tss.monoexponential.single),
    26.1732212485,
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(unique(fit_aligned$tss.stepwise.linear), 60)

  # Two cohorts starting 168 h apart align to the exact result of aligned data
  d_stag <- d_b
  cohort2 <- d_stag$Subject %in% subs_b[4:6]
  d_stag$time[cohort2] <- d_stag$time[cohort2] + 168
  fit_stag <-
    suppressWarnings(
      pk.tss(
        conc = d_stag$conc,
        time = d_stag$time,
        subject = d_stag$Subject,
        subject.dosing = rep(subs_b, each = length(dose_times)),
        time.dosing = c(rep(dose_times, 3), rep(dose_times + 168, 3)),
        output = c("population", "single", "individual")
      )
    )
  expect_equal(fit_stag, fit_aligned, tolerance = tss_test_tolerance_converged)
  expect_equal(
    tss_test_check_estimates(fit_stag),
    est_aligned,
    tolerance = tss_test_tolerance_converged
  )

  # Small differences in first dose time (0, 0.02, -0.05 h) do not error:
  # (a) whole-profile shifts align exactly to the baseline
  shifts <- rep(c(0, 0.02, -0.05), length.out = length(subs_b))
  names(shifts) <- subs_b
  d_small_all <- d_b
  td_small_all <- numeric(0)
  for (s in subs_b) {
    mask_s <- d_small_all$Subject == s
    d_small_all$time[mask_s] <- d_small_all$time[mask_s] + shifts[[s]]
    td_small_all <- c(td_small_all, dose_times + shifts[[s]])
  }
  fit_small_all <-
    suppressWarnings(
      pk.tss(
        conc = d_small_all$conc,
        time = d_small_all$time,
        subject = d_small_all$Subject,
        subject.dosing = rep(subs_b, each = length(dose_times)),
        time.dosing = td_small_all,
        output = c("population", "single", "individual")
      )
    )
  expect_equal(
    fit_small_all,
    fit_aligned,
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    tss_test_check_estimates(fit_small_all),
    est_aligned,
    tolerance = tss_test_tolerance_converged
  )

  # (b) first dose time differs slightly while later doses stay at nominal times
  d_small_first <- d_b
  td_small_first <- numeric(0)
  for (s in subs_b) {
    mask_first <- d_small_first$Subject == s & d_small_first$time == 0
    d_small_first$time[mask_first] <- shifts[[s]]
    dt_s <- dose_times
    dt_s[1] <- shifts[[s]]
    td_small_first <- c(td_small_first, dt_s)
  }
  fit_small_first <-
    suppressWarnings(
      pk.tss(
        conc = d_small_first$conc,
        time = d_small_first$time,
        subject = d_small_first$Subject,
        subject.dosing = rep(subs_b, each = length(dose_times)),
        time.dosing = td_small_first,
        output = c("population", "single")
      )
    )
  est_small_first <- tss_test_check_estimates(fit_small_first)
  expect_true(all(est_small_first$status == "estimated"))
  expect_equal(
    unique(fit_small_first$tss.monoexponential.population),
    25.97237,
    tolerance = 1e-4
  )
  expect_equal(
    unique(fit_small_first$tss.monoexponential.single),
    26.19656,
    tolerance = 1e-4
  )
  expect_equal(
    unique(fit_small_first$tss.stepwise.linear),
    60
  )
})

test_that("pk.tss() reports not_reached on time-since-first-dose scale for rising data starting at 24 h", {
  d <- tss_test_rising()
  fit_24 <-
    suppressWarnings(
      pk.tss(
        conc = d$conc,
        time = d$time + 24,
        subject = d$subject,
        time.dosing = (0:14) + 24,
        type = c("monoexponential", "stepwise.linear"),
        output = c("population", "single")
      )
    )
  est_24 <- tss_test_check_estimates(fit_24)
  expect_equal(est_24$status, c("not_reached", "not_reached", "fit_failed"))
  expect_equal(
    est_24$estimate,
    c(54.7548037064, 56.2803272907, NA_real_),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    est_24$lower,
    c(46.436731877, NA_real_, NA_real_),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    est_24$upper,
    c(63.0728755358, NA_real_, NA_real_),
    tolerance = tss_test_tolerance_converged
  )
  expect_equal(
    est_24$message[1],
    "The estimate is later than the last trough (time 14), so steady state was not observed"
  )
  expect_match(
    est_24$message[3],
    "^Steady state was not found, and the stepwise linear model could not be fit for 8 start time\\(s\\), which were skipped:\nfrom time 0: "
  )

  # Verbose stepwise messages also report times since first dose (starting at 0)
  d_step <- data.frame(conc = c(0, 6, 8.5, 10, 9.8, 10.2, 10.1), time = 24:30)
  msg_res <-
    tss_test_with_messages(
      pk.tss.stepwise.linear(
        conc = d_step$conc,
        time = d_step$time,
        time.dosing = 24:30,
        verbose = TRUE
      )
    )
  expect_equal(
    msg_res$value,
    data.frame(tss.stepwise.linear = 2),
    ignore_attr = "estimates"
  )
  expect_equal(
    tss_test_messages_of_class(msg_res, "pknca_message_tss_trying_time"),
    c("Trying 0", "Trying 1", "Trying 2")
  )
})

test_that("pk.tss.data.prep() aligns times to first dose and handles edge and degenerate cases", {
  # Missing first-dose sample: first dose is still min(time.dosing) = 24
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 2, 3, 4),
      time = c(36, 48, 60, 72),
      subject = rep("1", 4),
      subject.dosing = rep("1", 5),
      time.dosing = c(48, 24, 36, 60, 72)
    ),
    data.frame(time = c(12, 24, 36, 48), conc = c(1, 2, 3, 4))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 2, 3, 4),
      time = c(36, 48, 60, 72),
      time.dosing = c(48, 24, 36, 60, 72)
    ),
    data.frame(conc = c(1, 2, 3, 4), time = c(12, 24, 36, 48))
  )

  # Samples before first dose participate in BLQ cleaning and are then dropped
  # as non-dose times, matching time < 0 when dosing starts at 0
  expect_equal(
    pk.tss.data.prep(
      conc = c(2, 0, 3, 5, 6),
      time = c(23, 24, 25, 26, 27),
      subject = rep("1", 5),
      time.dosing = 24:27
    ),
    pk.tss.data.prep(
      conc = c(2, 0, 3, 5, 6),
      time = c(-1, 0, 1, 2, 3),
      subject = rep("1", 5),
      time.dosing = 0:3
    )
  )

  # A subject with samples and no dose in subject.dosing is dropped while dosed
  # subjects keep their own first-dose alignment
  expect_equal(
    pk.tss.data.prep(
      conc = c(0, 1, 2, 10, 11, 12),
      time = c(24, 36, 48, 0, 12, 24),
      subject = c("1", "1", "1", "2", "2", "2"),
      subject.dosing = c("1", "1", "1"),
      time.dosing = c(24, 36, 48)
    ),
    data.frame(time = c(0, 12, 24), conc = c(0, 1, 2))
  )

  # Degenerate inputs: empty time.dosing, single non-zero dose point, all-NA
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 2),
      time = c(24, 36),
      time.dosing = numeric(0)
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_equal(
    pk.tss.data.prep(
      conc = c(1, 2),
      time = c(24, 36),
      subject = c("1", "1"),
      subject.dosing = character(0),
      time.dosing = numeric(0)
    ),
    data.frame(
      time = numeric(0),
      subject = factor(character(0)),
      conc = numeric(0)
    )
  )
  expect_equal(
    pk.tss.data.prep(conc = 5, time = 24, time.dosing = 24),
    data.frame(conc = 5, time = 0)
  )
  expect_equal(
    suppressWarnings(
      pk.tss.data.prep(
        conc = c(NA_real_, NA_real_),
        time = c(24, 36),
        time.dosing = c(24, 36)
      )
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )
})

test_that("pk.tss.data.prep() collapses first-dose subtraction rounding noise on both paths", {
  # Six subjects with non-integer first doses and 11 doses every 24 h:
  # subtracting each subject's first dose gives 11 distinct dose times (not 13)
  first_doses <- c(0.1, 8.2, 0.7, 1.3, 9.6, 7.9)
  offsets <- seq(0, 240, by = 24)
  subs <- as.character(seq_along(first_doses))
  withr::local_seed(11)
  rows_aligned <- vector("list", length(first_doses))
  rows_shifted <- vector("list", length(first_doses))
  for (idx in seq_along(first_doses)) {
    conc_i <-
      10 * exp(stats::rnorm(1, sd = 0.1)) *
      (1 - exp(log(0.1) * offsets / 72)) *
      exp(stats::rnorm(length(offsets), sd = 0.05))
    rows_aligned[[idx]] <-
      data.frame(subject = subs[idx], time = offsets, conc = conc_i)
    rows_shifted[[idx]] <-
      data.frame(
        subject = subs[idx],
        time = first_doses[idx] + offsets,
        conc = conc_i
      )
  }
  d_aligned <- do.call(rbind, rows_aligned)
  d_shifted <- do.call(rbind, rows_shifted)

  prep_shifted <-
    pk.tss.data.prep(
      conc = d_shifted$conc,
      time = d_shifted$time,
      subject = d_shifted$subject,
      subject.dosing = d_shifted$subject,
      time.dosing = d_shifted$time
    )
  expect_identical(sort(unique(prep_shifted$time)), offsets)
  expect_identical(length(unique(prep_shifted$time)), 11L)

  fit_aligned <-
    tss_test_with_messages(
      pk.tss.stepwise.linear(
        conc = d_aligned$conc,
        time = d_aligned$time,
        subject = d_aligned$subject,
        subject.dosing = d_aligned$subject,
        time.dosing = d_aligned$time,
        verbose = TRUE
      )
    )
  fit_shifted <-
    tss_test_with_messages(
      pk.tss.stepwise.linear(
        conc = d_shifted$conc,
        time = d_shifted$time,
        subject = d_shifted$subject,
        subject.dosing = d_shifted$subject,
        time.dosing = d_shifted$time,
        verbose = TRUE
      )
    )
  expect_identical(fit_shifted$value, fit_aligned$value)
  expect_identical(
    attr(fit_shifted$value, "estimates"),
    attr(fit_aligned$value, "estimates")
  )
  expect_identical(
    tss_test_messages_of_class(fit_shifted, "pknca_message_tss_trying_time"),
    tss_test_messages_of_class(fit_aligned, "pknca_message_tss_trying_time")
  )

  # Without subject.dosing: floating-point-equivalent times after subtracting
  # min(time.dosing) collapse to one value
  td_noisy <- c(0.1, 0.3, 0.1 + 0.2, 0.6)
  prep_nodose <-
    pk.tss.data.prep(
      conc = c(0, 5, 5.2, 8),
      time = td_noisy,
      time.dosing = td_noisy
    )
  expect_identical(length(unique(prep_nodose$time)), 3L)
  expect_warning(
    res_nodose <-
      pk.tss.stepwise.linear(
        conc = c(0, 5, 5.2, 8),
        time = td_noisy,
        time.dosing = td_noisy,
        min.points = 4
      ),
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(
    res_nodose,
    data.frame(tss.stepwise.linear = NA_real_),
    ignore_attr = "estimates"
  )
  expect_identical(
    tss_test_check_estimates(res_nodose)$status,
    "insufficient_data"
  )
  # Also without subject.dosing when subject is given
  prep_nodose_subj <-
    pk.tss.data.prep(
      conc = c(0, 5, 8, 0, 5.2, 8.1),
      time = c(0.1, 0.3, 0.6, 0.1, 0.1 + 0.2, 0.6),
      subject = rep(c("1", "2"), each = 3),
      time.dosing = td_noisy
    )
  expect_identical(length(unique(prep_nodose_subj$time)), 3L)

  # Genuine differences (0.02 h) stay distinct on both paths
  prep_real_sd <-
    pk.tss.data.prep(
      conc = c(0, 5, 8, 0, 5.1, 8.1),
      time = c(0.1, 24.1, 48.1, 8.2, 32.22, 56.2),
      subject = rep(c("1", "2"), each = 3),
      subject.dosing = rep(c("1", "2"), each = 3),
      time.dosing = c(0.1, 24.1, 48.1, 8.2, 32.22, 56.2)
    )
  expect_equal(sort(unique(prep_real_sd$time)), c(0, 24, 24.02, 48))
  prep_real_td <-
    pk.tss.data.prep(
      conc = c(0, 5, 5.1, 8),
      time = c(0.1, 24.1, 24.12, 48.1),
      time.dosing = c(0.1, 24.1, 24.12, 48.1)
    )
  expect_equal(sort(unique(prep_real_td$time)), c(0, 24, 24.02, 48))
})

test_that("pk.tss.stepwise.linear() reports insufficient_data when rounding noise would have inflated dose-time count", {
  # First doses 0.1 and 8.2 with doses at +0, +24, +48 give 3 dose times, so
  # min.points = 4 must report insufficient_data rather than counting 24 and
  # 24.000000000000004 as separate dose times
  d <-
    data.frame(
      subject = rep(c("1", "2"), each = 3),
      time = c(0.1 + c(0, 24, 48), 8.2 + c(0, 24, 48)),
      conc = c(0, 5, 8, 0, 5.5, 8.2)
    )
  prep <-
    pk.tss.data.prep(
      conc = d$conc,
      time = d$time,
      subject = d$subject,
      subject.dosing = d$subject,
      time.dosing = d$time
    )
  expect_identical(sort(unique(prep$time)), c(0, 24, 48))

  expect_warning(
    res <-
      pk.tss.stepwise.linear(
        conc = d$conc,
        time = d$time,
        subject = d$subject,
        subject.dosing = d$subject,
        time.dosing = d$time,
        min.points = 4
      ),
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(
    res,
    data.frame(tss.stepwise.linear = NA_real_),
    ignore_attr = "estimates"
  )
  est <- tss_test_check_estimates(res)
  expect_identical(est$status, "insufficient_data")
  expect_identical(
    est$message,
    "After removing non-dosing time points, insufficient data remains for tss calculation (fewer than 4 dose times)"
  )
})

test_that("pk.tss() with subject.dosing and two treatments is identical for sorted, shuffled, shifted, and staggered rows", {
  d <- tss_test_two_tss()
  subs <- unique(d$subject)
  dose_times <- as.numeric(0:30)
  sd <- rep(subs, each = length(dose_times))
  td <- rep(dose_times, length(subs))
  d$time <- as.numeric(d$time)

  fit_sorted <-
    suppressWarnings(
      pk.tss(
        conc = d$conc,
        time = d$time,
        subject = d$subject,
        treatment = d$treatment,
        subject.dosing = sd,
        time.dosing = td
      )
    )
  est_sorted <- tss_test_check_estimates(fit_sorted)

  # Randomly shuffled input rows give identical results
  withr::local_seed(42)
  shuf <- sample(nrow(d))
  fit_shuf <-
    suppressWarnings(
      pk.tss(
        conc = d$conc[shuf],
        time = d$time[shuf],
        subject = d$subject[shuf],
        treatment = d$treatment[shuf],
        subject.dosing = sd,
        time.dosing = td
      )
    )
  expect_identical(fit_shuf, fit_sorted)
  expect_identical(attr(fit_shuf, "estimates"), est_sorted)

  # Reversed input rows give identical results
  rev_idx <- rev(seq_len(nrow(d)))
  fit_rev <-
    suppressWarnings(
      pk.tss(
        conc = d$conc[rev_idx],
        time = d$time[rev_idx],
        subject = d$subject[rev_idx],
        treatment = d$treatment[rev_idx],
        subject.dosing = sd,
        time.dosing = td
      )
    )
  expect_identical(fit_rev, fit_sorted)
  expect_identical(attr(fit_rev, "estimates"), est_sorted)

  # Uniform shift (+24 h) and staggered cohorts (treatment B shifted +168 h)
  # give identical results to the aligned baseline
  fit_shifted <-
    suppressWarnings(
      pk.tss(
        conc = d$conc,
        time = d$time + 24,
        subject = d$subject,
        treatment = d$treatment,
        subject.dosing = sd,
        time.dosing = td + 24
      )
    )
  expect_identical(fit_shifted, fit_sorted)
  expect_identical(attr(fit_shifted, "estimates"), est_sorted)

  subs_b <- unique(d$subject[d$treatment == "B"])
  cohort_b <- d$subject %in% subs_b
  td_stag <- td + ifelse(sd %in% subs_b, 168, 0)
  fit_staggered <-
    suppressWarnings(
      pk.tss(
        conc = d$conc,
        time = d$time + ifelse(cohort_b, 168, 0),
        subject = d$subject,
        treatment = d$treatment,
        subject.dosing = sd,
        time.dosing = td_stag
      )
    )
  expect_identical(fit_staggered, fit_sorted)
  expect_identical(attr(fit_staggered, "estimates"), est_sorted)

  # Two-treatment Theoph with subject.dosing: sorted, shuffled, and staggered
  # are identical and match default merge() row order
  d_th <- tss_test_theoph()
  subs_th <- unique(d_th$Subject)
  dt_th <- tss_test_dose_times()
  sd_th <- rep(subs_th, each = length(dt_th))
  td_th <- rep(dt_th, length(subs_th))

  prep_th <-
    pk.tss.data.prep(
      conc = d_th$conc,
      time = d_th$time,
      subject = d_th$Subject,
      treatment = d_th$treatment,
      subject.dosing = sd_th,
      time.dosing = td_th
    )
  expect_identical(
    order(as.character(prep_th$time), as.character(prep_th$subject)),
    seq_len(nrow(prep_th))
  )

  fit_th_sorted <-
    suppressWarnings(
      pk.tss(
        conc = d_th$conc,
        time = d_th$time,
        subject = d_th$Subject,
        treatment = d_th$treatment,
        subject.dosing = sd_th,
        time.dosing = td_th,
        output = c("population", "popind")
      )
    )
  shuf_th <- sample(nrow(d_th))
  fit_th_shuf <-
    suppressWarnings(
      pk.tss(
        conc = d_th$conc[shuf_th],
        time = d_th$time[shuf_th],
        subject = d_th$Subject[shuf_th],
        treatment = d_th$treatment[shuf_th],
        subject.dosing = sd_th,
        time.dosing = td_th,
        output = c("population", "popind")
      )
    )
  expect_identical(fit_th_shuf, fit_th_sorted)
  expect_identical(
    attr(fit_th_shuf, "estimates"),
    attr(fit_th_sorted, "estimates")
  )
})

test_that("tss_dose_group() clusters multi-subject dose times and handles edge cases", {
  # Same times across subjects: each distinct time is its own group
  expect_identical(
    tss_dose_group(
      time = rep(c(0, 24, 48, 72), 3L),
      subject = rep(c("1", "2", "3"), each = 4L)
    ),
    rep(1:4, 3L)
  )

  # Minutes off (0, 0.02, -0.05 h first-dose offsets around q12h)
  expect_identical(
    tss_dose_group(
      time = c(
        0, 12, 24, 36,
        0, 11.98, 23.98, 35.98,
        0, 12.05, 24.05, 36.05
      ),
      subject = rep(c("1", "2", "3"), each = 4L)
    ),
    rep(1:4, 3L)
  )

  # +/- 2 h around once-daily dosing (unsorted input order preserved)
  t_daily <- c(
    0, 22, 46, 70,
    0, 24, 48, 72,
    0, 25.5, 49.5, 73.5,
    0, 26, 50, 74
  )
  s_daily <- rep(c("1", "2", "3", "4"), each = 4L)
  expect_identical(
    tss_dose_group(time = t_daily, subject = s_daily),
    rep(1:4, 4L)
  )
  ord_rev <- rev(seq_along(t_daily))
  expect_identical(
    tss_dose_group(time = t_daily[ord_rev], subject = s_daily[ord_rev]),
    rev(rep(1:4, 4L))
  )

  # One subject with a missed dose: groups do not shift for that subject
  expect_identical(
    tss_dose_group(
      time = c(
        0, 24, 48, 72,
        0, 24.1, 47.9, 72.1,
        0, 48.2, 71.8
      ),
      subject = c(rep("1", 4L), rep("2", 4L), rep("3", 3L))
    ),
    c(1L, 2L, 3L, 4L, 1L, 2L, 3L, 4L, 1L, 3L, 4L)
  )

  # Two subjects who share no late dose: A at 0, 24 and B at 0, 48
  expect_identical(
    tss_dose_group(
      time = c(0, 24, 0, 48),
      subject = c("A", "A", "B", "B")
    ),
    c(1L, 2L, 1L, 3L)
  )

  # Twice daily (0, 12, 24) then once daily (48, 72, 96, 120, 144) with jitter:
  # typical interval is ~24 h so initial cuts merge 0, ~12, ~24 and DP splits
  # them into the fewest groups maximizing gap widths
  t_bid_qd <- c(
    0, 12.1, 24.0, 48.1, 72.0, 96.2, 120.0, 144.1,
    0, 11.9, 23.9, 47.8, 72.1, 95.9, 120.1, 143.9,
    0, 12.0, 24.2, 48.0, 71.9, 96.0, 119.8, 144.0
  )
  s_bid_qd <- rep(c("1", "2", "3"), each = 8L)
  expect_identical(
    tss_dose_group(time = t_bid_qd, subject = s_bid_qd),
    rep(1:8, 3L)
  )

  # Wide middle-dose spread where largest-gap-first would over-split into 5
  # groups (0, 24, 48; 0, 34, 48; 0, 44, 48) yields the exact 3 groups
  expect_identical(
    tss_dose_group(
      time = c(0, 24, 48, 0, 34, 48, 0, 44, 48),
      subject = rep(c("A", "B", "C"), each = 3L)
    ),
    rep(1:3, 3L)
  )

  # Missed doses combined with heavy jitter still recover exact true groups
  expect_identical(
    tss_dose_group(
      time = c(
        0, 21, 46, 71,
        0, 24, 73,
        0, 28, 49, 75,
        0, 45, 70
      ),
      subject = c(
        rep("1", 4L),
        rep("2", 3L),
        rep("3", 4L),
        rep("4", 3L)
      )
    ),
    c(1L, 2L, 3L, 4L, 1L, 2L, 4L, 1L, 2L, 3L, 4L, 1L, 3L, 4L)
  )

  # Exact minimum-cut DP beats greedy max-pairs (2 cuts at {2, 4} vs 3 cuts)
  expect_identical(
    tss_dp_min_cuts(
      n = 6L,
      left_idx = c(1L, 4L, 2L, 2L, 3L, 3L),
      right_idx = c(3L, 6L, 4L, 4L, 5L, 5L),
      gaps = rep(2, 5L)
    ),
    c(FALSE, TRUE, FALSE, TRUE, FALSE)
  )

  # Among minimum-cut solutions, DP maximizes the sum of cut gaps
  expect_identical(
    tss_dp_min_cuts(
      n = 5L,
      left_idx = c(1L, 3L),
      right_idx = c(3L, 5L),
      gaps = c(1, 10, 8, 9)
    ),
    c(FALSE, TRUE, FALSE, TRUE)
  )

  # Degenerate inputs to DP and same-subject split helpers
  expect_identical(
    tss_dp_min_cuts(0L, integer(0), integer(0), numeric(0)),
    logical(0)
  )
  expect_identical(
    tss_dp_min_cuts(1L, integer(0), integer(0), numeric(0)),
    logical(0)
  )
  expect_identical(
    tss_dp_min_cuts(3L, integer(0), integer(0), c(1, 2)),
    c(FALSE, FALSE)
  )
  expect_identical(
    tss_split_same_subject_groups(logical(0), numeric(0), integer(0), integer(0)),
    logical(0)
  )
  expect_identical(
    tss_split_same_subject_groups(logical(0), numeric(0), 1L, 1L),
    logical(0)
  )
  expect_identical(
    tss_split_same_subject_groups(FALSE, 1, c(1L, 1L), c(1L, 1L)),
    FALSE
  )
  expect_identical(
    tss_split_same_subject_groups(
      c(FALSE, FALSE),
      c(1, 2),
      c(1L, 2L, 3L),
      c(1L, 2L, 3L)
    ),
    c(FALSE, FALSE)
  )

  # Step 3 splits only at gaps separating a same-subject pair: typical interval
  # is 24 (half = 12), subject A has 0 and 2, subject B has 10; only gap 0->2
  # separates A's pair (gap 2->10 = 8 does not)
  expect_identical(
    tss_dose_group(
      time = c(0, 2, 24, 48, 72, 10, 24, 48, 72),
      subject = c(rep("A", 5L), rep("B", 4L))
    ),
    c(1L, 2L, 3L, 4L, 5L, 2L, 3L, 4L, 5L)
  )

  # Repeated equal time for the same subject stays in one group
  expect_identical(
    tss_dose_group(
      time = c(0, 0, 24, 24, 48, 48, 0, 24.1, 47.9),
      subject = c(rep("1", 6L), rep("2", 3L))
    ),
    c(1L, 1L, 2L, 2L, 3L, 3L, 1L, 2L, 3L)
  )

  # One subject: every distinct time is its own group, even with a close pair
  expect_identical(
    tss_dose_group(time = c(0, 24, 48, 72), subject = rep("1", 4L)),
    1:4
  )
  expect_identical(
    tss_dose_group(time = c(0, 2, 24, 48, 72), subject = rep("1", 5L)),
    1:5
  )

  # No subject: every distinct time is its own group
  expect_identical(
    tss_dose_group(time = c(0, 12, 12.05, 24, 24), subject = NULL),
    c(1L, 2L, 3L, 4L, 4L)
  )

  # Multiple subjects where no subject has two distinct times
  expect_identical(
    tss_dose_group(time = c(0, 0.05, 24), subject = c("1", "2", "3")),
    c(1L, 2L, 3L)
  )

  # Single point
  expect_identical(tss_dose_group(time = 0, subject = "1"), 1L)
  expect_identical(tss_dose_group(time = 0, subject = NULL), 1L)

  # Empty inputs
  expect_identical(tss_dose_group(time = numeric(0), subject = NULL), integer(0))
  expect_identical(
    tss_dose_group(time = numeric(0), subject = character(0)),
    integer(0)
  )

  # NA times: NA elements map to NA_integer_, valid times still group cleanly
  expect_identical(
    tss_dose_group(
      time = c(0, NA_real_, 24, 0, 24.1, NA_real_),
      subject = c("1", "1", "1", "2", "2", "2")
    ),
    c(1L, NA_integer_, 2L, 1L, 2L, NA_integer_)
  )
  expect_identical(
    tss_dose_group(time = c(0, NA_real_, 24), subject = NULL),
    c(1L, NA_integer_, 2L)
  )
  expect_identical(
    tss_dose_group(time = c(NA_real_, NA_real_), subject = c("1", "2")),
    c(NA_integer_, NA_integer_)
  )
  expect_identical(
    tss_dose_group(time = NA, subject = "1"),
    NA_integer_
  )

  # Input validation error classes
  expect_error(
    tss_dose_group(time = c("0", "24"), subject = c("1", "1")),
    class = "pknca_error_tss_dose_group_time"
  )
  expect_error(
    tss_dose_group(time = c(0, Inf), subject = c("1", "1")),
    class = "pknca_error_tss_dose_group_time"
  )
  expect_error(
    tss_dose_group(time = c(0, 24), subject = "1"),
    class = "pknca_error_tss_dose_group_length"
  )
})

test_that("tss_group_median_time() uses one time per subject and handles edge cases", {
  # Subject 1 repeated twice at 24.0, subject 2 once at 24.5 -> median(24.0, 24.5)
  expect_equal(
    tss_group_median_time(
      time = c(24.0, 24.0, 24.5),
      subject = c("1", "1", "2")
    ),
    24.25
  )
  # Identical times return exact value
  expect_identical(
    tss_group_median_time(time = c(12, 12, 12, 12), subject = c("1", "2", "3", "4")),
    12
  )
  # Without subject, uses unique times
  expect_identical(
    tss_group_median_time(time = c(12, 12), subject = NULL),
    12
  )
  # Empty input
  expect_identical(
    tss_group_median_time(time = numeric(0), subject = character(0)),
    NA_real_
  )
})

test_that("pk.tss.stepwise.linear() groups dose times, handles missed doses, and counts groups for min.points", {
  d_all <- tss_test_theoph()
  dose_times <- tss_test_dose_times()
  d_b <- d_all[d_all$treatment == "B", ]
  subs_b <- unique(d_b$Subject)

  # Baseline aligned and missed dose in one subject give the exact same Tss (60)
  sd_b <- rep(subs_b, each = length(dose_times))
  td_b <- rep(dose_times, length(subs_b))
  fit_base <-
    pk.tss.stepwise.linear(
      conc = d_b$conc,
      time = d_b$time,
      subject = d_b$Subject,
      subject.dosing = sd_b,
      time.dosing = td_b
    )
  expect_equal(fit_base, data.frame(tss.stepwise.linear = 60), ignore_attr = "estimates")

  keep_d <- !(d_b$Subject == subs_b[1L] & d_b$time == 24)
  keep_td <- !(sd_b == subs_b[1L] & td_b == 24)
  fit_miss <-
    pk.tss.stepwise.linear(
      conc = d_b$conc[keep_d],
      time = d_b$time[keep_d],
      subject = d_b$Subject[keep_d],
      subject.dosing = sd_b[keep_td],
      time.dosing = td_b[keep_td]
    )
  expect_identical(fit_miss$tss.stepwise.linear, fit_base$tss.stepwise.linear)
  expect_equal(tss_test_check_estimates(fit_miss)$status, "estimated")

  # Missed dose combined with small first-dose shifts (0, 0.02, -0.05 h) also
  # gives the same steady state (60)
  shifts <- rep(c(0, 0.02, -0.05), length.out = length(subs_b))
  names(shifts) <- subs_b
  d_sf <- d_b
  td_sf <- numeric(0)
  for (s in subs_b) {
    mask_first <- d_sf$Subject == s & d_sf$time == 0
    d_sf$time[mask_first] <- shifts[[s]]
    dt_s <- dose_times
    dt_s[1L] <- shifts[[s]]
    td_sf <- c(td_sf, dt_s)
  }
  keep_d_sf <- !(d_sf$Subject == subs_b[1L] & d_sf$time == 24)
  fit_sf_miss <-
    pk.tss.stepwise.linear(
      conc = d_sf$conc[keep_d_sf],
      time = d_sf$time[keep_d_sf],
      subject = d_sf$Subject[keep_d_sf],
      subject.dosing = sd_b[keep_td],
      time.dosing = td_sf[keep_td]
    )
  expect_equal(
    fit_sf_miss,
    data.frame(tss.stepwise.linear = 60),
    ignore_attr = "estimates"
  )

  # Asymmetric jitter: estimate and verbose Trying messages use the group
  # median time across subjects (nominal - 0.05 for later groups)
  asym_shifts <- c(0.3, 0.2, 0.1, 0.0, -0.05, -0.5)
  names(asym_shifts) <- subs_b
  d_asym <- d_b
  td_asym <- numeric(0)
  for (s in subs_b) {
    mask_first <- d_asym$Subject == s & d_asym$time == 0
    d_asym$time[mask_first] <- asym_shifts[[s]]
    dt_s <- dose_times
    dt_s[1L] <- asym_shifts[[s]]
    td_asym <- c(td_asym, dt_s)
  }
  asym_run <-
    tss_test_with_messages(
      pk.tss.stepwise.linear(
        conc = d_asym$conc,
        time = d_asym$time,
        subject = d_asym$Subject,
        subject.dosing = sd_b,
        time.dosing = td_asym,
        verbose = TRUE
      )
    )
  expect_equal(
    asym_run$value,
    data.frame(tss.stepwise.linear = 59.95),
    ignore_attr = "estimates"
  )
  expect_identical(
    tss_test_messages_of_class(asym_run, "pknca_message_tss_trying_time"),
    c("Trying 0", "Trying 11.95", "Trying 23.95", "Trying 35.95", "Trying 47.95", "Trying 59.95")
  )

  # Failed-fit messages report the group median time
  d_rise <- tss_test_rising()
  subs_r <- unique(as.character(d_rise$subject))
  r_shifts <- c(0.2, 0.1, 0.05, 0.0, -0.02, -0.05, -0.1, -0.2)
  names(r_shifts) <- subs_r
  d_rise_j <- d_rise
  d_rise_j$subject <- as.character(d_rise_j$subject)
  td_rise <- numeric(0)
  sd_rise <- character(0)
  for (s in subs_r) {
    mask_first <- d_rise_j$subject == s & d_rise_j$time == 0
    d_rise_j$time[mask_first] <- r_shifts[[s]]
    dt_s <- as.numeric(0:14)
    dt_s[1L] <- r_shifts[[s]]
    td_rise <- c(td_rise, dt_s)
    sd_rise <- c(sd_rise, rep(s, length(dt_s)))
  }
  expect_warning(
    fit_rise_j <-
      pk.tss.stepwise.linear(
        conc = d_rise_j$conc,
        time = d_rise_j$time,
        subject = d_rise_j$subject,
        subject.dosing = sd_rise,
        time.dosing = td_rise
      ),
    class = "pknca_warning_tss_stepwise_fit_failed"
  )
  est_rise_j <- tss_test_check_estimates(fit_rise_j)
  expect_identical(est_rise_j$status, "fit_failed")
  expect_match(est_rise_j$message, "from time 0: ")
  expect_match(est_rise_j$message, "from time 1\\.01: ")

  # min.points counts dose groups, not distinct timestamps: 3 subjects x 3
  # jittered doses have 7 distinct times but only 3 groups
  d_three <-
    data.frame(
      subject = rep(c("1", "2", "3"), each = 3L),
      time = c(0, 24, 48, 0, 24.05, 48.05, 0, 23.95, 47.95),
      conc = c(10, 10.1, 9.9, 10.2, 9.8, 10.0, 9.9, 10.1, 10.0)
    )
  expect_warning(
    res_mp4 <-
      pk.tss.stepwise.linear(
        conc = d_three$conc,
        time = d_three$time,
        subject = d_three$subject,
        subject.dosing = d_three$subject,
        time.dosing = d_three$time,
        min.points = 4
      ),
    class = "pknca_warning_tss_insufficient_data"
  )
  expect_equal(
    res_mp4,
    data.frame(tss.stepwise.linear = NA_real_),
    ignore_attr = "estimates"
  )
  expect_identical(tss_test_check_estimates(res_mp4)$status, "insufficient_data")

  # With min.points = 3, the 3 groups are sufficient and steady state is 0
  res_mp3 <-
    pk.tss.stepwise.linear(
      conc = d_three$conc,
      time = d_three$time,
      subject = d_three$subject,
      subject.dosing = d_three$subject,
      time.dosing = d_three$time,
      min.points = 3
    )
  expect_equal(
    res_mp3,
    data.frame(tss.stepwise.linear = 0),
    ignore_attr = "estimates"
  )
  expect_identical(tss_test_check_estimates(res_mp3)$status, "estimated")
})

test_that("tss_stepwise_treatment_message() handles degenerate and subset inputs", {
  expect_identical(
    tss_stepwise_treatment_message(character(0), character(0)),
    NA_character_
  )
  expect_identical(
    tss_stepwise_treatment_message(character(0), c("A", "B")),
    NA_character_
  )
  expect_identical(
    tss_stepwise_treatment_message(c("A", "B"), c("A", "B")),
    NA_character_
  )
  expect_identical(
    tss_stepwise_treatment_message(c("B", "A"), c("A", "B")),
    NA_character_
  )
  expect_identical(
    tss_stepwise_treatment_message("B", c("A", "B")),
    paste(
      "Estimate is from treatment B only (not all treatments have troughs",
      "from this start time)"
    )
  )
  expect_identical(
    tss_stepwise_treatment_message(c("B", "C"), c("A", "B", "C")),
    paste(
      "Estimate is from treatments B, C only (not all treatments have troughs",
      "from this start time)"
    )
  )
})

test_that("pk.tss.stepwise.linear() handles unequal treatment arms with and without subject", {
  no_ci_msg <-
    paste(
      "No confidence interval: the estimate is the earliest dose time of a",
      "sequence of tests, which has no derived sampling distribution"
    )
  msg_b_only <-
    paste(
      "Estimate is from treatment B only (not all treatments have troughs",
      "from this start time);",
      no_ci_msg
    )

  # Two arms of unequal length (A: 0..10, B: 0..15), plateau at 11 (only B left)
  withr::local_seed(15201)
  d2 <- rbind(
    tss_test_arm_plateau("A", 0:10, paste0("S", 1:6), plateau_time = 11, shift = 0),
    tss_test_arm_plateau("B", 0:15, paste0("S", 7:12), plateau_time = 11, shift = 1)
  )

  expect_no_warning(
    res2_subj <- pk.tss.stepwise.linear(
      conc = d2$conc,
      time = d2$time,
      subject = d2$subject,
      treatment = d2$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res2_subj, data.frame(tss.stepwise.linear = 11), ignore_attr = "estimates")
  est2_subj <- tss_test_check_estimates(res2_subj)
  expect_identical(est2_subj$status, "estimated")
  expect_identical(est2_subj$treatment, NA_character_)
  expect_identical(est2_subj$message, msg_b_only)

  expect_no_warning(
    res2_nosubj <- pk.tss.stepwise.linear(
      conc = d2$conc,
      time = d2$time,
      treatment = d2$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res2_nosubj, data.frame(tss.stepwise.linear = 11), ignore_attr = "estimates")
  est2_nosubj <- tss_test_check_estimates(res2_nosubj)
  expect_identical(est2_nosubj$status, "estimated")
  expect_identical(est2_nosubj$treatment, NA_character_)
  expect_identical(est2_nosubj$message, msg_b_only)

  # Unequal arms still rising everywhere: without subject, fits every start
  # time without contrasts error and reports not_reached
  withr::local_seed(15204)
  d_rise <- rbind(
    tss_test_arm_plateau("A", 0:6, paste0("S", 1:4), plateau_time = 30, shift = 0),
    tss_test_arm_plateau("B", 0:12, paste0("S", 5:8), plateau_time = 30, shift = 1)
  )
  expect_no_warning(
    res_rise <- pk.tss.stepwise.linear(
      conc = d_rise$conc,
      time = d_rise$time,
      treatment = d_rise$treatment,
      time.dosing = 0:12
    )
  )
  expect_equal(res_rise, data.frame(tss.stepwise.linear = NA_real_), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res_rise)$status, "not_reached")

  # Equal arms are unchanged (estimate and message have no subset-of-arms note)
  tmpdata <- generate.data()
  res_eq_subj <- pk.tss.stepwise.linear(
    conc = tmpdata$conc,
    time = tmpdata$time,
    subject = tmpdata$subject,
    treatment = tmpdata$treatment,
    time.dosing = 0:14
  )
  expect_equal(res_eq_subj, data.frame(tss.stepwise.linear = 7), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res_eq_subj)$message, no_ci_msg)

  res_eq_nosubj <- pk.tss.stepwise.linear(
    conc = tmpdata$conc,
    time = tmpdata$time,
    treatment = tmpdata$treatment,
    time.dosing = 0:14
  )
  expect_equal(res_eq_nosubj, data.frame(tss.stepwise.linear = 5), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res_eq_nosubj)$message, no_ci_msg)
})

test_that("pk.tss.stepwise.linear() handles three arms of three lengths and unused factor levels", {
  no_ci_msg <-
    paste(
      "No confidence interval: the estimate is the earliest dose time of a",
      "sequence of tests, which has no derived sampling distribution"
    )
  msg_bc_only <-
    paste(
      "Estimate is from treatments B, C only (not all treatments have troughs",
      "from this start time);",
      no_ci_msg
    )
  msg_c_only <-
    paste(
      "Estimate is from treatment C only (not all treatments have troughs",
      "from this start time);",
      no_ci_msg
    )

  # Three arms of three lengths (A: 0..6, B: 0..11, C: 0..15), steady state at
  # time 8 when two arms (B and C) remain
  withr::local_seed(15202)
  d3_two <- rbind(
    tss_test_arm_plateau("A", 0:6, paste0("S", 1:6), plateau_time = 8, shift = 0),
    tss_test_arm_plateau("B", 0:11, paste0("S", 7:12), plateau_time = 8, shift = 1),
    tss_test_arm_plateau("C", 0:15, paste0("S", 13:18), plateau_time = 8, shift = 2)
  )
  expect_no_warning(
    res3_two_subj <- pk.tss.stepwise.linear(
      conc = d3_two$conc,
      time = d3_two$time,
      subject = d3_two$subject,
      treatment = d3_two$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_two_subj, data.frame(tss.stepwise.linear = 8), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_two_subj)$message, msg_bc_only)

  expect_no_warning(
    res3_two_nosubj <- pk.tss.stepwise.linear(
      conc = d3_two$conc,
      time = d3_two$time,
      treatment = d3_two$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_two_nosubj, data.frame(tss.stepwise.linear = 8), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_two_nosubj)$message, msg_bc_only)

  # Three arms of three lengths (A: 0..6, B: 0..10, C: 0..15), steady state at
  # time 11 when only arm C remains
  withr::local_seed(15203)
  d3_one <- rbind(
    tss_test_arm_plateau("A", 0:6, paste0("S", 1:6), plateau_time = 11, shift = 0),
    tss_test_arm_plateau("B", 0:10, paste0("S", 7:12), plateau_time = 11, shift = 1),
    tss_test_arm_plateau("C", 0:15, paste0("S", 13:18), plateau_time = 11, shift = 2)
  )
  expect_no_warning(
    res3_one_subj <- pk.tss.stepwise.linear(
      conc = d3_one$conc,
      time = d3_one$time,
      subject = d3_one$subject,
      treatment = d3_one$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_one_subj, data.frame(tss.stepwise.linear = 11), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_one_subj)$message, msg_c_only)

  expect_no_warning(
    res3_one_nosubj <- pk.tss.stepwise.linear(
      conc = d3_one$conc,
      time = d3_one$time,
      treatment = d3_one$treatment,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_one_nosubj, data.frame(tss.stepwise.linear = 11), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_one_nosubj)$message, msg_c_only)

  # Unused factor level on equal arms: all present arms remain, so no subset
  # note is added and results are identical to without the unused level
  tmpdata <- generate.data()
  trt_unused <- factor(tmpdata$treatment, levels = c("A", "B", "Unused"))
  res_eq_unused_subj <- pk.tss.stepwise.linear(
    conc = tmpdata$conc,
    time = tmpdata$time,
    subject = tmpdata$subject,
    treatment = trt_unused,
    time.dosing = 0:14
  )
  expect_equal(res_eq_unused_subj, data.frame(tss.stepwise.linear = 7), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res_eq_unused_subj)$message, no_ci_msg)

  res_eq_unused_nosubj <- pk.tss.stepwise.linear(
    conc = tmpdata$conc,
    time = tmpdata$time,
    treatment = trt_unused,
    time.dosing = 0:14
  )
  expect_equal(res_eq_unused_nosubj, data.frame(tss.stepwise.linear = 5), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res_eq_unused_nosubj)$message, no_ci_msg)

  # Unused factor level on three unequal arms (both 2 remaining and 1 remaining)
  trt3_two_unused <- factor(d3_two$treatment, levels = c("A", "B", "C", "Unused"))
  expect_no_warning(
    res3_two_unused <- pk.tss.stepwise.linear(
      conc = d3_two$conc,
      time = d3_two$time,
      subject = d3_two$subject,
      treatment = trt3_two_unused,
      time.dosing = 0:15
    )
  )
  expect_identical(res3_two_unused, res3_two_subj)

  trt3_one_unused <- factor(d3_one$treatment, levels = c("A", "B", "C", "Unused"))
  expect_no_warning(
    res3_one_unused <- pk.tss.stepwise.linear(
      conc = d3_one$conc,
      time = d3_one$time,
      treatment = trt3_one_unused,
      time.dosing = 0:15
    )
  )
  expect_identical(res3_one_unused, res3_one_nosubj)

  # Single active treatment with an unused factor level: treatment column is
  # dropped in data prep and no subset note is emitted
  d_single_arm <- tmpdata[tmpdata$treatment == "A", ]
  res_single_unused <- pk.tss.stepwise.linear(
    conc = d_single_arm$conc,
    time = d_single_arm$time,
    treatment = factor(d_single_arm$treatment, levels = c("A", "Unused")),
    time.dosing = 0:14
  )
  est_single_unused <- tss_test_check_estimates(res_single_unused)
  expect_identical(est_single_unused$status, "estimated")
  expect_identical(est_single_unused$message, no_ci_msg)

  # Numeric treatment labels order remaining arms by numeric value (2 before 10)
  trt_num <- c(A = 1, B = 10, C = 2)[d3_two$treatment]
  msg_num_only <-
    paste(
      "Estimate is from treatments 2, 10 only (not all treatments have troughs",
      "from this start time);",
      no_ci_msg
    )
  expect_no_warning(
    res3_num <- pk.tss.stepwise.linear(
      conc = d3_two$conc,
      time = d3_two$time,
      subject = d3_two$subject,
      treatment = trt_num,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_num, data.frame(tss.stepwise.linear = 8), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_num)$message, msg_num_only)

  # Factor treatment preserves custom level order in subset message
  trt_rev <- factor(d3_two$treatment, levels = c("C", "B", "A", "Unused"))
  msg_cb_only <-
    paste(
      "Estimate is from treatments C, B only (not all treatments have troughs",
      "from this start time);",
      no_ci_msg
    )
  expect_no_warning(
    res3_rev <- pk.tss.stepwise.linear(
      conc = d3_two$conc,
      time = d3_two$time,
      subject = d3_two$subject,
      treatment = trt_rev,
      time.dosing = 0:15
    )
  )
  expect_equal(res3_rev, data.frame(tss.stepwise.linear = 8), ignore_attr = "estimates")
  expect_identical(tss_test_check_estimates(res3_rev)$message, msg_cb_only)
})

test_that("pk.tss, pk.tss.monoexponential, and pk.tss.stepwise.linear reject unknown and unrequested-method dots", {
  cc <- c(1, 1.8, 2.3, 2.6, 2.8, 2.9, 2.95)
  tt <- 0:6

  # Misspelled arguments abort with pknca_error_unknown_argument and suggestion
  err_step <- expect_error(
    pk.tss.stepwise.linear(conc = cc, time = tt, time.dosing = tt, min_points = 4),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err_step), "did you mean `min.points`?", fixed = TRUE)

  err_mono <- expect_error(
    pk.tss.monoexponential(
      conc = cc, time = tt, time.dosing = tt, output = "single",
      tss_fraction = 0.8
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err_mono), "did you mean `tss.fraction`?", fixed = TRUE)

  # Direct method calls reject the other method's arguments
  expect_error(
    pk.tss.stepwise.linear(conc = cc, time = tt, time.dosing = tt, tss.fraction = 0.8),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.tss.monoexponential(
      conc = cc, time = tt, time.dosing = tt, output = "single",
      min.points = 4
    ),
    class = "pknca_error_unknown_argument"
  )

  # pk.tss() rejects arguments belonging only to an unrequested method
  err_unreq_mono <- expect_error(
    pk.tss(
      conc = cc, time = tt, time.dosing = tt,
      type = "stepwise.linear", tss.fraction = 0.8
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err_unreq_mono), "monoexponential", fixed = TRUE)

  err_unreq_step <- expect_error(
    pk.tss(
      conc = cc, time = tt, time.dosing = tt,
      type = "monoexponential", output = "single", min.points = 4
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err_unreq_step), "stepwise.linear", fixed = TRUE)

  # pk.tss() accepts both methods' arguments when both types are requested
  res_both <- suppressWarnings(
    pk.tss(
      conc = cc, time = tt, time.dosing = tt,
      type = c("monoexponential", "stepwise.linear"),
      output = "single", tss.fraction = 0.8, min.points = 4
    )
  )
  expect_true(all(c("tss.monoexponential.single", "tss.stepwise.linear") %in% names(res_both)))

  # Unknown arbitrary argument, extra positional argument, partial match to
  # check, and duplicate allowed argument error in pk.tss()
  expect_error(
    pk.tss(conc = cc, time = tt, time.dosing = tt, type = "stepwise.linear", bogus = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.tss.stepwise.linear(
      cc, tt, rep(1L, length(tt)), rep("a", length(tt)),
      rep(1L, length(tt)), tt, list(), NULL, NULL, 99
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.tss.stepwise.linear(conc = cc, time = tt, time.dosing = tt, ch = TRUE),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.tss(
      conc = cc, time = tt, time.dosing = tt,
      type = "stepwise.linear", min.points = 4, min.points = 5
    ),
    class = "pknca_error_unknown_argument"
  )
})

# Top-level helper for testing tss_assert_dots() on arguments added in the call
test_tss_assert_dots_wrapper <- function(...) {
  tss_assert_dots(.fun = "pk.tss", ..., foo = 1)
}

test_that("tss_assert_dots() inspects its own dots directly and via wrappers", {
  expect_identical(expect_invisible(tss_assert_dots("pk.tss")), NULL)
  expect_identical(expect_invisible(tss_assert_dots("pk.tss", conc = 1)), NULL)
  expect_error(
    tss_assert_dots("pk.tss", foo = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    test_tss_assert_dots_wrapper(conc = 1),
    class = "pknca_error_unknown_argument"
  )
})
