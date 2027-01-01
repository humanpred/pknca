test_that("setExcludeColumn", {
  # exclude argument not given
  expect_equal(
    setExcludeColumn(list(data=data.frame(a=1), columns = list(exclude="fake"))),
    list(data=data.frame(a=1), columns = list(exclude="fake")),
    info="setExcludeColumn does nothing if the exclude name is already given."
  )
  expect_equal(
    setExcludeColumn(list(data=data.frame(a=1))),
    list(data=data.frame(a=1, exclude=NA_character_),
         columns = list(exclude="exclude")),
    info="setExcludeColumn adds a column named exclude"
  )
  expect_equal(
    setExcludeColumn(list(data=data.frame(a=1, exclude=2))),
    list(data=data.frame(a=1, exclude=2, exclude.exclude=NA_character_),
         columns = list(exclude="exclude.exclude")),
    info="setExcludeColumn adds a column named exclude.exclude if 'exclude' is already present"
  )
  expect_equal(
    setExcludeColumn(list(results=data.frame(a=1)), dataname="results"),
    list(results=data.frame(a=1, exclude=NA_character_),
         columns = list(exclude="exclude")),
    info="setExcludeColumn works with an alternate dataname"
  )

  # exclude argument given
  expect_equal(
    setExcludeColumn(
      list(data=data.frame(a=1, exclude=2),
           columns = list(exclude="exclude")),
      exclude="exclude"
    ),
    list(
      data=data.frame(a=1, exclude=2),
      columns = list(exclude="exclude")
    ),
    info="setExcludeColumn does nothing if exclude is given and matching"
  )
  expect_error(setExcludeColumn(list(data=data.frame(a=1, exclude=2),
                                     columns = list(exclude="exclude")),
                                exclude="foo"),
               regexp="exclude is already set for the object.",
               info="setExcludeColumn gives an error if exclude is given and not matching")
  err_excl_missing <- expect_error(
    setExcludeColumn(list(data = data.frame(a = 1)), exclude = "exclude"),
    class = "pknca_error_exclude_not_in_data",
    info = "setExcludeColumn exclude column must be in the data."
  )
  expect_identical(
    conditionMessage(err_excl_missing),
    "exclude, if given, must be a column name in the input data (not found: 'exclude')."
  )
  expect_equal(
    setExcludeColumn(list(data=data.frame(a=1, exclude=factor("a"))),
                     exclude="exclude"),
    list(data=data.frame(a=1, exclude="a"),
         columns = list(exclude="exclude")),
    info="setExcludeColumn converts factor column to character"
  )
  expect_equal(
    setExcludeColumn(list(data=data.frame(a=1, exclude=NA)),
                     exclude="exclude"),
    list(data=data.frame(a=1, exclude=NA_character_),
         columns = list(exclude="exclude")),
    info="setExcludeColumn converts logical NA column to character"
  )
  expect_error(setExcludeColumn(list(data=data.frame(a=1, exclude=FALSE)),
                                exclude="exclude"),
               regexp="exclude column must be character vector or something convertible to character without loss of information.",
               info="setExcludeColumn gives error on logical non-NA value")
  expect_error(setExcludeColumn(list(data=data.frame(a=1, exclude=5)),
                                exclude="exclude"),
               regexp="exclude column must be character vector or something convertible to character without loss of information.",
               info="setExcludeColumn gives error on non-character value")

  # Zero-row data works
  expect_warning(
    expect_equal(
      setExcludeColumn(list(data=data.frame())),
      list(
        data=data.frame(exclude=NA_character_)[-1,,drop=FALSE],
        columns = list(exclude="exclude")
      )
    ),
    info="setExcludeColumn works with zero-row data"
  )
  expect_equal(
    setExcludeColumn(list(data=data.frame()), exclude="foo"),
    list(
      data=data.frame(foo=NA_character_)[-1,,drop=FALSE],
      columns = list(exclude="foo")
    ),
    info="setExcludeColumn works with zero-row data"
  )
})

test_that("exclude.default", {
  # Check inputs
  my_conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  obj1 <- PKNCAconc(my_conc, formula=conc~time|treatment+ID)

  expect_error(exclude.default(obj1,
                              reason="Just because"),
               regexp="Either mask or FUN must be given \\(but not both\\).",
               info="One of mask and FUN must be given")
  expect_error(exclude.default(obj1,
                              reason="Just because",
                              mask=rep(TRUE, 5),
                              FUN=function(x) rep(TRUE, nrow(x$data))),
               regexp="Either mask or FUN must be given \\(but not both\\).",
               info="Both mask and FUN may not be given")
  obj2 <- obj1
  obj2$columns$exclude <- NULL
  expect_error(exclude.default(obj2,
                              reason="Just because",
                              mask=rep(TRUE, 5)),
               regexp="object must have an exclude column specified.",
               info="exclude column is required.")
  obj3 <- obj1
  obj3$columns$exclude <- "foo"
  expect_error(exclude.default(obj3,
                              reason="Just because",
                              mask=rep(TRUE, 5)),
               regexp="exclude column must exist in object\\[\\['data'\\]\\].",
               info="exclude column must exist in the data")
  expect_error(exclude.default(obj1,
                              reason="Just because",
                              mask=TRUE),
               regexp="mask must match the length of the data.",
               info="mask may not be a scalar")
  expect_error(exclude.default(obj1,
                              reason="Just because",
                              mask=rep(TRUE, 6)),
               regexp="mask must match the length of the data.",
               info="mask must match the length of the data.")
  expect_error(exclude.default(obj1,
                              reason=1:2,
                              FUN=function(x, ...) TRUE),
               regexp="reason must be a scalar or have the same length as the data",
               info="Interpretation of a non-scalar reason is unclear")
  expect_error(exclude.default(obj1,
                               reason=1,
                               FUN=function(x, ...) TRUE),
               regexp="reason must be a character vector.",
               info="Interpretation of a non-character reason is unclear")
  # Check operation
  obj4 <- obj1
  obj4$data$exclude <- c(NA_character_, rep("Just because", nrow(obj4$data)-1))

  expect_equal(exclude.default(obj1,
                              reason="Just because",
                              mask=c(FALSE, rep(TRUE, nrow(obj1$data)-1))),
               obj4,
               info="Mask given as a vector works")

  obj5 <- obj1
  obj5$data$exclude <- ifelse(obj5$data$time == 0,
                              NA_character_, "Just because")
  expect_equal(exclude.default(obj1,
                              reason="Just because",
                              FUN=function(x, ...) c(FALSE, rep(TRUE, nrow(x)-1))),
               obj5,
               info="A function returning a vector works")

  obj7 <- obj1
  obj7$data <- obj7$data[rev(seq_len(nrow(obj7$data))),]
  exclude_1 <- function(x, ...) {
    ifelse(x$ID == 1,
           "Drop 1",
           NA_character_)
  }
  expect_equal(exclude.default(obj1,
                               FUN=exclude_1)$exclude,
               rev(
                 exclude.default(obj7,
                                 FUN=exclude_1)$exclude),
               info="Function application is order-invariant")

  expect_equal(exclude.default(obj1,
                               FUN=function(x, ...) c(NA_character_, rep("Just because", nrow(x)-1))),
               obj5,
               info="A function returning a character vector works")

  obj6 <- obj5
  obj6$data$exclude[1:2] <- c("really", "Just because; really")

  expect_equal(
    exclude.default(
      exclude.default(obj1,
                     reason="Just because",
                     FUN=function(x, ...) c(FALSE, rep(TRUE, nrow(x)-1))),
      reason="really",
      mask=c(TRUE, TRUE, rep(FALSE, nrow(obj1$data) - 2))),
    obj6,
    info="Multiple reasons are tracked.")

  # Check exclusion for PKNCAdose class
  my_dose <- generate.dose(my_conc)
  dose_obj <- PKNCAdose(my_dose, dose~time|treatment+ID)
  dose_obj_ex1 <- dose_obj
  dose_obj_ex1$data$exclude[dose_obj_ex1$data$ID == 1] <- "Not 1"
  expect_equal(exclude(dose_obj, reason="Not 1", FUN=function(x, ...) x$ID == 1),
               dose_obj_ex1,
               info="exclude works for PKNCAdose objects (with functions)")

  # Dose exclusion is respected
  data_obj <- PKNCAdata(obj1, dose_obj, intervals=data.frame(start=0, end=Inf, cl.last=TRUE))
  data_obj_ex1 <- PKNCAdata(obj1, dose_obj_ex1, intervals=data.frame(start=0, end=Inf, cl.last=TRUE))
  result_obj <- pk.nca(data_obj)
  result_obj_ex1 <- pk.nca(data_obj_ex1)

  expect_equal(result_obj_ex1$result$PPORRES[result_obj_ex1$result$ID == 1 &
                                               result_obj_ex1$result$PPTESTCD == "cl.last"],
               rep(NA_real_, 2),
               info="exclude of dose is respected")

  # Check exclusion for PKNCAresults class
  result_obj_not_1 <- result_obj
  result_obj_not_1$result$exclude[result_obj_not_1$result$ID == 1] <- "Not 1"
  expect_equal(
    exclude(result_obj, reason="Not 1", FUN=function(x, ...) x$ID == 1),
    result_obj_not_1,
    info="exclude works for PKNCAresults object"
  )

  expect_false(any(summary(result_obj)$cl.last == summary(result_obj_not_1)$cl.last),
               info="summary.PKNCAresults respects exclude")
})

test_that("normalize_exclude makes blanks into NA_character_ (#55)", {
  my_conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  my_conc$exclude <- c("", rep(NA_character_, nrow(my_conc) - 1))
  obj1 <- PKNCAconc(my_conc,
                    formula=conc~time|treatment+ID,
                    exclude="exclude")
  expect_equal(normalize_exclude(obj1),
               rep(NA_character_, nrow(my_conc)),
               info="normalize_exclude makes blanks into NA_character_")
  obj2 <- obj1
  obj2$data$exclude[2] <- "foo"
  expect_equal(normalize_exclude(obj2),
               c(NA_character_, "foo", rep(NA_character_, nrow(my_conc)-2)),
               info="normalize_exclude makes blanks into NA_character_ and leaves non-blank alone.")
  expect_equal(normalize_exclude(1:5), 1:5,
               info="normalize_exclude works with bare vectors (as opposed to PKNCA objects)")
})

test_that("multiple exclusions for the same row provide all the reasons (fix #113)", {
  my_conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  my_conc$exclude <- c("", rep(NA_character_, nrow(my_conc) - 1))
  suppressMessages(
    result_obj <-
      pk.nca(PKNCAdata(
        PKNCAconc(
          my_conc,
          formula=conc~time|treatment+ID,
          exclude="exclude"
        ),
        intervals=data.frame(start=0, end=Inf, cmax=TRUE)
      ))
  )
  result_excl1 <-
    exclude(
      result_obj,
      reason="test1",
      mask=c(TRUE, TRUE, rep(FALSE, nrow(as.data.frame(result_obj)) - 2))
    )
  result_excl2 <-
    exclude(
      result_excl1,
      reason="test2",
      mask=c(TRUE, FALSE, TRUE, rep(FALSE, nrow(as.data.frame(result_obj)) - 3))
    )
  expect_equal(
    as.data.frame(result_excl2)$exclude,
    c("test1; test2", "test1", "test2", rep(NA_character_, 7))
  )
})

test_that("a condition signaled by an exclusion function reaches the caller with its class and fields", {
  my_conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:4)
  obj <- PKNCAconc(my_conc, formula = conc ~ time | treatment + ID)
  warn_per_group <- function(x, ...) {
    rlang::warn(
      paste("Checked subject", x$ID[1]),
      class = "pknca_test_warning_exclude_fun",
      subject = x$ID[1]
    )
    rep(NA_character_, nrow(x))
  }
  acc <- new.env(parent = emptyenv())
  acc$caught <- list()
  withCallingHandlers(
    exclude(obj, FUN = warn_per_group),
    pknca_test_warning_exclude_fun = function(w) {
      acc$caught[[length(acc$caught) + 1]] <- w
      invokeRestart("muffleWarning")
    }
  )
  caught <- acc$caught
  expect_length(caught, 2)
  expect_s3_class(caught[[1]], "pknca_test_warning_exclude_fun")
  expect_equal(vapply(caught, `[[`, "subject", FUN.VALUE = 1L), 1:2)
  expect_equal(conditionMessage(caught[[2]]), "Checked subject 2")
})

test_that("an exclusion function must return one value or one value per row", {
  my_conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:4)
  obj <- PKNCAconc(my_conc, formula = conc ~ time | treatment + ID)
  expect_error(
    exclude(obj, reason = "x", FUN = function(x, ...) c(TRUE, FALSE)),
    class = "pknca_error_exclude_fun_length"
  )
  expect_error(
    exclude(obj, reason = "x", FUN = function(x, ...) logical()),
    regexp = "it returned 0 values for a group of 5 rows",
    fixed = TRUE
  )
})

test_that("a missing group value is its own group for an exclusion function", {
  my_conc <- generate.conc(nsub = 3, ntreat = 1, time.points = 0:2)
  my_conc$ID[my_conc$ID == 3] <- NA
  obj <- suppressWarnings(PKNCAconc(my_conc, formula = conc ~ time | treatment + ID))
  group_size <- function(x, ...) rep(as.character(nrow(x)), nrow(x))
  expect_equal(
    exclude(obj, FUN = group_size)$data$exclude,
    rep("3", 9)
  )
  first_id <- function(x, ...) rep(paste("ID", x$ID[1]), nrow(x))
  expect_equal(
    exclude(obj, FUN = first_id)$data$exclude,
    rep(c("ID 1", "ID 2", "ID NA"), each = 3)
  )
})

# NCA results with several groups and intervals, used to compare exclude()
# with other ways of applying the rules.  Six subjects in each of two
# treatments, with nominal times; in treatment 1, subject 1 has only its 0- and
# 24-hour samples, so its Tmax is 24 hours, which the Tmax-coverage rule
# excludes, and it has too few measured concentrations for its AUC.
exclude_rules_multi_group_nca <- function(hl_method = "log-linear") {
  my_conc <- generate.conc(nsub = 6, ntreat = 2, time.points = c(0, 0.5, 1, 2, 4, 8, 12, 24))
  my_dose <- generate.dose(my_conc)
  my_conc$time_nominal <- my_conc$time
  my_conc <- my_conc[!(my_conc$treatment == "Trt 1" & my_conc$ID == 1 & my_conc$time > 0 & my_conc$time < 24), ]
  o_conc <-
    if (identical(hl_method, "tobit")) {
      PKNCAconc(my_conc, conc ~ time | treatment + ID, time.nominal = "time_nominal", lloq = 0.01)
    } else {
      PKNCAconc(my_conc, conc ~ time | treatment + ID, time.nominal = "time_nominal")
    }
  o_data <-
    PKNCAdata(
      o_conc,
      PKNCAdose(my_dose, dose ~ time | treatment + ID),
      intervals =
        rbind(
          data.frame(
            start = 0, end = 24,
            cmax = TRUE, tmax = TRUE, auclast = TRUE,
            count.conc.measured = TRUE,
            half.life = FALSE, aucinf.obs = FALSE, aucpext.inf.obs = FALSE
          ),
          data.frame(
            start = 0, end = Inf,
            cmax = FALSE, tmax = FALSE, auclast = FALSE,
            count.conc.measured = TRUE,
            half.life = TRUE, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
          )
        ),
      options = list(hl_method = hl_method)
    )
  suppressWarnings(suppressMessages(pk.nca(o_data)))
}

# The arguments of the rules that need them, or that need them to exclude
# something in exclude_rules_multi_group_nca()
exclude_rules_multi_group_arguments <- function() {
  list(
    exclude_nca_by_param = list(parameter = "cmax", max_thr = 0.9, affected_parameters = c("cmax", "tmax")),
    exclude_nca_count_conc_measured = list(min_count = 3),
    exclude_nca_max.hl.tobit.residual = list(max.hl.tobit.residual = 0.01),
    exclude_nca_max.hl.adj.tobit.residual = list(max.hl.adj.tobit.residual = 0.01),
    exclude_nca_span.ratio = list(min.span.ratio = 4),
    exclude_nca_tmax_early = list(tmax_early = 3)
  )
}

# Rules that require Tobit half-life results
exclude_rules_tobit_only <- function() {
  c("exclude_nca_max.hl.tobit.residual", "exclude_nca_max.hl.adj.tobit.residual")
}

# The rules that exclude rows of exclude_rules_multi_group_nca() with the
# arguments of exclude_rules_multi_group_arguments()
exclude_rules_multi_group_triggered <- function() {
  c(
    "exclude_nca_count_conc_measured",
    "exclude_nca_max.hl.tobit.residual",
    "exclude_nca_max.hl.adj.tobit.residual",
    "exclude_nca_tmax_coverage",
    "exclude_nca_tmax_early"
  )
}

# The exclude column of a PKNCAresults object after every group (the groups of
# the results with start and end) is given to FUN on its own
exclude_by_group_oracle <- function(object, FUN) {
  data <- object$result
  groupnames <- unique(c(names(getGroups(object)), "start", "end"))
  key <- do.call(paste, c(lapply(data[groupnames], as.character), sep = "\r"))
  ret <- rep(NA_character_, nrow(data))
  for (current_key in unique(key)) {
    idx <- which(key == current_key)
    ret[idx] <- FUN(data[idx, , drop = FALSE], object)
  }
  # A new reason is added to an earlier one with "; "
  orig <- data[[object$columns$exclude]]
  has_orig <- !(orig %in% c(NA, ""))
  ifelse(is.na(ret), orig, ifelse(has_orig, paste(orig, ret, sep = "; "), ret))
}

test_that("every exclusion rule gives the same result as applying it to each group on its own", {
  o_nca <- exclude_rules_multi_group_nca()
  o_nca_tobit <- exclude_rules_multi_group_nca(hl_method = "tobit")
  arguments <- exclude_rules_multi_group_arguments()
  tobit_rules <- exclude_rules_tobit_only()
  rules <- expect_registry_members(
    names(get("exclude_rules", envir = .PKNCAEnv)),
    required = "exclude_nca_min.hl.r.squared"
  )
  for (rule in rules) {
    current_nca <- if (rule %in% tobit_rules) o_nca_tobit else o_nca
    rule_args <- if (is.null(arguments[[rule]])) list() else arguments[[rule]]
    rule_fun <- do.call(getExportedValue("PKNCA", rule), rule_args)
    expected <- suppressWarnings(suppressMessages(exclude_by_group_oracle(current_nca, rule_fun)))
    actual <- suppressWarnings(suppressMessages(exclude(current_nca, FUN = rule_fun)))$result$exclude
    expect_equal(actual, expected, info = rule)
    # The fixture triggers these rules, so their comparison is not only of NA
    # values
    if (rule %in% exclude_rules_multi_group_triggered()) {
      expect_true(any(!is.na(actual)), info = rule)
    }
  }
})

# exclude.default() as it was before the exclusion function ran outside of
# dplyr::mutate() (a verbatim copy), to confirm that the loop over the groups
# gives the same results
exclude_default_main <- function(object, reason, mask, FUN) {
  dataname <- getDataName(object)
  # Check inputs
  if (missing(mask) && !missing(FUN)) {
    # operate on one group at a time
    groupnames <-
      unique(c(
        names(getGroups(object)),
        intersect(names(object[[dataname]]),
                  c("start", "end"))
      ))
    mask_df <-
      object[[dataname]] %>%
      dplyr::mutate(row_number_XXX=seq_len(dplyr::n())) %>%
      dplyr::grouped_df(groupnames) %>%
      dplyr::mutate(
        exclude_current_group_XXX_row_num=row_number_XXX,
        exclude_current_group_XXX=
          do.call(
            FUN,
            list(
              as.data.frame(.)[.$row_number_XXX %in% row_number_XXX,,drop=FALSE],
              object
            )
          )
      ) %>%
      dplyr::mutate(
        exclude_lengths_match=length(exclude_current_group_XXX) ==
          length(exclude_current_group_XXX_row_num)
      )
    # Extract the output and ensure that the output order equals the input order
    mask <- mask_df$exclude_current_group_XXX[order(mask_df$exclude_current_group_XXX_row_num)]
    if (is.character(mask)) {
      reason <- mask
      mask <- !is.na(reason)
    }
  } else if (!xor(missing(mask), missing(FUN))) {
    rlang::abort("Either mask or FUN must be given (but not both).", class = "pknca_error_mask_or_fun")
  }
  if (!(length(reason) %in% c(1, nrow(object[[dataname]])))) {
    rlang::abort("reason must be a scalar or have the same length as the data.", class = "pknca_error_reason_length")
  } else if (!is.character(reason)) {
    rlang::abort("reason must be a character vector.", class = "pknca_error_reason_type")
  }

  if (!("exclude" %in% names(object$columns))) {
    rlang::abort("object must have an exclude column specified.", class = "pknca_error_no_exclude_col")
  } else if (!(object$columns$exclude %in% names(object[[dataname]]))) {
    rlang::abort(
      sprintf(
        "exclude column must exist in object[['%s']].",
        dataname
      ),
      class = "pknca_error_exclude_col_missing"
    )
  }
  # Make a scalar reason a vector
  if (length(reason) == 1)
    reason <- rep(reason, length(mask))
  # Find the original value of the 'exclude' column.
  orig <- object[[dataname]][[object$columns$exclude]]
  if (length(mask) != length(orig)) {
    rlang::abort("mask must match the length of the data.", class = "pknca_error_mask_length")
  }
  # No current value for exclude
  mask.none <- orig %in% c(NA, "")
  # Replace the empty value with the reason
  mask.one <- mask & mask.none
  # Add the new reason to an existing reason
  mask.multiple <- mask & (!mask.one)
  ret <- orig
  if (any(mask.one)) {
    ret[mask.one] <- reason[mask.one]
  }
  if (any(mask.multiple)) {
    ret[mask.multiple] <- paste(ret[mask.multiple], reason[mask.multiple], sep="; ")
  }
  ret_object <- object
  ret_object[[dataname]][,object$columns$exclude] <- ret
  ret_object
}

test_that("exclude() gives the same result as the grouped dplyr::mutate() it replaced", {
  o_nca <- exclude_rules_multi_group_nca()
  o_nca_tobit <- exclude_rules_multi_group_nca(hl_method = "tobit")
  arguments <- exclude_rules_multi_group_arguments()
  tobit_rules <- exclude_rules_tobit_only()
  rules <- expect_registry_members(
    names(get("exclude_rules", envir = .PKNCAEnv)),
    required = "exclude_nca_min.hl.r.squared"
  )
  for (rule in rules) {
    current_nca <- if (rule %in% tobit_rules) o_nca_tobit else o_nca
    rule_args <- if (is.null(arguments[[rule]])) list() else arguments[[rule]]
    expected <- suppressWarnings(suppressMessages(exclude_default_main(current_nca, FUN = do.call(getExportedValue("PKNCA", rule), rule_args))))
    actual <- suppressWarnings(suppressMessages(exclude(current_nca, FUN = do.call(getExportedValue("PKNCA", rule), rule_args))))
    expect_equal(actual, expected, info = rule)
    if (rule %in% exclude_rules_multi_group_triggered()) {
      expect_true(any(!is.na(actual$result$exclude)), info = rule)
    }
  }
  # A logical result with a reason, and a result of length one for a group
  expect_equal(
    exclude(o_nca, reason = "ID 1", FUN = function(x, ...) x$ID == 1),
    exclude_default_main(o_nca, reason = "ID 1", FUN = function(x, ...) x$ID == 1)
  )
  expect_equal(
    exclude(o_nca, reason = "All", FUN = function(x, ...) TRUE),
    exclude_default_main(o_nca, reason = "All", FUN = function(x, ...) TRUE)
  )
})

test_that("exclude() with FUN keeps intervals split by imputation method apart", {
  d <- Theoph[Theoph$Subject %in% c(1, 2), ]
  d_dose <- unique(d[, c("Subject", "Dose")])
  d_dose$Time <- 0
  o_data <-
    PKNCAdata(
      PKNCAconc(d, conc ~ Time | Subject),
      PKNCAdose(d_dose, Dose ~ Time | Subject),
      intervals =
        data.frame(
          start = 0, end = Inf,
          aucinf.obs = c(TRUE, FALSE), half.life = c(FALSE, TRUE),
          impute = c("start_conc0", NA)
        )
    )
  o_nca <- suppressMessages(pk.nca(o_data))
  o_excl <- exclude(o_nca, FUN = exclude_nca_span.ratio(2))
  d_excl <- as.data.frame(o_excl)
  d_excl <- d_excl[d_excl$PPTESTCD %in% "span.ratio", ]
  expect_equal(as.character(d_excl$Subject), c("2", "2", "1", "1"))
  expect_equal(d_excl$impute, c("start_conc0", NA, "start_conc0", NA))
  expect_equal(d_excl$exclude, c(NA, NA, "span.ratio < 2", "span.ratio < 2"))
})

exclude_keep_col_day2 <- function(x, ...) {
  if (nrow(x) == 1L && identical(x$visit, "Day2")) {
    "day2 only"
  } else {
    NA_character_
  }
}

test_that("exclude() keeps intervals apart by global keep_interval_cols", {
  local_pknca_options(.default = TRUE, keep_interval_cols = "visit")

  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  iv <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    visit = c("Day1", "Day2")
  )
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time | subject), intervals = iv)
  res <- pk.nca(o_data)

  df_excl <- as.data.frame(exclude(res, FUN = exclude_keep_col_day2))
  expect_identical(df_excl$visit, c("Day1", "Day2"))
  expect_equal(df_excl$PPORRES, c(10, 10))
  expect_identical(df_excl$exclude, c(NA_character_, "day2 only"))

  # Unmerged data$options falls back to global PKNCA.options()
  res_unmerged <- res
  res_unmerged$data$options <- list()
  df_unmerged <- as.data.frame(exclude(res_unmerged, FUN = exclude_keep_col_day2))
  expect_identical(df_unmerged$visit, c("Day1", "Day2"))
  expect_identical(df_unmerged$exclude, c(NA_character_, "day2 only"))
})

# Capture all `pknca_warning_exclude_parameter_missing` warnings signaled by
# `exclude(object, FUN = rule_fun)` while letting any other messages/warnings
# be muffled for clean rule-table assertions.
exclude_capture_missing_param_warnings <- function(object, rule_fun) {
  acc <- new.env(parent = emptyenv())
  acc$warnings <- list()
  res <- suppressMessages(
    withCallingHandlers(
      exclude(object, FUN = rule_fun),
      pknca_warning_exclude_parameter_missing = purrr::partial(
        exclude_record_warning_handler,
        acc = acc
      ),
      warning = exclude_muffle_other_warning
    )
  )
  list(result = res, warnings = acc$warnings)
}

exclude_record_warning_handler <- function(w, acc) {
  acc$warnings[[length(acc$warnings) + 1L]] <- w
  invokeRestart("muffleWarning")
}

exclude_muffle_other_warning <- function(w) {
  invokeRestart("muffleWarning")
}

# Build a minimal 2-interval PKNCAresults fixture with explicit requested
# parameters and exact per-interval parameter sets, used by the table-driven
# missing-parameter test across every registered rule.
exclude_missing_param_fixture <- function(
  requested_param,
  judge_param,
  present_in_intervals
) {
  d_conc <- rbind(
    data.frame(subject = 1L, time = c(0, 1, 2, 4), conc = c(0, 10, 5, 2)),
    data.frame(subject = 2L, time = c(0, 1, 2, 4), conc = c(0, 12, 6, 3))
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  iv <- data.frame(start = 0, end = 4)
  iv[[requested_param]] <- TRUE
  if (length(present_in_intervals) > 0L) {
    iv[[judge_param]] <- TRUE
  }
  o_data <- PKNCAdata(o_conc, intervals = iv)
  rows <- list()
  for (subj in c(1L, 2L)) {
    params <- requested_param
    vals <- 5
    if (subj %in% present_in_intervals) {
      params <- unique(c(params, judge_param))
      vals <- rep(5, length(params))
    }
    rows[[subj]] <- data.frame(
      subject = subj,
      start = 0,
      end = 4,
      PPTESTCD = params,
      PPORRES = vals,
      exclude = NA_character_,
      stringsAsFactors = FALSE
    )
  }
  PKNCAresults(
    result = do.call(rbind, rows),
    data = o_data,
    exclude = "exclude"
  )
}

# Table covering every registered exclusion rule: factory arguments, one
# judging parameter it reads, and one requested parameter it can exclude.
exclude_missing_param_rule_table <- function() {
  list(
    exclude_nca_by_param = list(
      args = list(
        parameter = "span.ratio",
        min_thr = 2,
        affected_parameters = "half.life"
      ),
      judge = "span.ratio",
      target = "half.life"
    ),
    exclude_nca_count_conc_measured = list(
      args = list(min_count = 2),
      judge = "count.conc.measured",
      target = "auclast"
    ),
    exclude_nca_max.aucinf.pext = list(
      args = list(max.aucinf.pext = 20),
      judge = "aucpext.inf.obs",
      target = "aucinf.obs"
    ),
    exclude_nca_max.hl.adj.tobit.residual = list(
      args = list(max.hl.adj.tobit.residual = 0.2),
      judge = "adj.tobit.residual",
      target = "half.life"
    ),
    exclude_nca_max.hl.tobit.residual = list(
      args = list(max.hl.tobit.residual = 0.2),
      judge = "tobit.residual",
      target = "half.life"
    ),
    exclude_nca_min.hl.adj.r.squared = list(
      args = list(min.hl.adj.r.squared = 0.9),
      judge = "adj.r.squared",
      target = "half.life"
    ),
    exclude_nca_min.hl.r.squared = list(
      args = list(min.hl.r.squared = 0.9),
      judge = "r.squared",
      target = "half.life"
    ),
    exclude_nca_span.ratio = list(
      args = list(min.span.ratio = 2),
      judge = "span.ratio",
      target = "half.life"
    ),
    exclude_nca_tmax_0 = list(
      args = list(),
      judge = "tmax",
      target = "cmax"
    ),
    exclude_nca_tmax_coverage = list(
      args = list(),
      judge = "tmax",
      target = "cmax"
    ),
    exclude_nca_tmax_early = list(
      args = list(tmax_early = 0),
      judge = "tmax",
      target = "cmax"
    )
  )
}

test_that("every registered exclusion rule warns once when its parameter is missing and stays silent when present", {
  rule_table <- exclude_missing_param_rule_table()
  registered <- expect_registry_members(
    names(get("exclude_rules", envir = .PKNCAEnv)),
    required = c(
      "exclude_nca_by_param",
      "exclude_nca_count_conc_measured",
      "exclude_nca_max.aucinf.pext",
      "exclude_nca_tmax_coverage"
    )
  )
  # Every registered rule must be listed in rule_table
  expect_setequal(names(rule_table), registered)

  for (rule_name in sort(registered)) {
    spec <- rule_table[[rule_name]]
    rule_fun <- do.call(getExportedValue("PKNCA", rule_name), spec$args)

    # Parameter present in all intervals: no warning
    res_present <- exclude_missing_param_fixture(
      requested_param = spec$target,
      judge_param = spec$judge,
      present_in_intervals = c(1L, 2L)
    )
    out_present <- exclude_capture_missing_param_warnings(res_present, rule_fun)
    expect_length(out_present$warnings, 0L)

    # Parameter missing in all intervals: exact warning once, results unchanged
    res_missing <- exclude_missing_param_fixture(
      requested_param = spec$target,
      judge_param = spec$judge,
      present_in_intervals = integer(0)
    )
    out_missing <- exclude_capture_missing_param_warnings(res_missing, rule_fun)
    expect_length(out_missing$warnings, 1L)
    w_all <- out_missing$warnings[[1L]]
    expect_s3_class(w_all, "pknca_warning_exclude_parameter_missing")
    expect_identical(w_all$missing_parameters, spec$judge)
    expect_identical(w_all$unchecked_parameters, spec$target)
    expect_identical(w_all$n_missing_intervals, 2L)
    expect_identical(w_all$n_total_intervals, 2L)
    expect_identical(
      conditionMessage(w_all),
      sprintf(
        paste0(
          "Exclusion rule parameter %s is not in the results of 2 of 2 ",
          "intervals, so %s could not be checked. Request it in the ",
          "intervals and run pk.nca() again, or keep it when filtering ",
          "the results."
        ),
        spec$judge, spec$target
      )
    )
    expect_identical(out_missing$result$result$exclude, res_missing$result$exclude)

    # Parameter missing in 1 of 2 intervals: exact warning once with count 1/2
    res_partial <- exclude_missing_param_fixture(
      requested_param = spec$target,
      judge_param = spec$judge,
      present_in_intervals = 1L
    )
    out_partial <- exclude_capture_missing_param_warnings(res_partial, rule_fun)
    expect_length(out_partial$warnings, 1L)
    w_part <- out_partial$warnings[[1L]]
    expect_s3_class(w_part, "pknca_warning_exclude_parameter_missing")
    expect_identical(w_part$missing_parameters, spec$judge)
    expect_identical(w_part$unchecked_parameters, spec$target)
    expect_identical(w_part$n_missing_intervals, 1L)
    expect_identical(w_part$n_total_intervals, 2L)
    expect_match(
      conditionMessage(w_part),
      "in the results of 1 of 2 intervals",
      fixed = TRUE
    )
  }
})

test_that("exclude_nca_max.aucinf.pext missing-parameter warning respects obs, pred, IV bolus, deprecated names, and NA results", {
  d_conc <- data.frame(
    id = 1L,
    time = c(0, 0.25, 0.5, 1, 2, 4),
    conc = c(0, 80, 72, 62, 48, 25)
  )
  d_dose_ev <- data.frame(id = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose_ev <- PKNCAdose(d_dose_ev, dose ~ time | id)

  # aucinf.obs with current aucpext.inf.obs: no warning about pred parameters
  res_obs_ok <- pk.nca(PKNCAdata(
    o_conc, o_dose_ev,
    intervals = data.frame(
      start = 0, end = Inf, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
    )
  ))
  expect_no_warning(exclude(res_obs_ok, FUN = exclude_nca_max.aucinf.pext()))

  # aucinf.obs with deprecated aucpext.obs: no warning
  res_obs_dep <- suppressWarnings(pk.nca(PKNCAdata(
    o_conc, o_dose_ev,
    intervals = data.frame(
      start = 0, end = Inf, aucinf.obs = TRUE, aucpext.obs = TRUE
    )
  )))
  expect_no_warning(exclude(res_obs_dep, FUN = exclude_nca_max.aucinf.pext()))

  # aucinf.pred without aucpext.inf.pred: warns about aucpext.inf.pred only
  res_pred_miss <- pk.nca(PKNCAdata(
    o_conc, o_dose_ev,
    intervals = data.frame(
      start = 0, end = Inf,
      aucinf.obs = TRUE, aucpext.inf.obs = TRUE, aucinf.pred = TRUE
    )
  ))
  w_pred <- expect_warning(
    exclude(res_pred_miss, FUN = exclude_nca_max.aucinf.pext()),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_pred$missing_parameters, "aucpext.inf.pred")
  expect_identical(w_pred$unchecked_parameters, "aucinf.pred")
  expect_identical(w_pred$n_missing_intervals, 1L)
  expect_identical(w_pred$n_total_intervals, 1L)

  # Both obs and pred missing their percent: one warning naming both
  res_both_miss <- pk.nca(PKNCAdata(
    o_conc, o_dose_ev,
    intervals = data.frame(
      start = 0, end = Inf, aucinf.obs = TRUE, aucinf.pred = TRUE
    )
  ))
  out_both <- exclude_capture_missing_param_warnings(
    res_both_miss,
    exclude_nca_max.aucinf.pext()
  )
  expect_length(out_both$warnings, 1L)
  expect_identical(
    out_both$warnings[[1L]]$missing_parameters,
    c("aucpext.inf.obs", "aucpext.inf.pred")
  )
  expect_identical(
    out_both$warnings[[1L]]$unchecked_parameters,
    c("aucinf.obs", "aucinf.pred")
  )
  expect_identical(
    conditionMessage(out_both$warnings[[1L]]),
    paste0(
      "Exclusion rule parameters aucpext.inf.obs, aucpext.inf.pred are not ",
      "in the results of 1 of 1 interval, so aucinf.obs, aucinf.pred could ",
      "not be checked. Request them in the intervals and run pk.nca() again, ",
      "or keep them when filtering the results."
    )
  )

  # IV bolus route-switching mrt.iv.inf.obs & vss.iv.inf.obs judged by
  # aucivpext.inf.obs: no warning about aucpext.inf.obs or intermediate aucinf.obs
  o_dose_bolus <- PKNCAdose(
    d_dose_ev, dose ~ time | id, route = "intravascular", duration = 0
  )
  res_bolus_rt <- pk.nca(PKNCAdata(
    o_conc, o_dose_bolus,
    intervals = data.frame(
      start = 0, end = Inf,
      aucivpext.inf.obs = TRUE,
      mrt.iv.inf.obs = TRUE,
      vss.iv.inf.obs = TRUE
    )
  ))
  expect_no_warning(exclude(res_bolus_rt, FUN = exclude_nca_max.aucinf.pext()))

  # IV bolus default intervals (aucinf.obs present only as intermediate): silent
  res_bolus_default <- pk.nca(PKNCAdata(o_conc, o_dose_bolus))
  expect_true("aucinf.obs" %in% res_bolus_default$result$PPTESTCD)
  expect_false("aucpext.inf.obs" %in% res_bolus_default$result$PPTESTCD)
  expect_no_warning(
    exclude(res_bolus_default, FUN = exclude_nca_max.aucinf.pext())
  )

  # IV bolus requesting only aucivpext.inf.obs (aucinf.obs intermediate): silent
  res_bolus_pext_only <- pk.nca(PKNCAdata(
    o_conc, o_dose_bolus,
    intervals = data.frame(start = 0, end = Inf, aucivpext.inf.obs = TRUE)
  ))
  expect_true("aucinf.obs" %in% res_bolus_pext_only$result$PPTESTCD)
  expect_no_warning(
    exclude(res_bolus_pext_only, FUN = exclude_nca_max.aucinf.pext())
  )

  # IV bolus requesting aucivinf.obs without aucivpext.inf.obs: warns only about
  # aucivpext.inf.obs and aucivinf.obs (not intermediate aucinf.obs)
  res_bolus_miss <- pk.nca(PKNCAdata(
    o_conc, o_dose_bolus,
    intervals = data.frame(start = 0, end = Inf, aucivinf.obs = TRUE)
  ))
  w_bolus <- expect_warning(
    exclude(res_bolus_miss, FUN = exclude_nca_max.aucinf.pext()),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_bolus$missing_parameters, "aucivpext.inf.obs")
  expect_identical(w_bolus$unchecked_parameters, "aucivinf.obs")

  # IV infusion route-switching mrt.iv.inf.obs judged by aucpext.inf.obs: silent
  d_conc_inf <- data.frame(
    id = 1L,
    time = c(0, 0.5, 1, 2, 4, 8),
    conc = c(0, 40, 80, 50, 25, 10)
  )
  o_conc_inf <- PKNCAconc(d_conc_inf, conc ~ time | id)
  o_dose_inf <- PKNCAdose(
    data.frame(id = 1L, time = 0, dose = 100, dur = 1),
    dose ~ time | id, route = "intravascular", duration = "dur"
  )
  res_inf_rt <- pk.nca(PKNCAdata(
    o_conc_inf, o_dose_inf,
    intervals = data.frame(
      start = 0, end = Inf,
      aucpext.inf.obs = TRUE,
      mrt.iv.inf.obs = TRUE,
      vss.iv.inf.obs = TRUE
    )
  ))
  expect_false(anyNA(
    res_inf_rt$result$PPORRES[
      res_inf_rt$result$PPTESTCD %in% c("mrt.iv.inf.obs", "vss.iv.inf.obs")
    ]
  ))
  expect_no_warning(exclude(res_inf_rt, FUN = exclude_nca_max.aucinf.pext()))

  # Unchecked parameter whose PPORRES is NA: no warning
  res_na_target <- res_both_miss
  res_na_target$result$PPORRES[
    res_na_target$result$PPTESTCD %in% c("aucinf.obs", "aucinf.pred")
  ] <- NA_real_
  expect_no_warning(exclude(res_na_target, FUN = exclude_nca_max.aucinf.pext()))
})

test_that("missing-parameter warning handles NA judging parameter, deprecated names, intermediates, long lists, and impute-split intervals", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  # Judging parameter calculated as NA is not missing: no warning
  res_na_judge <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(
      start = 0, end = Inf, auclast = TRUE, count.conc.measured = TRUE
    )
  ))
  res_na_judge$result$PPORRES[
    res_na_judge$result$PPTESTCD == "count.conc.measured"
  ] <- NA_real_
  expect_no_warning(
    exclude(res_na_judge, FUN = exclude_nca_count_conc_measured(min_count = 2))
  )

  # Deprecated judging parameter name counts as present
  res_dep_judge <- suppressWarnings(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(
      start = 0, end = Inf, auclast = TRUE, count_conc_measured = TRUE
    )
  )))
  expect_no_warning(
    exclude(res_dep_judge, FUN = exclude_nca_count_conc_measured(min_count = 2))
  )

  # Deprecated affected parameter (cl.obs) triggers warning when aucpext missing
  res_dep_aff <- suppressWarnings(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, cl.obs = TRUE)
  )))
  w_dep_aff <- expect_warning(
    exclude(res_dep_aff, FUN = exclude_nca_max.aucinf.pext()),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_dep_aff$missing_parameters, "aucpext.inf.obs")
  expect_identical(w_dep_aff$unchecked_parameters, "cl.obs")

  # Intermediate-only auclast is not reported when only cl.last was requested
  res_cl_only <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, cl.last = TRUE)
  ))
  expect_true("auclast" %in% res_cl_only$result$PPTESTCD)
  w_cl <- expect_warning(
    exclude(res_cl_only, FUN = exclude_nca_count_conc_measured(min_count = 2)),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_cl$missing_parameters, "count.conc.measured")
  expect_identical(w_cl$unchecked_parameters, "cl.last")

  # Long unchecked parameter list (> 5) is shortened in the message while the
  # condition field preserves the full sorted list
  res_many <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(
      start = 0, end = Inf,
      auclast = TRUE, aumclast = TRUE,
      aucinf.obs = TRUE, aucinf.pred = TRUE, aumcinf.obs = TRUE,
      cl.last = TRUE, cl.inf.obs = TRUE
    )
  ))
  w_many <- expect_warning(
    exclude(res_many, FUN = exclude_nca_count_conc_measured(min_count = 2)),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(
    w_many$unchecked_parameters,
    c(
      "aucinf.obs", "aucinf.pred", "auclast",
      "aumcinf.obs", "aumclast", "cl.inf.obs", "cl.last"
    )
  )
  expect_match(
    conditionMessage(w_many),
    "aucinf.obs, aucinf.pred, auclast, aumcinf.obs, aumclast, and 2 more",
    fixed = TRUE
  )

  # Impute-split intervals count separately and match requested rows per impute
  res_split <- suppressMessages(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(
      start = 0, end = Inf,
      aucinf.obs = c(TRUE, FALSE),
      half.life = c(FALSE, TRUE),
      impute = c("start_conc0", NA)
    )
  )))
  w_split <- expect_warning(
    exclude(res_split, FUN = exclude_nca_max.aucinf.pext()),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_split$missing_parameters, "aucpext.inf.obs")
  expect_identical(w_split$unchecked_parameters, "aucinf.obs")
  expect_identical(w_split$n_missing_intervals, 1L)
  expect_identical(w_split$n_total_intervals, 2L)
})

test_that("exclude_nca_by_param without affected_parameters warns only when parameter is nowhere in results", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)

  # Nowhere in results across 2 intervals: warns once with 2 of 2 intervals
  res_two_cmax <- pk.nca(PKNCAdata(
    o_conc,
    intervals = rbind(
      data.frame(start = 0, end = 4, cmax = TRUE),
      data.frame(start = 0, end = 8, cmax = TRUE)
    )
  ))
  w_self <- expect_warning(
    exclude(res_two_cmax, FUN = exclude_nca_by_param("span.ratio", min_thr = 2)),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_self$missing_parameters, "span.ratio")
  expect_identical(w_self$unchecked_parameters, character(0))
  expect_identical(w_self$n_missing_intervals, 2L)
  expect_identical(w_self$n_total_intervals, 2L)
  expect_identical(
    conditionMessage(w_self),
    paste0(
      "Exclusion rule parameter span.ratio is not in the results of 2 of 2 ",
      "intervals. Request it in the intervals and run pk.nca() again, ",
      "or keep it when filtering the results."
    )
  )

  # Present in 1 of 2 intervals: not nowhere in results, so no warning
  res_one_auc <- pk.nca(PKNCAdata(
    o_conc,
    intervals = rbind(
      data.frame(start = 0, end = 4, cmax = TRUE, auclast = FALSE),
      data.frame(start = 0, end = 8, cmax = TRUE, auclast = TRUE)
    )
  ))
  expect_no_warning(
    exclude(res_one_auc, FUN = exclude_nca_by_param("auclast", max_thr = 100))
  )

  # Present with NA value: calculated (not missing), so no warning
  res_na_self <- res_one_auc
  res_na_self$result$PPORRES[res_na_self$result$PPTESTCD == "auclast"] <- NA_real_
  expect_no_warning(
    exclude(res_na_self, FUN = exclude_nca_by_param("auclast", max_thr = 100))
  )

  # Deprecated name present: no warning
  res_dep_self <- suppressWarnings(pk.nca(PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, aucpext.obs = TRUE)
  )))
  expect_no_warning(
    exclude(res_dep_self, FUN = exclude_nca_by_param("aucpext.inf.obs", max_thr = 20))
  )
})

exclude_user_noop_fun <- function(x, ...) {
  rep(NA_character_, nrow(x))
}

test_that("user-written rules, PKNCAconc/PKNCAdose, method-mismatch errors, and degenerate results behave cleanly", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  res <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE, half.life = TRUE)
  ))

  # User-written function without rule metadata stays silent
  expect_no_warning(exclude(res, FUN = exclude_user_noop_fun))

  # Built-in rule on PKNCAconc and PKNCAdose stays silent
  expect_no_warning(
    exclude(o_conc, FUN = exclude_nca_by_param("cmax", min_thr = 1))
  )
  expect_no_warning(
    exclude(o_dose, FUN = exclude_nca_by_param("cmax", min_thr = 1))
  )

  # Half-life method mismatch aborts without emitting a missing-parameter warning
  expect_no_warning(
    expect_error(
      exclude(res, FUN = exclude_nca_max.hl.tobit.residual(0.2)),
      class = "pknca_error_exclude_halflife_method_mismatch"
    )
  )

  # Empty affected_parameters stays silent
  expect_no_warning(
    exclude(
      res,
      FUN = exclude_nca_by_param(
        "nonexistent",
        min_thr = 1,
        affected_parameters = character(0)
      )
    )
  )

  # Zero-row PKNCAresults stays silent
  res_empty <- res
  res_empty$result <- res_empty$result[0L, , drop = FALSE]
  expect_no_warning(
    exclude(
      res_empty,
      reason = "",
      FUN = exclude_nca_count_conc_measured(min_count = 2)
    )
  )
  expect_no_warning(
    exclude_warn_missing_parameters(
      object = res_empty,
      FUN = exclude_nca_count_conc_measured(min_count = 2),
      group_rows = list()
    )
  )
  # PKNCAresults without a PKNCAdata in $data falls back to checking all rows
  res_no_data <- res
  res_no_data$result <- res_no_data$result[
    res_no_data$result$PPTESTCD == "cmax", , drop = FALSE
  ]
  res_no_data$data <- list()
  w_no_data <- expect_warning(
    exclude_warn_missing_parameters(
      object = res_no_data,
      FUN = exclude_nca_tmax_early(),
      group_rows = list(1L)
    ),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_no_data$missing_parameters, "tmax")
  expect_identical(w_no_data$unchecked_parameters, "cmax")
  expect_identical(w_no_data$n_missing_intervals, 1L)
  expect_identical(w_no_data$n_total_intervals, 1L)

  # Candidate row for a parameter absent from intervals stays silent when its
  # judging parameter is also missing
  res_custom <- res
  res_custom$result <- rbind(
    res_custom$result,
    data.frame(
      subject = 1L, start = 0, end = Inf,
      PPTESTCD = "not_in_intervals", PPORRES = 1,
      PPANMETH = NA_character_, exclude = NA_character_,
      stringsAsFactors = FALSE
    )
  )
  expect_false("count.conc.measured" %in% res_custom$result$PPTESTCD)
  out_custom <- expect_no_warning(
    exclude(
      res_custom,
      FUN = exclude_nca_by_param(
        "count.conc.measured",
        min_thr = 2,
        affected_parameters = "not_in_intervals"
      )
    )
  )
  expect_identical(out_custom$result$exclude, rep(NA_character_, 14L))
})

test_that("filtered results and deprecated names in exclude_nca_by_param() behave accurately", {
  d_conc <- data.frame(
    subject = rep(1:4, each = 5L),
    time = rep(c(0, 1, 2, 4, 8), 4L),
    conc = rep(c(0, 10, 8, 4, 1), 4L)
  )
  d_dose <- data.frame(subject = 1:4, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  # Filtered results where count.conc.measured was calculated but filtered out
  res_calc <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(
      start = 0, end = Inf, aucinf.obs = TRUE, count.conc.measured = TRUE
    )
  ))
  res_filt <- dplyr::filter(res_calc, PPTESTCD == "aucinf.obs")
  w_filt <- expect_warning(
    exclude(res_filt, FUN = exclude_nca_count_conc_measured(min_count = 2)),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_filt$missing_parameters, "count.conc.measured")
  expect_identical(w_filt$unchecked_parameters, "aucinf.obs")
  expect_identical(w_filt$n_missing_intervals, 4L)
  expect_identical(w_filt$n_total_intervals, 4L)
  expect_identical(
    conditionMessage(w_filt),
    paste0(
      "Exclusion rule parameter count.conc.measured is not in the results of ",
      "4 of 4 intervals, so aucinf.obs could not be checked. Request it in ",
      "the intervals and run pk.nca() again, or keep it when filtering the ",
      "results."
    )
  )

  # Deprecated name given as `parameter` to exclude_nca_by_param() matches the
  # current name in results, keeps the given name in the reason, and does not
  # warn
  res_curr <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc[d_conc$subject == 1L, ], conc ~ time | subject),
    PKNCAdose(d_dose[1L, , drop = FALSE], dose ~ time | subject),
    intervals = data.frame(
      start = 0, end = Inf, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
    )
  ))
  res_dep_rule <- expect_no_warning(
    exclude(
      res_curr,
      FUN = exclude_nca_by_param(
        "aucpext.obs",
        max_thr = 0,
        affected_parameters = "aucinf.obs"
      )
    )
  )
  df_dep_rule <- as.data.frame(res_dep_rule)
  expect_identical(
    df_dep_rule$exclude[df_dep_rule$PPTESTCD == "aucinf.obs"],
    "aucpext.obs > 0"
  )
  expect_true(
    is.na(df_dep_rule$exclude[df_dep_rule$PPTESTCD == "aucpext.inf.obs"])
  )

  # Self-only deprecated parameter also matches and excludes current name
  res_dep_self <- expect_no_warning(
    exclude(
      res_curr,
      FUN = exclude_nca_by_param("aucpext.obs", max_thr = 0)
    )
  )
  df_dep_self <- as.data.frame(res_dep_self)
  expect_identical(
    df_dep_self$exclude[df_dep_self$PPTESTCD == "aucpext.inf.obs"],
    "aucpext.obs > 0"
  )

  # Deprecated parameter absent under both old and current names still warns
  res_no_pext <- dplyr::filter(res_curr, PPTESTCD == "aucinf.obs")
  w_dep_miss <- expect_warning(
    exclude(
      res_no_pext,
      FUN = exclude_nca_by_param(
        "aucpext.obs",
        max_thr = 0,
        affected_parameters = "aucinf.obs"
      )
    ),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_dep_miss$missing_parameters, "aucpext.obs")
  expect_identical(w_dep_miss$unchecked_parameters, "aucinf.obs")

  # Normalized parameter row is checked for requested status cleanly
  res_norm <- normalize(
    res_no_pext,
    data.frame(subject = 1L, normalization = 2),
    parameters = "aucinf.obs",
    suffix = ".wt"
  )
  w_norm <- expect_warning(
    exclude(
      res_norm,
      FUN = exclude_nca_by_param(
        "span.ratio",
        min_thr = 2,
        affected_parameters = "aucinf.obs.wt"
      )
    ),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_identical(w_norm$missing_parameters, "span.ratio")
  expect_identical(w_norm$unchecked_parameters, "aucinf.obs.wt")
})

exclude_user_logical_fun <- function(x, ...) {
  rep(TRUE, nrow(x))
}

exclude_must_not_be_called <- function(x, ...) {
  rlang::abort("FUN should not be called on zero-row data.")
}

test_that("exclude() returns zero-row objects unchanged and preserves input checks", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  res <- pk.nca(PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE, half.life = TRUE)
  ))

  res_empty <- dplyr::filter(res, PPTESTCD == "zzz")
  conc_empty <- dplyr::filter(o_conc, subject == 999L)
  dose_empty <- dplyr::filter(o_dose, subject == 999L)
  conc_nogrp_empty <- dplyr::filter(PKNCAconc(d_conc, conc ~ time), time < 0)
  dose_nogrp_empty <- dplyr::filter(PKNCAdose(d_dose, dose ~ time), time < 0)

  # Every exported built-in rule from the package namespace works on empty results
  exported_rules <- expect_registry_members(
    sort(grep("^exclude_nca_", getNamespaceExports("PKNCA"), value = TRUE)),
    required = c(
      "exclude_nca_span.ratio",
      "exclude_nca_by_param",
      "exclude_nca_count_conc_measured"
    )
  )
  rule_args_map <- exclude_rules_multi_group_arguments()
  for (rule_name in exported_rules) {
    rule_args <- if (is.null(rule_args_map[[rule_name]])) {
      list()
    } else {
      rule_args_map[[rule_name]]
    }
    rule_fun <- do.call(getExportedValue("PKNCA", rule_name), rule_args)
    expect_no_message(
      expect_no_warning(
        expect_identical(exclude(res_empty, FUN = rule_fun), res_empty)
      )
    )
  }

  empty_objects <- list(
    results = res_empty,
    conc = conc_empty,
    dose = dose_empty,
    conc_nogrp = conc_nogrp_empty,
    dose_nogrp = dose_nogrp_empty
  )

  for (obj_name in names(empty_objects)) {
    x <- empty_objects[[obj_name]]

    # User function returning NA_character_ without reason
    expect_no_message(
      expect_no_warning(
        expect_identical(exclude(x, FUN = exclude_user_noop_fun), x)
      )
    )

    # FUN is not called on zero-row data (grouped or ungrouped)
    expect_no_message(
      expect_no_warning(
        expect_identical(exclude(x, FUN = exclude_must_not_be_called), x)
      )
    )

    # Logical-returning FUN with reason and empty mask with reason
    expect_no_message(
      expect_no_warning(
        expect_identical(
          exclude(x, reason = "a", FUN = exclude_user_logical_fun),
          x
        )
      )
    )
    expect_no_message(
      expect_no_warning(
        expect_identical(exclude(x, reason = "a", mask = logical(0)), x)
      )
    )

    # Input validation errors remain on empty data
    expect_error(
      exclude(x, reason = "a"),
      class = "pknca_error_mask_or_fun"
    )
    expect_error(
      exclude(
        x,
        reason = "a",
        mask = logical(0),
        FUN = exclude_user_noop_fun
      ),
      class = "pknca_error_mask_or_fun"
    )
    expect_error(
      exclude(x, reason = 1, FUN = exclude_user_noop_fun),
      class = "pknca_error_reason_type"
    )
    expect_error(
      exclude(x, reason = c("a", "b"), FUN = exclude_user_noop_fun),
      class = "pknca_error_reason_length"
    )
    expect_error(
      exclude(x, reason = "a", mask = TRUE),
      class = "pknca_error_mask_length"
    )

    x_no_col <- x
    x_no_col$columns$exclude <- NULL
    expect_error(
      exclude(x_no_col, FUN = exclude_user_noop_fun),
      class = "pknca_error_no_exclude_col"
    )
    expect_error(
      exclude(x_no_col, reason = "a", mask = logical(0)),
      class = "pknca_error_no_exclude_col"
    )

    x_bad_col <- x
    x_bad_col$columns$exclude <- "nonexistent_exclude"
    expect_error(
      exclude(x_bad_col, FUN = exclude_user_noop_fun),
      class = "pknca_error_exclude_col_missing"
    )
  }

  # Non-empty data with a logical-returning FUN still requires reason
  expect_error(
    exclude(o_conc, FUN = exclude_user_logical_fun),
    regexp = 'argument "reason" is missing'
  )
})

exclude_test_fun_char <- function(x, ...) {
  ifelse(x$time == 0, "from FUN", NA_character_)
}

exclude_test_fun_char_none <- function(x, ...) {
  rep(NA_character_, nrow(x))
}

exclude_test_fun_lgl <- function(x, ...) {
  x$time == 0
}

test_that("exclude() warns when reason is given with character-returning FUN and validates reason", {
  d_conc <- data.frame(
    subject = c(1, 1, 2, 2),
    time = c(0, 1, 0, 1),
    conc = c(0, 10, 0, 8)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)

  # When FUN returns character reasons and reason is given: one warning, FUN wins
  w <- expect_warning(
    res <- exclude(o_conc, reason = "my custom reason", FUN = exclude_test_fun_char),
    class = "pknca_warning_exclude_reason_unused"
  )
  expect_identical(res$data$exclude, c("from FUN", NA_character_, "from FUN", NA_character_))

  # Also warns even when FUN returns all NA_character_
  expect_warning(
    res_none <- exclude(o_conc, reason = "unused", FUN = exclude_test_fun_char_none),
    class = "pknca_warning_exclude_reason_unused"
  )
  expect_identical(res_none$data$exclude, rep(NA_character_, 4L))

  # No warning when reason is omitted
  expect_no_warning(
    res_no_reason <- exclude(o_conc, FUN = exclude_test_fun_char)
  )
  expect_identical(res_no_reason$data$exclude, c("from FUN", NA_character_, "from FUN", NA_character_))

  # Invalid reason still errors (without warning) even when FUN returns character
  expect_error(
    exclude(o_conc, reason = 12345, FUN = exclude_test_fun_char),
    class = "pknca_error_reason_type"
  )
  expect_error(
    exclude(o_conc, reason = c("a", "b"), FUN = exclude_test_fun_char),
    class = "pknca_error_reason_length"
  )

  # Logical-returning FUN uses reason with no warning
  expect_no_warning(
    res_lgl <- exclude(o_conc, reason = "my custom reason", FUN = exclude_test_fun_lgl)
  )
  expect_identical(
    res_lgl$data$exclude,
    c("my custom reason", NA_character_, "my custom reason", NA_character_)
  )
})
