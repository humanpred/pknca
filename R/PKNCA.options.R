# Options for use within the code for setting and getting PKNCA default options. ####

# Validate a scalar option that accepts a logical or coerces a scalar to
# logical with a warning.
check_coercible_flag_option <- function(
  x,
  name,
  error_subclass,
  warning_class,
  call = rlang::caller_env()
) {
  abort_check(
    checkmate::check_scalar(x, na.ok = FALSE),
    .var.name = name,
    class = option_error_class(name),
    call = call
  )
  if (!is.logical(x)) {
    x <- as.logical(x)
    if (is.na(x)) {
      rlang::abort(
        sprintf("Could not convert %s to a logical value", name),
        class = option_error_class(name, subclass = error_subclass),
        call = call
      )
    } else {
      rlang::warn(
        sprintf("Converting %s to a logical value: %s", name, x),
        class = warning_class
      )
    }
  }
  x
}

# Validate one scalar element of conc.na or conc.blq: an allowed keyword or a
# finite number.
check_conc_option_scalar <- function(
  x,
  name,
  allowed_words,
  call = rlang::caller_env()
) {
  opt_slug <- gsub(".", "_", name, fixed = TRUE)
  abort_check(
    checkmate::check_scalar(x, na.ok = FALSE),
    .var.name = name,
    class = option_error_class(name),
    call = call
  )
  if (is.factor(x)) {
    rlang::warn(
      sprintf("%s may not be a factor; attempting conversion", name),
      class = paste0("pknca_warning_", opt_slug, "_factor")
    )
    x <- as.character(x)
  }
  if (tolower(x) %in% allowed_words) {
    x <- tolower(x)
  } else if (is.numeric(x)) {
    if (is.infinite(x)) {
      rlang::abort(
        sprintf("When a number, %s must be finite", name),
        class = option_error_class(
          name,
          subclass = paste0("pknca_error_", opt_slug, "_infinite")
        ),
        call = call
      )
    } else if (x < 0) {
      rlang::warn(
        sprintf("%s is usually not < 0", name),
        class = paste0("pknca_warning_", opt_slug, "_negative")
      )
    }
  } else {
    words_text <- paste(sprintf("'%s'", allowed_words), collapse = " or ")
    rlang::abort(
      sprintf(
        "%s must either be a finite number or the text %s",
        name,
        words_text
      ),
      class = option_error_class(
        name,
        subclass = paste0("pknca_error_", opt_slug, "_invalid")
      ),
      call = call
    )
  }
  x
}

# The default `single.dose.aucs` table, cached in the registry cache so it is
# built once per state of the parameter registry.
default_single_dose_aucs <- function() {
  all_intervals <- get.interval.cols()
  cached <-
    interval_cols_cache_get("default_single_dose_aucs", all_intervals)
  if (!is.null(cached)) {
    return(cached)
  }
  value <- PKNCA_options_defaults("single.dose.aucs")
  interval_cols_cache_set("default_single_dose_aucs", value, all_intervals)
  value
}

# Plain unnamed list of column vectors of a data.frame (dropping class, names,
# row.names, and any extra attributes).
df_column_values <- function(x) {
  attributes(x) <- NULL
  x
}

# TRUE when `x` matches the default `single.dose.aucs` table, normalizing
# against the current parameter registry so registering a new parameter via
# `add.interval.col()` does not make an untouched global option look custom.
is_default_single_dose_aucs <- function(x) {
  default_tbl <- default_single_dose_aucs()
  if (identical(x, default_tbl)) {
    return(TRUE)
  }
  if (!is.data.frame(x) || nrow(x) != nrow(default_tbl)) {
    return(FALSE)
  }
  if (identical(names(x), names(default_tbl)) &&
      !identical(df_column_values(x), df_column_values(default_tbl))) {
    return(FALSE)
  }
  identical(check.interval.specification(x), default_tbl)
}

# Re-signal an interval-specification error as an invalid single.dose.aucs
# option error while keeping the original interval error class, message, and
# parent condition.
rethrow_single_dose_aucs_error <- function(e) {
  orig_classes <- setdiff(
    class(e),
    c("rlang_error", "simpleError", "error", "condition")
  )
  rlang::abort(
    conditionMessage(e),
    class = option_error_class("single.dose.aucs", subclass = orig_classes),
    parent = e
  )
}

# `adj.r.squared.factor` and `r.squared.factor` are checked identically; only
# the r-squared they act on and the wording of their messages differ.  `NA`
# means "do not select on this r-squared" (see `pk.calc.half.life()`).
check_r_squared_factor_option <- function(x, default=FALSE, description=FALSE, name) {
  adj <- name == "adj.r.squared.factor"
  r_squared <- if (adj) "adjusted r^2" else "r^2"
  if (description) {
    rationale <-
      if (adj) {
        "It allows for more data points to be preferred in the calculation of half-life."
      } else {
        paste(
          "Unlike the adjusted r^2, the r^2 does not reward more data points,",
          "so it generally selects fewer of them."
        )
      }
    return(paste0(
      "During the calculation of lambda.z, all candidate regressions with an ",
      r_squared, " within ", name, " of the best ", r_squared,
      " are considered acceptable, and the acceptable regression using the",
      " most data points is selected.  ", rationale,
      "  Setting either of adj.r.squared.factor and r.squared.factor takes",
      " the other out of use, so exactly one of them is ever in use; setting",
      " this one to NA therefore selects on the other r-squared."
    ))
  }
  if (default)
    return(if (adj) 0.0001 else NA_real_)
  abort_check(
    checkmate::check_number(x, na.ok = TRUE),
    .var.name = name,
    class = option_error_class(name)
  )
  if (is.na(x)) {
    return(NA_real_)
  }
  if (x <= 0 || x >= 1) {
    rlang::abort(
      paste(name, "must be between 0 and 1, exclusive"),
      class = option_error_class(
        name,
        subclass = paste0("pknca_error_", name, "_out_of_bounds")
      )
    )
  }

  if (x > 0.01) {
    rlang::warn(
      paste(name, "is usually <0.01"),
      class = paste0("pknca_warning_", if (adj) "adj_r2" else "r2", "_factor_large")
    )
  }
  x
}

# adj.r.squared.factor and r.squared.factor are two ways of asking for the same
# half-life point selection, so exactly one of them is ever in use.  Setting one
# takes the other out of use, and setting one to NA hands the selection to the
# other, which takes the standard tolerance when it does not have one.  `x` holds
# both values and `name` is the one that was just set.
pair_r_squared_factors <- function(x, name) {
  other <-
    if (name == "adj.r.squared.factor") "r.squared.factor" else "adj.r.squared.factor"
  if (!is.na(x[[name]])) {
    x[[other]] <- NA_real_
  } else if (is.na(x[[other]])) {
    x[[other]] <- .PKNCA.option.check$adj.r.squared.factor(default = TRUE)
  }
  x
}

# Apply any adj.r.squared.factor / r.squared.factor entries from `options` onto
# `base` in the order they appear in `names(options)`, pairing each entry via
# `pair_r_squared_factors()` so the later one set wins (matching
# `PKNCA.options()`).
apply_r_squared_factor_options <- function(options = list(),
                                           base = PKNCA.options(),
                                           check = TRUE) {
  if (inherits(options, "pknca_options_merged")) {
    return(list(
      adj.r.squared.factor = options[["adj.r.squared.factor"]],
      r.squared.factor = options[["r.squared.factor"]]
    ))
  }
  factors <- list(
    adj.r.squared.factor = base$adj.r.squared.factor,
    r.squared.factor = base$r.squared.factor
  )
  opt_names <- names(options)
  if (!is.null(opt_names)) {
    for (i in which(opt_names %in% c("adj.r.squared.factor", "r.squared.factor"))) {
      n <- opt_names[[i]]
      val <- options[[i]]
      factors[[n]] <-
        if (check) {
          PKNCA.options(name = n, value = val, check = TRUE)
        } else if (length(val) == 1 && is.na(val)) {
          NA_real_
        } else {
          val
        }
      factors <- pair_r_squared_factors(factors, n)
    }
  }
  factors
}

# Verify that max.hl.points is strictly greater than min.hl.points.
assert_hl_points_order <- function(
  min.hl.points,
  max.hl.points,
  class = c(
    "pknca_error_max_hl_points_not_above_min",
    "pknca_error_invalid_option_hl_points",
    "pknca_error_invalid_option"
  ),
  call = rlang::caller_env()
) {
  if (max.hl.points <= min.hl.points) {
    rlang::abort(
      sprintf(
        "max.hl.points (%g) must be more than min.hl.points (%g)",
        max.hl.points,
        min.hl.points
      ),
      class = class,
      call = call
    )
  }
  invisible(NULL)
}

# Validate a named list of PKNCA options, optionally updating `base` (as
# PKNCA.options() does when setting options).  Returns the validated options
# (merged into `base` when `base` is given).
validate_pknca_options <- function(
  options,
  base = NULL,
  unknown_class = "pknca_error_invalid_option_check",
  call = rlang::caller_env()
) {
  if (is.null(base)) {
    abort_check(
      checkmate::check_list(
        x = options,
        names = if (length(options) > 0) "named" else NULL
      ),
      .var.name = "options",
      class = c(unknown_class, "pknca_error_invalid_option"),
      call = call
    )
  }
  if (length(options) == 0) {
    return(if (is.null(base)) options else base)
  }
  opt_names <- names(options)
  bad_opts <- setdiff(opt_names, names(.PKNCA.option.check))
  if (length(bad_opts) > 0) {
    rlang::abort(
      sprintf(
        "Invalid setting for PKNCA: %s",
        paste(bad_opts, collapse = ", ")
      ),
      class = unknown_class,
      call = call
    )
  }
  out <- if (is.null(base)) list() else base
  for (i in seq_along(options)) {
    n <- opt_names[[i]]
    # Single-bracket assignment preserves NULL-valued options in the list
    out[n] <- list(.PKNCA.option.check[[n]](options[[i]]))
    if (!is.null(base) &&
        n %in% c("adj.r.squared.factor", "r.squared.factor")) {
      out <- pair_r_squared_factors(out, n)
    }
  }
  if (any(c("min.hl.points", "max.hl.points") %in% opt_names) &&
      all(c("min.hl.points", "max.hl.points") %in% names(out))) {
    assert_hl_points_order(
      min.hl.points = out$min.hl.points,
      max.hl.points = out$max.hl.points,
      call = call
    )
  }
  out
}

# Merge a per-analysis option list over `base` (the current global options by
# default), pairing `adj.r.squared.factor` and `r.squared.factor` the way
# `PKNCA.options()` does when they are set.
merge_pknca_options <- function(options = list(), base = PKNCA.options()) {
  if (length(options) == 0L) {
    return(base)
  }
  merged <- base
  merged[names(options)] <- options
  r2_factors <-
    apply_r_squared_factor_options(
      options = options,
      base = base,
      check = FALSE
    )
  merged[names(r2_factors)] <- r2_factors
  merged
}

# Mark a complete, already-validated option list so PKNCA.choose.option() and
# apply_r_squared_factor_options() read values directly without re-checking.
# Only transient working copies carry this class; stored user-visible option
# lists remain plain lists.  When `user_names` is given, it records which
# option names were explicitly supplied by the user.
mark_pknca_options_merged <- function(options, user_names = NULL) {
  if (is.null(user_names)) {
    structure(options, class = "pknca_options_merged")
  } else {
    structure(
      options,
      class = "pknca_options_merged",
      pknca_user_options = user_names
    )
  }
}

# Remove the internal `pknca_options_merged` marker before passing options to
# user-defined code so any edits it makes are still validated on read.
unmark_pknca_options <- function(options) {
  if (inherits(options, "pknca_options_merged")) {
    attr(options, "pknca_user_options") <- NULL
    unclass(options)
  } else {
    options
  }
}

# TRUE when `fun_name` names a function defined in the PKNCA namespace.
is_pknca_pkg_fun_name <- function(fun_name) {
  is.character(fun_name) &&
    length(fun_name) == 1L &&
    !is.na(fun_name) &&
    exists(fun_name, envir = topenv(), mode = "function", inherits = FALSE)
}

.PKNCA.option.check <- list(
  adj.r.squared.factor=function(x, default=FALSE, description=FALSE) {
    check_r_squared_factor_option(
      x, default=default, description=description, name="adj.r.squared.factor"
    )
  },
  r.squared.factor=function(x, default=FALSE, description=FALSE) {
    check_r_squared_factor_option(
      x, default=default, description=description, name="r.squared.factor"
    )
  },
  max.missing=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "The maximum fraction of the data that may be missing ('NA') to",
        "calculate summary statistics with the business.* functions."))
    if (default)
      return(0.5)
    abort_check(
      checkmate::check_number(x),
      .var.name = "max.missing",
      class = option_error_class("max.missing")
    )
    if (x < 0 || x >= 1) {
      rlang::abort(
        "max.missing must be between 0 and 1",
        class = option_error_class(
          "max.missing",
          subclass = "pknca_error_max.missing_out_of_bounds"
        )
      )
    }
    if (x > 0.5) {
      rlang::warn("max.missing is usually <= 0.5", class = "pknca_warning_max_missing_large")
    }
    x
  },
  auc.method=function(x, default=FALSE, description=FALSE) {
    choices <- eval(formals(assert_aucmethod)$method)
    if (description)
      return(paste(
        "The method used to calculate the AUC and related statistics.",
        "Options are:",
        paste0('"', choices, '"', collapse = ", ")
      ))
    if (default)
      return(choices[1])
    assert_aucmethod(x)
  },
  conc.na=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "How should missing ('NA') concentration values be handled?  See",
        "help for 'clean.conc.na' for how to use this option."))
    if (default)
      return("drop")
    if (is.atomic(x) && length(x) == 1 && is.na(x)) {
      rlang::abort(
        "conc.na must not be NA",
        class = option_error_class(
          "conc.na",
          subclass = "pknca_error_conc_na_is_na"
        )
      )
    }
    check_conc_option_scalar(x, name = "conc.na", allowed_words = "drop")
  },
  conc.blq=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "How should below the limit of quantification (zero, 0) concentration",
        "values be handled?  See help for 'clean.conc.blq' for how to use",
        "this option."))
    if (default)
      return(list(first="keep",
                  middle="drop",
                  last="keep"))
    if (is.list(x)) {
      tfirst_names <- c("first", "last", "middle")
      tmax_names <- c("before.tmax", "after.tmax")

      are.names.mixed <-
        any(names(x) %in% tfirst_names) & any(names(x) %in% tmax_names)
      extra.names <- setdiff(names(x), c(tfirst_names, tmax_names))
      missing.names <- if (any(names(x) %in% tfirst_names)) {
        setdiff(tfirst_names, names(x))
      } else {
        setdiff(tmax_names, names(x))
      }
      duplicated.names <- names(x)[duplicated(names(x))]
      if (are.names.mixed) {
        rlang::abort(
          paste0(
            "When given as a list, prevent mixing arguments of different ",
            "BLQ strategies.\n Either define 'first', 'middle' and 'last' ",
            "or 'before.tmax' and 'after.tmax'."
          ),
          class = option_error_class(
            "conc.blq",
            subclass = "pknca_error_conc_blq_mixed_names"
          )
        )
      }
      if (length(extra.names) != 0) {
        rlang::abort(
          paste0(
            "When given as a list, conc.blq must only have elements named ",
            "'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'."
          ),
          class = option_error_class(
            "conc.blq",
            subclass = "pknca_error_conc_blq_extra_names"
          )
        )
      }
      if (length(missing.names) != 0) {
        rlang::abort(
          paste0(
            "When given as a list, conc.blq must include all elements named ",
            "'first', 'middle' and 'last' or 'before.tmax' and 'after.tmax'."
          ),
          class = option_error_class(
            "conc.blq",
            subclass = "pknca_error_conc_blq_missing_names"
          )
        )
      }
      if (length(duplicated.names) != 0) {
        rlang::abort(
          "When given as a list, conc.blq should not have duplicated names",
          class = option_error_class(
            "conc.blq",
            subclass = "pknca_error_conc_blq_duplicated_names"
          )
        )
      }
      # After the names are confirmed, confirm each value.
      x <- lapply(
        x,
        check_conc_option_scalar,
        name = "conc.blq",
        allowed_words = c("drop", "keep"),
        call = rlang::current_env()
      )
    } else {
      x <- check_conc_option_scalar(
        x,
        name = "conc.blq",
        allowed_words = c("drop", "keep")
      )
    }
    x
  },
  debug = function(x, default = FALSE, description = FALSE) {
    if (description) {
      return("Enable PKNCA debugging mode (not for production use)")
    }
    if (default) {
      return(FALSE)
    }
    abort_check(
      checkmate::check_flag(x),
      .var.name = "debug",
      class = option_error_class("debug")
    )
    x
  },
  first.tmax=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "If there is more than one time point with the maximum value (Cmax or ERmax),",
        "which time should be selected for Tmax/ERTmax?  If 'TRUE', the first will be selected.",
        "If 'FALSE', the last will be selected."
      ))
    if (default)
      return(TRUE)

    check_coercible_flag_option(
      x,
      name = "first.tmax",
      error_subclass = "pknca_error_first_tmax_not_logical",
      warning_class = "pknca_warning_first_tmax_converted"
    )
  },
  first.tmin=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "If there is more than one time point with the minimum value (Cmin),",
        "which time should be selected for Tmin?  If 'TRUE', the first will be selected.",
        "If 'FALSE', the last will be selected."
      ))
    if (default)
      return(TRUE)
    check_coercible_flag_option(
      x,
      name = "first.tmin",
      error_subclass = "pknca_error_first_tmin_not_logical",
      warning_class = "pknca_warning_first_tmin_converted"
    )
  },
  allow.tmax.in.half.life=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "Should the concentration and time at Tmax be allowed in the",
        "half-life calculation?  'TRUE' is yes and 'FALSE' is no."))
    if (default)
      return(FALSE)
    check_coercible_flag_option(
      x,
      name = "allow.tmax.in.half.life",
      error_subclass = "pknca_error_allow_tmax_hl_not_logical",
      warning_class = "pknca_warning_allow_tmax_hl_converted"
    )
  },

  keep_interval_cols = function(x, default = FALSE, description = FALSE) {
    if (description)
      return("What additional columns from the intervals should be kept in the results?")
    if (default)
      return(NULL)
    if (is.null(x)) {
      return(NULL)
    }
    abort_check(
      checkmate::check_names(x),
      .var.name = "keep_interval_cols",
      class = option_error_class("keep_interval_cols")
    )
    x
  },

  min.hl.points=function(x, default=FALSE, description=FALSE) {
    if (description)
      return("What is the minimum number of points required to calculate half-life?")
    if (default)
      return(3)
    abort_check(
      checkmate::check_number(x, lower = 2, finite = TRUE, na.ok = FALSE),
      .var.name = "min.hl.points",
      class = option_error_class("min.hl.points")
    )
    abort_invalid(
      !is.numeric(x),
      "min.hl.points",
      "Must be a numeric value",
      class = option_error_class("min.hl.points")
    )

    if (min(x %% 1, 1 - (x %% 1)) >
        100*.Machine$double.eps) {
      rlang::warn(
        "Non-integer given for min.hl.points; rounding to nearest integer",
        class = "pknca_warning_min_hl_points_noninteger"
      )
      x <- round(x)
    }
    x
  },
  max.hl.points=function(x, default=FALSE, description=FALSE) {
    if (description)
      return("What is the maximum number of points that automatic point selection may use for half-life?  It must be more than min.hl.points.")
    if (default)
      return(Inf)
    # min.hl.points is at least 2, and this must be more than it
    abort_check(
      checkmate::check_number(x, lower = 3, na.ok = FALSE),
      .var.name = "max.hl.points",
      class = option_error_class("max.hl.points")
    )
    abort_invalid(
      !is.numeric(x),
      "max.hl.points",
      "Must be a numeric value",
      class = option_error_class("max.hl.points")
    )
    if (is.finite(x) && min(x %% 1, 1 - (x %% 1)) > 100*.Machine$double.eps) {
      rlang::warn(
        "Non-integer given for max.hl.points; rounding to nearest integer",
        class = "pknca_warning_max_hl_points_noninteger"
      )
      x <- round(x)
    }
    x
  },
  min.hl.start.time=function(x, default=FALSE, description=FALSE) {
    if (description)
      return("What is the earliest time at which automatic point selection may start the half-life (0 does not restrict it)?")
    if (default)
      return(0)
    abort_check(
      checkmate::check_number(x, lower = 0, finite = TRUE, na.ok = FALSE),
      .var.name = "min.hl.start.time",
      class = option_error_class("min.hl.start.time")
    )
    x
  },
  min.span.ratio=function(x, default=FALSE, description=FALSE) {
    if (description) {
      return(paste(
        "What is the minimum span ratio required to consider a half-life",
        "valid? pk.nca() records this option in the results for",
        "exclude_nca_span.ratio()."
      ))
    }
    if (default)
      return(2)
    abort_check(
      checkmate::check_number(x, finite = TRUE, na.ok = FALSE),
      .var.name = "min.span.ratio",
      class = option_error_class("min.span.ratio")
    )
    if (x <= 0) {
      rlang::abort(
        "min.span.ratio must be > 0",
        class = option_error_class(
          "min.span.ratio",
          subclass = "pknca_error_min_span_ratio_range"
        )
      )
    }
    if (x < 2)
      rlang::warn("min.span.ratio is usually >= 2", class = "pknca_warning_min_span_ratio_small")
    x
  },
  max.aucinf.pext=function(x, default=FALSE, description=FALSE) {
    if (description) {
      return(paste(
        "What is the maximum percent extrapolation to consider an AUCinf",
        "valid? pk.nca() records this option in the results for",
        "exclude_nca_max.aucinf.pext()."
      ))
    }
    if (default)
      return(20)
    abort_check(
      checkmate::check_number(x, finite = TRUE, na.ok = FALSE),
      .var.name = "max.aucinf.pext",
      class = option_error_class("max.aucinf.pext")
    )
    if (x <= 0 || x > 100) {
      rlang::abort(
        "max.aucinf.pext must be > 0 and <= 100",
        class = option_error_class(
          "max.aucinf.pext",
          subclass = "pknca_error_max_aucinf_pext_range"
        )
      )
    }
    if (x > 25) {
      rlang::warn("max.aucinf.pext is usually <=25", class = "pknca_warning_max_aucinf_pext_large")
    }
    if (x < 1) {
      rlang::warn(
        "max.aucinf.pext is on the percent not ratio scale, value given is <1%",
        class = "pknca_warning_max_aucinf_pext_small"
      )
    }
    x
  },
  min.hl.r.squared=function(x, default=FALSE, description=FALSE) {
    if (description) {
      return(paste(
        "What is the minimum r-squared value to consider a half-life",
        "calculation valid? pk.nca() records this option in the results for",
        "exclude_nca_min.hl.r.squared()."
      ))
    }
    if (default)
      return(0.9)
    abort_check(
      checkmate::check_number(x),
      .var.name = "min.hl.r.squared",
      class = option_error_class("min.hl.r.squared")
    )
    if (x <= 0 || x >= 1) {
      rlang::abort(
        "min.hl.r.squared must be between 0 and 1, exclusive",
        class = option_error_class(
          "min.hl.r.squared",
          subclass = "pknca_error_min_hl_r2_out_of_bounds"
        )
      )
    }

    if (x < 0.9) {
      rlang::warn("min.hl.r.squared is usually >= 0.9", class = "pknca_warning_min_hl_r2_small")
    }
    x
  },

  progress = function(x, default = FALSE, description = FALSE) {
    if (description)
      return("A value to pass to purrr::pmap(.progress = ) to create a progress bar while running")
    if (default) {
      return(TRUE)
    }
    valid_progress <-
      isTRUE(checkmate::check_flag(x)) ||
      isTRUE(checkmate::check_string(x)) ||
      (
        is.list(x) &&
          !is.data.frame(x) &&
          (length(x) == 0 || isTRUE(checkmate::check_names(names(x))))
      )
    if (!valid_progress) {
      rlang::abort(
        paste(
          "progress must be TRUE, FALSE, a single character string, or a",
          "named list"
        ),
        class = option_error_class("progress")
      )
    }
    x
  },

  tau.choices=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "What values for tau (repeating interdose interval) should be",
        "considered when attempting to automatically determine the intervals",
        "for multiple dosing?  See 'choose.auc.intervals' and 'find.tau' for",
        "more information.  'NA' means automatically look at any potential",
        "interval."))
    if (default)
      return(NA)
    if (identical(x, NA)) {
      return(x)
    }
    # NA mixed into a numeric vector is not allowed
    if (length(x) > 1 && anyNA(x)) {
      rlang::abort(
        "tau.choices may not include NA and be a vector",
        class = option_error_class(
          "tau.choices",
          subclass = "pknca_error_tau_choices_na_in_vector"
        )
      )
    }
    abort_check(
      checkmate::check_numeric(
        x,
        finite = TRUE,
        any.missing = FALSE,
        min.len = 1
      ),
      .var.name = "tau.choices",
      class = option_error_class("tau.choices")
    )
    if (any(x <= 0)) {
      rlang::abort(
        "tau.choices must be positive (> 0)",
        class = option_error_class("tau.choices")
      )
    }
    if (!is.vector(x)) {
      rlang::warn(
        "tau.choices must be a vector, converting",
        class = "pknca_warning_tau_choices_not_vector"
      )
      x <- as.vector(x)
    }
    x
  },
  auto.interval.method=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "When automatically determining the intervals, where do the parameters",
        "to calculate come from?  'builder' asks 'pknca_interval_table' for",
        "the parameters that suit each interval's context, except that",
        "single-dose data still use 'single.dose.aucs' when the user has set",
        "it (as the argument to 'choose.auc.intervals', in",
        "'PKNCAdata(options = )', or via 'PKNCA.options' to a value other than",
        "the default).  'legacy' uses the parameter lists PKNCA used before",
        "that was available:  the 'single.dose.aucs' option for single-dose",
        "data (including its default value), and AUClast, Cmax, and Tmax for",
        "each interval of multiple-dose data.  Only the choice of parameters",
        "differs; the intervals themselves are found the same way either way.",
        "See 'choose.auc.intervals' for more information."))
    if (default)
      return("builder")
    match_option_choice(
      x,
      choices = c("builder", "legacy"),
      name = "auto.interval.method"
    )
  },
  auto.interval.tolerance=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "When automatically determining the intervals, how far from the",
        "boundary of an interval may a sample be drawn and still count as the",
        "sample at that boundary?  It is given as a fraction of the interval's",
        "length (the dosing interval, tau, for a dosing interval), so that a",
        "trough drawn at 167.5 hours still ends an interval nominally ending",
        "at 168 hours.  See 'choose.auc.intervals' for more information."))
    if (default)
      return(0.05)
    abort_check(
      checkmate::check_number(x, lower = 0, upper = 1),
      .var.name = "auto.interval.tolerance",
      class = option_error_class("auto.interval.tolerance")
    )
    x
  },
  single.dose.aucs=function(x, default=FALSE, description=FALSE) {
    if (description)
      return(paste(
        "When data is single-dose, what intervals should be used?  When set",
        "by the user (passed to 'choose.auc.intervals', in",
        "'PKNCAdata(options = )', or set via 'PKNCA.options' to a value other",
        "than the default), those intervals are used as given for single-dose",
        "data, shifted to the dose time with no automatic imputation added,",
        "across all routes and sparse designs.  When left at its default under",
        "'auto.interval.method = \"builder\"' (the default), automatic",
        "single-dose intervals come from 'pknca_interval_table' instead;",
        "because setting 'PKNCA.options(single.dose.aucs = )' to the exact",
        "default value cannot be told apart from not setting it, set",
        "'auto.interval.method = \"legacy\"' to use the default",
        "'single.dose.aucs' table."))
    if (default) {
      # It is good to put this through the specification checker in case they
      # get out of sync during development.  (A free test case!)
      x <- data.frame(
        start=0,
        end=c(24, Inf),
        auclast=c(TRUE, FALSE),
        aucinf.obs=c(FALSE, TRUE),
        half.life=c(FALSE, TRUE),
        tmax=c(FALSE, TRUE),
        cmax=c(FALSE, TRUE))
    }
    if (is.null(x)) {
      abort_check(
        checkmate::check_data_frame(x),
        .var.name = "single.dose.aucs",
        class = option_error_class("single.dose.aucs")
      )
    }
    tryCatch(
      check.interval.specification(x),
      error = rethrow_single_dose_aucs_error
    )
  },
  allow_partial_missing_units = function(x, default = FALSE, description = FALSE) {
    if (description)
      return("When using unit assignment and conversions, should some units be allowed to be missing?")
    if (default) {
      return(FALSE)
    }
    abort_check(
      checkmate::check_flag(x),
      .var.name = "allow_partial_missing_units",
      class = option_error_class("allow_partial_missing_units")
    )
    x
  },

  auto_convert_units = function(x, default = FALSE, description = FALSE) {
    if (description)
      return(paste(
        "Should units tables convert volumes and clearances to conventional",
        "units (\"L\" and \"L/<time>\", or \"mL/kg\" and \"mL/kg/<time>\"",
        "for a dose per kg) and the fraction excreted to a fraction?"
      ))
    if (default) {
      return(TRUE)
    }
    abort_check(
      checkmate::check_flag(x),
      .var.name = "auto_convert_units",
      class = option_error_class("auto_convert_units")
    )
    x
  },

  hl_method = function(x, default = FALSE, description = FALSE) {
    choices <- c("log-linear", "tobit")
    if (description)
      return(paste(
        "The method used to calculate the half-life and related parameters.",
        "Options are:",
        paste0('"', choices, '"', collapse = ", ")
      ))
    if (default)
      return(choices[1])
    match_option_choice(x, choices = choices, name = "hl_method")
  },

  sparse_lambda_z_se = function(x, default = FALSE, description = FALSE) {
    choices <- c("delta", "none")
    if (description)
      return(paste(
        "How the standard error of a sparse AUCinf,obs or AUMCinf,obs accounts for",
        "the estimated lambda.z:  \"delta\" (the default) adds its uncertainty with",
        "the delta method, and \"none\" treats it as known (Yuan 1993).  Options are:",
        paste0('"', choices, '"', collapse = ", ")
      ))
    if (default)
      return(choices[1])
    match_option_choice(x, choices = choices, name = "sparse_lambda_z_se")
  },

  adj.tobit.residual.factor = function(x, default = FALSE, description = FALSE) {
    if (description)
      return(paste(
        "During the calculation of lambda.z with hl_method = \"tobit\", all",
        "candidate windows with a selection criterion within",
        "adj.tobit.residual.factor of the best (minimum) criterion over all",
        "candidates are considered acceptable; among those with lambda.z > 0,",
        "the window using the most points is selected.  The allowance is",
        "additive on the criterion scale (log-concentration SD units).",
        "The default, 0, selects only windows matching the exact minimum",
        "criterion."))
    if (default)
      return(0)
    abort_check(
      checkmate::check_number(x, lower = 0, finite = TRUE),
      .var.name = "adj.tobit.residual.factor",
      class = option_error_class("adj.tobit.residual.factor")
    )
    x
  },

  tobit_n_points_penalty = function(x, default = FALSE, description = FALSE) {
    if (description)
      return(paste(
        "The non-negative penalty exponent applied to the number of points",
        "(n = lambda.z.n.points) when selecting the best Tobit regression",
        "half-life fit.  The selection criterion is",
        "adj.tobit.residual * n ^ (-tobit_n_points_penalty), and the window",
        "minimizing this criterion is selected.  A value of 0 (the default)",
        "is neutral (selecting on adj.tobit.residual directly), and positive",
        "values favor larger windows."))
    if (default)
      return(0)
    abort_check(
      checkmate::check_number(x, lower = 0, finite = TRUE, na.ok = FALSE),
      .var.name = "tobit_n_points_penalty",
      class = option_error_class("tobit_n_points_penalty")
    )
    x
  },

  tobit_optim_control = function(x, default = FALSE, description = FALSE) {
    if (description)
      return(paste(
        "A list of control parameters passed to stats::optim() (method \"BFGS\")",
        "when fitting the Tobit regression half-life.  Its entries replace the",
        "defaults maxit = 500, reltol = 1e-14, and a length-3 parscale; controls",
        "that only Nelder-Mead uses have no effect.  See ?stats::optim."))
    if (default)
      return(list())
    abort_check(
      checkmate::check_list(x),
      .var.name = "tobit_optim_control",
      class = option_error_class("tobit_optim_control")
    )
    x
  }
)

# Functions controlling and modifying options ####

#' Set default options for PKNCA functions
#'
#' This function will set the default PKNCA options.  If given no inputs, it
#' will provide the current option set.  If given name/value pairs, it will set
#' the option (as in the [options()] function).  If given a name, it will return
#' the value for the parameter.  If given the `default` option as true, it will
#' provide the default options.
#'
#' Options are either for calculation or summary functions. Calculation options
#' are required for a calculation function to report a result (otherwise the
#' reported value will be `NA`). Summary options are used during summarization
#' and are used for assessing what values are included in the summary.
#'
#' For automatic interval selection, setting `single.dose.aucs` to a value
#' other than its default (or passing it to [choose.auc.intervals()] or
#' [PKNCAdata()] via `options`) applies those intervals as given to single-dose
#' data across all routes and sparse designs, shifted to the dose time with no
#' automatic imputation added.  Setting `PKNCA.options(single.dose.aucs = )` to
#' the exact default value cannot be told apart from leaving it unset; set
#' `auto.interval.method = "legacy"` to use the default `single.dose.aucs`
#' table.
#'
#' See the vignette 'Options for Controlling PKNCA' for a current list of
#' options (`vignette("Options-for-Controlling-PKNCA", package="PKNCA")`).
#'
#' @param \dots options to set or get the value for
#' @param default (re)sets all default options
#' @param check check a single option given, but do not set it (for validation
#'   of the values when used in another function)
#' @param name An option name to use with the `value`.
#' @param value An option value (paired with the `name`) to set or check (if
#'   `NULL`, the current value of the option is returned).
#' @returns If...
#' \describe{
#'   \item{no arguments are given}{returns the current options.}
#'   \item{a value is set (including the defaults)}{returns `NULL`}
#'   \item{a single value is requested}{the current value of that option is returned as a scalar}
#'   \item{multiple values are requested}{the current values of those options are returned as a list}
#' }
#' @family PKNCA calculation and summary settings
#' @seealso [PKNCA.options.describe()]
#' @examples
#'
#' PKNCA.options()
#' PKNCA.options(default=TRUE)
#' PKNCA.options("auc.method")
#' PKNCA.options(name="auc.method")
#' PKNCA.options(auc.method="lin up/log down", min.hl.points=3)
#' @export
PKNCA.options <- function(..., default=FALSE, check=FALSE, name, value) {
  abort_invalid(
    !is_condition_value(default, uses = c("and", "if")), "default", "Must be TRUE or FALSE (one logical value or number, not NA)",
    class = "pknca_error_options_flag_invalid"
  )
  abort_invalid(
    !is_condition_value(check, uses = c("and", "if")), "check", "Must be TRUE or FALSE (one logical value or number, not NA)",
    class = "pknca_error_options_flag_invalid"
  )
  if (default && check) {
    rlang::abort(
      "Cannot request both default and check",
      class = "pknca_error_default_and_check"
    )
  }
  current <- get("options", envir=.PKNCAEnv)
  # If the options have not been initialized, initialize them and then proceed.
  if (is.null(current) && !default) {
    PKNCA.options(default=TRUE)
    current <- get("options", envir=.PKNCAEnv)
  }
  args <- list(...)
  # Put the name/value pair into the args as if they were specified
  # like another argument.
  if (missing(name)) {
    if (!missing(value)) {
      rlang::abort(
        "Cannot have a value without a name",
        class = "pknca_error_value_without_name"
      )
    }
  } else {
    if (any(name %in% names(args))) {
      rlang::abort(
        paste(
          "Cannot give an option name both with the name argument and as a",
          "named argument."
        ),
        class = "pknca_error_duplicate_option_name"
      )
    }
    if (missing(value) || (is.null(value) && !check)) {
      args <- append(args, name)
    } else {
      abort_check(
        checkmate::check_string(name),
        .var.name = "name",
        class = if (check) {
          "pknca_error_invalid_option_check"
        } else {
          "pknca_error_invalid_option_set"
        }
      )
      args[name] <- list(value)
    }
  }

  if (default) {
    if (length(args) > 0) {
      rlang::abort(
        "Cannot set default and set new options at the same time.",
        class = "pknca_error_default_with_options"
      )
    }
    # Set the default options
    assign("options", PKNCA_options_defaults(), envir=.PKNCAEnv)
  } else if (check) {
    # Check an option for accuracy, but don't set it
    if (length(args) != 1) {
      rlang::abort(
        "Must give exactly one option to check",
        class = "pknca_error_check_not_scalar"
      )
    }
    n <- names(args)
    if (is.null(n) || !nzchar(n)) {
      rlang::abort(
        "Option to check must be named",
        class = "pknca_error_invalid_option_check"
      )
    }
    return(
      validate_pknca_options(
        args,
        unknown_class = "pknca_error_invalid_option_check"
      )[[1]]
    )
  } else if (length(args) > 0) {
    if (is.null(names(args))) {
      query_names <- unlist(args, use.names = FALSE)
      abort_check(
        checkmate::check_character(
          query_names,
          any.missing = FALSE,
          min.len = 1
        ),
        .var.name = "name",
        class = "pknca_error_unknown_options"
      )
      # Confirm that the settings exist
      bad.args <- setdiff(query_names, names(current))
      if (length(bad.args) > 0) {
        rlang::abort(
          sprintf(
            "PKNCA.options does not have value(s) for %s.",
            paste(bad.args, collapse = ", ")
          ),
          class = "pknca_error_unknown_options"
        )
      }
      # Get the setting(s)
      if (length(query_names) == 1) {
        ret <- current[[query_names]]
      } else {
        ret <- current[query_names]
      }
      return(ret)
    } else {
      # Verify values are viable and then set them.
      current <- validate_pknca_options(
        args,
        base = current,
        unknown_class = "pknca_error_invalid_option_set"
      )
      # Assign current into the setting environment
      assign("options", current, envir = .PKNCAEnv)
    }
  } else {
    return(current)
  }
}

#' Choose either the value from an option list or the current set value for an
#' option.
#'
#' @param name The option name requested.
#' @param value A value to check for the option (`NULL` to choose not to check
#'   the value).
#' @param options List of changes to the default PKNCA options (see
#'   `PKNCA.options()`)
#' @returns The value of the option first from the `options` list and if it is
#'   not there then from the current settings.
#' @family PKNCA calculation and summary settings
#' @export
PKNCA.choose.option <- function(name, value=NULL, options=list()) {
  if (is.null(value) && inherits(options, "pknca_options_merged")) {
    if (is.character(name) && length(name) == 1L && name %in% names(options)) {
      return(options[[name]])
    }
    return(PKNCA.options(name))
  }
  abort_check(
    checkmate::check_list(
      x = options,
      names = if (length(options) > 0) "named" else NULL,
      null.ok = TRUE
    ),
    .var.name = "options",
    class = c("pknca_error_invalid_option_list", "pknca_error_invalid_option")
  )
  if (!is.null(value)) {
    PKNCA.options(name=name, value=value, check=TRUE)
  } else if (name %in% names(options)) {
    PKNCA.options(name=name, value=options[[name]], check=TRUE)
  } else {
    PKNCA.options(name)
  }
}

#' Get the default values of PKNCA options without changing them
#'
#' Unlike `PKNCA.options(default = TRUE)`, which resets the current options to
#' their defaults, this only reads the default values.
#'
#' @param name The option name(s) requested, or `NULL` for all options.
#' @returns For one `name`, the default value of that option; otherwise, a
#'   named list of default values (all options when `name` is `NULL`).
#' @family PKNCA calculation and summary settings
#' @seealso [PKNCA.options()], [PKNCA.options.describe()]
#' @examples
#' PKNCA_options_defaults("min.span.ratio")
#' # The current options are not changed
#' PKNCA.options(min.span.ratio = 3)
#' PKNCA_options_defaults("min.span.ratio")
#' PKNCA.options("min.span.ratio")
#' PKNCA.options(default = TRUE)
#' @export
PKNCA_options_defaults <- function(name = NULL) {
  abort_check(
    checkmate::check_character(
      name,
      any.missing = FALSE,
      min.len = 1,
      null.ok = TRUE
    ),
    .var.name = "name",
    class = "pknca_error_unknown_options"
  )
  if (is.null(name)) {
    name <- names(.PKNCA.option.check)
  }
  bad_name <- setdiff(name, names(.PKNCA.option.check))
  if (length(bad_name) > 0) {
    rlang::abort(
      sprintf("PKNCA.options does not have value(s) for %s.", paste(bad_name, collapse = ", ")),
      class = "pknca_error_unknown_options"
    )
  }
  ret <- lapply(X = .PKNCA.option.check[name], FUN = function(x) x(default = TRUE))
  if (length(name) == 1) {
    ret[[1]]
  } else {
    ret
  }
}

#' Describe a PKNCA.options option by name.
#'
#' @param name The option name requested.
#' @return A character string of the description.
#' @seealso [PKNCA.options()]
#' @export
PKNCA.options.describe <- function(name) {
  abort_check(
    checkmate::check_string(name),
    .var.name = "name",
    class = "pknca_error_unknown_options"
  )
  if (!(name %in% names(.PKNCA.option.check))) {
    rlang::abort(
      sprintf("PKNCA.options does not have value(s) for %s.", name),
      class = "pknca_error_unknown_options"
    )
  }
  .PKNCA.option.check[[name]](description = TRUE)
}

#' Define how NCA parameters are summarized.
#'
#' @param name The parameter name or a vector of parameter names.  It must have
#'   already been defined (see [add.interval.col()]).
#' @param description A single-line description of the summary
#' @param point The function to calculate the point estimate for the summary.
#'   The function will be called as `point(x)` (or `point(x, options = ...)` if
#'   it declares an `options` argument) and must return a scalar value
#'   (typically a number, NA, or a string).
#' @param spread Optional.  The function to calculate the spread (or
#'   variability).  The function will be called as `spread(x)` (or
#'   `spread(x, options = ...)` if it declares an `options` argument) and must
#'   return a scalar or two-long vector (typically a number, NA, or a string).
#' @details When [summary.PKNCAresults()] calls `point` or `spread`, it passes
#'   an `options` argument (the per-analysis `PKNCAdata(options = )` merged
#'   over the current [PKNCA.options()]) only if the function declares an
#'   `options` formal (as functions returned by [pk.business()] do).  Other
#'   functions are called with `x` alone.
#' @param rounding Instructions for how to round the value of point and spread.
#'   It may either be a list or a function.  If it is a list, then it must have
#'   a single entry with a name of either "signif" or "round" and a value of the
#'   digits to round.  If a function, it is expected to return a scalar number
#'   or character string with the correct results for an input of either a
#'   scalar or a two-long vector.
#' @param reset Reset all the summary instructions to no instruction (this is
#'   not intended for general use)
#' @param spread_for Optional.  The name of another parameter that `name` gives
#'   the spread of, such as `"auclast"` for `"auclast_se"`.  Where results for
#'   `name` are present, [summary.PKNCAresults()] summarizes `spread_for` with
#'   these instructions:  `point` is applied to the values of `spread_for`,
#'   `spread` to the values of `name`, and `description` describes the summary.
#'   `name` then has no summary column of its own.  `spread` must be given.
#' @returns All current summary settings (invisibly)
#' @seealso [summary.PKNCAresults()]
#' @family PKNCA calculation and summary settings
#' @examples
#' \dontrun{
#' PKNCA.set.summary(
#'   name="half.life",
#'   description="arithmetic mean and standard deviation",
#'   point=business.mean,
#'   spread=business.sd,
#'   rounding=list(signif=3)
#' )
#' }
#' @export
PKNCA.set.summary <- function(name, description, point, spread,
                              rounding=list(signif=3), reset=FALSE,
                              spread_for=NULL) {
  abort_invalid(
    !is_condition_value(reset, uses = "if"),
    "reset",
    "Must be TRUE or FALSE (one logical value or number, not NA)",
    class = "pknca_error_options_flag_invalid"
  )
  if (reset) {
    rlang::warn(
      "`reset = TRUE` is not intended for general use, summary() may not work after resetting summary instructions",
      class = "pknca_warning_summary_reset"
    )
    current <- list()
  } else {
    current <- get("summary", envir=.PKNCAEnv)
  }
  if (missing(name) && missing(point) && missing(spread)) {
    if (reset)
      assign("summary", current, envir=.PKNCAEnv)
    return(invisible(current))
  }
  # Confirm that the name exists
  if (!all(found_names <- name %in% names(get("interval.cols", envir=.PKNCAEnv)))) {
    rlang::abort(
      sprintf(
        "You must first define the parameter name with add.interval.col.  Parameters not yet defined are: %s",
        paste(name[!found_names], collapse = ", ")
      ),
      class = "pknca_error_undefined_parameter"
    )
  }
  # Reset all names to prep for settings below
  for (current_name in name) {
    current[[current_name]] <- list()
  }
  # Confirm that description is a scalar character string
  abort_check(
    checkmate::check_string(description),
    .var.name = "description",
    class = "pknca_error_summary_description_invalid"
  )
  for (current_name in name) {
    current[[current_name]]$description <- description
  }
  # Confirm that point is a function
  abort_check(
    checkmate::check_function(point),
    .var.name = "point",
    class = "pknca_error_summary_point_invalid"
  )
  for (current_name in name) {
    current[[current_name]]$point <- point
  }
  # Confirm that spread is a function (if given)
  if (!missing(spread)) {
    abort_check(
      checkmate::check_function(spread),
      .var.name = "spread",
      class = "pknca_error_summary_spread_invalid"
    )
    for (current_name in name) {
      current[[current_name]]$spread <- spread
    }
  }
  if (!is.null(spread_for)) {
    abort_check(
      checkmate::check_string(spread_for),
      .var.name = "spread_for",
      class = "pknca_error_summary_spread_for_invalid"
    )
    if (!(spread_for %in% names(get("interval.cols", envir=.PKNCAEnv)))) {
      rlang::abort(
        sprintf("spread_for must be a defined parameter name, not '%s'", spread_for),
        class = "pknca_error_undefined_parameter"
      )
    }
    if (missing(spread)) {
      rlang::abort(
        "spread must be given with spread_for",
        class = "pknca_error_spread_for_needs_spread"
      )
    }
    for (current_name in name) {
      current[[current_name]]$spread_for <- spread_for
    }
  }
  # Confirm that rounding is either a single-entry list or a function
  if (is.list(rounding)) {
    abort_check(
      checkmate::check_list(rounding, len = 1),
      .var.name = "rounding",
      class = option_error_class(
        "rounding",
        subclass = "pknca_error_rounding_invalid"
      )
    )
    round_name <- names(rounding)
    if (is.null(round_name) || !(round_name %in% c("signif", "round"))) {
      rlang::abort(
        "When a list, rounding must have a name of either 'signif' or 'round'",
        class = option_error_class(
          "rounding",
          subclass = "pknca_error_rounding_list_name"
        )
      )
    }
    abort_check(
      checkmate::check_int(
        rounding[[1]],
        lower = if (identical(round_name, "signif")) 1L else -Inf
      ),
      .var.name = paste0("rounding$", round_name),
      class = option_error_class("rounding")
    )
    for (current_name in name) {
      current[[current_name]]$rounding <- rounding
    }
  } else if (is.function(rounding)) {
    for (current_name in name) {
      current[[current_name]]$rounding <- rounding
    }
  } else {
    rlang::abort(
      "rounding must be either a list or a function",
      class = option_error_class(
        "rounding",
        subclass = "pknca_error_rounding_invalid"
      )
    )
  }
  # An earlier name of a parameter (see pknca_parameter_renames()) is
  # summarized as the parameter is
  all_intervals <- get("interval.cols", envir=.PKNCAEnv)
  for (current_name in name) {
    for (current_historical in all_intervals[[current_name]]$historical_names) {
      current[[current_historical]] <- current[[current_name]]
    }
  }
  # The earlier names come last, in sorted order
  is_alias <- vapply(X = all_intervals, FUN = function(x) !is.null(x$historical_of), FUN.VALUE = TRUE)
  historical <- sort(intersect(names(all_intervals)[is_alias], names(current)), method = "radix")
  current <- current[c(setdiff(names(current), historical), historical)]
  # Set the summary parameters
  assign("summary", current, envir=.PKNCAEnv)
  invisible(current)
}
