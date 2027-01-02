test_that("PKNCA.options", {
  local_pknca_options()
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
  expect_equal(
    PKNCA.options("min.hl.r.squared", "min.hl.points"),
    list(min.hl.r.squared = 0.9, min.hl.points = 3)
  )

  # Asking for an option using the name argument works the same as
  # asking for one with a string.
  expect_equal(PKNCA.options(name="single.dose.aucs"),
               PKNCA.options("single.dose.aucs"))
  # You can request more than one option by using string inputs
  # combined with a single "name" argument.
  expect_equal(
    PKNCA.options("first.tmax", name = "single.dose.aucs"),
    list(
      first.tmax = TRUE,
      single.dose.aucs = PKNCA_options_defaults("single.dose.aucs")
    )
  )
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
      debug = FALSE,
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
  local_interval_cols()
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

  # Reset clears all summary settings with a warning (local_interval_cols()
  # restores the original summary registry on exit)
  expect_warning(
    PKNCA.set.summary(reset=TRUE),
    class = "pknca_warning_summary_reset"
  )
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
  local_pknca_options()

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
  local_pknca_options(.default = TRUE)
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
  expect_error(
    PKNCA_options_defaults(NA_character_),
    regexp = "missing",
    class = "pknca_error_unknown_options"
  )
  expect_error(
    PKNCA_options_defaults(character()),
    regexp = "length >= 1",
    class = "pknca_error_unknown_options"
  )
  expect_error(
    PKNCA_options_defaults(123),
    class = "pknca_error_unknown_options"
  )
})

test_that("PKNCA.options() refuses default and check that are not one TRUE or FALSE", {
  expect_error(PKNCA.options(default = c(TRUE, FALSE)), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(default = NA), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(check = logical(0)), class = "pknca_error_options_flag_invalid")
  expect_error(PKNCA.options(check = "yes"), class = "pknca_error_options_flag_invalid")
})

test_that("PKNCA.options() names the flag it refuses and keeps a number as before", {
  local_pknca_options()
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
  local_pknca_options()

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

pknca_test_debug_boom <- function(conc, time) {
  rlang::abort("boom", class = "pknca_test_debug_boom")
}

test_that("debug option validates as a flag and controls error wrapping in pk.nca()", {
  local_pknca_options(.default = TRUE)

  expect_identical(PKNCA.options("debug"), FALSE)
  expect_identical(PKNCA.options(debug = FALSE, check = TRUE), FALSE)
  expect_identical(PKNCA.options(debug = TRUE, check = TRUE), TRUE)

  PKNCA.options(debug = TRUE)
  expect_identical(PKNCA.options("debug"), TRUE)

  for (bad in list(NULL, "yes", c(TRUE, FALSE), NA, 1, logical(0))) {
    expect_error(
      PKNCA.options(debug = bad),
      class = "pknca_error_invalid_option_debug"
    )
  }
  # Failed assignments do not delete or overwrite the stored debug option
  expect_identical(PKNCA.options("debug"), TRUE)

  local_interval_cols()
  local_global_fun("pknca_test_debug_boom", pknca_test_debug_boom)
  add.interval.col(
    "badpar_debug_test",
    FUN = "pknca_test_debug_boom",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "bad",
    desc = "Test parameter that always errors"
  )
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE, badpar_debug_test = TRUE)
  )

  PKNCA.options(debug = FALSE)
  expect_error(
    pk.nca(o_data),
    class = "pknca_error_interval_calculation"
  )

  PKNCA.options(debug = TRUE)
  err_raw <- expect_error(
    pk.nca(o_data),
    class = "pknca_test_debug_boom"
  )
  expect_false(inherits(err_raw$parent, "pknca_error_interval_calculation"))
})

test_that("NULL-valued options can be stored, queried, and round-tripped", {
  local_pknca_options(.default = TRUE)

  expect_null(PKNCA.options("keep_interval_cols"))
  PKNCA.options(keep_interval_cols = c("arm", "period"))
  expect_equal(PKNCA.options("keep_interval_cols"), c("arm", "period"))
  PKNCA.options(keep_interval_cols = NULL)
  expect_true("keep_interval_cols" %in% names(PKNCA.options()))
  expect_null(PKNCA.options("keep_interval_cols"))
  expect_null(PKNCA.options(name = "keep_interval_cols", value = NULL, check = TRUE))
  expect_null(
    PKNCA.choose.option(
      "keep_interval_cols",
      options = list(keep_interval_cols = NULL)
    )
  )
  expect_identical(
    PKNCA.options("keep_interval_cols", "auc.method"),
    list(keep_interval_cols = NULL, auc.method = "lin up/log down")
  )
  for (bad in list(123, NA_character_, "")) {
    expect_error(
      PKNCA.options(keep_interval_cols = bad, check = TRUE),
      class = "pknca_error_invalid_option_keep_interval_cols"
    )
  }

  # All defaults round-trip through do.call(PKNCA.options, PKNCA.options())
  defaults <- PKNCA.options()
  do.call(PKNCA.options, defaults)
  expect_identical(PKNCA.options(), defaults)
})

test_that("PKNCA.options() query forms handle value = NULL, vectors, and unknown names", {
  local_pknca_options(.default = TRUE)

  expect_identical(
    PKNCA.options(name = "auc.method", value = NULL),
    "lin up/log down"
  )
  PKNCA.options(keep_interval_cols = "arm")
  expect_identical(
    PKNCA.options(name = "keep_interval_cols", value = NULL),
    "arm"
  )

  expect_identical(
    PKNCA.options(c("min.hl.points", "auc.method")),
    list(min.hl.points = 3, auc.method = "lin up/log down")
  )
  expect_identical(
    PKNCA.options(name = c("min.hl.points", "auc.method")),
    list(min.hl.points = 3, auc.method = "lin up/log down")
  )
  expect_error(
    PKNCA.options(c("min.hl.points", "bad_opt_1", "bad_opt_2")),
    regexp = "bad_opt_1, bad_opt_2",
    class = "pknca_error_unknown_options"
  )
  for (bad_query in list(character(0), NA_character_, NULL, 123)) {
    expect_error(
      PKNCA.options(bad_query),
      class = "pknca_error_unknown_options"
    )
  }

  expect_error(
    PKNCA.options("auc.method", check = TRUE),
    class = "pknca_error_invalid_option_check"
  )
  expect_error(
    PKNCA.options(name = "auc.method", check = TRUE),
    class = "pknca_error_invalid_option_check"
  )
  expect_error(
    PKNCA.options(name = c("min.hl.points", "auc.method"), value = 4),
    class = "pknca_error_invalid_option_set"
  )
  expect_error(
    PKNCA.options(name = c("min.hl.points", "auc.method"), value = 4, check = TRUE),
    regexp = "Assertion on 'name' failed",
    class = "pknca_error_invalid_option_check"
  )
  expect_error(
    PKNCA.options(name = 1, value = 4, check = TRUE),
    regexp = "Assertion on 'name' failed",
    class = "pknca_error_invalid_option_check"
  )
  expect_error(
    PKNCA.options(name = NA_character_, value = NULL, check = TRUE),
    regexp = "Assertion on 'name' failed",
    class = "pknca_error_invalid_option_check"
  )

  expect_error(
    PKNCA.options.describe("nonexistent"),
    regexp = "nonexistent",
    class = "pknca_error_unknown_options"
  )
  for (bad_name in list(NA_character_, character(0), c("auc.method", "debug"), 1)) {
    expect_error(
      PKNCA.options.describe(bad_name),
      class = "pknca_error_unknown_options"
    )
  }
})

test_that("option validators reject degenerate and out-of-range inputs with classed errors", {
  local_pknca_options(.default = TRUE)

  # conc.na
  for (bad in list(c("drop", "keep"), c(0, 1), NULL, numeric(0), NA, Inf, "foo", list(1))) {
    expect_error(
      PKNCA.options(conc.na = bad, check = TRUE),
      class = "pknca_error_invalid_option_conc_na"
    )
  }
  expect_error(
    PKNCA.options(name = "conc.na", value = NULL, check = TRUE),
    class = "pknca_error_invalid_option_conc_na"
  )

  # min.hl.points
  for (bad in list(Inf, -Inf, NA_real_, NULL, numeric(0))) {
    expect_error(
      PKNCA.options(min.hl.points = bad, check = TRUE),
      class = "pknca_error_invalid_option_min_hl_points"
    )
  }

  # min.span.ratio
  for (bad in list(Inf, 0, -1, NA_real_, NULL, numeric(0))) {
    expect_error(
      PKNCA.options(min.span.ratio = bad, check = TRUE),
      class = "pknca_error_invalid_option_min_span_ratio"
    )
  }

  # max.aucinf.pext in (0, 100]
  expect_warning(
    expect_identical(PKNCA.options(max.aucinf.pext = 100, check = TRUE), 100),
    class = "pknca_warning_max_aucinf_pext_large"
  )
  for (bad in list(Inf, 150, 100.01, 0, -5, NA_real_, NULL, numeric(0))) {
    expect_error(
      PKNCA.options(max.aucinf.pext = bad, check = TRUE),
      class = "pknca_error_invalid_option_max_aucinf_pext"
    )
  }

  # tobit_n_points_penalty
  for (bad in list(Inf, -0.1, NA_real_, NULL, numeric(0))) {
    expect_error(
      PKNCA.options(tobit_n_points_penalty = bad, check = TRUE),
      class = "pknca_error_invalid_option_tobit_n_points_penalty"
    )
  }

  # tau.choices
  expect_identical(PKNCA.options(tau.choices = NA, check = TRUE), NA)
  expect_identical(
    PKNCA.options(tau.choices = c(twice = 12, daily = 24), check = TRUE),
    c(twice = 12, daily = 24)
  )
  for (bad in list(numeric(0), c(-24, 0, Inf), c(-24, 0), 0, Inf, NA_real_, NULL, c(NA, 1))) {
    expect_error(
      PKNCA.options(tau.choices = bad, check = TRUE),
      class = "pknca_error_invalid_option_tau_choices"
    )
  }

  # progress
  expect_identical(PKNCA.options(progress = TRUE, check = TRUE), TRUE)
  expect_identical(PKNCA.options(progress = FALSE, check = TRUE), FALSE)
  expect_identical(PKNCA.options(progress = "Running NCA", check = TRUE), "Running NCA")
  expect_identical(
    PKNCA.options(progress = list(name = "Running NCA"), check = TRUE),
    list(name = "Running NCA")
  )
  expect_identical(PKNCA.options(progress = list(), check = TRUE), list())
  for (bad in list(123, c(TRUE, FALSE), NA, NA_character_, NULL, c("a", "b"), list(1), data.frame(a = 1), logical(0))) {
    expect_error(
      PKNCA.options(progress = bad, check = TRUE),
      class = "pknca_error_invalid_option_progress"
    )
  }

  # min.hl.points < max.hl.points at option-set time
  expect_error(
    PKNCA.options(min.hl.points = 5, max.hl.points = 4),
    class = "pknca_error_invalid_option_hl_points"
  )
  expect_error(
    PKNCA.options(min.hl.points = 3, max.hl.points = 3),
    class = "pknca_error_max_hl_points_not_above_min"
  )
  expect_identical(PKNCA.options("min.hl.points"), 3)
  expect_identical(PKNCA.options("max.hl.points"), Inf)

  PKNCA.options(max.hl.points = 4)
  expect_error(
    PKNCA.options(min.hl.points = 4),
    class = "pknca_error_invalid_option_hl_points"
  )
  expect_identical(PKNCA.options("min.hl.points"), 3)
  expect_identical(PKNCA.options("max.hl.points"), 4)

  # Raising or lowering both together in one call succeeds
  PKNCA.options(min.hl.points = 5, max.hl.points = 6)
  expect_identical(PKNCA.options("min.hl.points"), 5)
  expect_identical(PKNCA.options("max.hl.points"), 6)
  PKNCA.options(max.hl.points = 4, min.hl.points = 3)
  expect_identical(PKNCA.options("min.hl.points"), 3)
  expect_identical(PKNCA.options("max.hl.points"), 4)

  # Single-option check = TRUE stays independent of global state
  expect_identical(PKNCA.options(max.hl.points = 3, check = TRUE), 3)
})

test_that("PKNCA.set.summary() validates rounding list structure and digit values", {
  local_interval_cols()

  for (bad in list(
    list(3),
    list(signif = "bad"),
    list(round = 1:2),
    list(signif = 0),
    list(signif = -1),
    list(round = 1.5),
    list(round = NA_real_),
    list(round = Inf),
    list(signif = NULL),
    list()
  )) {
    expect_error(
      PKNCA.set.summary(
        name = "cmax",
        description = "x",
        point = business.mean,
        spread = business.sd,
        rounding = bad
      ),
      class = "pknca_error_invalid_option_rounding"
    )
  }

  res_round0 <- PKNCA.set.summary(
    name = "cmax",
    description = "x",
    point = business.mean,
    spread = business.sd,
    rounding = list(round = 0)
  )
  expect_identical(res_round0$cmax$rounding, list(round = 0))
  res_round_neg <- PKNCA.set.summary(
    name = "cmax",
    description = "x",
    point = business.mean,
    spread = business.sd,
    rounding = list(round = -1)
  )
  expect_identical(res_round_neg$cmax$rounding, list(round = -1))
})

pknca_test_invalid_option_value <- function(opt) {
  if (identical(opt, "single.dose.aucs")) {
    data.frame()
  } else if (opt %in% c("progress", "keep_interval_cols")) {
    123
  } else {
    "not_a_valid_option_value"
  }
}

test_that("auc.method rejects NULL and invalid inputs with classed errors", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  for (bad in list(NULL, NA_character_, character(0), "", 123, c("linear", "lin-log"), "foo")) {
    err_chk <- expect_error(
      PKNCA.options(auc.method = bad, check = TRUE),
      class = "pknca_error_invalid_option_auc_method"
    )
    expect_s3_class(err_chk, "pknca_error_invalid_option")
    err_set <- expect_error(
      PKNCA.options(auc.method = bad),
      class = "pknca_error_invalid_option_auc_method"
    )
    expect_s3_class(err_set, "pknca_error_invalid_option")
    err_dat <- expect_error(
      PKNCAdata(o_conc, o_dose, options = list(auc.method = bad)),
      class = "pknca_error_invalid_option_auc_method"
    )
    expect_s3_class(err_dat, "pknca_error_invalid_option")
  }
  expect_identical(PKNCA.options("auc.method"), "lin up/log down")
})

test_that("every option in .PKNCA.option.check handles NULL and invalid values with classed errors", {
  local_pknca_options(.default = TRUE)
  defaults <- PKNCA.options()

  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  opt_names <- names(PKNCA:::.PKNCA.option.check)
  expect_true(length(opt_names) > 0)

  for (opt in opt_names) {
    expected_class <- paste0(
      "pknca_error_invalid_option_",
      gsub(".", "_", opt, fixed = TRUE)
    )
    opt_null <- setNames(list(NULL), opt)

    if (is.null(PKNCA_options_defaults(opt))) {
      do.call(PKNCA.options, opt_null)
      expect_true(opt %in% names(PKNCA.options()), info = opt)
      expect_null(PKNCA.options(opt))
      expect_null(PKNCA.options(name = opt, value = NULL, check = TRUE))
      o_data <- PKNCAdata(o_conc, o_dose, options = opt_null)
      expect_identical(o_data$options, opt_null)
    } else {
      err_null_set <- expect_error(
        do.call(PKNCA.options, opt_null),
        class = expected_class,
        info = paste("NULL set:", opt)
      )
      expect_s3_class(err_null_set, "pknca_error_invalid_option")

      err_null_chk <- expect_error(
        PKNCA.options(name = opt, value = NULL, check = TRUE),
        class = expected_class,
        info = paste("NULL check:", opt)
      )
      expect_s3_class(err_null_chk, "pknca_error_invalid_option")

      err_null_dat <- expect_error(
        PKNCAdata(o_conc, o_dose, options = opt_null),
        class = expected_class,
        info = paste("NULL PKNCAdata:", opt)
      )
      expect_s3_class(err_null_dat, "pknca_error_invalid_option")
    }

    bad_val <- pknca_test_invalid_option_value(opt)
    opt_bad <- setNames(list(bad_val), opt)

    err_bad_chk <- expect_error(
      PKNCA.options(name = opt, value = bad_val, check = TRUE),
      class = expected_class,
      info = paste("invalid check:", opt)
    )
    expect_s3_class(err_bad_chk, "pknca_error_invalid_option")

    err_bad_set <- expect_error(
      do.call(PKNCA.options, opt_bad),
      class = expected_class,
      info = paste("invalid set:", opt)
    )
    expect_s3_class(err_bad_set, "pknca_error_invalid_option")

    err_bad_dat <- expect_error(
      PKNCAdata(o_conc, o_dose, options = opt_bad),
      class = expected_class,
      info = paste("invalid PKNCAdata:", opt)
    )
    expect_s3_class(err_bad_dat, "pknca_error_invalid_option")
  }

  # Restore and verify global options match defaults
  expect_identical(PKNCA.options(), defaults)

  # String-choice options reject both wrong types and unknown choices
  for (opt in c("auc.method", "auto.interval.method", "hl_method", "sparse_lambda_z_se")) {
    expected_class <- paste0(
      "pknca_error_invalid_option_",
      gsub(".", "_", opt, fixed = TRUE)
    )
    for (bad in list(123, NA_character_, character(0), "", "not_a_valid_choice")) {
      err <- expect_error(
        PKNCA.options(name = opt, value = bad, check = TRUE),
        class = expected_class
      )
      expect_s3_class(err, "pknca_error_invalid_option")
    }
  }

  # conc.blq list/scalar degenerate values and single.dose.aucs edge cases
  for (bad_blq in list(NA, numeric(0), list(), list(first = "drop", middle = "keep", last = NULL), list(first = "drop", middle = "keep", last = Inf))) {
    err <- expect_error(
      PKNCA.options(conc.blq = bad_blq, check = TRUE),
      class = "pknca_error_invalid_option_conc_blq"
    )
    expect_s3_class(err, "pknca_error_invalid_option")
  }

  err_df <- expect_error(
    PKNCA.options(single.dose.aucs = data.frame(), check = TRUE),
    class = "pknca_error_invalid_option_single_dose_aucs"
  )
  expect_s3_class(err_df, "pknca_error_interval_no_rows")
  expect_s3_class(err_df, "pknca_error_invalid_option")
  expect_s3_class(err_df$parent, "pknca_error_interval_no_rows")
  expect_false(inherits(err_df$parent, "pknca_error_invalid_option"))
  expect_identical(
    conditionMessage(err_df$parent),
    "interval specification has no rows"
  )
  expect_false(is.null(err_df$parent$call))

  err_order <- expect_error(
    PKNCA.options(
      single.dose.aucs = data.frame(start = 10, end = 5, cmax = TRUE),
      check = TRUE
    ),
    class = "pknca_error_invalid_option_single_dose_aucs"
  )
  expect_s3_class(err_order, "pknca_error_interval_end_not_after_start")
  expect_s3_class(err_order, "pknca_error_interval_start_gte_end")
  expect_s3_class(err_order, "pknca_error_invalid_option")
  expect_s3_class(err_order$parent, "pknca_error_interval_end_not_after_start")
  expect_s3_class(err_order$parent, "pknca_error_interval_start_gte_end")
  expect_false(inherits(err_order$parent, "pknca_error_invalid_option"))
  expect_identical(
    conditionMessage(err_order$parent),
    "Interval `end` must be after `start`; rows: 1"
  )
  expect_false(is.null(err_order$parent$call))

  expect_warning(
    err_fun <- expect_error(
      PKNCA.options(single.dose.aucs = stats::median, check = TRUE),
      class = "pknca_error_invalid_option_single_dose_aucs"
    ),
    class = "pknca_warning_interval_not_df"
  )
  expect_s3_class(err_fun, "pknca_error_invalid_option")
  expect_s3_class(err_fun$parent, "error")
})

test_that("conc.na and conc.blq share scalar validation with exact classes and messages", {
  # conc.na allows "drop" (case-insensitive) and finite numbers, never "keep"
  expect_identical(PKNCA.options(conc.na = "DROP", check = TRUE), "drop")
  expect_identical(PKNCA.options(conc.na = 0, check = TRUE), 0)
  expect_warning(
    expect_identical(PKNCA.options(conc.na = factor("DROP"), check = TRUE), "drop"),
    regexp = "conc.na may not be a factor; attempting conversion",
    class = "pknca_warning_conc_na_factor"
  )
  expect_warning(
    expect_identical(PKNCA.options(conc.na = -2, check = TRUE), -2),
    regexp = "conc.na is usually not < 0",
    class = "pknca_warning_conc_na_negative"
  )
  expect_error(
    PKNCA.options(conc.na = NA, check = TRUE),
    regexp = "^conc\\.na must not be NA$",
    class = "pknca_error_conc_na_is_na"
  )
  expect_error(
    PKNCA.options(conc.na = -Inf, check = TRUE),
    regexp = "^When a number, conc\\.na must be finite$",
    class = "pknca_error_conc_na_infinite"
  )
  expect_error(
    PKNCA.options(conc.na = "keep", check = TRUE),
    regexp = "^conc\\.na must either be a finite number or the text 'drop'$",
    class = "pknca_error_conc_na_invalid"
  )

  # conc.blq allows "drop" and "keep" (case-insensitive) and finite numbers
  expect_identical(PKNCA.options(conc.blq = "KEEP", check = TRUE), "keep")
  expect_identical(
    PKNCA.options(conc.blq = list(first = "KEEP", middle = "DROP", last = 0), check = TRUE),
    list(first = "keep", middle = "drop", last = 0)
  )
  expect_warning(
    expect_identical(PKNCA.options(conc.blq = factor("KEEP"), check = TRUE), "keep"),
    regexp = "conc.blq may not be a factor; attempting conversion",
    class = "pknca_warning_conc_blq_factor"
  )
  expect_warning(
    expect_identical(
      PKNCA.options(conc.blq = list(first = -1, middle = "drop", last = "keep"), check = TRUE),
      list(first = -1, middle = "drop", last = "keep")
    ),
    regexp = "conc.blq is usually not < 0",
    class = "pknca_warning_conc_blq_negative"
  )
  expect_error(
    PKNCA.options(conc.blq = -Inf, check = TRUE),
    regexp = "^When a number, conc\\.blq must be finite$",
    class = "pknca_error_conc_blq_infinite"
  )
  expect_error(
    PKNCA.options(conc.blq = "other", check = TRUE),
    regexp = "^conc\\.blq must either be a finite number or the text 'drop' or 'keep'$",
    class = "pknca_error_conc_blq_invalid"
  )
  expect_error(
    PKNCA.options(conc.blq = list(first = "drop", middle = "other", last = "keep"), check = TRUE),
    regexp = "^conc\\.blq must either be a finite number or the text 'drop' or 'keep'$",
    class = "pknca_error_conc_blq_invalid"
  )
})

test_that("validate_pknca_options() handles empty, base, and unknown option lists", {
  defaults <- PKNCA_options_defaults()
  expect_identical(PKNCA:::validate_pknca_options(list()), list())
  expect_identical(PKNCA:::validate_pknca_options(list(), base = defaults), defaults)

  updated <- PKNCA:::validate_pknca_options(
    list(min.hl.points = 4, max.hl.points = 6),
    base = defaults
  )
  expect_identical(updated$min.hl.points, 4)
  expect_identical(updated$max.hl.points, 6)

  expect_error(
    PKNCA:::validate_pknca_options(
      list(bad_a = 1, bad_b = 2),
      unknown_class = "pknca_error_invalid_option_set"
    ),
    regexp = "Invalid setting for PKNCA: bad_a, bad_b",
    class = "pknca_error_invalid_option_set"
  )
})

test_that("merge_pknca_options() merges per-analysis options over base", {
  defaults <- PKNCA_options_defaults()
  expect_identical(
    PKNCA:::merge_pknca_options(list(), base = defaults),
    defaults
  )
  expect_identical(
    PKNCA:::merge_pknca_options(NULL, base = defaults),
    defaults
  )

  merged <- PKNCA:::merge_pknca_options(
    list(max.missing = 0.2, keep_interval_cols = NULL),
    base = defaults
  )
  expect_identical(merged$max.missing, 0.2)
  expect_true("keep_interval_cols" %in% names(merged))
  expect_null(merged$keep_interval_cols)
  expect_identical(merged$auc.method, defaults$auc.method)

  paired <- PKNCA:::merge_pknca_options(
    list(r.squared.factor = 0.002),
    base = defaults
  )
  expect_identical(paired$r.squared.factor, 0.002)
  expect_identical(paired$adj.r.squared.factor, NA_real_)
})

test_that("validate_pknca_options(), PKNCA.set.summary(), and hl_points signal classed errors", {
  # validate_pknca_options() non-list and unnamed list
  err_nonlist <- expect_error(
    PKNCA:::validate_pknca_options("bad"),
    class = "pknca_error_invalid_option_check"
  )
  expect_s3_class(err_nonlist, "pknca_error_invalid_option")
  err_unnamed <- expect_error(
    PKNCA:::validate_pknca_options(list(1)),
    class = "pknca_error_invalid_option_check"
  )
  expect_s3_class(err_unnamed, "pknca_error_invalid_option")
  o_conc <- PKNCAconc(data.frame(conc = c(0, 5), time = c(0, 1)), conc ~ time)
  expect_error(
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 1, cmax = TRUE),
      options = "bad"
    ),
    class = "pknca_error_invalid_option_check"
  )

  # min.hl.points / max.hl.points with non-numeric Date/POSIXct/difftime
  non_num_dates <- list(
    Sys.Date(),
    as.POSIXct(100, origin = "1970-01-01", tz = "UTC"),
    as.difftime(5, units = "hours")
  )
  for (bad in non_num_dates) {
    err_min <- expect_error(
      PKNCA.options(min.hl.points = bad, check = TRUE),
      class = "pknca_error_invalid_option_min_hl_points"
    )
    expect_s3_class(err_min, "pknca_error_invalid_option")
    err_max <- expect_error(
      PKNCA.options(max.hl.points = bad, check = TRUE),
      class = "pknca_error_invalid_option_max_hl_points"
    )
    expect_s3_class(err_max, "pknca_error_invalid_option")
  }

  # PKNCA.set.summary() input checks
  expect_error(
    PKNCA.set.summary(reset = "bad"),
    class = "pknca_error_options_flag_invalid"
  )
  expect_error(
    PKNCA.set.summary(reset = c(TRUE, FALSE)),
    class = "pknca_error_options_flag_invalid"
  )
  expect_error(
    PKNCA.set.summary(reset = NA),
    class = "pknca_error_options_flag_invalid"
  )
  expect_error(
    PKNCA.set.summary("auclast", description = 1, point = mean),
    regexp = "Must be of type 'string'",
    fixed = TRUE,
    class = "pknca_error_summary_description_invalid"
  )
  expect_error(
    PKNCA.set.summary("auclast", description = c("A", "B"), point = mean),
    regexp = "Must have length 1",
    fixed = TRUE,
    class = "pknca_error_summary_description_invalid"
  )
  expect_error(
    PKNCA.set.summary("auclast", description = "A", point = "a"),
    regexp = "Must be a function",
    fixed = TRUE,
    class = "pknca_error_summary_point_invalid"
  )
  expect_error(
    PKNCA.set.summary("auclast", description = "A", point = mean, spread = "a"),
    regexp = "Must be a function",
    fixed = TRUE,
    class = "pknca_error_summary_spread_invalid"
  )
  expect_error(
    PKNCA.set.summary(
      "auclast",
      description = "A",
      point = mean,
      spread = sd,
      spread_for = 123
    ),
    class = "pknca_error_summary_spread_for_invalid"
  )
})

test_that("PKNCA.choose.option() validates options as a named list or NULL", {
  local_pknca_options(.default = TRUE)

  expect_identical(
    PKNCA.choose.option("auc.method", options = NULL),
    PKNCA.options("auc.method")
  )
  expect_identical(
    PKNCA.choose.option("auc.method", options = list()),
    PKNCA.options("auc.method")
  )
  expect_identical(
    PKNCA.choose.option("auc.method", options = list(auc.method = "linear")),
    "linear"
  )

  bad_options <- list(
    "bad",
    1,
    NA,
    list("linear"),
    list(auc.method = "linear", "unnamed"),
    data.frame(auc.method = "linear")
  )
  for (bad in bad_options) {
    err <- expect_error(
      PKNCA.choose.option("auc.method", options = bad),
      class = "pknca_error_invalid_option_list"
    )
    expect_s3_class(err, "pknca_error_invalid_option")
  }
})

test_that("assert_hl_points_order() checks max.hl.points > min.hl.points and respects class", {
  expect_invisible(
    expect_null(PKNCA:::assert_hl_points_order(min.hl.points = 3, max.hl.points = 4))
  )
  expect_invisible(
    expect_null(PKNCA:::assert_hl_points_order(min.hl.points = 3, max.hl.points = Inf))
  )

  err_eq <- expect_error(
    PKNCA:::assert_hl_points_order(min.hl.points = 3, max.hl.points = 3),
    regexp = "max.hl.points (3) must be more than min.hl.points (3)",
    fixed = TRUE,
    class = "pknca_error_max_hl_points_not_above_min"
  )
  expect_s3_class(err_eq, "pknca_error_invalid_option_hl_points")
  expect_s3_class(err_eq, "pknca_error_invalid_option")

  err_custom <- expect_error(
    PKNCA:::assert_hl_points_order(
      min.hl.points = 5,
      max.hl.points = 4,
      class = "pknca_error_max_hl_points_not_above_min"
    ),
    regexp = "max.hl.points (4) must be more than min.hl.points (5)",
    fixed = TRUE,
    class = "pknca_error_max_hl_points_not_above_min"
  )
  expect_false(inherits(err_custom, "pknca_error_invalid_option_hl_points"))
  expect_false(inherits(err_custom, "pknca_error_invalid_option"))
})

pknca_test_impute_start_user7 <- function(conc, time, start = 0, ...) {
  ret <- data.frame(conc = conc, time = time)
  if (!any(time %in% start)) {
    ret <- rbind(data.frame(conc = 7, time = start), ret)
  }
  ret
}

test_that("mark_pknca_options_merged() skips re-validation on read while still checking explicit values", {
  local_pknca_options(.default = TRUE)

  expect_warning(
    PKNCA.options(adj.r.squared.factor = 0.02, max.missing = 0.6, conc.na = -1),
    class = "pknca_warning_adj_r2_factor_large"
  ) |>
    expect_warning(class = "pknca_warning_max_missing_large") |>
    expect_warning(class = "pknca_warning_conc_na_negative")

  merged <- PKNCA:::mark_pknca_options_merged(PKNCA:::merge_pknca_options(list()))
  expect_s3_class(merged, "pknca_options_merged")

  # Reading from a marked merged list emits no warnings and returns exact values
  expect_no_warning(
    val_adj <- PKNCA.choose.option("adj.r.squared.factor", options = merged)
  )
  expect_identical(val_adj, 0.02)
  expect_no_warning(
    val_mm <- PKNCA.choose.option("max.missing", options = merged)
  )
  expect_identical(val_mm, 0.6)
  expect_no_warning(
    val_na <- PKNCA.choose.option("conc.na", options = merged)
  )
  expect_identical(val_na, -1)
  expect_no_warning(
    r2_factors <- PKNCA:::apply_r_squared_factor_options(options = merged)
  )
  expect_identical(
    r2_factors,
    list(adj.r.squared.factor = 0.02, r.squared.factor = NA_real_)
  )

  # Non-NULL `value` is still validated even when `options` is marked
  expect_error(
    PKNCA.choose.option("auc.method", value = "bogus", options = merged),
    class = "pknca_error_invalid_option_auc_method"
  )
  expect_warning(
    expect_identical(
      PKNCA.choose.option("first.tmax", value = 1, options = merged),
      TRUE
    ),
    class = "pknca_warning_first_tmax_converted"
  )

  # Unknown or degenerate `name` still falls through to PKNCA.options()
  expect_error(
    PKNCA.choose.option("unknown_option_xyz", options = merged),
    class = "pknca_error_unknown_options"
  )
  expect_error(
    PKNCA.choose.option(123, options = merged),
    class = "pknca_error_unknown_options"
  )
  expect_identical(
    PKNCA.choose.option(c("auc.method", "conc.na"), options = merged),
    list(auc.method = "lin up/log down", conc.na = -1)
  )
  # Empty marked list falls back to global PKNCA.options()
  empty_marked <- PKNCA:::mark_pknca_options_merged(list())
  expect_identical(
    PKNCA.choose.option("auc.method", options = empty_marked),
    "lin up/log down"
  )
})

test_that("direct pk.calc.*() calls with options = list(...) still reject invalid values and warn once", {
  local_pknca_options(.default = TRUE)

  conc <- c(0, 10, 8, 5, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12)

  expect_error(
    pk.calc.auc(conc = conc, time = time, options = list(auc.method = "bogus")),
    class = "pknca_error_invalid_option_auc_method"
  )
  expect_error(
    pk.calc.auc(conc = conc, time = time, options = list(conc.na = "bogus")),
    class = "pknca_error_conc_na_invalid"
  )
  expect_error(
    pk.calc.tmax(conc = conc, time = time, options = list(first.tmax = "bogus")),
    class = "pknca_error_first_tmax_not_logical"
  )
  expect_error(
    pk.calc.half.life(
      conc = conc, time = time,
      options = list(adj.r.squared.factor = 2)
    ),
    class = "pknca_error_adj.r.squared.factor_out_of_bounds"
  )
  expect_error(
    pk.calc.half.life(
      conc = conc, time = time,
      options = list(r.squared.factor = 2)
    ),
    class = "pknca_error_r.squared.factor_out_of_bounds"
  )

  # Chained internal cleaners and tmax do not repeat option warnings
  w_blq <- testthat::capture_warnings(
    clean.conc.blq(conc = c(NA, 10, 0, 5), time = 0:3, options = list(conc.na = -1))
  )
  expect_identical(length(w_blq), 1L)
  expect_match(w_blq, "conc\\.na is usually not < 0")

  w_hl_blq <- testthat::capture_warnings(
    pk.calc.half.life(conc = conc, time = time, options = list(conc.blq = -1))
  )
  expect_identical(length(w_hl_blq), 1L)
  expect_match(w_hl_blq, "conc\\.blq is usually not < 0")

  w_hl_tmax <- testthat::capture_warnings(
    pk.calc.half.life(conc = conc, time = time, options = list(first.tmax = 1))
  )
  expect_identical(length(w_hl_tmax), 1L)
  expect_match(w_hl_tmax, "Converting first\\.tmax to a logical value: TRUE")
})

test_that("option validation warnings are emitted once, not repeated across profiles or summary columns", {
  local_pknca_options(.default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc <- data.frame(
    id = rep(1:3, each = 8),
    time = rep(c(0, 0.25, 0.5, 1, 2, 4, 8, 12), 3),
    conc = rep(c(0, 10, 9, 8, 6, 3.5, 1.2, 0.4), 3) * rep(c(1, 1.2, 0.8), each = 8)
  )
  d_dose <- data.frame(id = 1:3, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  iv_hl <- data.frame(start = 0, end = Inf, half.life = TRUE, aucinf.obs = TRUE)
  iv_sum <- data.frame(
    start = 0, end = Inf, cmax = TRUE, tmax = TRUE, half.life = TRUE
  )

  # Global adj.r.squared.factor warns once at set time, not during pk.nca()
  expect_warning(
    PKNCA.options(adj.r.squared.factor = 0.02),
    class = "pknca_warning_adj_r2_factor_large"
  )
  o_data_hl <- PKNCAdata(o_conc, o_dose, intervals = iv_hl)
  expect_no_warning(res_hl <- pk.nca(o_data_hl))
  expect_identical(nrow(res_hl$result), 42L)
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  # PKNCAdata(options = list(first.tmax = 1)) warns once, stores TRUE, and
  # pk.nca() warns zero times
  expect_warning(
    o_data_ft <- PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE),
      options = list(first.tmax = 1)
    ),
    class = "pknca_warning_first_tmax_converted"
  )
  expect_identical(o_data_ft$options, list(first.tmax = TRUE))
  expect_no_warning(res_ft <- pk.nca(o_data_ft))
  expect_identical(nrow(res_ft$result), 6L)

  # Per-analysis adj.r.squared.factor warns once per pk.nca() call, not per
  # profile
  expect_warning(
    o_data_r2 <- PKNCAdata(
      o_conc, o_dose,
      intervals = iv_hl,
      options = list(adj.r.squared.factor = 0.02)
    ),
    class = "pknca_warning_adj_r2_factor_large"
  )
  w_r2 <- testthat::capture_warnings(
    expect_warning(
      pk.nca(o_data_r2),
      class = "pknca_warning_adj_r2_factor_large"
    )
  )
  expect_identical(length(w_r2), 0L)
  expect_identical(length(testthat::capture_warnings(pk.nca(o_data_r2))), 1L)

  # Global max.missing warns once at set time, not per summary column
  expect_warning(
    PKNCA.options(max.missing = 0.6),
    class = "pknca_warning_max_missing_large"
  )
  res_sum <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = iv_sum))
  expect_no_warning(summary(res_sum))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  # Per-analysis max.missing warns once per entry point, not per profile or
  # summary column
  expect_warning(
    o_data_mm <- PKNCAdata(
      o_conc, o_dose,
      intervals = iv_sum,
      options = list(max.missing = 0.6)
    ),
    class = "pknca_warning_max_missing_large"
  )
  expect_warning(
    res_mm <- pk.nca(o_data_mm),
    class = "pknca_warning_max_missing_large"
  )
  expect_identical(length(testthat::capture_warnings(pk.nca(o_data_mm))), 1L)
  expect_warning(
    summary(res_mm),
    class = "pknca_warning_max_missing_large"
  )
  expect_identical(length(testthat::capture_warnings(summary(res_mm))), 1L)

  # Per-analysis conc.blq warns once per entry point, not per interval
  expect_warning(
    o_data_blq <- PKNCAdata(
      o_conc, o_dose,
      intervals = iv_hl,
      options = list(conc.blq = -1)
    ),
    class = "pknca_warning_conc_blq_negative"
  )
  expect_warning(
    res_blq <- pk.nca(o_data_blq),
    class = "pknca_warning_conc_blq_negative"
  )
  expect_identical(length(testthat::capture_warnings(pk.nca(o_data_blq))), 1L)
  expect_warning(
    pts_blq <- get_halflife_points(res_blq),
    class = "pknca_warning_conc_blq_negative"
  )
  expect_identical(
    length(testthat::capture_warnings(get_halflife_points(res_blq))),
    1L
  )
  expect_identical(length(pts_blq), nrow(d_conc))
})

test_that("option reads have no stale cache for changed options, new parameters, or new methods", {
  local_pknca_options(.default = TRUE, progress = FALSE)
  local_interval_cols()

  d_conc <- data.frame(
    id = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  d_dose <- data.frame(id = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, auclast = TRUE)
  )

  # 1. Changed global option is seen immediately on the same PKNCAdata object
  PKNCA.options(auc.method = "linear")
  res_lin <- pk.nca(o_data)
  expect_equal(res_lin$result$PPORRES, 36, tolerance = 1e-12)

  PKNCA.options(auc.method = "lin up/log down")
  res_log <- pk.nca(o_data)
  expect_true(res_log$result$PPORRES < 36)
  expect_equal(
    res_log$result$PPORRES,
    34.160570807894587,
    tolerance = 1e-12
  )

  # 2. Newly registered parameter is seen immediately by options, PKNCAdata, pk.nca
  add.interval.col(
    name = "cmax_custom_e5",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Custom Cmax",
    desc = "Custom test parameter"
  )
  PKNCA.options(
    single.dose.aucs = data.frame(start = 0, end = 8, cmax_custom_e5 = TRUE)
  )
  o_data_new_param <- PKNCAdata(
    o_conc, o_dose,
    options = list(auto.interval.method = "legacy")
  )
  res_new_param <- pk.nca(o_data_new_param)
  expect_identical(res_new_param$result$PPTESTCD, "cmax_custom_e5")
  expect_equal(res_new_param$result$PPORRES, 10)

  # 3. Newly registered imputation method is seen immediately by pk.nca()
  local_global_fun("PKNCA_impute_method_start_user7", pknca_test_impute_start_user7)
  d_conc_no0 <- data.frame(id = 1L, time = c(1, 2, 4), conc = c(10, 5, 2))
  o_data_imp <- PKNCAdata(
    PKNCAconc(d_conc_no0, conc ~ time | id),
    o_dose,
    intervals = data.frame(start = 0, end = 4, cstart = TRUE),
    impute = "start_user7"
  )
  res_imp <- pk.nca(o_data_imp)
  expect_equal(res_imp$result$PPORRES, 7)

  # 4. Changed global max.missing and new summary method seen immediately by summary()
  d_miss <- data.frame(
    id = 1:5,
    time = 0,
    conc = c(NA_real_, NA_real_, 10, 20, 30)
  )
  res_miss <- suppressWarnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_miss, conc ~ time | id),
        intervals = data.frame(start = 0, end = 1, cmax = TRUE)
      )
    ),
    classes = "pknca_warning_all_concentration_missing"
  )
  PKNCA.options(max.missing = 0.5)
  s_50 <- summary(res_miss)
  expect_false(identical(s_50$cmax, "NC"))
  PKNCA.options(max.missing = 0.2)
  s_20 <- summary(res_miss)
  expect_identical(s_20$cmax, "NC")

  PKNCA.options(max.missing = 0.5)
  PKNCA.set.summary(
    name = "cmax",
    description = "arithmetic mean",
    point = business.mean,
    rounding = list(round = 1)
  )
  s_new_method <- summary(res_miss)
  expect_identical(s_new_method$cmax, "20.0, n=3")
})

pknca_test_impute_check_plain_opts <- function(conc, time, start = 0, ...,
                                               options = list()) {
  testthat::expect_identical(class(options), "list")
  testthat::expect_false(inherits(options, "pknca_options_merged"))
  options$auc.method <- "bogus"
  testthat::expect_error(
    PKNCA.choose.option("auc.method", options = options),
    class = "pknca_error_invalid_option_auc_method"
  )
  PKNCA_impute_method_start_conc0(conc = conc, time = time, start = start)
}

pknca_test_param_check_plain_opts <- function(conc, time, options = list()) {
  testthat::expect_identical(class(options), "list")
  testthat::expect_false(inherits(options, "pknca_options_merged"))
  options$auc.method <- "bogus"
  testthat::expect_error(
    pk.calc.auc(conc = conc, time = time, options = options),
    class = "pknca_error_invalid_option_auc_method"
  )
  42
}

pknca_test_param_mapped_plain_opts <- function(conc, time, opts = list()) {
  testthat::expect_identical(class(opts), "list")
  testthat::expect_false(inherits(opts, "pknca_options_merged"))
  opts$conc.na <- "bogus"
  testthat::expect_error(
    PKNCA.choose.option("conc.na", options = opts),
    class = "pknca_error_conc_na_invalid"
  )
  84
}

pknca_test_summary_point_plain_opts <- function(x, options = list()) {
  testthat::expect_identical(class(options), "list")
  testthat::expect_false(inherits(options, "pknca_options_merged"))
  options$max.missing <- 2
  testthat::expect_error(
    business.mean(x, options = options),
    class = "pknca_error_max.missing_out_of_bounds"
  )
  99
}

pknca_test_summary_spread_plain_opts <- function(x, options = list()) {
  testthat::expect_identical(class(options), "list")
  testthat::expect_false(inherits(options, "pknca_options_merged"))
  options$max.missing <- 2
  testthat::expect_error(
    business.sd(x, options = options),
    class = "pknca_error_max.missing_out_of_bounds"
  )
  11
}

pknca_error_classes <- function(cnd) {
  grep("^pknca_error_", class(cnd), value = TRUE)
}

test_that("pk.nca(), get_halflife_points(), and summary() validate every option set on the object", {
  local_pknca_options(.default = TRUE, progress = FALSE)

  d_conc <- data.frame(
    id = rep(1:2, each = 6),
    time = rep(c(0, 1, 2, 4, 8, 12), 2),
    conc = c(0, 10, 8, 4, 2, 1, 0, 12, 9, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(id = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  iv <- data.frame(
    start = 0, end = Inf,
    half.life = TRUE, auclast = TRUE, cmax = TRUE
  )
  o_data_base <- PKNCAdata(o_conc, o_dose, intervals = iv)
  res_base <- pk.nca(o_data_base)

  bad_values <- list(
    adj.r.squared.factor = 2,
    r.squared.factor = 2,
    max.missing = 2,
    auc.method = "bogus",
    conc.na = "bogus",
    conc.blq = "bogus",
    debug = "bogus",
    first.tmax = "bogus",
    first.tmin = "bogus",
    allow.tmax.in.half.life = "bogus",
    keep_interval_cols = 123,
    min.hl.points = 1,
    max.hl.points = 2,
    min.hl.start.time = -1,
    min.span.ratio = 0,
    max.aucinf.pext = 0,
    min.hl.r.squared = 2,
    progress = 123,
    tau.choices = -1,
    auto.interval.method = "bogus",
    auto.interval.tolerance = 2,
    single.dose.aucs = data.frame(start = 10, end = 5),
    allow_partial_missing_units = "bogus",
    auto_convert_units = "bogus",
    hl_method = "bogus",
    sparse_lambda_z_se = "bogus",
    adj.tobit.residual.factor = -1,
    tobit_n_points_penalty = -1,
    tobit_optim_control = "bogus"
  )
  all_option_names <- names(PKNCA_options_defaults())
  expect_setequal(names(bad_values), all_option_names)

  for (opt_name in all_option_names) {
    bad_val <- bad_values[[opt_name]]
    opt_list <- stats::setNames(list(bad_val), opt_name)
    err_ref <- rlang::catch_cnd(
      PKNCA.options(name = opt_name, value = bad_val),
      classes = "error"
    )
    ref_classes <- pknca_error_classes(err_ref)
    expect_true(length(ref_classes) > 0L, info = opt_name)

    # 1. pk.nca() / pk_nca_run()
    x_bad <- o_data_base
    x_bad$options <- opt_list
    err_nca <- rlang::catch_cnd(pk.nca(x_bad), classes = "error")
    expect_identical(pknca_error_classes(err_nca), ref_classes, info = opt_name)
    expect_identical(
      conditionMessage(err_nca),
      conditionMessage(err_ref),
      info = opt_name
    )

    # 2. get_halflife_points() with partial list and mutated full snapshot
    res_bad_hl <- res_base
    res_bad_hl$data$options <- opt_list
    err_hl <- rlang::catch_cnd(get_halflife_points(res_bad_hl), classes = "error")
    expect_identical(pknca_error_classes(err_hl), ref_classes, info = opt_name)
    expect_identical(
      conditionMessage(err_hl),
      conditionMessage(err_ref),
      info = opt_name
    )

    res_bad_hl_snap <- res_base
    res_bad_hl_snap$data$options[opt_name] <- list(bad_val)
    err_hl_snap <- rlang::catch_cnd(
      get_halflife_points(res_bad_hl_snap),
      classes = "error"
    )
    expect_identical(
      pknca_error_classes(err_hl_snap),
      ref_classes,
      info = opt_name
    )
    expect_identical(
      conditionMessage(err_hl_snap),
      conditionMessage(err_ref),
      info = opt_name
    )

    # 3. summary.PKNCAresults()
    res_bad_sum <- res_base
    res_bad_sum$user_options <- opt_list
    err_sum <- rlang::catch_cnd(summary(res_bad_sum), classes = "error")
    expect_identical(pknca_error_classes(err_sum), ref_classes, info = opt_name)
    expect_identical(
      conditionMessage(err_sum),
      conditionMessage(err_ref),
      info = opt_name
    )
  }

  # Unknown option and non-list/unnamed option objects also fail at all 3 places
  for (bad_obj in list(list(not_an_option = 1), "bad", list(1))) {
    x_bad <- o_data_base
    x_bad$options <- bad_obj
    expect_error(pk.nca(x_bad), class = "pknca_error_invalid_option_check")

    res_bad_hl <- res_base
    res_bad_hl$data$options <- bad_obj
    expect_error(
      get_halflife_points(res_bad_hl),
      class = "pknca_error_invalid_option_check"
    )

    res_bad_sum <- res_base
    res_bad_sum$user_options <- bad_obj
    expect_error(summary(res_bad_sum), class = "pknca_error_invalid_option_check")
  }
})

test_that("pk.nca(), get_halflife_points(), and summary() normalize options set directly on objects", {
  local_pknca_options(.default = TRUE, progress = FALSE)

  d_conc <- data.frame(
    id = rep(1:2, each = 6),
    time = rep(c(0, 1, 2, 4, 8, 12), 2),
    conc = c(0, 10, 8, 4, 2, 1, 0, 12, 9, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(id = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  iv <- data.frame(
    start = 0, end = Inf,
    half.life = TRUE, auclast = TRUE, cmax = TRUE
  )
  o_data_ref <- PKNCAdata(o_conc, o_dose, intervals = iv)
  res_ref <- pk.nca(o_data_ref)
  pts_ref <- get_halflife_points(res_ref)
  sum_ref <- summary(res_ref)

  # Direct assignment of unnormalized values works and stores normalized values
  x_norm <- o_data_ref
  x_norm$options <- list(
    conc.na = "DROP",
    auc.method = "lin up",
    conc.blq = list(first = "KEEP", middle = "DROP", last = "KEEP")
  )
  res_norm <- pk.nca(x_norm)
  expect_identical(res_norm$user_options$conc.na, "drop")
  expect_identical(res_norm$user_options$auc.method, "lin up/log down")
  expect_identical(
    res_norm$user_options$conc.blq,
    list(first = "keep", middle = "drop", last = "keep")
  )
  expect_identical(res_norm$data$options$conc.na, "drop")
  expect_identical(res_norm$data$options$auc.method, "lin up/log down")
  expect_equal(as.data.frame(res_norm)$PPORRES, as.data.frame(res_ref)$PPORRES)

  # get_halflife_points() normalizes options set on object$data$options
  res_hl_norm <- res_ref
  res_hl_norm$data$options <- list(conc.na = "DROP", auc.method = "lin up")
  expect_identical(get_halflife_points(res_hl_norm), pts_ref)

  # summary() normalizes options set on object$user_options
  res_sum_norm <- res_ref
  res_sum_norm$user_options <- list(conc.na = "DROP", auc.method = "lin up")
  expect_identical(summary(res_sum_norm), sum_ref)

  # NULL options on PKNCAdata fall back to global defaults
  x_null <- o_data_ref
  x_null$options <- NULL
  res_null <- pk.nca(x_null)
  expect_equal(as.data.frame(res_null)$PPORRES, as.data.frame(res_ref)$PPORRES)
})

test_that("user imputation, parameter, and summary functions receive a plain options list", {
  local_pknca_options(.default = TRUE, progress = FALSE)
  local_interval_cols()

  d_conc <- data.frame(
    id = rep(1:2, each = 5),
    time = rep(c(1, 2, 4, 8, 12), 2),
    conc = c(10, 8, 4, 2, 1, 12, 9, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(id = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)

  # 1. User imputation function
  local_global_fun("PKNCA_impute_method_start_plainopts", pknca_test_impute_check_plain_opts)
  res_imp <- pk.nca(
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = 12, cstart = TRUE),
      impute = "start_plainopts"
    )
  )
  expect_equal(res_imp$result$PPORRES, c(0, 0))

  # 2. User parameter functions (direct `options` formal and mapped formal)
  local_global_fun("pknca_test_param_check_plain_opts", pknca_test_param_check_plain_opts)
  local_global_fun("pknca_test_param_mapped_plain_opts", pknca_test_param_mapped_plain_opts)

  add.interval.col(
    name = "user_plain_opts",
    FUN = "pknca_test_param_check_plain_opts",
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "User Plain Opts",
    desc = "Test custom parameter with options"
  )
  add.interval.col(
    name = "user_mapped_opts",
    FUN = "pknca_test_param_mapped_plain_opts",
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "User Mapped Opts",
    desc = "Test custom param with mapped options",
    formalsmap = list(opts = "options")
  )
  res_param <- pk.nca(
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(
        start = 0, end = 12,
        user_plain_opts = TRUE, user_mapped_opts = TRUE
      )
    )
  )
  expect_equal(
    res_param$result$PPORRES[res_param$result$PPTESTCD == "user_plain_opts"],
    c(42, 42)
  )
  expect_equal(
    res_param$result$PPORRES[res_param$result$PPTESTCD == "user_mapped_opts"],
    c(84, 84)
  )

  # 3. User summary point and spread functions
  orig_cmax_sum <- PKNCA.set.summary()$cmax
  withr::defer(
    PKNCA.set.summary(
      name = "cmax",
      description = orig_cmax_sum$description,
      point = orig_cmax_sum$point,
      spread = orig_cmax_sum$spread,
      rounding = orig_cmax_sum$rounding
    )
  )
  PKNCA.set.summary(
    name = "cmax",
    description = "custom plain opts",
    point = pknca_test_summary_point_plain_opts,
    spread = pknca_test_summary_spread_plain_opts,
    rounding = list(round = 0)
  )
  res_cmax <- pk.nca(
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    )
  )
  s_custom <- summary(res_cmax)
  expect_identical(s_custom$cmax, "99 [11]")

  # Direct checks on unmark_pknca_options(), is_pknca_pkg_fun_name(), and
  # is_pknca_summary_fun()
  marked <- PKNCA:::mark_pknca_options_merged(list(a = 1))
  expect_identical(PKNCA:::unmark_pknca_options(marked), list(a = 1))
  expect_identical(PKNCA:::unmark_pknca_options(list(a = 1)), list(a = 1))
  expect_identical(PKNCA:::unmark_pknca_options(list()), list())
  expect_null(PKNCA:::unmark_pknca_options(NULL))

  expect_true(PKNCA:::is_pknca_pkg_fun_name("pk.calc.auc"))
  expect_false(PKNCA:::is_pknca_pkg_fun_name("pknca_test_param_check_plain_opts"))
  expect_false(PKNCA:::is_pknca_pkg_fun_name(NA_character_))
  expect_false(PKNCA:::is_pknca_pkg_fun_name(character(0)))
  expect_false(PKNCA:::is_pknca_pkg_fun_name(123))

  expect_true(PKNCA:::is_pknca_summary_fun(business.mean))
  expect_true(PKNCA:::is_pknca_summary_fun(pk.business(mean)))
  expect_false(PKNCA:::is_pknca_summary_fun(pknca_test_summary_point_plain_opts))
  expect_false(PKNCA:::is_pknca_summary_fun(sum))
})

test_that("PKNCA.set.summary records spread_for on the summary entry", {
  local_interval_cols()

  before_cfg <- PKNCA.set.summary()
  expect_identical(before_cfg$auclast_se$spread_for, "auclast")
  expect_identical(
    before_cfg$auclast_se$description,
    "estimate and standard error"
  )

  PKNCA.set.summary(
    name = "auclast_se",
    description = "custom estimate and standard error",
    point = business.mean,
    spread = PKNCA:::summary_spread_one_se,
    spread_for = "aucall"
  )
  summary_cfg <- PKNCA.set.summary()
  expect_identical(summary_cfg$auclast_se$spread_for, "aucall")
  expect_identical(
    summary_cfg$auclast_se$description,
    "custom estimate and standard error"
  )
})

test_that("is_default_single_dose_aucs handles defaults, registry additions, and degenerate inputs", {
  local_interval_cols()

  default_tbl <- PKNCA_options_defaults("single.dose.aucs")
  expect_true(PKNCA:::is_default_single_dose_aucs(default_tbl))
  expect_false(PKNCA:::is_default_single_dose_aucs(NULL))
  expect_false(PKNCA:::is_default_single_dose_aucs(data.frame()))
  expect_false(
    PKNCA:::is_default_single_dose_aucs(
      data.frame(start = 0, end = 12, auclast = TRUE)
    )
  )
  expect_false(
    PKNCA:::is_default_single_dose_aucs(
      check.interval.specification(
        data.frame(
          start = 0,
          end = c(12, Inf),
          auclast = c(TRUE, FALSE),
          aucinf.obs = c(FALSE, TRUE),
          half.life = c(FALSE, TRUE),
          tmax = c(FALSE, TRUE),
          cmax = c(FALSE, TRUE)
        )
      )
    )
  )

  # A table captured before add.interval.col() still matches the default after
  # a new parameter column is registered
  add.interval.col(
    name = "pknca_test_single_dose_default_col",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test col",
    desc = "Test col"
  )
  expect_false(
    identical(default_tbl, PKNCA_options_defaults("single.dose.aucs"))
  )
  expect_true(PKNCA:::is_default_single_dose_aucs(default_tbl))

  # Option descriptions document user-set single.dose.aucs and legacy fallback
  expect_true(
    grepl("legacy", PKNCA.options.describe("single.dose.aucs"), fixed = TRUE)
  )
  expect_true(
    grepl(
      "single.dose.aucs",
      PKNCA.options.describe("auto.interval.method"),
      fixed = TRUE
    )
  )
})

# Counter and spy helpers for default_single_dose_aucs() cache tests
pknca_test_sd_default_calls <- new.env(parent = emptyenv())
pknca_test_sd_defaults_orig <- PKNCA_options_defaults
pknca_test_sd_defaults_counting <- function(name = NULL) {
  if (identical(name, "single.dose.aucs")) {
    pknca_test_sd_default_calls$n <- pknca_test_sd_default_calls$n + 1L
  }
  pknca_test_sd_defaults_orig(name = name)
}

pknca_test_check_spec_calls <- new.env(parent = emptyenv())
pknca_test_check_spec_orig <- check.interval.specification
pknca_test_check_spec_counting <- function(x, impute = NA_character_) {
  pknca_test_check_spec_calls$n <- pknca_test_check_spec_calls$n + 1L
  pknca_test_check_spec_orig(x = x, impute = impute)
}

test_that("default single.dose.aucs table is built once per registry state", {
  local_interval_cols()
  local_pknca_options(.default = TRUE)
  PKNCA:::interval_cols_clear_caches()

  pknca_test_sd_default_calls$n <- 0L
  testthat::local_mocked_bindings(
    PKNCA_options_defaults = pknca_test_sd_defaults_counting,
    .package = "PKNCA"
  )

  d_conc <- data.frame(
    subject = rep(1:5, each = 5L),
    time = rep(c(0, 1, 2, 6, 12), 5L),
    conc = rep(c(0, 10, 8, 4, 1), 5L)
  )
  d_dose <- data.frame(subject = 1:5, time = c(0, 0, 1, 2, 3), dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  o_first <- PKNCAdata(o_conc, o_dose)
  expect_identical(pknca_test_sd_default_calls$n, 1L)
  expect_equal(nrow(o_first$intervals), 5L)

  # A second call with the same registry state reuses the cached default table
  o_second <- PKNCAdata(o_conc, o_dose)
  expect_identical(pknca_test_sd_default_calls$n, 1L)
  expect_identical(o_second$intervals, o_first$intervals)

  # Registering a new parameter invalidates the cache so the table rebuilds once
  add.interval.col(
    name = "pknca_test_sd_cache_param",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test cache col",
    desc = "Test cache col"
  )
  o_after <- PKNCAdata(o_conc, o_dose)
  expect_identical(pknca_test_sd_default_calls$n, 2L)
  expect_true("pknca_test_sd_cache_param" %in% names(o_after$intervals))
  expect_identical(o_after$intervals$pknca_test_sd_cache_param, rep(FALSE, 5L))
})

test_that("is_default_single_dose_aucs skips re-checking customized 2-row tables", {
  local_pknca_options(.default = TRUE)

  default_tbl <- PKNCA:::default_single_dose_aucs()
  custom_2row <- check.interval.specification(
    data.frame(
      start = 0,
      end = c(12, Inf),
      auclast = c(TRUE, FALSE),
      aucinf.obs = c(FALSE, TRUE)
    )
  )
  default_with_attr <- default_tbl
  attr(default_with_attr, "extra_meta") <- "tag"

  pknca_test_check_spec_calls$n <- 0L
  testthat::local_mocked_bindings(
    check.interval.specification = pknca_test_check_spec_counting,
    .package = "PKNCA"
  )

  expect_true(PKNCA:::is_default_single_dose_aucs(default_tbl))
  expect_false(PKNCA:::is_default_single_dose_aucs(custom_2row))
  expect_identical(pknca_test_check_spec_calls$n, 0L)

  # Matching column values with extra attributes still normalize and return TRUE
  expect_true(PKNCA:::is_default_single_dose_aucs(default_with_attr))
  expect_identical(pknca_test_check_spec_calls$n, 1L)
})

test_that("mark_pknca_options_merged records user_names and unmark clears it", {
  marked_default <- PKNCA:::mark_pknca_options_merged(list(a = 1, b = 2))
  expect_false("pknca_user_options" %in% names(attributes(marked_default)))
  expect_null(attr(marked_default, "pknca_user_options", exact = TRUE))

  marked <- PKNCA:::mark_pknca_options_merged(
    list(a = 1, b = 2),
    user_names = "a"
  )
  expect_identical(attr(marked, "pknca_user_options", exact = TRUE), "a")
  expect_identical(PKNCA:::unmark_pknca_options(marked), list(a = 1, b = 2))
})
