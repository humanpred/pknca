test_that("every exported exclusion rule is registered, and only those", {
  rules <- pknca_exclude_rules()
  exported_rules <- sort(grep("^exclude_nca_", getNamespaceExports("PKNCA"), value = TRUE))
  expect_equal(rules$rule, exported_rules)
  expect_named(
    rules,
    c("rule", "description", "arguments", "callable_with_defaults", "options", "affected_parameters")
  )
  for (idx in seq_len(nrow(rules))) {
    current_rule <- rules$rule[idx]
    expect_match(rules$description[idx], "^Exclude based on \\S", info = current_rule)
    expect_equal(
      rules$arguments[[idx]]$argument,
      as.character(names(formals(getExportedValue("PKNCA", current_rule)))),
      info = current_rule
    )
    # Every argument is described
    expect_false(anyNA(rules$arguments[[idx]]$description), info = current_rule)
    # Every option a rule uses is a real option
    expect_true(all(rules$options[[idx]] %in% names(PKNCA.options())), info = current_rule)
  }
  # Exactly these rules need an argument to be created
  expect_equal(
    rules$rule[!rules$callable_with_defaults],
    c("exclude_nca_by_param", "exclude_nca_count_conc_measured")
  )
})

test_that("pknca_exclude_rules gives arguments, defaults, and options", {
  rules <- pknca_exclude_rules()
  get_rule <- function(rule) rules[rules$rule == rule, ]

  span_ratio <- get_rule("exclude_nca_span.ratio")
  expect_equal(span_ratio$description, "Exclude based on the half-life span ratio")
  expect_equal(
    span_ratio$arguments[[1]],
    data.frame(
      argument = "min.span.ratio",
      default = NA_character_,
      description = paste(
        "The minimum acceptable span ratio; if not provided, uses the",
        '"min.span.ratio" option recorded by pk.nca(), or',
        'PKNCA.options("min.span.ratio") when the rule is created.'
      )
    )
  )
  expect_true(span_ratio$callable_with_defaults)
  # The threshold falls back to its option, as it does in use
  expect_equal(span_ratio$options[[1]], "min.span.ratio")
  hl_affected <- exclude_nca_halflife_affected_parameters()
  expect_equal(span_ratio$affected_parameters[[1]], hl_affected)
  # Interval AUCs/AUMCs and parameters derived only from them are omitted;
  # parameters with another route to half.life (e.g. via lambda.z directly) stay
  expect_false(any(c(
    "aucint.inf.obs", "aucint.inf.pred",
    "aumcint.inf.obs", "aumcint.inf.pred",
    "aucivint.inf.obs", "aucivint.inf.pred",
    "aumcivint.inf.obs", "aumcivint.inf.pred",
    "cl.int.inf.obs", "cav.int.inf.obs", "mrt.int.inf.obs",
    "vss.int.inf.obs", "kel.int.inf.obs", "thalf.eff.int.inf.obs"
  ) %in% hl_affected))
  expect_true(all(c(
    "half.life", "lambda.z", "aucinf.obs", "aucinf.pred",
    "vz.int.inf.obs", "vz.int.inf.pred", "vz.ivint.inf.obs", "vz.ivint.inf.pred"
  ) %in% hl_affected))

  pext <- get_rule("exclude_nca_max.aucinf.pext")
  expect_equal(pext$options[[1]], "max.aucinf.pext")
  expect_equal(
    pext$affected_parameters[[1]],
    sort(unique(c(get.parameter.deps("aucinf.obs"), get.parameter.deps("aucinf.pred"))))
  )

  # A default in the function is not an option
  adj_r_squared <- get_rule("exclude_nca_min.hl.adj.r.squared")
  expect_equal(adj_r_squared$arguments[[1]]$default, "0.9")
  expect_equal(adj_r_squared$options[[1]], character())

  tobit_res <- get_rule("exclude_nca_max.hl.tobit.residual")
  expect_equal(tobit_res$arguments[[1]]$default, "NA")
  expect_true(tobit_res$callable_with_defaults)
  expect_equal(tobit_res$options[[1]], character())
  expect_equal(tobit_res$affected_parameters[[1]], hl_affected)

  adj_tobit_res <- get_rule("exclude_nca_max.hl.adj.tobit.residual")
  expect_equal(adj_tobit_res$arguments[[1]]$default, "NA")
  expect_true(adj_tobit_res$callable_with_defaults)
  expect_equal(adj_tobit_res$options[[1]], character())
  expect_equal(adj_tobit_res$affected_parameters[[1]], hl_affected)

  # Rules that need an argument have no defaults to describe
  by_param <- get_rule("exclude_nca_by_param")
  expect_equal(by_param$arguments[[1]]$argument, c("parameter", "min_thr", "max_thr", "affected_parameters"))
  expect_equal(by_param$arguments[[1]]$default, c(NA, "NULL", "NULL", "parameter"))
  expect_false(by_param$callable_with_defaults)
  expect_null(by_param$options[[1]])
  expect_null(by_param$affected_parameters[[1]])
  count.conc <- get_rule("exclude_nca_count_conc_measured")
  expect_equal(
    count.conc$arguments[[1]]$default[2],
    'c("^aucall", "^aucinf", "^aucint", "^auciv", "^auclast", "^aumc", "^sparse_auc")'
  )
  expect_null(count.conc$affected_parameters[[1]])

  tmax_0 <- get_rule("exclude_nca_tmax_0")
  expect_equal(nrow(tmax_0$arguments[[1]]), 0)
  expect_named(tmax_0$arguments[[1]], c("argument", "default", "description"))
})

test_that("the exclusion function describes itself", {
  # A threshold given by the user is not an option
  fun_given <- exclude_nca_span.ratio(min.span.ratio = 3)
  expect_equal(exclude_nca_options_used(fun_given), character())
  expect_equal(exclude_nca_affected_parameters(fun_given), exclude_nca_halflife_affected_parameters())
  expect_equal(
    exclude_nca_judged_by(fun_given),
    list(span.ratio = exclude_nca_halflife_affected_parameters())
  )
  fun_by_param <- exclude_nca_by_param("cmax", max_thr = 10, affected_parameters = c("tmax", "cmax"))
  expect_equal(exclude_nca_affected_parameters(fun_by_param), c("cmax", "tmax"))
  expect_named(exclude_nca_judged_by(fun_by_param), "cmax")
  expect_equal(sort(exclude_nca_judged_by(fun_by_param)$cmax), c("cmax", "tmax"))
  fun_count <- exclude_nca_count_conc_measured(min_count = 3, exclude_param_pattern = "^auclast$")
  expect_true("auclast" %in% exclude_nca_affected_parameters(fun_count))
  expect_false("aumclast" %in% exclude_nca_affected_parameters(fun_count))
  expect_equal(names(exclude_nca_judged_by(fun_count)), "count.conc.measured")

  # Every registered rule's `parameters` entry agrees with `pknca_judged_by`
  registry <- get("exclude_rules", envir = .PKNCAEnv)
  rules <- pknca_exclude_rules()
  for (idx in seq_len(nrow(rules))) {
    rule_name <- rules$rule[idx]
    reg_params <- sort(registry[[rule_name]]$parameters)
    if (rules$callable_with_defaults[idx]) {
      rule_fun <- getExportedValue("PKNCA", rule_name)()
      expect_equal(
        sort(names(exclude_nca_judged_by(rule_fun))),
        reg_params,
        info = rule_name
      )
    } else if (identical(rule_name, "exclude_nca_count_conc_measured")) {
      expect_equal(
        sort(names(exclude_nca_judged_by(exclude_nca_count_conc_measured(min_count = 1)))),
        reg_params
      )
    } else if (identical(rule_name, "exclude_nca_by_param")) {
      expect_equal(reg_params, character())
    }
  }
})

test_that("pknca_register_exclude_rule checks what it registers", {
  expect_error(pknca_register_exclude_rule(name = "not_a_rule", description = "Exclude based on x"))
  expect_error(pknca_register_exclude_rule(name = "exclude_nca_x", description = "Removes x"))
  # Argument descriptions are named and not empty
  expect_error(
    pknca_register_exclude_rule(name = "exclude_nca_x", description = "Exclude based on x", arguments = "unnamed")
  )
  expect_error(
    pknca_register_exclude_rule(name = "exclude_nca_x", description = "Exclude based on x", arguments = c(x = ""))
  )
})

# A PKNCAresults object with one row for every NCA parameter, used to confirm
# that each rule excludes exactly the parameters it says it can
exclude_rules_fixture <- function() {
  o_conc <- PKNCAconc(data.frame(conc = c(1, 2, 1), time = 0:2, subject = 1), conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, cmax = TRUE))
  parameters <- setdiff(names(get.interval.cols()), c("start", "end"))
  result <-
    data.frame(
      subject = 1, start = 0, end = Inf,
      PPTESTCD = parameters, PPORRES = 0, exclude = NA_character_
    )
  PKNCAresults(result = result, data = o_data, exclude = "exclude")
}

# Fixtures for the rules that judge a subject against the other subjects of
# its group rather than a parameter against a threshold, each built so that
# the rule excludes one subject with a row for every NCA parameter
exclude_rules_group_fixtures <-
  list(
    # Subject 6 has no sample in the Tmax range of the group (see
    # tmax_coverage_conc())
    exclude_nca_tmax_coverage = function() {
      o_conc <- PKNCAconc(tmax_coverage_conc(), conc ~ time | subject, time.nominal = "time_nominal")
      o_dose <- PKNCAdose(data.frame(subject = 1:6, time = 0, dose = 1), dose ~ time | subject, route = "extravascular")
      o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, cmax = TRUE))
      parameters <- setdiff(names(get.interval.cols()), c("start", "end"))
      result <-
        rbind(
          data.frame(subject = 1:5, start = 0, end = 24, PPTESTCD = "tmax", PPORRES = c(1, 1, 2, 2, 2), exclude = NA_character_),
          data.frame(subject = 6, start = 0, end = 24, PPTESTCD = parameters, PPORRES = ifelse(parameters == "tmax", 8, 0), exclude = NA_character_)
        )
      PKNCAresults(result = result, data = o_data, exclude = "exclude")
    }
  )

# The parameters an exclusion function actually excludes on the fixture.  Every
# rule without a fixture of its own in exclude_rules_group_fixtures compares a
# parameter to a threshold, so an extremely low or an extremely high value of
# every parameter triggers it.
excluded_on_fixture <- function(rule_fun, fixture, rule) {
  if (rule %in% names(exclude_rules_group_fixtures)) {
    group_excluded <- suppressWarnings(exclude(exclude_rules_group_fixtures[[rule]](), FUN = rule_fun))
    return(sort(unique(group_excluded$result$PPTESTCD[!is.na(group_excluded$result$exclude)])))
  }
  excluded <- character()
  for (current_value in c(-1e300, 1e300)) {
    current_fixture <- fixture
    current_fixture$result$PPORRES <- current_value
    current_excluded <- exclude(current_fixture, FUN = rule_fun)
    excluded <- c(excluded, current_excluded$result$PPTESTCD[!is.na(current_excluded$result$exclude)])
  }
  sort(unique(excluded))
}

test_that("each rule created with its defaults excludes exactly its listed parameters", {
  rules <- pknca_exclude_rules()
  fixture <- exclude_rules_fixture()
  # Rules whose default threshold is NA intentionally exclude nothing by default
  default_noop_rules <- c("exclude_nca_max.hl.tobit.residual", "exclude_nca_max.hl.adj.tobit.residual")
  callable_rules <- expect_registry_members(
    rules$rule[rules$callable_with_defaults],
    required = "exclude_nca_min.hl.r.squared"
  )
  for (rule_name in callable_rules) {
    idx <- match(rule_name, rules$rule)
    rule_fun <- getExportedValue("PKNCA", rule_name)()
    expected <- if (rule_name %in% default_noop_rules) character() else rules$affected_parameters[[idx]]
    expect_equal(excluded_on_fixture(rule_fun, fixture, rule_name), expected, info = rule_name)
  }
})

test_that("every rule's affected-parameter attribute is what it excludes", {
  # Rules that need arguments (or default to NA) are given thresholds here, so
  # that every registered rule is checked
  arguments <-
    list(
      exclude_nca_by_param = list(parameter = "span.ratio", min_thr = 2, affected_parameters = c("span.ratio", "half.life")),
      exclude_nca_count_conc_measured = list(min_count = 3),
      exclude_nca_max.hl.tobit.residual = list(max.hl.tobit.residual = 1),
      exclude_nca_max.hl.adj.tobit.residual = list(max.hl.adj.tobit.residual = 1)
    )
  fixture <- exclude_rules_fixture()
  registered <- names(get("exclude_rules", envir = .PKNCAEnv))
  expect_true(all(names(arguments) %in% registered))
  for (rule in registered) {
    rule_args <- if (is.null(arguments[[rule]])) list() else arguments[[rule]]
    rule_fun <- do.call(getExportedValue("PKNCA", rule), rule_args)
    expect_equal(
      excluded_on_fixture(rule_fun, fixture, rule),
      exclude_nca_affected_parameters(rule_fun),
      info = rule
    )
  }
})
