# Setup the default options
.PKNCAEnv <- new.env(parent=emptyenv())
assign("options", NULL, envir=.PKNCAEnv)
assign("summary", list(), envir=.PKNCAEnv)
assign("interval.cols", list(), envir=.PKNCAEnv)
assign("interval.cols_version", 0L, envir = .PKNCAEnv)
assign("exclude_rules", list(), envir=.PKNCAEnv)
assign("impute_methods", list(), envir=.PKNCAEnv)

# Validate a CDISC pptestcd/pptest argument: must be a character string, a
# named list with a "route" element containing a named list of route-specific
# values (e.g. list(route = list(extravascular = ...))), or a named list with
# exactly the elements "dense" and "sparse" giving the code for each kind of
# analysis (e.g. list(dense = "AUCLST", sparse = "SPARSEAL")).
# Not exported -- internal helper shared by add.interval.col().
#' @param x The CDISC argument value to validate.
#' @param arg_name The argument name used in error messages.
#'
#' @keywords internal
#' @noRd
validate_cdisc_arg <- function(x, arg_name) {
  if (is.character(x)) {
    if (!checkmate::test_string(x, na.ok = FALSE)) {
      rlang::abort(
        sprintf(
          "`%s`, when a character string, must be length 1 and non-missing",
          arg_name
        ),
        class = "pknca_error_cdisc_character_invalid"
      )
    }
  } else if (is.list(x) && any(c("dense", "sparse") %in% names(x))) {
    # A dense/sparse mapping is flat.  Unlike routes, the keys are a closed
    # set, so both must be given, each a single code.
    if (!setequal(names(x), c("dense", "sparse")) ||
        (length(x) != 2) ||
        !checkmate::test_string(x$dense, na.ok = FALSE) ||
        !checkmate::test_string(x$sparse, na.ok = FALSE)) {
      rlang::abort(
        sprintf(
          "`%s`, when a list mapping dense and sparse analyses to codes, must have exactly the elements \"dense\" and \"sparse\", each a single non-missing character string.",
          arg_name
        ),
        class = "pknca_error_cdisc_sparse_mapping_invalid"
      )
    }
  } else if (is.list(x)) {
    # `identical(names(x), "route")` also confirms that x has length 1
    if (!identical(names(x), "route") ||
        !is.list(x$route) ||
        !checkmate::test_names(names(x$route), type = "named")) {
      rlang::abort(
        sprintf(
          "`%s`, when a list, must have exactly one named element, \"route\", whose value is itself a named list mapping route to value, or exactly the elements \"dense\" and \"sparse\".",
          arg_name
        ),
        class = "pknca_error_cdisc_route_mapping_invalid"
      )
    }
  } else {
    rlang::abort(
      sprintf(
        "`%s` must be a character string or a list",
        arg_name
      ),
      class = "pknca_error_cdisc_invalid_type"
    )
  }
}

# pknca_ref() lives here rather than with the rest of the secondary-parameter
# machinery because the registrations that call it run while
# R/pk.calc.simple.R and R/pk.calc.urine.R are sourced, and both of those sort
# before R/secondary-parameters.R.

#' Mark a formalsmap entry as coming from the reference interval
#'
#' Used in the `formalsmap` argument of [add.interval.col()] to declare that an
#' argument takes the value of `param` calculated in the *reference* interval
#' (the interval named by the `<parameter>_ref` column of the interval
#' specification) rather than in the current interval.
#'
#' @param param The name of the NCA parameter to take from the reference
#'   interval (a single non-missing character string).  It does not need to be
#'   registered yet when `pknca_ref()` is called; it is validated when the
#'   parameter is calculated.
#' @returns An object of class `pknca_ref`.
#' @seealso [add.interval.col()], the vignette "Secondary parameters"
#' @examples
#' pknca_ref("aucinf.obs")
#' @family Interval specifications
#' @export
pknca_ref <- function(param) {
  checkmate::assert_string(param, min.chars = 1, na.ok = FALSE)
  structure(list(param = param), class = "pknca_ref")
}

#' @rdname pknca_ref
#' @param x An object to test.
#' @export
is_pknca_ref <- function(x) {
  inherits(x, "pknca_ref")
}

# The vocabularies used to classify parameters.  They are defined here, next
# to add.interval.col(), because it validates against them while the package is
# still being sourced -- a file sorting after this one would not yet exist.

#' Concepts, tiers, and contexts used to classify NCA parameters
#'
#' @returns `pknca_concepts()` gives the concept names PKNCA uses,
#'   `pknca_tiers()` the reporting tiers, `pknca_routes()` the routes of
#'   administration, `pknca_dosing()` the dosing patterns, and
#'   `pknca_sample_types()` the sample collection types.
#' @details A `tier` of `"common"` marks a parameter that belongs in a default
#'   report for at least one context; `"uncommon"` marks one that is calculated
#'   only when asked for by name.  `"uncommon"` is the default, so a parameter
#'   registered without a tier is never selected automatically.
#'
#'   The dosing patterns describe the interval a parameter is calculated for:
#'   \describe{
#'     \item{`"single"`}{A single dose, followed to the end of its profile.}
#'     \item{`"first_dose"`}{The interval from the first dose of a repeated-dose
#'       regimen to the second, such as Day 1 of a study with daily dosing.}
#'     \item{`"multiple"`}{An interval between two doses of a repeated-dose
#'       regimen, without assuming steady state.  `"first_dose"` describes the
#'       first such interval more closely, because nothing was given before
#'       it.}
#'     \item{`"steady_state"`}{An interval at steady state.}
#'   }
#' @seealso [pknca_concept()], [add.interval.col()]
#' @examples
#' pknca_concepts()
#' @family Interval specifications
#' @export
pknca_concepts <- function() {
  c(
    # Exposure
    "auc", "aumc", "auc_above_conc", "auc_extrapolation",
    # Concentrations
    "peak_conc", "min_conc", "last_conc", "average_conc", "trough_conc",
    "start_conc", "initial_conc", "eoi_conc",
    # Times
    "peak_time", "min_time", "last_time", "first_time", "lag_time",
    "time_above_conc",
    # Disposition
    "clearance", "renal_clearance", "volume_z", "volume_ss", "mrt",
    "half_life", "effective_half_life", "elimination_rate",
    # Multiple dosing
    "fluctuation",
    # Excreta
    "excreted_amount", "excreted_fraction", "excretion_rate",
    "peak_excretion_rate", "collected_volume",
    # Bookkeeping
    "bioavailability", "total_dose", "observation_count", "parameter_ratio",
    "metabolite_ratio"
  )
}

#' @rdname pknca_concepts
#' @export
pknca_tiers <- function() {
  c("common", "uncommon")
}

#' @rdname pknca_concepts
#' @param synonyms If `TRUE`, `pknca_routes()` returns the table of spellings
#'   that data may use for a route instead of the route names (see Route
#'   synonyms).
#' @section Route synonyms:
#'   `pknca_routes(synonyms = TRUE)` returns a data.frame with one row per
#'   spelling and the columns
#'
#'   * `synonym`:  The spelling, in lower case with single spaces, as it may
#'     appear in data (for example `"po"`, `"intravenous bolus"`).  It includes
#'     the common abbreviations, with and without periods (`"s.c."`,
#'     `"i.m."`, `"p.o."`, `"i.v."`), routes followed by "injection" (`"sc
#'     injection"`, `"intramuscular injection"`; `"iv injection"` and
#'     `"intravenous injection"` are boluses), and the CDISC SDTM `ROUTE`
#'     controlled terminology terms that are extravascular or intravascular
#'     routes.
#'   * `route`:  One of `pknca_routes()`, or `"iv"` when the spelling is
#'     intravascular but does not say which intravascular route it is (for
#'     example `"intravenous"` does not say bolus or infusion).  `"iv"` is not a
#'     value of `pknca_routes()` without `synonyms`, because PKNCA cannot
#'     calculate with a route that does not say how the drug entered.
#'   * `dose_route`:  `"extravascular"` or `"intravascular"`, the values that
#'     [PKNCAdose()] accepts for `route`.
#'
#'   `pknca_match_route()` looks spellings up in this table.
#' @export
pknca_routes <- function(synonyms = FALSE) {
  checkmate::assert_flag(synonyms)
  if (synonyms) {
    return(pknca_route_synonym_table())
  }
  c("extravascular", "iv_bolus", "iv_infusion", "iv_continuous_infusion")
}

# The spellings are grouped by the route they resolve to, with `iv` for an
# intravascular spelling that does not say which intravascular route.  The
# CDISC terms are those of the SDTM ROUTE codelist (C66729) that are given
# outside or inside the vascular system; lower case is how the table stores
# them.
pknca_route_synonym_table <- function() {
  spellings <-
    list(
      extravascular = c(
        "extravascular",
        "oral", "po", "p.o.", "per os", "by mouth", "peroral", "oral gavage",
        "gavage",
        "subcutaneous", "sc", "s.c.", "sq", "subq", "subcut", "sub-cutaneous",
        "subcutaneous injection", "sc injection",
        "intramuscular", "im", "i.m.", "intramuscular injection", "im injection",
        "intradermal", "intraperitoneal", "intrathecal", "epidural",
        "intravitreal", "intraocular", "intra-articular",
        "inhaled", "inhalation", "respiratory (inhalation)", "respiratory",
        "oropharyngeal", "nasal", "intranasal",
        "topical", "transdermal", "cutaneous", "ophthalmic", "otic",
        "rectal", "vaginal", "sublingual", "buccal"
      ),
      iv_bolus = c(
        "iv_bolus", "iv bolus", "intravenous bolus", "bolus", "iv push",
        "iv injection", "intravenous injection"
      ),
      iv_infusion = c(
        "iv_infusion", "iv infusion", "intravenous infusion", "infusion",
        "iv drip", "intravenous drip", "drip"
      ),
      iv_continuous_infusion = c(
        "iv_continuous_infusion", "iv continuous infusion",
        "intravenous continuous infusion", "continuous infusion"
      ),
      iv = c(
        "intravascular", "iv", "i.v.", "intravenous", "intra-arterial",
        "intraarterial"
      )
    )
  ret <-
    data.frame(
      synonym = unlist(spellings, use.names = FALSE),
      route = rep(names(spellings), lengths(spellings))
    )
  ret$dose_route <- ifelse(ret$route %in% "extravascular", "extravascular", "intravascular")
  ret
}

#' Match spellings of a route of administration to the route PKNCA uses
#'
#' @param x A character vector (or factor) of route spellings, such as `"PO"`
#'   or `"INTRAVENOUS BOLUS"`.  Matching ignores case and leading, trailing,
#'   and repeated white space.
#' @returns A data.frame with one row for each element of `x` and the columns
#'   `route` (one of [pknca_routes()], or `"iv"` when the spelling is
#'   intravascular but does not say which intravascular route it is) and `dose_route` (`"extravascular"` or
#'   `"intravascular"`, the values [PKNCAdose()] accepts for `route`).  Both
#'   are `NA` when the spelling is not known or `x` is `NA`.
#' @seealso The Route synonyms section of [pknca_routes()] for the spellings
#'   that are known.
#' @examples
#' pknca_match_route(c("PO", "Intravenous", "IV BOLUS", "unknown"))
#' @family Interval specifications
#' @export
pknca_match_route <- function(x) {
  if (is.factor(x)) {
    x <- as.character(x)
  }
  checkmate::assert_character(x)
  tbl <- pknca_route_synonym_table()
  normalized <- gsub("[[:space:]]+", " ", trimws(tolower(x)))
  idx <- match(normalized, tbl$synonym)
  data.frame(
    route = tbl$route[idx],
    dose_route = tbl$dose_route[idx]
  )
}

#' @rdname pknca_concepts
#' @export
pknca_dosing <- function() {
  c("single", "first_dose", "multiple", "steady_state")
}

#' @rdname pknca_concepts
#' @export
pknca_sample_types <- function() {
  c("spot", "interval")
}

#' The concept a parameter calculation function computes
#'
#' The concept is the kind of quantity a user asks for -- "clearance" rather
#' than the fifteen registered clearance parameters.  It is stored as an
#' attribute on the calculation function so that it sits with the code that
#' computes it, and so that a parameter added by another package can carry one
#' too.
#'
#' @param x A parameter calculation function (for example `pk.calc.cmax`).
#' @param value A concept name; see [pknca_concepts()] for the ones PKNCA uses.
#' @returns `pknca_concept()` gives the concept, or `NULL` when none is set.
#'   The replacement form gives the function with the attribute set.
#' @details A function that computes different concepts depending on which
#'   parameter it is registered for -- `pk.calc.dn()` is the example within
#'   PKNCA -- should have no concept.  Those parameters take the concept of the
#'   parameter they depend on.  When neither applies, set the concept for the
#'   individual parameter with the `selection` argument of
#'   [add.interval.col()].
#' @seealso [pknca_concepts()], [add.interval.col()], and the vignette
#'   "Writing Parameter Functions"
#' @examples
#' pknca_concept(pk.calc.cmax)
#' @export
pknca_concept <- function(x) {
  attr(x, "pknca_concept", exact = TRUE)
}

#' @rdname pknca_concept
#' @export
`pknca_concept<-` <- function(x, value) {
  checkmate::assert_string(value, min.chars = 1, na.ok = FALSE)
  attr(x, "pknca_concept") <- value
  # The registry holds FUN by name, so concept changes evade identical(registry)
  interval_cols_clear_caches()
  x
}

# Confirm that a calculation function named in an add.interval.col() argument
# exists and that its formals map only names its formals.  Used for the `FUN`/
# `formalsmap` pair and for the sparse-estimator pair, so the argument names are
# given for the error messages.
assert_fun_formalsmap <- function(FUN, formalsmap, fun_arg = "FUN", formalsmap_arg = "formalsmap") {
  checkmate::assert_list(x = formalsmap, names = "unique", .var.name = formalsmap_arg)
  if (length(formalsmap) > 0) {
    if (is.na(FUN)) {
      rlang::abort(
        sprintf("`%s` may not be provided when `%s` is NA", formalsmap_arg, fun_arg),
        class = "pknca_error_formalsmap_with_na_fun"
      )
    }
    checkmate::assert_character(
      x = names(formalsmap), min.chars = 1, any.missing = FALSE,
      .var.name = sprintf("names(%s)", formalsmap_arg)
    )
  }
  if (is.na(FUN)) {
    return(invisible(NULL))
  }
  # getAnywhere() splits a dotted name into generic.class pairs and looks each
  # one up with an unqualified getS3method() evaluated in this namespace, so
  # getS3method has to be imported.  Nearly every PKNCA function name has a dot
  # in it, and utils is not attached in a subprocess (testthat runs test files
  # in one), where the package would otherwise fail to load.
  fun_obj <- utils::getAnywhere(FUN)
  if (length(fun_obj$objs) == 0) {
    rlang::abort(
      sprintf(
        "The function named '%s' is not defined. Please define it before calling add.interval.col().",
        FUN
      ),
      class = "pknca_error_fun_not_found"
    )
  }
  if (length(formalsmap) > 0) {
    fun_formals <- names(formals(fun_obj$objs[[1]]))
    invalid_formals <- setdiff(names(formalsmap), fun_formals)
    if (length(invalid_formals) > 0) {
      rlang::abort(
        sprintf(
          "All names in `%s` must be arguments to the function '%s'. Invalid names: %s",
          formalsmap_arg,
          FUN,
          paste(dQuote(invalid_formals), collapse = ", ")
        ),
        class = "pknca_error_formalsmap_invalid_names"
      )
    }
  }
  invisible(NULL)
}

# Validate the `selection` argument of add.interval.col().  Every element is
# optional; an empty or absent selection means "derive everything".
assert_selection <- function(selection, name) {
  if (is.null(selection)) {
    return(list())
  }
  if (!checkmate::test_list(selection, names = "unique")) {
    rlang::abort(
      sprintf("`selection` for parameter '%s' must be a named list", name),
      class = "pknca_error_selection_not_list"
    )
  }
  extra <-
    setdiff(
      names(selection),
      c("concept", "route", "dosing", "dosing_propagates", "secondary")
    )
  if (length(extra) > 0) {
    rlang::abort(
      sprintf(
        "`selection` for parameter '%s' has unknown element(s): %s",
        name, paste(extra, collapse = ", ")
      ),
      class = "pknca_error_selection_unknown_element"
    )
  }
  if (!is.null(selection$concept)) {
    checkmate::assert_string(selection$concept, min.chars = 1, na.ok = FALSE)
  }
  if (!is.null(selection$route)) {
    checkmate::assert_subset(selection$route, pknca_routes(), empty.ok = FALSE)
  }
  if (!is.null(selection[["dosing"]])) {
    checkmate::assert_subset(selection[["dosing"]], pknca_dosing(), empty.ok = FALSE)
  }
  if (!is.null(selection$dosing_propagates)) {
    checkmate::assert_flag(selection$dosing_propagates)
    if (is.null(selection[["dosing"]])) {
      rlang::abort(
        sprintf(
          "`selection` for parameter '%s' gives `dosing_propagates` without `dosing`",
          name
        ),
        class = "pknca_error_selection_dosing_propagates_without_dosing"
      )
    }
  }
  if (!is.null(selection$secondary)) {
    checkmate::assert_flag(selection$secondary)
  }
  selection
}

# Validate the `by_route` argument of add.interval.col(): a named list keyed
# by route classes from pknca_routes(), each element a list with optional
# `formalsmap` and/or `depends` that replace the defaults for that route.
assert_by_route <- function(by_route, name, FUN, FUN_sparse) {
  if (!checkmate::test_list(by_route, names = "unique")) {
    rlang::abort(
      sprintf("`by_route` for parameter '%s' must be a named list", name),
      class = "pknca_error_by_route_not_list"
    )
  }
  if (length(by_route) == 0L) {
    return(list())
  }
  if (is.na(FUN)) {
    if (!is.na(FUN_sparse)) {
      rlang::abort(
        sprintf(
          "`by_route` is not supported for sparse-only parameter '%s'",
          name
        ),
        class = "pknca_error_by_route_sparse_only"
      )
    }
    rlang::abort(
      sprintf(
        "`by_route` may not be provided for parameter '%s' when `FUN` is NA",
        name
      ),
      class = "pknca_error_by_route_with_na_fun"
    )
  }
  unknown_routes <- setdiff(names(by_route), pknca_routes())
  if (length(unknown_routes) > 0L) {
    rlang::abort(
      sprintf(
        "`by_route` for parameter '%s' has unknown route(s): %s",
        name, paste(unknown_routes, collapse = ", ")
      ),
      class = "pknca_error_by_route_unknown_route"
    )
  }
  for (current_route in names(by_route)) {
    entry <- by_route[[current_route]]
    if (!checkmate::test_list(entry, names = "unique")) {
      rlang::abort(
        sprintf(
          "`by_route$%s` for parameter '%s' must be a named list",
          current_route, name
        ),
        class = "pknca_error_by_route_entry_not_list"
      )
    }
    extra <- setdiff(names(entry), c("formalsmap", "depends"))
    if (length(extra) > 0L) {
      rlang::abort(
        sprintf(
          "`by_route$%s` for parameter '%s' has unknown element(s): %s",
          current_route, name, paste(extra, collapse = ", ")
        ),
        class = "pknca_error_by_route_unknown_element"
      )
    }
    if ("formalsmap" %in% names(entry)) {
      fm <- entry$formalsmap
      fm_valid <-
        checkmate::test_list(fm, names = "unique") &&
        (length(fm) == 0L ||
          checkmate::test_character(
            names(fm), min.chars = 1, any.missing = FALSE
          ))
      if (!fm_valid) {
        rlang::abort(
          sprintf(
            "`by_route$%s$formalsmap` for parameter '%s' must be a named list",
            current_route, name
          ),
          class = "pknca_error_by_route_formalsmap_invalid"
        )
      }
      assert_fun_formalsmap(
        FUN = FUN,
        formalsmap = fm,
        formalsmap_arg = sprintf("by_route$%s$formalsmap", current_route)
      )
      if (any(vapply(X = fm, FUN = is_pknca_ref, FUN.VALUE = TRUE))) {
        rlang::abort(
          sprintf(
            paste0(
              "`by_route$%s$formalsmap` for parameter '%s' may not contain ",
              "pknca_ref()"
            ),
            current_route, name
          ),
          class = "pknca_error_by_route_pknca_ref"
        )
      }
    }
    if ("depends" %in% names(entry)) {
      deps_valid <-
        checkmate::test_character(
          entry$depends, min.chars = 1, any.missing = FALSE, null.ok = TRUE
        )
      if (!deps_valid) {
        rlang::abort(
          sprintf(
            paste0(
              "`by_route$%s$depends` for parameter '%s' must be NULL or ",
              "a character vector of non-empty names without NA"
            ),
            current_route, name
          ),
          class = "pknca_error_by_route_depends_invalid"
        )
      }
    }
  }
  by_route
}

#' Check the earlier names of a parameter before it is registered
#'
#' @param name The parameter being registered
#' @param historical_names Its earlier names
#' @param current The registry before the registration
#' @returns `NULL`, invisibly, or the error
#'   `pknca_error_historical_name_conflict` or
#'   `pknca_error_historical_names_invalid`
#' @keywords Internal
#' @noRd
assert_historical_names <- function(name, historical_names, current) {
  alias_of <- vapply(X = current, FUN = function(x) if (is.null(x$historical_of)) NA_character_ else x$historical_of, FUN.VALUE = "")
  is_valid <-
    checkmate::test_character(
      x = historical_names, min.chars = 1, any.missing = FALSE, null.ok = TRUE
    )
  if (!is_valid) {
    rlang::abort(
      sprintf("The earlier names of '%s' must be a character vector of non-empty names without NA", name),
      class = "pknca_error_historical_names_invalid"
    )
  }
  duplicated_historical <- unique(historical_names[duplicated(historical_names)])
  if (length(duplicated_historical) > 0) {
    rlang::abort(
      sprintf(
        "%s given more than once as an earlier name of '%s'",
        paste0("'", duplicated_historical, "'", collapse = ", "), name
      ),
      class = "pknca_error_historical_name_conflict"
    )
  }
  for (current_historical in historical_names) {
    if (current_historical == name) {
      rlang::abort(
        sprintf("'%s' cannot be an earlier name of itself", name),
        class = "pknca_error_historical_name_conflict"
      )
    } else if (current_historical %in% names(current) && is.na(alias_of[current_historical])) {
      rlang::abort(
        sprintf("'%s' is a parameter, so it cannot be an earlier name of '%s'", current_historical, name),
        class = "pknca_error_historical_name_conflict"
      )
    } else if (!is.na(alias_of[current_historical]) && alias_of[current_historical] != name) {
      rlang::abort(
        sprintf(
          "'%s' is already an earlier name of '%s', so it cannot be one of '%s'",
          current_historical, alias_of[current_historical], name
        ),
        class = "pknca_error_historical_name_conflict"
      )
    }
  }
  invisible(NULL)
}

# Rebuild the alias entries of the registry from the parameters'
# `historical_names`:  each earlier name is a copy of its parameter, marked
# with `historical_of`, so that a re-registered parameter is copied again.  An
# alias that exists keeps its place, an alias that is no longer declared is
# dropped, and a new one is added at the end (new ones in sorted order).  An
# alias is "uncommon" so that no default selection offers an old name.
interval_cols_refresh_aliases <- function(current) {
  is_alias <- vapply(X = current, FUN = function(x) !is.null(x$historical_of), FUN.VALUE = TRUE)
  declared <- character()
  for (current_name in names(current)[!is_alias]) {
    for (current_historical in current[[current_name]]$historical_names) {
      declared[current_historical] <- current_name
    }
  }
  current <- current[!is_alias | names(current) %in% names(declared)]
  new_aliases <- sort(as.character(setdiff(names(declared), names(current))), method = "radix")
  for (current_historical in c(intersect(names(current), names(declared)), new_aliases)) {
    alias <- current[[declared[[current_historical]]]]
    alias$historical_names <- NULL
    alias$tier <- "uncommon"
    alias$historical_of <- declared[[current_historical]]
    current[[current_historical]] <- alias
  }
  current
}

# The registry as the package builds it:  the parameters in the order they were
# registered, then the aliases in sorted order.  A parameter (or alias)
# registered after the package is loaded is added at the end, after these.
interval_cols_aliases_last <- function(current) {
  is_alias <- vapply(X = current, FUN = function(x) !is.null(x$historical_of), FUN.VALUE = TRUE)
  c(current[!is_alias], current[sort(names(current)[is_alias], method = "radix")])
}

#' Add columns for calculations within PKNCA intervals
#'
#' @param name The column name as a non-empty character string (length 1,
#'   may not be `NA` or `""`).  Names ending in `_ref` or `_ref_vary` and the
#'   name `interval_id` are reserved for the reference-interval linkage columns
#'   of the interval specification and may not be used.
#' @param FUN The function to run (as a character string) or `NA` if the
#'   parameter is automatically calculated when calculating another parameter.
#' @param values Valid values for the column: either a function used to
#'   coerce/validate values (e.g. `as.numeric`) or a vector of allowed values
#'   (e.g. `c(FALSE, TRUE)`).
#' @param unit_type The type of units to use for assigning and converting
#'   units. Must be one of the pre-defined unit types: `"unitless"`,
#'   `"fraction"`, `"%"`, `"count"`, `"time"`, `"inverse_time"`, `"amount"`,
#'   `"amount_dose"`, `"amount_time"`, `"conc"`, `"conc_dosenorm"`, `"dose"`,
#'   `"volume"`, `"collected_volume"`, `"auc"`, `"aumc"`, `"auc_dosenorm"`,
#'   `"aumc_dosenorm"`, `"clearance"`, or `"renal_clearance"`. This argument
#'   is required and has no default; omitting it raises an error.
#' @param pretty_name The name of the parameter to use for printing in summary
#'   tables with units.  (If an analysis does not include units, then the normal
#'   name is used.)
#' @param depends Character vector of columns that must be run before this
#'   column.  Circular dependencies (including a parameter depending on itself)
#'   raise `pknca_error_interval_cols_dependency_cycle`.
#' @param desc A human-readable description of the parameter.  SDTM requires
#'   <=40 characters; a longer description is accepted with a warning.
#' @param sparse Retired.  `TRUE` is an error:  register a sparse-only
#'   parameter with `FUN = NA` and a `FUN_sparse` (plus `formalsmap_sparse`)
#'   instead, which is now what makes a parameter sparse-only.  `FALSE`, the
#'   default, is accepted and does nothing.
#' @param formalsmap A named list mapping parameter names in the function call
#'   to NCA parameter names.  See the details for information on use of
#'   `formalsmap`.
#' @param FUN_sparse The function to run (as a character string) when the data
#'   are sparse PK, or `NA` (the default) when the parameter has no
#'   sparse-specific estimator.  With sparse data, a parameter that has one uses
#'   it; a parameter that does not falls back to `FUN` applied to the
#'   arithmetic-mean profile.  See the details.
#' @param formalsmap_sparse The `formalsmap` for `FUN_sparse`, which usually has
#'   a different calling convention than `FUN` (a sparse estimator needs
#'   `subject`, for example).  May only be given when `FUN_sparse` is not
#'   `NA`.
#' @param datatype The data type used for the calculation. The default is
#'   `"interval"`, which is currently the only supported value. The
#'   `"individual"` and `"population"` data types are reserved for future
#'   use and will currently raise an error if selected.
#' @param pptestcd_cdisc The CDISC PPTESTCD code for this parameter.  Can be a
#'   character string for simple mappings, a named list for route-dependent
#'   mappings with a `route` element whose value is itself a named list keyed
#'   by route (e.g. `list(route = list(extravascular = "CLF/FO", intravascular
#'   = "CLO"))`), or a named list with exactly the elements `dense` and
#'   `sparse`, for a parameter with a `FUN_sparse` whose sparse estimate has a
#'   code of its own (e.g. `list(dense = "AUCLST", sparse = "SPARSEAL")`).
#'   Defaults to `name` if not provided.
#' @param pptest_cdisc The CDISC PPTEST name for this parameter.  Can be a
#'   character string or a named list (same structure as `pptestcd_cdisc`).
#'   Defaults to `desc` if not provided.
#' @param formula Character value providing a LaTeX expression for how the
#'   parameter is calculated.  Optional and used only for documentation.
#' @param formula_note Character value providing additional context about the
#'   formula (e.g. assumptions or method details).  Displayed alongside the
#'   formula in documentation tables.
#' @param historical_names Earlier names of the parameter (a character
#'   vector):  each is registered as an alias of the parameter, a copy that
#'   calculates the same value under the old name, and a request for one warns
#'   (`pknca_warning_deprecated_parameter`); the old name keeps working.  A
#'   name may not be a parameter, an earlier name of another parameter, or
#'   given twice (`pknca_error_historical_name_conflict`), and the names must
#'   be non-empty and not `NA` (`pknca_error_historical_names_invalid`).
#'   `NULL` (the default) keeps the earlier names the parameter already has,
#'   so registering it again does not drop them.  Registering a parameter
#'   under a name that is an earlier name of another parameter replaces the
#'   alias for the session, with a `pknca_message_historical_name_replaced`
#'   message.  See [pknca_parameter_renames()].
#' @param tier How commonly the parameter is reported:  `"common"` for one
#'   that belongs in a default report for at least one context, or
#'   `"uncommon"` (the default) for one that is calculated only when asked for
#'   by name.  See [pknca_tiers()].
#' @param selection A named list declaring what cannot be derived about where
#'   the parameter applies.  Every element is optional, and the default of
#'   `NULL` derives everything:
#'
#'   \describe{
#'     \item{`concept`}{The kind of quantity the parameter is (see
#'       [pknca_concepts()]).  Needed only when the calculation function
#'       carries no [pknca_concept()] and the concept cannot be taken from
#'       `depends`.}
#'     \item{`route`}{The routes of administration the parameter applies to
#'       (see [pknca_routes()]).  Derived as IV bolus for anything calculated
#'       from `c0` or from a parameter declared bolus-only (even when it also
#'       needs a dose duration), as intravenous for anything else needing a
#'       dose duration, and as any route otherwise.}
#'     \item{`dosing`}{The dosing patterns the parameter applies to (see
#'       [pknca_dosing()]).  Derived as single-dose for anything calculated
#'       from an extrapolation to infinity.  By default (`dosing_propagates =
#'       TRUE`; see `dosing_propagates` below), a declared value propagates to
#'       every parameter calculated from this one; a parameter calculated from
#'       more than one parameter with a propagating declaration applies to the
#'       dosing patterns all of them apply to, and it is an error
#'       (`pknca_error_selection_dosing_disjoint`) when they have none in
#'       common.}
#'     \item{`dosing_propagates`}{Whether the declared `dosing` passes to
#'       what is calculated from the parameter (`TRUE`, the default) or not
#'       (`FALSE`).  Passed on, it says where the parameter is valid:  the
#'       interval clearances are not valid before steady state, so neither is
#'       a volume calculated from one.  Not passed on, it says where the
#'       parameter is reported:  a half-life fitted within the first dosing
#'       interval is usually of low quality (with a low span ratio, for
#'       example), so it is not reported for a first dose, but it is still
#'       calculated for what needs it, such as the extrapolation of
#'       `aucint.inf.obs` to the end of the interval.  For a first dose, a
#'       half-life that cannot be estimated is visible only in
#'       `as.data.frame()` (with its `exclude` reason) and in the warning from
#'       [pk.nca()], not in `summary()`, and `aucint.inf.obs` then extrapolates
#'       with the `AUCall` tail.  A declaration with `dosing_propagates =
#'       FALSE` covers:  the declaring parameter itself; any other result of
#'       its calculation that has no calculation function of its own (`FUN`
#'       and `FUN_sparse` both `NA`) and depends on the declaring parameter
#'       alone (such as `lambda.z` for `half.life`); and any dose-normalized
#'       form whose function is `pk.calc.dn` and that depends on any of those
#'       results.  A covered parameter with its own `dosing` declaration keeps
#'       its own declaration, and a non-propagating declaration takes no part
#'       in the intersection of propagating declarations above.  Giving it
#'       without `dosing` is an error
#'       (`pknca_error_selection_dosing_propagates_without_dosing`).}
#'     \item{`secondary`}{`TRUE` for a parameter that needs inputs from more
#'       than one profile, such as bioavailability, which compares two
#'       administrations, or renal clearance, which needs an amount excreted
#'       and a plasma AUC.  One interval cannot supply those, so a secondary
#'       parameter is never chosen automatically; it stays available by name.
#'       A declared value propagates to every parameter calculated from this
#'       one.}
#'   }
#' @param by_route A named list keyed by route classes from [pknca_routes()]
#'   (`"extravascular"`, `"iv_bolus"`, `"iv_infusion"`,
#'   `"iv_continuous_infusion"`), each element a named list with `formalsmap`
#'   and/or `depends`.  For an interval whose route class is named, the given
#'   `formalsmap` and/or `depends` replace the parameter's defaults (an element
#'   that gives only one keeps the other).  Not supported when `FUN` is `NA`
#'   (including sparse-only parameters), and `by_route` formalsmaps may not
#'   contain [pknca_ref()].  Defaults to `list()`.
#' @returns NULL (Calling this function has a side effect of changing the
#'   available intervals for calculations)
#'
#' @details `FUN_sparse` gives a parameter a second calculation function for
#' sparse PK.  With sparse data, a parameter that has one is calculated with it
#' -- from the pooled individual samples, and with `formalsmap_sparse` in place
#' of `formalsmap` -- and its result is reported as a sparse result.  A
#' parameter with no `FUN_sparse` falls back to `FUN` applied to the
#' arithmetic-mean profile, which is what sparse data have always done.  A
#' sparse estimator names its concentration inputs `conc`/`time` the way a dense
#' one does; those draw from the pooled samples rather than the mean profile.
#' The estimators PKNCA ships are linear-trapezoidal only, so `auc.method` does
#' not apply to them.
#'
#' The `formalsmap` argument enables mapping some alternate formal
#' argument names to parameters.  It is used to generalize functions that may
#' use multiple similar arguments (such as the variants of mean residence time).
#' The names of the list should correspond to function formal parameter names
#' and the values should be one of the following:
#'
#' \itemize{
#'   \item{For the current interval:}
#'   \describe{
#'     \item{character strings of NCA parameter name}{The value of the parameter calculated for the current interval.}
#'     \item{"conc"}{Concentration measurements for the current interval.}
#'     \item{"time"}{Times associated with concentration measurements for the current interval (values start at 0 at the beginning of the current interval).}
#'     \item{"volume"}{Volume associated with concentration measurements for the current interval (typically applies for excretion parameters like urine).}
#'     \item{"duration.conc"}{Durations associated with concentration measurements for the current interval.}
#'     \item{"dose"}{Dose amounts associated with the current interval.}
#'     \item{"time.dose"}{Time of dose start associated with the current interval (values start at 0 at the beginning of the current interval).}
#'     \item{"duration.dose"}{Duration of dose (typically infusion duration) for doses in the current interval.}
#'     \item{"route"}{Route of dosing for the current interval.}
#'     \item{"start"}{Time of interval start, on the original time scale of the data.}
#'     \item{"end"}{Time of interval end, on the original time scale of the data.}
#'     \item{"time.start"}{Time of interval start on the scale of "time" (always 0).}
#'     \item{"time.end"}{Time of interval end on the scale of "time" (the interval duration; may be `Inf`).}
#'     \item{"options"}{PKNCA.options governing calculations.}
#'   }
#'   \item{For the current group:}
#'   \describe{
#'     \item{"conc.group"}{Concentration measurements for the current group.  With imputation, those within the interval are the imputed ones, and when the imputation sets the concentration at the start of the interval, those before the start are left out.}
#'     \item{"time.group"}{Times associated with concentration measurements for the current group (on the original time scale of the data, like "start" and "end"), imputed as "conc.group" is.}
#'     \item{"conc.group.measured"}{Concentration measurements for the
#'       current group before any imputation.}
#'     \item{"time.group.measured"}{Times associated with
#'       "conc.group.measured" (on the original time scale of the data).}
#'     \item{"volume.group"}{Volume associated with concentration measurements for the current group (typically applies for excretion parameters like urine).}
#'     \item{"duration.conc.group"}{Durations associated with concentration measurements for the current group.}
#'     \item{"dose.group"}{Dose amounts associated with the current group.}
#'     \item{"time.dose.group"}{Time of dose start associated with the current group (on the original time scale of the data, like "start" and "end").}
#'     \item{"duration.dose.group"}{Duration of dose (typically infusion duration) for doses in the current group.}
#'     \item{"route.group"}{Route of dosing for the current group.}
#'   }
#'   \item{For sparse PK (`NULL` with dense PK, so a parameter naming one of
#'   these is only calculable with a sparse `PKNCAconc`):}
#'   \describe{
#'     \item{"conc.sparse"}{The pooled individual concentration measurements for the current interval ("conc" is the arithmetic-mean profile built from them).}
#'     \item{"time.sparse"}{Times associated with the pooled individual concentration measurements for the current interval (values start at 0 at the beginning of the current interval).}
#'     \item{"conc.sparse.group"}{The pooled individual concentration measurements for the current group.}
#'     \item{"time.sparse.group"}{Times associated with the pooled individual concentration measurements for the current group (on the original time scale of the data, like "start" and "end").}
#'     \item{"subject"}{Subject identifiers for the pooled individual concentration measurements for the current interval.}
#'   }
#'   \item{Constants:}
#'   \describe{
#'     \item{a value wrapped in [base::I()]}{The value itself, passed to the
#'     function unchanged.  Use this for an argument that selects a variant of
#'     a shared calculation function (for example, `auc.type = I("AUCall")`)
#'     rather than naming a data source or another parameter.}
#'   }
#'   \item{For the reference interval:}
#'   \describe{
#'     \item{a parameter name wrapped in [pknca_ref()]}{The value of that NCA
#'     parameter calculated in the reference interval, which is the interval
#'     named by the `<name>_ref` column of the interval specification.  A
#'     parameter with any such argument is a secondary parameter; see the
#'     vignette "Secondary parameters".}
#'   }
#' }
#' @examples
#' \dontrun{
#' add.interval.col("cmax",
#'                  FUN="pk.calc.cmax",
#'                  values=c(FALSE, TRUE),
#'                  unit_type="conc",
#'                  pretty_name="Cmax",
#'                  desc="Maximum observed concentration")
#' add.interval.col("cmax.dn",
#'                  FUN="pk.calc.dn",
#'                  values=c(FALSE, TRUE),
#'                  unit_type="conc_dosenorm",
#'                  pretty_name="Cmax (dose-normalized)",
#'                  desc="Maximum observed concentration, dose normalized",
#'                  formalsmap=list(parameter="cmax", dose="totdose"),
#'                  depends=c("cmax", "totdose"))
#' }
#' @family Interval specifications
#'
#' @importFrom utils getS3method
#' @export
add.interval.col <- function(name,
                             FUN,
                             values=c(FALSE, TRUE),
                             unit_type,
                             pretty_name,
                             depends=NULL,
                             desc="",
                             sparse=FALSE,
                             formalsmap=list(),
                             FUN_sparse=NA_character_,
                             formalsmap_sparse=list(),
                             datatype=c("interval",
                                        "individual",
                                        "population"),
                             pptestcd_cdisc=NULL,
                             pptest_cdisc=NULL,
                             formula=NULL,
                             formula_note=NULL,
                             tier="uncommon",
                             selection=NULL,
                             historical_names=NULL,
                             by_route=list()) {
  # Check inputs
  checkmate::assert_character(x = name, len = 1, min.chars = 1, any.missing = FALSE)
  # `<name>_ref` columns in an interval specification are the reference-interval
  # pointers for secondary parameters, `<name>_ref_vary` columns declare the
  # group columns those references may differ in, and `interval_id` names
  # intervals, so a parameter may not take any of these forms.
  if (grepl(pattern = "_ref(_vary)?$", x = name) || name %in% "interval_id") {
    rlang::abort(
      sprintf(
        "The parameter name '%s' is reserved: names ending in '_ref' or '_ref_vary' and the name 'interval_id' identify the reference-interval linkage columns of the interval specification",
        name
      ),
      class = "pknca_error_param_name_reserved"
    )
  }
  checkmate::assert_character(x = FUN, len = 1, any.missing = TRUE) # allows NA
  checkmate::assert_logical(x = sparse, len = 1, any.missing=FALSE)
  # The argument is retired:  `sparse = TRUE` is an error saying how to register
  # a sparse-only parameter, and the default `sparse = FALSE` is accepted so
  # that existing calls keep working.
  if (isTRUE(sparse)) {
    rlang::abort(
      sprintf(
        "The `sparse` argument is retired; a parameter is sparse-only when it has a sparse estimator and no dense function.  Register '%s' with `FUN = NA` and `FUN_sparse = <the calculation function>` (and `formalsmap_sparse` in place of `formalsmap`) instead.",
        name
      ),
      class = "pknca_error_sparse_argument_retired"
    )
  }
  checkmate::assert_character(x = pretty_name, len = 1, min.chars = 1, any.missing=FALSE)
  checkmate::assert_character(x = desc, len = 1, any.missing=FALSE)
  if (nchar(desc) > 40) {
    rlang::warn(
      sprintf(
        "`desc` is %d characters; SDTM requires <=40.  The description for %s will need to be shortened before it can be used in an SDTM submission: %s",
        nchar(desc), sQuote(name), sQuote(desc)
      ),
      class = "pknca_warning_desc_too_long"
    )
  }
  checkmate::assert_character(x = depends, null.ok = TRUE)
  tier <- match.arg(tier, choices = pknca_tiers())
  selection <- assert_selection(selection, name = name)

  # `values` must be either a function (used to validate/coerce) or a vector
  # of allowed values -- both are acceptable, so just ensure it was supplied
  # and is one of those two forms.
  if (!is.function(values) && !is.vector(values)) {
    rlang::abort("`values` must be a function or a vector of allowed values", class = "pknca_error_values_invalid")
  }

  unit_type <-
    match.arg(
      unit_type,
      choices=c(
        "unitless", "fraction", "%", "count",
        "time", "inverse_time",
        "amount", "amount_dose", "amount_time",
        "conc", "conc_dosenorm",
        "dose",
        "volume", "collected_volume",
        "auc", "aumc",
        "auc_dosenorm", "aumc_dosenorm",
        "clearance", "renal_clearance"
      )
    )

  # Validate datatype (only "interval" is currently supported)
  datatype <- match.arg(datatype)
  checkmate::assert_choice(x = datatype, choices = "interval")

  assert_fun_formalsmap(FUN = FUN, formalsmap = formalsmap)
  checkmate::assert_character(x = FUN_sparse, len = 1, any.missing = TRUE) # allows NA
  assert_fun_formalsmap(
    FUN = FUN_sparse, formalsmap = formalsmap_sparse,
    fun_arg = "FUN_sparse", formalsmap_arg = "formalsmap_sparse"
  )
  by_route <-
    assert_by_route(
      by_route = by_route,
      name = name,
      FUN = FUN,
      FUN_sparse = FUN_sparse
    )

  # Default CDISC mappings to name/desc when not provided
  if (is.null(pptestcd_cdisc)) {
    pptestcd_cdisc <- name
  }
  if (is.null(pptest_cdisc)) {
    pptest_cdisc <- desc
  }
  # Validate CDISC arguments: must be a character string or a named list
  # with a "route" element containing named sub-elements
  validate_cdisc_arg(pptestcd_cdisc, "pptestcd_cdisc")
  validate_cdisc_arg(pptest_cdisc, "pptest_cdisc")

  current <- get("interval.cols", envir=.PKNCAEnv)
  replaced_alias_of <- current[[name]]$historical_of
  if (!is.null(replaced_alias_of)) {
    # The user's parameter wins over an earlier name:  the name stops being an
    # alias for the session, and the parameter keeps the alias's place
    current[[replaced_alias_of]]$historical_names <-
      setdiff(current[[replaced_alias_of]]$historical_names, name)
    if (length(current[[replaced_alias_of]]$historical_names) == 0) {
      current[[replaced_alias_of]]$historical_names <- NULL
    }
    current[[name]]$historical_of <- NULL
  }
  if (is.null(historical_names)) {
    historical_names <- current[[name]]$historical_names
  }
  assert_historical_names(name = name, historical_names = historical_names, current = current)
  current[[name]] <-
    list(
      FUN=FUN,
      FUN_sparse=FUN_sparse,
      values=values,
      unit_type=unit_type,
      pretty_name=pretty_name,
      desc=desc,
      formalsmap=formalsmap,
      formalsmap_sparse=formalsmap_sparse,
      depends=depends,
      datatype=datatype,
      pptestcd_cdisc=pptestcd_cdisc,
      pptest_cdisc=pptest_cdisc,
      formula=formula,
      formula_note=formula_note,
      tier=tier,
      selection=selection,
      by_route=by_route
    )
  if (length(historical_names) > 0) {
    current[[name]]$historical_names <- historical_names
  }
  current <- interval_cols_refresh_aliases(current)
  cycle <- find_dependency_cycle(current, roots = c(name, historical_names))
  if (length(cycle) > 0L) {
    abort_dependency_cycle(cycle)
  }
  if (!is.null(replaced_alias_of)) {
    rlang::inform(
      sprintf(
        paste0(
          "'%s' was an earlier name of '%s'; it is now the parameter being ",
          "registered, and it no longer gives the value of '%s' in this ",
          "session"
        ),
        name, replaced_alias_of, replaced_alias_of
      ),
      class = "pknca_message_historical_name_replaced"
    )
  }
  assign("interval.cols", current, envir=.PKNCAEnv)
  # The classification and the values cached per parameter are derived from
  # the whole registry (what a parameter requires depends on everything
  # upstream of it), so any registration can change them.
  interval_cols_clear_caches()
}

# The values cached from the registry, which every registration can change.
# The dependency sort marker ("interval.cols_sorted") is validated by
# get.interval.cols() and sort_interval_cols() through
# interval_cols_is_sorted() against both the registry version token and the
# registry object, so any mutation or direct restore triggers a re-sort.
interval_cols_cache_names <- function() {
  c(
    "parameter_classification", "auc_basis_families",
    "interval.cols_derived", "interval_consistent_sets",
    "interval_auc_params", "parameter_deps_index",
    "interval_table_context", "default_single_dose_aucs",
    "legacy_interval_template"
  )
}

# Current revision of the parameter registry, advanced by
# interval_cols_clear_caches() on every registry mutation.
interval_cols_version <- function() {
  get0(
    "interval.cols_version",
    envir = .PKNCAEnv,
    inherits = FALSE,
    ifnotfound = 0L
  )
}

# Invalidate every value cached from the registry (see
# interval_cols_cache_names()) and advance the registry version token.
interval_cols_clear_caches <- function() {
  assign(
    "interval.cols_version",
    interval_cols_version() + 1L,
    envir = .PKNCAEnv
  )
  for (cache_name in interval_cols_cache_names()) {
    if (exists(cache_name, envir = .PKNCAEnv, inherits = FALSE)) {
      rm(list = cache_name, envir = .PKNCAEnv)
    }
  }
  invisible(NULL)
}

# Whether `cached` matches the current registry version and object.  Checking
# the version catches mutations that keep `interval.cols` intact (such as
# `pknca_concept<-`); checking `registry` also catches an external restore that
# assigns `interval.cols` directly without calling
# interval_cols_clear_caches().
interval_cols_cache_valid <- function(cached, all_intervals) {
  is.list(cached) &&
    identical(cached$version, interval_cols_version()) &&
    identical(cached$registry, all_intervals)
}

# Read a value from a registry cache named in interval_cols_cache_names(), or
# NULL on a miss.  When `key` is given, reads `by_route[[key]]`.
interval_cols_cache_get <- function(cache_name, all_intervals, key = NULL) {
  cached <- get0(cache_name, envir = .PKNCAEnv, inherits = FALSE)
  if (!interval_cols_cache_valid(cached, all_intervals)) {
    return(NULL)
  }
  if (is.null(key)) {
    cached$value
  } else {
    cached$by_route[[key]]
  }
}

# Store a value in a registry cache for `all_intervals` and the current
# registry version.  When `key` is given, stores it under `by_route[[key]]`
# alongside other keys cached for the same registry state.
interval_cols_cache_set <- function(cache_name, value, all_intervals,
                                    key = NULL) {
  if (!(cache_name %in% interval_cols_cache_names())) {
    rlang::abort(
      sprintf("Unknown registry cache name: '%s'", cache_name),
      class = "pknca_error_unknown_registry_cache"
    )
  }
  if (is.null(key)) {
    entry <-
      list(
        version = interval_cols_version(),
        registry = all_intervals,
        value = value
      )
  } else {
    entry <- get0(cache_name, envir = .PKNCAEnv, inherits = FALSE)
    if (!interval_cols_cache_valid(entry, all_intervals)) {
      entry <-
        list(
          version = interval_cols_version(),
          registry = all_intervals,
          by_route = list()
        )
    }
    entry$by_route[[key]] <- value
  }
  assign(cache_name, entry, envir = .PKNCAEnv)
  invisible(value)
}

# Find a dependency cycle reachable from `roots` in `specs`.  Returns the
# parameter names in the cycle in dependency order, closed by repeating the
# starting parameter (e.g. c("p1", "p2", "p1")), or character(0) when no cycle
# is reachable.
find_dependency_cycle <- function(specs, roots = names(specs)) {
  spec_names <- names(specs)
  if (length(spec_names) == 0L || length(roots) == 0L) {
    return(character(0))
  }
  roots <- intersect(roots, spec_names)
  if (length(roots) == 0L) {
    return(character(0))
  }
  # 1L = on the active DFS path, 2L = fully explored without a cycle
  state <- new.env(hash = TRUE, parent = emptyenv())
  for (root in roots) {
    if (!is.null(state[[root]])) {
      next
    }
    raw_deps <- spec_all_depends(specs[[root]])
    root_deps <- raw_deps[raw_deps %in% spec_names]
    if (length(root_deps) == 0L) {
      state[[root]] <- 2L
      next
    }
    path <- root
    deps_stack <- list(root_deps)
    idx <- 1L
    state[[root]] <- 1L
    while (length(path) > 0L) {
      top <- length(path)
      node_deps <- deps_stack[[top]]
      if (idx[[top]] <= length(node_deps)) {
        nxt <- node_deps[[idx[[top]]]]
        idx[[top]] <- idx[[top]] + 1L
        nxt_state <- state[[nxt]]
        if (identical(nxt_state, 1L)) {
          cycle_start <- match(nxt, path)
          return(c(path[seq.int(cycle_start, top)], nxt))
        } else if (is.null(nxt_state)) {
          raw_nxt <- spec_all_depends(specs[[nxt]])
          nxt_deps <- raw_nxt[raw_nxt %in% spec_names]
          if (length(nxt_deps) == 0L) {
            state[[nxt]] <- 2L
          } else {
            state[[nxt]] <- 1L
            path <- c(path, nxt)
            deps_stack[[top + 1L]] <- nxt_deps
            idx <- c(idx, 1L)
          }
        }
      } else {
        state[[path[[top]]]] <- 2L
        path <- path[-top]
        deps_stack <- deps_stack[-top]
        idx <- idx[-top]
      }
    }
  }
  character(0)
}

# Signal a circular dependency error naming the parameters in `cycle`.
abort_dependency_cycle <- function(cycle) {
  rlang::abort(
    sprintf(
      "Circular dependency detected in interval columns: %s",
      paste(cycle, collapse = " -> ")
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
}

# Whether the dependency sort marker matches `current` and the current
# registry version.
interval_cols_is_sorted <- function(current) {
  sorted <- get0("interval.cols_sorted", envir = .PKNCAEnv, inherits = FALSE)
  interval_cols_cache_valid(sorted, current)
}

# Sort the interval columns by dependencies.
#
# Columns are always to the right of columns that they depend on.
sort_interval_cols <- function() {
  current <- get("interval.cols", envir = .PKNCAEnv)
  # Only sort when the registry version or object differs from the last sort,
  # so an in-place re-registration with new dependencies is re-sorted.
  if (interval_cols_is_sorted(current)) {
    return(invisible(names(current)))
  }
  # Build a dependency tree
  myorder <- rep(NA, length(current))
  names(myorder) <- names(current)
  nextnum <- 1
  while (anyNA(myorder)) {
    placed_before <- nextnum
    for (nextorder in seq_along(myorder)[is.na(myorder)]) {
      deps <- spec_all_depends(current[[nextorder]])
      if (length(deps) == 0) {
        # If it doesn't depend on anything then it can go next in order.
        myorder[nextorder] <- nextnum
        nextnum <- nextnum + 1
      } else {
        # If all of its dependencies already have values, then it can be next.
        missing_deps <- deps[!(deps %in% names(myorder))]
        if (length(missing_deps) > 0) {
          rlang::abort(
            sprintf(
              "Invalid dependencies for interval column (please report this as a bug): %s The following dependencies are missing: %s",
              names(myorder)[nextorder],
              paste(missing_deps, collapse = ", ")
            ),
            class = "pknca_error_invalid_dependency"
          )
        }
        if (!anyNA(myorder[deps])) {
          myorder[nextorder] <- nextnum
          nextnum <- nextnum + 1
        }
      }
    }
    if (nextnum == placed_before) {
      unplaced <- names(myorder)[is.na(myorder)]
      cycle <- find_dependency_cycle(current, roots = unplaced)
      if (length(cycle) > 0L) {
        abort_dependency_cycle(cycle)
      }
      rlang::abort(
        sprintf(
          paste0(
            "Circular dependency detected in interval columns; ",
            "unplaced parameters: %s"
          ),
          paste(unplaced, collapse = ", ")
        ),
        class = "pknca_error_interval_cols_dependency_cycle"
      )
    }
  }
  new_names <- names(sort(myorder))
  if (!identical(new_names, names(current))) {
    current <- current[new_names]
    assign("interval.cols", current, envir = .PKNCAEnv)
  }
  assign(
    "interval.cols_sorted",
    list(version = interval_cols_version(), registry = current),
    envir = .PKNCAEnv
  )
  invisible(myorder)
}

#' Get the columns that can be used in an interval specification
#'
#' @returns A list with named elements for each parameter.  Each list element
#'   contains the parameter definition.
#' @seealso [check.interval.specification()] and the vignette "Selection of
#'   Calculation Intervals"
#' @examples
#' get.interval.cols()
#' @family Interval specifications
#' @export
get.interval.cols <- function() {
  current <- get("interval.cols", envir = .PKNCAEnv)
  if (!interval_cols_is_sorted(current)) {
    sort_interval_cols()
    current <- get("interval.cols", envir = .PKNCAEnv)
  }
  current
}

# Values derived from the parameter registry and cached outside it, so that
# get.interval.cols() returns only what add.interval.col() registered.  Each
# element is a list named by parameter: `arg_spec` and `arg_spec_sparse` (see
# parameter_arg_spec()) and `requires` (see set_requires_inputs()).
#
# Validated through interval_cols_cache_valid() against both the registry
# version token and the registry object.
interval_cols_derived <- function(all_intervals = get.interval.cols()) {
  store <- get0("interval.cols_derived", envir = .PKNCAEnv, inherits = FALSE)
  if (!interval_cols_cache_valid(store, all_intervals)) {
    store <-
      list(
        version = interval_cols_version(),
        registry = all_intervals,
        arg_spec = list(),
        arg_spec_sparse = list(),
        requires = list()
      )
    assign("interval.cols_derived", store, envir = .PKNCAEnv)
  }
  store
}

# Add `values`, a list named by parameter, to the `type` element of the store
# that interval_cols_derived() returns for the current registry.
set_interval_cols_derived <- function(type, values) {
  store <- interval_cols_derived()
  if (is.null(store[[type]])) {
    store[[type]] <- list()
  }
  store[[type]][names(values)] <- values
  assign("interval.cols_derived", store, envir=.PKNCAEnv)
  invisible(store)
}

# Dependencies of a registry entry for `route` (NULL for the default, or one
# of pknca_routes()).  An override for `route` that names `depends` replaces
# `spec$depends`; otherwise `spec$depends` applies.
spec_depends_for_route <- function(spec, route = NULL) {
  if (!is.null(route) && !is.null(spec$by_route) &&
      (route %in% names(spec$by_route))) {
    override <- spec$by_route[[route]]
    if ("depends" %in% names(override)) {
      return(override$depends)
    }
  }
  spec$depends
}

# All dependencies a registry entry can have across the default and every
# route override.
spec_all_depends <- function(spec) {
  deps <- list(spec$depends)
  if (length(spec$by_route) > 0L) {
    for (override in spec$by_route) {
      if ("depends" %in% names(override)) {
        deps[[length(deps) + 1L]] <- override$depends
      }
    }
  }
  unique(unlist(deps, use.names = FALSE))
}

# Formals map of a registry entry for `route` (NULL for the default, or one
# of pknca_routes()).  An override for `route` that names `formalsmap`
# replaces `spec$formalsmap`.  A sparse-only parameter has no `by_route` and
# uses `formalsmap_sparse`.
spec_formalsmap_for_route <- function(spec, route = NULL) {
  if (!has_dense_fun(spec)) {
    return(spec$formalsmap_sparse %||% list())
  }
  if (!is.null(route) && !is.null(spec$by_route) &&
      (route %in% names(spec$by_route))) {
    override <- spec$by_route[[route]]
    if ("formalsmap" %in% names(override)) {
      return(override$formalsmap)
    }
  }
  spec$formalsmap
}

# Does a registry entry have a dense calculation function?  `start` and `end`
# have neither, and a parameter registered with `FUN = NA` is either calculated
# only by its sparse estimator or produced as a column of another parameter's
# result.
has_dense_fun <- function(spec) {
  !is.null(spec$FUN) && !is.na(spec$FUN)
}

# Is a parameter calculated only from sparse data?  That is exactly a
# registration with no dense `FUN` and a `FUN_sparse`; there is no separate flag
# to say so (see the retired `sparse` argument of add.interval.col()).
spec_is_sparse_only <- function(spec) {
  !has_dense_fun(spec) && !is.null(spec$FUN_sparse) && !is.na(spec$FUN_sparse)
}

# The function that calculates a parameter, and the formals map that resolves
# its arguments.  For a sparse-only parameter these are the sparse estimator and
# its own formals map, because that is the only way the parameter is ever
# calculated; everything that reasons about "the function this parameter calls"
# reads them here rather than from `FUN` directly.
interval_col_fun <- function(spec) {
  if (has_dense_fun(spec)) spec$FUN else spec$FUN_sparse %||% NA_character_
}

# Registered parameters whose calculation function (from interval_col_fun()) is
# in `funs`.
params_by_fun <- function(funs, all_intervals = get.interval.cols()) {
  checkmate::assert_character(funs, min.chars = 1, any.missing = FALSE)
  if (length(funs) == 0L || length(all_intervals) == 0L) {
    return(character(0))
  }
  param_funs <-
    vapply(
      X = all_intervals,
      FUN = interval_col_fun,
      FUN.VALUE = NA_character_
    )
  names(all_intervals)[param_funs %in% funs]
}

interval_col_formalsmap <- function(spec) {
  if (has_dense_fun(spec)) spec$formalsmap else spec$formalsmap_sparse %||% list()
}

# The parameters that have a sparse-specific estimator (see the `FUN_sparse`
# argument of add.interval.col()).
fun_sparse_params <- function() {
  all_intervals <- get.interval.cols()
  has_fun_sparse <-
    vapply(
      X = all_intervals,
      FUN = function(x) !is.null(x$FUN_sparse) && !is.na(x$FUN_sparse),
      FUN.VALUE = TRUE
    )
  names(all_intervals)[has_fun_sparse]
}

# The parameters that only sparse data can produce.  Two kinds qualify:  one
# registered with a `FUN_sparse` and no `FUN`, and a companion of such a
# parameter -- a column of a sparse estimator's returned data.frame (an AUC's
# standard error and degrees of freedom, say), registered with `FUN = NA` and a
# dependency on the parameter that produces it.
#
# Requesting one of these for dense data can never give a result.  The
# deprecated names among them are still only skipped, for backward
# compatibility; assert_intervals() refuses the rest.
sparse_only_params <- function() {
  all_intervals <- get.interval.cols()
  own_estimator <- vapply(all_intervals, spec_is_sparse_only, FUN.VALUE = TRUE)
  with_fun_sparse <- fun_sparse_params()
  is_companion <-
    vapply(
      X = all_intervals,
      FUN = function(x) {
        !has_dense_fun(x) && !spec_is_sparse_only(x) &&
          (length(x$depends) > 0) && all(x$depends %in% with_fun_sparse)
      },
      FUN.VALUE = TRUE
    )
  names(all_intervals)[own_estimator | is_companion]
}

# Add the start and end interval columns
add.interval.col(
  "start",
  FUN = NA,
  values = as.numeric,
  unit_type="time",
  pretty_name="Interval start",
  desc = "Starting time of the interval"
)
add.interval.col(
  "end",
  FUN = NA,
  values = as.numeric,
  unit_type="time",
  pretty_name="Interval end",
  desc = "End time of the interval (may be Inf)"
)
