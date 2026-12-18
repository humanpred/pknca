test_that("PKNCA.options", {
  # Missing/incorrect option names give an error indicating all the
  # options that are missing.
  expect_error(PKNCA.options("foo"),
               regexp="PKNCA.options does not have value\\(s\\) for foo.")
  expect_error(PKNCA.options("foo", "bar"),
               regexp="PKNCA.options does not have value\\(s\\) for foo, bar.")
  # A mix of mixxing and extant options only give the missing ones
  expect_error(PKNCA.options("foo", "bar", "tau.choices"),
               regexp="PKNCA.options does not have value\\(s\\) for foo, bar.")

  # Single extant options give their default value
  expect_equal(PKNCA.options("min.hl.points"), 3)

  # Multiple extant options give a list of their default values
  expect_equal(PKNCA.options("min.hl.points", "min.hl.r.squared"),
               list(min.hl.points=3,
                    min.hl.r.squared=0.9))
  # The returned options are in the order they were requested
  expect_equal(PKNCA.options("min.hl.points", "min.hl.r.squared"),
               list(min.hl.points=3,
                    min.hl.r.squared=0.9))

  # Asking for an option using the name argument works the same as
  # asking for one with a string.
  expect_equal(PKNCA.options(name="single.dose.aucs"),
               PKNCA.options("single.dose.aucs"))
  # You can request more than one option by using string inputs
  # combined with a single "name" argument.
  expect_equal(PKNCA.options("first.tmax", name="single.dose.aucs"),
               PKNCA.options("first.tmax", name="single.dose.aucs"))
  # You cannot both set an option and give it with a name.
  expect_error(PKNCA.options(foo="var", name="foo", value="bar"),
               regexp="Cannot give an option name both with the name argument and as a named argument.")
  # You cannot both set an option (with a value) and request an
  # option
  expect_error(PKNCA.options("first.tmax", name="min.span.ratio", value=2),
               regexp="Invalid setting for PKNCA")
  # You cannot give a value without a name.
  expect_error(PKNCA.options(value=5),
               regexp="Cannot have a value without a name")

  expect_error(PKNCA.options("adj.r.squared.factor", default=TRUE, check=TRUE),
               regexp="Cannot request both default and check")

  expect_error(PKNCA.options(adj.r.squared.factor=0.1, default=TRUE, check=TRUE),
               regexp="Cannot request both default and check")

  expect_error(PKNCA.options(adj.r.squared.factor=0.1, max.aucinf.pext=15, check=TRUE),
               regexp="Must give exactly one option to check")

  # Confirm that the default state is as expected (setting it first
  # in case the tests are run in a non-default state)
  PKNCA.options(default=TRUE)
  expect_equal(
    PKNCA.options(),
    list(
      adj.r.squared.factor = 0.0001,
      r.squared.factor = NA_real_,
      max.missing = 0.5,
      auc.method = "lin up/log down",
      conc.na = "drop",
      conc.blq = list(
        first = "keep",
        middle = "drop",
        last = "keep"
      ),
      debug = NULL,
      first.tmax = TRUE,
      first.tmin = TRUE,
      allow.tmax.in.half.life = FALSE,
      keep_interval_cols = NULL,
      min.hl.points = 3,
      max.hl.points = Inf,
      min.hl.start.time = 0,
      min.span.ratio = 2,
      max.aucinf.pext = 20,
      min.hl.r.squared = 0.9,
      progress = TRUE,
      tau.choices = NA,
      auto.interval.method = "builder",
      auto.interval.tolerance = 0.05,
      single.dose.aucs = check.interval.specification(
        data.frame(
          start = 0,
          end = c(24, Inf),
          auclast = c(TRUE, FALSE),
          aucinf.obs = c(FALSE, TRUE),
          half.life = c(FALSE, TRUE),
          tmax = c(FALSE, TRUE),
          cmax = c(FALSE, TRUE)
        )
      ),
      allow_partial_missing_units = FALSE,
      auto_convert_units = TRUE,
      hl_method = "log-linear",
      sparse_lambda_z_se = "delta",
      adj.tobit.residual.factor = 0,
      tobit_n_points_penalty = 0,
      tobit_optim_control = list()
    )
  )

  # Check all the checks on options

  # adj.r.squared.factor
  expect_error(PKNCA.options(adj.r.squared.factor=c(0.1, 0.9), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(adj.r.squared.factor=1, check=TRUE),
               regexp="adj.r.squared.factor must be between 0 and 1, exclusive")
  expect_error(PKNCA.options(adj.r.squared.factor=0, check=TRUE),
               regexp="adj.r.squared.factor must be between 0 and 1, exclusive")
  expect_error(PKNCA.options(adj.r.squared.factor="A", check=TRUE),
               regexp="Must be of type 'number'")
  expect_warning(v1 <- PKNCA.options(adj.r.squared.factor=0.9, check=TRUE))
  expect_equal(v1, 0.9)
  expect_warning(PKNCA.options(adj.r.squared.factor=0.9, check=TRUE),
                 regexp="adj.r.squared.factor is usually <0.01")
  expect_equal(PKNCA.options(adj.r.squared.factor=NA, check=TRUE), NA_real_)

  # r.squared.factor
  expect_error(PKNCA.options(r.squared.factor=c(0.1, 0.9), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(r.squared.factor=1, check=TRUE),
               regexp="r.squared.factor must be between 0 and 1, exclusive",
               class="pknca_error_r.squared.factor_out_of_bounds")
  expect_error(PKNCA.options(r.squared.factor=0, check=TRUE),
               regexp="r.squared.factor must be between 0 and 1, exclusive",
               class="pknca_error_r.squared.factor_out_of_bounds")
  expect_error(PKNCA.options(r.squared.factor="A", check=TRUE),
               regexp="Must be of type 'number'")
  expect_warning(v_r2 <- PKNCA.options(r.squared.factor=0.9, check=TRUE),
                 regexp="r.squared.factor is usually <0.01",
                 class="pknca_warning_r2_factor_large")
  expect_equal(v_r2, 0.9)
  expect_equal(PKNCA.options(r.squared.factor=NA, check=TRUE), NA_real_)

  # max.missing
  expect_error(PKNCA.options(max.missing=c(1, 2), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(max.missing="A", check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(max.missing=-1, check=TRUE),
               regexp="max.missing must be between 0 and 1")
  expect_error(PKNCA.options(max.missing=1, check=TRUE),
               regexp="max.missing must be between 0 and 1")
  expect_equal(PKNCA.options(max.missing=0, check=TRUE),
               0)
  expect_equal(PKNCA.options(max.missing=0.2, check=TRUE),
               0.2)
  expect_warning(PKNCA.options(max.missing=0.6, check=TRUE),
                 regexp="max.missing is usually <= 0.5")

  # auc.method
  # All possible methods
  expect_equal(PKNCA.options(auc.method="linear", check=TRUE),
               "linear",
               info="auc.method selection works for linear")
  expect_equal(PKNCA.options(auc.method="lin up/log down", check=TRUE),
               "lin up/log down",
               info="auc.method selection works for lin up/log down")
  expect_error(PKNCA.options(auc.method="foo", check=TRUE),
               regexp="should be one of",
               info="auc.method is a valid method")

  # conc.na
  expect_equal(PKNCA.options(conc.na="drop", check=TRUE),
               "drop")
  expect_warning(v1 <- PKNCA.options(conc.na=factor("drop"), check=TRUE),
                 regexp="conc.na may not be a factor; attempting conversion")
  expect_equal(v1, "drop")
  expect_warning(PKNCA.options(conc.na=factor("drop"), check=TRUE),
                 regexp="conc.na may not be a factor; attempting conversion")
  expect_equal(PKNCA.options(conc.na=1, check=TRUE),
               1)
  expect_warning(v1 <- PKNCA.options(conc.na=-1, check=TRUE),
                 regexp="conc.na is usually not < 0")
  expect_equal(v1, -1)
  expect_warning(PKNCA.options(conc.na=-1, check=TRUE),
                 regexp="conc.na is usually not < 0")
  expect_error(PKNCA.options(conc.na=Inf, check=TRUE),
               regexp="When a number, conc.na must be finite")
  expect_error(PKNCA.options(conc.na="foo", check=TRUE),
               regexp="conc.na must either be a finite number or the text 'drop'")

  # conc.blq
  # Confirm all types of single-style inputs
  expect_equal(PKNCA.options(conc.blq="drop", check=TRUE),
               "drop")
  expect_equal(PKNCA.options(conc.blq="keep", check=TRUE),
               "keep")
  expect_equal(PKNCA.options(conc.blq=0, check=TRUE),
               0)
  expect_equal(PKNCA.options(conc.blq=1, check=TRUE),
               1)
  expect_warning(v1 <- PKNCA.options(conc.blq=factor("drop"), check=TRUE),
                 "conc.blq may not be a factor; attempting conversion")
  expect_equal(v1, "drop")
  expect_error(PKNCA.options(conc.blq="foo", check=TRUE),
               regexp="conc.blq must either be a finite number or the text 'drop' or 'keep'")
  expect_error(PKNCA.options(conc.blq=c(1, 2), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(conc.blq=NA, check=TRUE),
               regexp="May not be NA")

  # Confirm that list-style input also works
  expect_equal(PKNCA.options(conc.blq=list(first="drop", middle=5, last="keep"),
                             check=TRUE),
               list(first="drop", middle=5, last="keep"))
  expect_error(PKNCA.options(conc.blq=list(first="drop", middle=5, last="keep",
                                           foo=5),
                             check=TRUE),
               regexp="When given as a list, conc.blq must only have elements named 'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'.")
  expect_error(PKNCA.options(conc.blq=list(first="drop", middle=5),
                             check=TRUE),
               regexp="When given as a list, conc.blq must include all elements named 'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'.")

  # Confirm that before.tmax and after.tmax must be specified together
  expect_error(PKNCA.options(conc.blq=list(after.tmax="drop"), check=TRUE),
               regexp="When given as a list, conc.blq must include all elements named 'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'.")

  # Confirm that before.tmax and after.tmax work correctly
  expect_equal(PKNCA.options(conc.blq=list(before.tmax="drop", after.tmax="keep"),
                             check=TRUE),
               list(before.tmax="drop", after.tmax="keep"))

  # Confirm that first/middle/last and before.tmax/after.tmax cannot be mixed and need to be complete
  names_tmax <- c("before.tmax", "after.tmax")
  names_tlast <- c("first", "middle", "last")
  all_combinations <- unlist(lapply(seq_along(c(names_tlast, names_tmax)), function(x) combn(c(names_tlast, names_tmax), x, simplify = FALSE)), recursive = FALSE)
  for (i in seq_along(all_combinations)) {
    conc.blq.i <- as.list(setNames(rep(0, length(all_combinations[[i]])), all_combinations[[i]]))
    are.names.mixed <- any(names_tmax %in% all_combinations[[i]]) && any(names_tlast %in% all_combinations[[i]])
    are.names.incomplete_tmax <- any(names_tmax %in% all_combinations[[i]]) && !all(names_tmax %in% all_combinations[[i]])
    are.names.incomplete_tlast <- any(names_tlast %in% all_combinations[[i]]) && !all(names_tlast %in% all_combinations[[i]])

    if (are.names.mixed) {
      # Lists with mixed names for both BLQ strategies should provide an error
      expect_error(PKNCA.options(conc.blq=conc.blq.i, check=TRUE),
                   regexp="When given as a list, prevent mixing arguments of different BLQ strategies\\.")
    } else if (are.names.incomplete_tmax || are.names.incomplete_tlast) {
      # Lists with missing names for either BLQ strategy should provide an error
      expect_error(PKNCA.options(conc.blq=conc.blq.i, check=TRUE),
                   regexp="When given as a list, conc.blq must include all elements named 'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'.")
    }
  }

  # first.tmax
  expect_equal(PKNCA.options(first.tmax=FALSE, check=TRUE),
               FALSE)
  expect_error(PKNCA.options(first.tmax=c(FALSE, TRUE), check=TRUE),
               regexp="Must have length 1")

  # Conversion works
  expect_warning(v1 <- PKNCA.options(first.tmax="T", check=TRUE),
                 regexp="Converting first.tmax to a logical value: TRUE")
  expect_equal(v1, TRUE)
  expect_warning(v1 <- PKNCA.options(first.tmax=1, check=TRUE),
                 regexp="Converting first.tmax to a logical value: TRUE")
  expect_equal(v1, TRUE)
  expect_error(PKNCA.options(first.tmax=NA, check=TRUE),
               regexp="May not be NA")
  expect_error(PKNCA.options(first.tmax="x", check=TRUE),
               regexp="Could not convert first.tmax to a logical value")

  # sparse_lambda_z_se
  expect_equal(PKNCA.options(sparse_lambda_z_se="delta", check=TRUE), "delta")
  expect_equal(PKNCA.options(sparse_lambda_z_se="none", check=TRUE), "none")
  expect_error(PKNCA.options(sparse_lambda_z_se="bootstrap", check=TRUE),
               regexp="'arg' should be one of")
  expect_error(PKNCA.options(sparse_lambda_z_se=c("none", "delta"), check=TRUE),
               regexp="Must have length 1")

  # min.hl.points
  expect_equal(PKNCA.options(min.hl.points=3, check=TRUE), 3)
  expect_error(PKNCA.options(min.hl.points=c(3, 4), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(min.hl.points=factor(3), check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(min.hl.points="a", check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(min.hl.points=1.5, check=TRUE),
               regexp="Element 1 is not >= 2")
  expect_warning(v1 <- PKNCA.options(min.hl.points=2.5, check=TRUE),
                 regexp="Non-integer given for min.hl.points; rounding to nearest integer")
  # Note that R uses the engineer's rule of rounding
  expect_equal(v1, 2)

  # max.hl.points
  expect_equal(PKNCA.options(max.hl.points=Inf, check=TRUE), Inf)
  expect_equal(PKNCA.options(max.hl.points=6, check=TRUE), 6)
  expect_error(PKNCA.options(max.hl.points=2, check=TRUE),
               regexp="Element 1 is not >= 3")
  expect_error(PKNCA.options(max.hl.points=NA_real_, check=TRUE),
               regexp="May not be NA")
  expect_error(PKNCA.options(max.hl.points=c(4, 5), check=TRUE),
               regexp="Must have length 1")
  expect_warning(v1 <- PKNCA.options(max.hl.points=5.4, check=TRUE),
                 class="pknca_warning_max_hl_points_noninteger")
  expect_equal(v1, 5)

  # min.hl.start.time
  expect_equal(PKNCA.options(min.hl.start.time=0, check=TRUE), 0)
  expect_equal(PKNCA.options(min.hl.start.time=12.5, check=TRUE), 12.5)
  expect_error(PKNCA.options(min.hl.start.time=-1, check=TRUE),
               regexp="Element 1 is not >= 0")
  expect_error(PKNCA.options(min.hl.start.time=Inf, check=TRUE),
               regexp="Must be finite")
  expect_error(PKNCA.options(min.hl.start.time=NA_real_, check=TRUE),
               regexp="May not be NA")
  expect_error(PKNCA.options(min.hl.start.time=c(1, 2), check=TRUE),
               regexp="Must have length 1")

  # min.span.ratio
  expect_equal(PKNCA.options(min.span.ratio=2, check=TRUE), 2)
  expect_error(PKNCA.options(min.span.ratio=0, check=TRUE),
               regexp="min.span.ratio must be > 0")
  expect_error(PKNCA.options(min.span.ratio=c(2, 1), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(min.span.ratio=factor(1), check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(min.span.ratio="a", check=TRUE),
               regexp="Must be of type 'number'")
  expect_warning(PKNCA.options(min.span.ratio=1, check=TRUE),
                 regexp="min.span.ratio is usually >= 2")

  # max.aucinf.pext
  expect_equal(PKNCA.options(max.aucinf.pext=20, check=TRUE),
               20)
  expect_error(PKNCA.options(max.aucinf.pext=0, check=TRUE),
               regexp="max.aucinf.pext must be > 0")
  expect_error(PKNCA.options(max.aucinf.pext=c(2, 1), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(max.aucinf.pext=factor(1), check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(max.aucinf.pext="a", check=TRUE),
               regexp="Must be of type 'number'")
  expect_warning(PKNCA.options(max.aucinf.pext=25.1, check=TRUE),
                 regexp="max.aucinf.pext is usually <=25")
  expect_warning(PKNCA.options(max.aucinf.pext=0.1, check=TRUE),
                 regexp="max.aucinf.pext is on the percent not ratio scale, value given is <1%")

  # min.hl.r.squared
  expect_equal(PKNCA.options(min.hl.r.squared=0.9, check=TRUE),
               0.9)
  expect_error(PKNCA.options(min.hl.r.squared=0, check=TRUE),
               regexp="min.hl.r.squared must be between 0 and 1, exclusive")
  expect_error(PKNCA.options(min.hl.r.squared=c(2, 1), check=TRUE),
               regexp="Must have length 1")
  expect_error(PKNCA.options(min.hl.r.squared=factor(1), check=TRUE),
               regexp="Must be of type 'number'")
  expect_error(PKNCA.options(min.hl.r.squared="a", check=TRUE),
               regexp="Must be of type 'number'")
  expect_warning(PKNCA.options(min.hl.r.squared=0.89, check=TRUE),
                 regexp="min.hl.r.squared is usually >= 0.9")

  # tau.choices
  expect_equal(PKNCA.options(tau.choices=NA, check=TRUE),
               NA)
  expect_equal(PKNCA.options(tau.choices=c(1, 2), check=TRUE),
               c(1, 2))
  expect_error(PKNCA.options(tau.choices=c(NA, 1), check=TRUE),
               regexp="tau.choices may not include NA and be a vector")
  expect_error(PKNCA.options(tau.choices="x", check=TRUE),
               regexp="Must be of type 'numeric'")

  # Reset all options to their default to ensure that any subsequent
  # tests work correctly.
  PKNCA.options(default=TRUE)
})

test_that("PKNCA.choose.option", {
  current.options <- PKNCA.options()
  # If nothing is given for the non-default options, the default
  # option is returned.
  expect_equal(PKNCA.choose.option("conc.na"),
               current.options[["conc.na"]])
  # If an invalid option is requested, it gives an error
  expect_error(PKNCA.choose.option("foo"),
               regexp="PKNCA.options does not have value\\(s\\) for foo.")
  # It gives an error even if there is a value in the option list.
  # Note that the error is different because it checks the passed-in
  # options while it just extracts the default options.
  expect_error(PKNCA.choose.option("foo", options=list(foo="bar")),
               regexp="Invalid setting for PKNCA: foo")
  # When given in the options list, it will choose that instead of
  # the default value.
  expect_equal(PKNCA.choose.option("max.aucinf.pext",
                                   options=list(max.aucinf.pext=10)),
               10)
  # When multiple values are given in the options, it chooses the
  # right one and ignores all the others (so invalid options can be
  # listed as long as they are not used).
  expect_equal(PKNCA.choose.option("max.aucinf.pext",
                                   options=list(
                                     foo="bar",
                                     max.aucinf.pext=10)),
               10)

  # Manage NULL and the "value" argument
  expect_equal(PKNCA.choose.option("single.dose.aucs"),
               PKNCA.options(name="single.dose.aucs"),
               info="PKNCA.choose.option gives the default option when nothing else is given")
  expect_equal(PKNCA.choose.option("single.dose.aucs",
                                   options=list(single.dose.aucs=data.frame(start=0, end=1, cmax=TRUE))),
               check.interval.specification(data.frame(start=0, end=1, cmax=TRUE)),
               info="PKNCA.choose.option gives the default option when nothing else is given")
  expect_equal(PKNCA.choose.option("single.dose.aucs",
                                   value=data.frame(start=0, end=1, cmax=TRUE, tmax=TRUE),
                                   options=list(single.dose.aucs=data.frame(start=0, end=1, cmax=TRUE))),
               check.interval.specification(data.frame(start=0, end=1, cmax=TRUE, tmax=TRUE)),
               info="PKNCA.choose.option gives the default option when nothing else is given")
  expect_equal(PKNCA.choose.option("single.dose.aucs",
                                   value=NULL,
                                   options=list(single.dose.aucs=data.frame(start=0, end=1, cmax=TRUE))),
               check.interval.specification(data.frame(start=0, end=1, cmax=TRUE)),
               info="PKNCA.choose.option gives the default option when nothing else is given")
})

test_that("PKNCA.set.summary input checking", {
  # Get the current state to reset it at the end
  initial.summary.set <- PKNCA.set.summary()
  expect_warning(
    PKNCA.set.summary(reset=TRUE),
    class = "pknca_warning_summary_reset"
  )
  # Confirm that reset actually resets the summary settings
  expect_equal(PKNCA.set.summary(), list())

  # name must already be defined
  expect_error(PKNCA.set.summary("blah"),
               regexp="You must first define the parameter name with add.interval.col")
  # point must be a function
  expect_error(PKNCA.set.summary("auclast", description="A", point="a"),
               regexp="Must be a function")
  # description is required and must be a scalar character string
  expect_error(
    PKNCA.set.summary("auclast", description=1),
    regexp="Must be of type 'string'",
    fixed=TRUE
  )
  expect_error(
    PKNCA.set.summary("auclast", description=c("A", "B")),
    regexp="Must have length 1",
    fixed=TRUE
  )
  expect_error(PKNCA.set.summary("auclast", description=1))
  # spread must be a function
  expect_error(PKNCA.set.summary("auclast", description="A", point=mean, spread="a"),
               regexp="Must be a function")

  # Rounding must either be a function or a list
  expect_error(PKNCA.set.summary("auclast", description="A", point=mean, spread=sd,
                                 rounding="a"),
               regexp="rounding must be either a list or a function")
  expect_error(PKNCA.set.summary("auclast", description="A", point=mean, spread=sd,
                                 rounding=list(foo=3, bar=4)),
               regexp="Must have length 1")
  expect_error(PKNCA.set.summary("auclast", description="A", point=mean, spread=sd,
                                 rounding=list(foo=3)),
               regexp="When a list, rounding must have a name of either 'signif' or 'round'")
  # An initial setting works
  expect_equal(
    PKNCA.set.summary(
      "auclast", description="A", point=mean, spread=sd,
      rounding=round),
    list(auclast=
           list(
             description = "A",
             point=mean,
             spread=sd,
             rounding=round
           )
    )
  )
  # Changing a setting works
  expect_equal(PKNCA.set.summary("auclast", description="A", point=mean, spread=sd,
                                 rounding=list(round=2)),
               list(auclast=list(description="A", point=mean, spread=sd,
                                 rounding=list(round=2))))
  # Changing a vector of settings works
  expect_warning(
    PKNCA.set.summary(reset=TRUE),
    class = "pknca_warning_summary_reset"
  )
  expect_equal(
    PKNCA.set.summary(
      name=c("cmax", "auclast"),
      description="A",
      point=mean, spread=sd,
      rounding=list(round=2)
    ),
    list(cmax=
           list(
             description="A",
             point=mean, spread=sd,
             rounding=list(round=2)
           ),
         auclast=
           list(
             description="A",
             point=mean, spread=sd,
             rounding=list(round=2)
           )
    )
  )

  # Reset all the values to the defaults
  expect_warning(
    PKNCA.set.summary(reset=TRUE),
    class = "pknca_warning_summary_reset"
  )
  for (n in names(initial.summary.set)) {
    tmp <- initial.summary.set[[n]]
    tmp$name <- n
    do.call(PKNCA.set.summary, tmp)
  }
})

test_that("PKNCA.set.summary exists for all parameters", {
  missing_summaries <-
    setdiff(setdiff(names(get.interval.cols()),
                    names(PKNCA.set.summary())),
            c("start", "end"))
  expect_true(length(missing_summaries) == 0,
              info="All parameters have summary functions")
})

test_that("PKNCA.options.describe", {
  expect_equal(PKNCA:::PKNCA.options.describe("adj.r.squared.factor"),
               PKNCA:::.PKNCA.option.check[["adj.r.squared.factor"]](description=TRUE),
               info="Option descriptions are provided accurately.")
})

test_that("PKNCA.options fails when setting defaults and another option simultaneously", {
  expect_error(
    PKNCA.options(default=TRUE, tau.choices=24),
    regexp="Cannot set default and set new options at the same time.",
    fixed=TRUE
  )
})


test_that("adj.r.squared.factor description matches the selection rule in the code (#582)", {
  desc <- PKNCA.options.describe("adj.r.squared.factor")
  expect_match(desc, "within adj.r.squared.factor of the best", fixed = TRUE)
  expect_match(desc, "regression using the most data points is selected", fixed = TRUE)
})

test_that("r.squared.factor is described as the unadjusted counterpart (#337)", {
  desc <- PKNCA.options.describe("r.squared.factor")
  expect_match(desc, "with an r^2 within r.squared.factor of the best r^2", fixed = TRUE)
  expect_match(desc, "regression using the most data points is selected", fixed = TRUE)
  expect_match(desc, "takes the other out of use", fixed = TRUE)
})

test_that("setting one r-squared factor takes the other out of use (#337)", {
  initial_options <- PKNCA.options()
  on.exit(assign("options", initial_options, envir = PKNCA:::.PKNCAEnv))

  PKNCA.options(r.squared.factor = 0.0002)
  expect_equal(PKNCA.options("adj.r.squared.factor"), NA_real_)
  expect_equal(PKNCA.options("r.squared.factor"), 0.0002)

  PKNCA.options(adj.r.squared.factor = 0.0003)
  expect_equal(PKNCA.options("adj.r.squared.factor"), 0.0003)
  expect_equal(PKNCA.options("r.squared.factor"), NA_real_)

  # Taking one out of use hands the selection to the other, which picks up the
  # standard tolerance when it does not have one
  PKNCA.options(adj.r.squared.factor = NA)
  expect_equal(PKNCA.options("adj.r.squared.factor"), NA_real_)
  expect_equal(PKNCA.options("r.squared.factor"), 0.0001)

  PKNCA.options(r.squared.factor = NA)
  expect_equal(PKNCA.options("adj.r.squared.factor"), 0.0001)
  expect_equal(PKNCA.options("r.squared.factor"), NA_real_)

  # Setting both in one call is a last-one-wins pair, never a conflict
  PKNCA.options(adj.r.squared.factor = 0.0005, r.squared.factor = 0.0006)
  expect_equal(PKNCA.options("adj.r.squared.factor"), NA_real_)
  expect_equal(PKNCA.options("r.squared.factor"), 0.0006)

  # Checking a value does not set anything, so the pair is untouched
  expect_equal(PKNCA.options(adj.r.squared.factor = 0.0007, check = TRUE), 0.0007)
  expect_equal(PKNCA.options("r.squared.factor"), 0.0006)
})

test_that("apply_r_squared_factor_options() preserves option order and handles degenerate inputs", {
  base_default <- list(adj.r.squared.factor = 0.0001, r.squared.factor = NA_real_)

  # Empty / NULL / unrelated options return base unchanged
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(list(), base = base_default),
    base_default
  )
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(NULL, base = base_default),
    base_default
  )
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(list(min.hl.points = 4), base = base_default),
    base_default
  )

  # Both orders: later one wins
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(
      list(r.squared.factor = 0.0001, adj.r.squared.factor = 0.0002),
      base = base_default
    ),
    list(adj.r.squared.factor = 0.0002, r.squared.factor = NA_real_)
  )
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(
      list(adj.r.squared.factor = 0.0002, r.squared.factor = 0.0001),
      base = base_default
    ),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.0001)
  )

  # NA hands selection to the other factor, coercing logical NA to NA_real_
  expect_equal(
    PKNCA:::apply_r_squared_factor_options(
      list(adj.r.squared.factor = NA),
      base = base_default,
      check = FALSE
    ),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.0001)
  )
})

test_that("PKNCA_options_defaults reads defaults without changing the current options", {
  withr::defer(PKNCA.options(default = TRUE))
  PKNCA.options(default = TRUE)
  all_defaults <- PKNCA.options()
  PKNCA.options(min.span.ratio = 3, auc.method = "linear")
  expect_equal(PKNCA_options_defaults(), all_defaults)
  expect_equal(PKNCA_options_defaults("min.span.ratio"), all_defaults$min.span.ratio)
  expect_equal(
    PKNCA_options_defaults(c("min.span.ratio", "auc.method")),
    all_defaults[c("min.span.ratio", "auc.method")]
  )
  # The current options are unchanged
  expect_equal(PKNCA.options("min.span.ratio"), 3)
  expect_equal(PKNCA.options("auc.method"), "linear")
  expect_error(
    PKNCA_options_defaults(c("min.span.ratio", "not_an_option")),
    regexp = "not_an_option",
    class = "pknca_error_unknown_options"
  )
  expect_error(PKNCA_options_defaults(NA_character_), regexp = "missing")
  expect_error(PKNCA_options_defaults(character()), regexp = "length >= 1")
})

test_that("PKNCA.options() refuses default and check that are not one TRUE or FALSE", {
  expect_error(PKNCA.options(default = c(TRUE, FALSE)), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(default = NA), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(check = logical(0)), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(check = "yes"), class = "pknca_error_options_flag_invalid")
})

test_that("PKNCA.options() names the flag it refuses and keeps a number as before", {
  expect_error(
    PKNCA.options(default = NA),
    class = "pknca_error_options_flag_invalid",
    regexp = "Assertion on 'default' failed: Must be TRUE or FALSE (one logical value or number, not NA).",
    fixed = TRUE
  )
  # A number is a flag, as before
  expect_equal(PKNCA.options(default = 1), PKNCA.options(default = TRUE))
  expect_equal(PKNCA.options(check = 0), PKNCA.options())
  # Anything that works as a condition, as before
  expect_equal(PKNCA.options(default = as.Date("2020-01-01")), PKNCA.options(default = TRUE))
})

test_that("apply_r_squared_factor_options() without checking stores any missing value as NA_real_", {
  expect_identical(
    apply_r_squared_factor_options(
      options = list(adj.r.squared.factor = NA_integer_),
      base = list(adj.r.squared.factor = 0.0001, r.squared.factor = NA_real_),
      check = FALSE
    ),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.0001)
  )
})

test_that("tobit_n_points_penalty option validates non-negative values and describes the adj.tobit.residual criterion", {
  expect_equal(PKNCA.options(tobit_n_points_penalty = 0, check = TRUE), 0)
  expect_equal(PKNCA.options(tobit_n_points_penalty = 0.5, check = TRUE), 0.5)
  expect_error(
    PKNCA.options(tobit_n_points_penalty = -0.1, check = TRUE),
    regexp = "tobit_n_points_penalty"
  )
  desc <- PKNCA.options.describe("tobit_n_points_penalty")
  expect_match(desc, "adj.tobit.residual", fixed = TRUE)
  expect_match(desc, "-tobit_n_points_penalty", fixed = TRUE)
  expect_match(desc, "favor larger windows", fixed = TRUE)
})

test_that("adj.tobit.residual.factor option validates non-negative finite numbers", {
  withr::defer(PKNCA.options(default = TRUE))

  expect_identical(PKNCA_options_defaults("adj.tobit.residual.factor"), 0)
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = NA, check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = NA_real_, check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_equal(PKNCA.options(adj.tobit.residual.factor = 0, check = TRUE), 0)
  expect_equal(PKNCA.options(adj.tobit.residual.factor = 0.05, check = TRUE), 0.05)

  expect_error(
    PKNCA.options(adj.tobit.residual.factor = -0.01, check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = Inf, check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = "0.01", check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = c(0.01, 0.02), check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = numeric(0), check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )
  expect_error(
    PKNCA.options(adj.tobit.residual.factor = NULL, check = TRUE),
    regexp = "adj.tobit.residual.factor"
  )

  PKNCA.options(adj.tobit.residual.factor = 0.1)
  expect_equal(PKNCA.options("adj.tobit.residual.factor"), 0.1)
  PKNCA.options(adj.tobit.residual.factor = 0)
  expect_identical(PKNCA.options("adj.tobit.residual.factor"), 0)

  desc <- PKNCA.options.describe("adj.tobit.residual.factor")
  expect_match(desc, "adj.tobit.residual.factor", fixed = TRUE)
  expect_match(desc, "lambda.z > 0", fixed = TRUE)
  expect_match(desc, "The default, 0, selects only windows matching the exact minimum", fixed = TRUE)
})
