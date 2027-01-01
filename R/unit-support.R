#' Create a unit assignment and conversion table
#'
#' This data.frame is typically used for the `units` argument for [PKNCAdata()].
#' If a unit is not given, then all of the units derived from that unit will be
#' `NA`.
#'
#' @param concu,doseu,amountu,timeu Units for concentration, dose, amount, and
#'   time in the source data
#' @param concu_pref,doseu_pref,amountu_pref,timeu_pref Preferred units for
#'   reporting; `conversions` will be automatically.
#' @param conversions An optional data.frame with columns `"PPORRESU"`,
#'   `"PPSTRESU"`, optional `"conversion_factor"`, and optional `"PPTESTCD"`,
#'   for the original calculation units, the standardized units, a conversion
#'   factor to multiply the initial value by to get a standardized value, and
#'   an NCA parameter name.  Rows without `PPTESTCD` (or with `NA` in
#'   `PPTESTCD`) apply to every parameter with that `PPORRESU`; rows with a
#'   `PPTESTCD` apply only to that parameter and override rows without
#'   `PPTESTCD` for the same `PPORRESU`.  This argument overrides any preferred
#'   unit conversions from `concu_pref`, `doseu_pref`, `amountu_pref`, or
#'   `timeu_pref`, as well as automatic conversions.
#' @param volumeu_pref Preferred volume units:  with automatic conversion, the
#'   volume part of the volume, clearance, and collected volume units (see the
#'   "Automatic conversions" section).  It must be a volume, and it has no
#'   effect with `auto_convert = FALSE`.
#' @param auto_convert Convert volumes, clearances, and the fraction excreted
#'   to conventional units (see the "Automatic conversions" section)?  The
#'   default is the `auto_convert_units` option of [PKNCA.options()], `TRUE`
#'   unless it is changed; for the `PKNCAdata` method, the `options` given to
#'   [PKNCAdata()] are used first.
#' @param ... Additional arguments (not used)
#' @returns A unit conversion table with columns for "PPTESTCD" and "PPORRESU"
#'   if `conversions` is not given, and adding "PPSTRESU" and
#'   "conversion_factor" if `conversions` is given.
#' @section Automatic conversions:
#'
#'   With `auto_convert = TRUE`, the units of these parameters are converted to
#'   conventional units:
#'
#'   * Volumes (`vz.*`, `vss.*`):  `"L"`, or `"mL/kg"` when the dose is per kg.
#'   * Clearances (`cl.*`):  `"L/<time>"`, or `"mL/kg/<time>"` when the dose is
#'     per kg.
#'   * Renal clearances (`clr.*`):  `"L/<time>"`.  The amount excreted is not
#'     per kg.
#'   * Collected volumes (`volpk`):  `"L"`.  The collected volume is not per
#'     kg.
#'   * The fraction excreted (`fe`):  `"fraction"`.
#'
#'   The dose is per kg when its units (`doseu_pref`, or `doseu` when there is
#'   no `doseu_pref`) have `"kg"` in the denominator (such as `"mg/kg"` or
#'   `"mg kg-1"`).  `<time>` is `timeu_pref`, or `timeu` when there is no
#'   `timeu_pref`.  `volumeu_pref` replaces `"L"` and `"mL"` in all of these:
#'   with `volumeu_pref = "mL"`, volumes and collected volumes are in `"mL"`,
#'   and clearances and renal clearances in `"mL/<time>"`.  The other
#'   preferred units (`concu_pref`, `amountu_pref`) do not change these
#'   targets.  `volumeu_pref` is used only by automatic conversion; with
#'   `auto_convert = FALSE`, it is ignored with a warning
#'   (`pknca_warning_volumeu_pref_without_auto_convert`).
#'
#'   A unit is converted only when the `units` package can convert it to the
#'   target, so a dose per m^2 or a concentration in `"IU/mL"` keeps its units.
#'   Without the `units` package (version 1.1-0 or later) installed, nothing
#'   is converted automatically.
#'
#'   An automatic conversion replaces the units built from preferred units
#'   (`concu_pref` and the others) for these parameters.  A row of
#'   `conversions` for the same parameter or original units replaces the
#'   automatic conversion.
#'
#' @section Secondary parameters and reference groups:
#'
#'   A secondary parameter (renal clearance, bioavailability, a ratio; see
#'   `vignette("v09-secondary-parameters")`) takes one value from the interval
#'   requesting it and another from a reference interval, so its units are a
#'   quotient of the two groups' units.  The `PKNCAdata` method keeps one row
#'   per group stratum and parameter (with the minimal grouping columns that
#'   separate distinct unit sets and no `<group column>_ref` columns), matching
#'   the layout of a per-group table supplied to [PKNCAdata()].  When [pk.nca()]
#'   or [pknca_unit_conversion()] assigns units to results, it composes the
#'   units of each linked secondary parameter from the requesting group's row
#'   and the reference group's row for the `(own group, reference group)` pairs
#'   and parameters present in the results.  A quotient whose two sides are
#'   convertible into one another is dimensionless and gets `"PPSTRESU"` of
#'   `"fraction"` (for bioavailability `f.*`) or `"unitless"` (for `ratio.*`,
#'   and for `mr.*` when the units are neither mass nor molar) with the
#'   `"conversion_factor"` that turns the raw quotient into that number.
#'
#'   The standardized value of a secondary result is the quotient of its two
#'   sides' standardized values, each converted with its own group's
#'   `"conversion_factor"`.  A table given to [PKNCAdata()] with group columns
#'   (a table per analyte, each from `pknca_units_table()` with the analyte
#'   column added, bound together) is stored as given and composed at result
#'   assignment in the same way.  A table that already supplies
#'   `<group column>_ref` columns (such as hand-edited pair rows) is kept and
#'   joined as given.
#'
#'   A conversion on a secondary parameter's own row (such as a renal clearance
#'   to `"L/hr"` or `"mL/hr"`, `"fraction"` to `"%"`, `"unitless"` to a custom
#'   unit, or hand-edited `"PPSTRESU"` and `"conversion_factor"` values),
#'   including with `auto_convert = FALSE`, is applied to the composed units.
#'
#'   In a table without group columns, a secondary result linked to a
#'   reference interval is composed from its two sides in the same way, so one
#'   table and a table per group give the same units.  A renal clearance
#'   calculated within one interval names no reference and keeps the row the
#'   table gives it, as in PKNCA 0.12.1.  The two can therefore show different
#'   units when only one side is converted:  with the AUC alone converted from
#'   `"hr*ng/mL"` to `"hr*ug/mL"`, a linked `clr.last` is standardized to
#'   `"mg/(hr*ug/mL)"`, while one within one interval stays in
#'   `"mg/(hr*ng/mL)"`.
#'
#'   A metabolite ratio (`mr.<parameter>`) is a ratio of masses, `"g/g"`, or of
#'   amounts of substance, `"mol/mol"`, as its parameter's units say.  The kind
#'   of amount is read from the numerator of the unit (what it measures):  a
#'   mass such as `"ng/mL"` or `"hr*ng/mL"`, or an amount of substance such as
#'   `"nmol/L"` or `"nM"`.  Any other unit (an activity or a count such as
#'   `"IU/mL"` or `"cpm/g"`, an equivalent such as `"ng eq/mL"`, or a unit
#'   written in capitals) leaves the ratio `"unitless"`.  When the standardized
#'   units (or original units, when none are standardized) of one analyte are a
#'   mass and of the other an amount of substance, the ratio is an error
#'   (`pknca_error_mr_units_mixed`), and so is one whose two
#'   analytes a given table does not both describe
#'   (`pknca_error_units_secondary_missing`, also a
#'   `pknca_error_units_partial_missing`, which
#'   `PKNCA.options(allow_partial_missing_units = TRUE)` turns into `NA` units
#'   and a warning).  With each analyte converted to moles with its own
#'   molecular weight, the standardized metabolite ratio is the molar ratio; a
#'   table that converts only the concentration gives a molar `mr.cmax` and a
#'   mass `mr.auclast`, since each ratio is in the units the table gives its
#'   parameter.  See `vignette("v09-secondary-parameters")`.
#' @seealso The `units` argument for [PKNCAdata()]
#' @examples
#' pknca_units_table() # only parameters that are unitless
#' pknca_units_table(
#'   concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr"
#' )
#' @examplesIf requireNamespace("units", quietly = TRUE) && utils::packageVersion("units") >= "1.1-0"
#' # Automatic unit conversion needs the units package
#' pknca_units_table(
#'   concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr",
#'   # Convert clearance and volume units to more understandable units with
#'   # automatic unit conversion
#'   conversions=data.frame(
#'     PPORRESU=c("(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)"),
#'     PPSTRESU=c("mL/kg/hr", "mL/kg")
#'   )
#' )
#' pknca_units_table(
#'   concu="mg/L", doseu="mg/kg", amountu="mg", timeu="hr",
#'   # Convert clearance and volume units to molar units (assuming
#'   conversions=data.frame(
#'     PPORRESU=c("mg/L", "(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)"),
#'     PPSTRESU=c("mmol/L", "mL/kg/hr", "mL/kg"),
#'     # Manual conversion of concentration units from ng/mL to mmol/L (assuming
#'     # a molecular weight of 138.121 g/mol)
#'     conversion_factor=c(1/138.121, NA, NA)
#'   )
#' )
#'
#' # This will make all time-related parameters use "day" even though the
#' # original units are "hr"
#' pknca_units_table(
#'   concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
#'   timeu_pref = "day"
#' )
#'
#' # Convert only `fe` when another parameter (such as tissue `cmax`) shares
#' # the same original unit string
#' pknca_units_table(
#'   concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "hr",
#'   conversions = data.frame(
#'     PPTESTCD = "fe", PPORRESU = "ng/mg", PPSTRESU = "fraction"
#'   ),
#'   auto_convert = FALSE
#' )
#'
#' @export
pknca_units_table <- function(concu, ...) {
  UseMethod("pknca_units_table")
}

#' @rdname pknca_units_table
#' @export
pknca_units_table.default <- function(concu, doseu, amountu, timeu,
                                      concu_pref = NULL, doseu_pref = NULL, amountu_pref = NULL, timeu_pref = NULL,
                                      conversions = data.frame(),
                                      volumeu_pref = NULL,
                                      auto_convert = PKNCA.choose.option(name = "auto_convert_units"), ...) {
  checkmate::assert_flag(auto_convert)
  pknca_units_assert_volume(volumeu_pref)
  pknca_units_warn_volumeu_pref_unused(
    volumeu_pref = volumeu_pref,
    auto_convert = auto_convert
  )
  conversions_user <- pknca_units_validate_conversions(conversions)
  pknca_units_table_build(
    concu = if (missing(concu)) NULL else concu,
    doseu = if (missing(doseu)) NULL else doseu,
    amountu = if (missing(amountu)) NULL else amountu,
    timeu = if (missing(timeu)) NULL else timeu,
    concu_pref = concu_pref,
    doseu_pref = doseu_pref,
    amountu_pref = amountu_pref,
    timeu_pref = timeu_pref,
    conversions_user = conversions_user,
    volumeu_pref = volumeu_pref,
    auto_convert = auto_convert,
    check_unmatched = TRUE
  )$table
}

# Build one unit assignment and conversion table from validated inputs.
# When `check_unmatched = FALSE`, unmatched user conversion row indices are
# returned to the caller so multi-group tables can aggregate across groups.
pknca_units_table_build <- function(concu = NULL, doseu = NULL,
                                    amountu = NULL, timeu = NULL,
                                    concu_pref = NULL, doseu_pref = NULL,
                                    amountu_pref = NULL, timeu_pref = NULL,
                                    conversions_user =
                                      pknca_units_empty_conversions(),
                                    volumeu_pref = NULL,
                                    auto_convert = TRUE,
                                    check_unmatched = TRUE,
                                    params_by_type = NULL,
                                    relabel_mr = TRUE,
                                    call = rlang::caller_env()) {
  if (is.null(params_by_type)) {
    params_by_type <- pknca_units_params_by_type()
  }
  # The unit conversions are grouped by the type of inputs required
  ret <-
    rbind(
      pknca_units_table_unitless(params_by_type = params_by_type),
      pknca_units_table_time(timeu = timeu, params_by_type = params_by_type),
      pknca_units_table_single(concu, "conc", params_by_type = params_by_type),
      pknca_units_table_single(
        amountu, "amount", params_by_type = params_by_type
      ),
      pknca_units_table_quotient(
        amountu, doseu, "amount_dose", params_by_type = params_by_type
      ),
      pknca_units_table_single(doseu, "dose", params_by_type = params_by_type),
      pknca_units_table_conc_dose(
        concu = concu, doseu = doseu, params_by_type = params_by_type
      ),
      # A collected volume (such as `volpk`) is amount excreted over
      # concentration, e.g. "ng/(ng/mL)" = "mL", rather than dose over conc
      pknca_units_table_quotient(
        amountu, concu, "collected_volume", params_by_type = params_by_type
      ),
      pknca_units_table_conc_time(
        concu = concu, timeu = timeu, params_by_type = params_by_type
      ),
      pknca_units_table_quotient(
        amountu, timeu, "amount_time", params_by_type = params_by_type
      ),
      pknca_units_table_conc_time_dose(
        concu = concu,
        timeu = timeu,
        doseu = doseu,
        params_by_type = params_by_type
      ),
      pknca_units_table_conc_time_amount(
        concu = concu,
        timeu = timeu,
        amountu = amountu,
        params_by_type = params_by_type
      )
    )
  # Relabel metabolite ratios to "g/g" or "mol/mol" before matching user
  # conversions so rows written with the table's displayed units match directly
  if (relabel_mr) {
    ret <- pknca_units_table_mr(ret)
  }

  user_expanded <- pknca_units_expand_user_conversions(
    conversions = conversions_user,
    ret = ret,
    call = call
  )
  has_pref <- any(
    !is.null(concu_pref),
    !is.null(doseu_pref),
    !is.null(amountu_pref),
    !is.null(timeu_pref)
  )
  if (has_pref) {
    if (check_unmatched && length(user_expanded$unmatched_labels) > 0L) {
      pknca_units_report_unmatched(
        unmatched_labels = user_expanded$unmatched_labels,
        has_pref = TRUE,
        call = call
      )
    }
    ret_pref <-
      pknca_units_table_build(
        concu = choose_first(concu_pref, concu),
        doseu = choose_first(doseu_pref, doseu),
        amountu = choose_first(amountu_pref, amountu),
        timeu = choose_first(timeu_pref, timeu),
        auto_convert = FALSE,
        check_unmatched = FALSE,
        params_by_type = params_by_type,
        relabel_mr = FALSE,
        call = call
      )$table
    ret_pref <- dplyr::rename(ret_pref, PPSTRESU = "PPORRESU")
    # A metabolite ratio takes its standardized units from its base
    # (pknca_units_table_mr()) rather than from a conversion of its own
    conversions_pref <-
      pknca_join_keyed(
        x = ret[!units_rows_mr(ret), , drop = FALSE],
        y = ret_pref[!units_rows_mr(ret_pref), , drop = FALSE],
        by = "PPTESTCD",
        relationship = "one-to-one",
        type = "left"
      )
    # Drop units that are not converted or not provided
    mask_keep <-
      !is.na(conversions_pref$PPORRESU) &
      !is.na(conversions_pref$PPSTRESU) &
      conversions_pref$PPORRESU != conversions_pref$PPSTRESU
    conversions_pref <- conversions_pref[mask_keep, , drop = FALSE]
    conversions_pref$conversion_factor <- rep(NA_real_, nrow(conversions_pref))
    conversions_pref <- conversions_pref[
      , c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor"),
      drop = FALSE
    ]
  } else {
    conversions_pref <- pknca_units_empty_conversions()
  }

  # Automatic conversions replace a preferred-unit conversion of the same
  # parameter, and a user conversion replaces both
  conversions_auto <-
    if (auto_convert) {
      pknca_units_auto_conversions(
        units = ret,
        doseu = choose_first(doseu_pref, doseu),
        timeu = choose_first(timeu_pref, timeu),
        volumeu = volumeu_pref
      )
    } else {
      pknca_units_empty_conversions()
    }

  conversions <- pknca_units_layer_conversions(
    high = conversions_auto,
    low = conversions_pref
  )
  conversions <- pknca_units_layer_conversions(
    high = user_expanded$matched,
    low = conversions
  )

  extra_cols <- setdiff(ret$PPTESTCD, names(get.interval.cols()))
  if (length(extra_cols) > 0) {
    rlang::abort( # nocov start
      sprintf(
        "Please report a bug. Unknown NCA parameters have units defined: %s",
        paste(extra_cols, collapse = ", ")
      ),
      class = "pknca_error_internal_unknown_nca_units",
      call = call
    ) # nocov end
  }

  # Apply conversion factors
  if (nrow(conversions) > 0L || nrow(conversions_user) > 0L) {
    # Key uniqueness is enforced at validation and by
    # pknca_units_layer_conversions()
    key_cols <- c("PPTESTCD", "PPORRESU")
    if (any(duplicated(conversions[, key_cols, drop = FALSE]))) { # nocov start
      rlang::abort(
        "conversions must not have duplicated PPTESTCD and PPORRESU values",
        class = "pknca_error_units_pporresu_duplicated",
        call = call
      )
    } # nocov end
    # PPSTRESU may be duplicated because some differing original units may
    # converge (e.g. f.obs and deg.fluc)
    conversions <- pknca_units_fill_conversion_factors(
      conversions = conversions,
      call = call
    )
    if (check_unmatched && length(user_expanded$unmatched_labels) > 0L) {
      pknca_units_report_unmatched(
        unmatched_labels = user_expanded$unmatched_labels,
        has_pref = FALSE,
        call = call
      )
    }
    ret <-
      pknca_join_keyed(
        x = ret,
        y = conversions,
        by = c("PPTESTCD", "PPORRESU"),
        relationship = "one-to-one",
        type = "left"
      )
    mr_unconverted <- units_rows_mr(ret) & is.na(ret$PPSTRESU)
    # anything that does not have a specific conversion factor is assumed to be
    # in the correct units, and a unit conversion factor is used to keep the
    # units the same.
    ret$PPSTRESU[is.na(ret$PPSTRESU)] <- ret$PPORRESU[is.na(ret$PPSTRESU)]
    ret$conversion_factor[is.na(ret$conversion_factor)] <- 1
    ret <- pknca_units_table_mr(ret, unconverted_mask = mr_unconverted)
  }
  list(table = ret, unmatched_idx = user_expanded$unmatched_idx)
}

#' @rdname pknca_units_table
#' @export
pknca_units_table.PKNCAdata <- function(concu, ..., conversions = data.frame(),
                                        auto_convert = PKNCA.choose.option(name = "auto_convert_units", options = concu$options)) {
  checkmate::assert_flag(auto_convert)
  conversions <- pknca_units_validate_conversions(conversions)

  # concu is the PKNCAdata object
  o_conc <- as_PKNCAconc(concu)
  o_dose <- as_PKNCAdose(concu)

  has_dose <- !is.null(o_dose) && !all(is.na(o_dose))
  unit_display_labels <- pknca_unit_display_labels(
    o_conc = o_conc,
    o_dose = if (has_dose) o_dose else NULL
  )

  # If needed, ensure that the PKNCA objects have the required unit columns
  o_conc <- ensure_column_unit_exists(o_conc, c("concu", "timeu", "amountu"))
  # Warned once here rather than once per unit set below
  volumeu_pref <- o_conc$units[["volumeu_pref"]][1]
  pknca_units_warn_volumeu_pref_unused(volumeu_pref = volumeu_pref, auto_convert = auto_convert)
  if (!auto_convert) {
    volumeu_pref <- NULL
  }

  # Extract relevant columns from o_conc
  group_conc_cols <- pknca_conc_group_cols(o_conc)
  group_dose_cols <- character(0)
  if (has_dose) {
    o_dose <- ensure_column_unit_exists(o_dose, c("doseu"))
    group_dose_cols <- dplyr::group_vars(o_dose)
    if (is_sparse_pk(o_conc)) {
      group_dose_cols <- setdiff(
        group_dose_cols,
        conc_original_subject_col(o_conc)
      )
    }
  }
  # Rename unit columns to prefixed internal names disjoint from group columns
  # so shared user column names (for example concu="UNIT", doseu="UNIT") stay
  # separate across the join.
  unit_roles <-
    if (has_dose) {
      c("concu", "amountu", "timeu", "doseu")
    } else {
      c("concu", "amountu", "timeu")
    }
  internal_unit_cols <-
    pknca_internal_unit_cols(
      existing_cols = unique(c(group_conc_cols, group_dose_cols)),
      unit_names = unit_roles
    )
  concu_col <- internal_unit_cols[["concu"]]
  amountu_col <- internal_unit_cols[["amountu"]]
  timeu_col <- internal_unit_cols[["timeu"]]

  conc_df <- pknca_conc_table(o_conc)
  d_concu <- conc_df[, group_conc_cols, drop = FALSE]
  d_concu[[concu_col]] <- as.character(conc_df[[o_conc$columns$concu]])
  d_concu[[amountu_col]] <- as.character(conc_df[[o_conc$columns$amountu]])
  d_concu[[timeu_col]] <- as.character(conc_df[[o_conc$columns$timeu]])
  d_concu <- unique(d_concu)

  if (has_dose) {
    # When a dose is present, join dose units with concentration unit columns
    doseu_col <- internal_unit_cols[["doseu"]]
    dose_df <- as.data.frame(o_dose)
    d_doseu <- dose_df[, group_dose_cols, drop = FALSE]
    d_doseu[[doseu_col]] <- as.character(dose_df[[o_dose$columns$doseu]])
    d_doseu <- unique(d_doseu)
    join_cols <- intersect(group_conc_cols, group_dose_cols)
    if (length(join_cols) > 0L) {
      assert_dose_units_unique(
        d_doseu = d_doseu,
        join_cols = join_cols,
        doseu_col = doseu_col,
        doseu_label = unit_display_labels[["doseu"]]
      )
    }
    groups_units_tbl <-
      if (length(join_cols) == 0L) {
        dplyr::cross_join(d_concu, d_doseu)
      } else {
        pknca_join_keyed(
          x = d_concu,
          y = d_doseu,
          by = join_cols,
          relationship = "many-to-one",
          type = "left"
        )
      }
  } else {
    # When no dose is present, dose-related parameters are excluded entirely
    doseu_col <- NULL
    groups_units_tbl <- d_concu
  }
  groups_units_tbl <-
    dplyr::mutate(
      groups_units_tbl,
      dplyr::across(dplyr::everything(), as.character)
    )
  groups_units_tbl <- unique(groups_units_tbl)
  all_unit_cols <- unname(internal_unit_cols)

  # Check that at least for each concentration group units are uniform
  if (length(group_conc_cols) == 0) {
    # No grouping columns: all rows must collapse to a single unique unit set
    mismatching_units_groups <-
      if (nrow(groups_units_tbl) > 1) groups_units_tbl else groups_units_tbl[0, , drop = FALSE]
  } else {
    mask_duplicated_groups <- duplicated(groups_units_tbl[group_conc_cols]) |
      duplicated(groups_units_tbl[group_conc_cols], fromLast = TRUE)
    mismatching_units_groups <- groups_units_tbl[mask_duplicated_groups, , drop = FALSE]
  }
  if (nrow(mismatching_units_groups) > 0) {
    display_cols <- names(mismatching_units_groups)
    group_display_cols <- setdiff(display_cols, internal_unit_cols)
    unit_idx <- match(internal_unit_cols, display_cols)
    mapped_labels <- unname(unit_display_labels[names(internal_unit_cols)])
    non_clashing <- !(mapped_labels %in% group_display_cols)
    display_cols[unit_idx[non_clashing]] <- mapped_labels[non_clashing]
    names(mismatching_units_groups) <- display_cols
    mismatching_units_groups_msg <- name_value_text(mismatching_units_groups)
    rlang::abort(
      sprintf(
        "Units should be uniform at least across concentration groups. Review the units for the next group(s):\n%s",
        paste(mismatching_units_groups_msg, collapse = "\n")
      ),
      class = "pknca_error_units_nonuniform_groups"
    )
  }

  # Check that at least one unit column is not NA
  units.are.all.na <- all(is.na(groups_units_tbl[, all_unit_cols]))
  if (units.are.all.na) return(NULL)

  # Date-time and Date inputs convert to hours (or explicit timeu/timeu_pref).
  # A date-time time unit is a single value, so the column is all missing or
  # all set; when other units are given without timeu, fill it with that unit.
  is_datetime_data <-
    is_datetime_date(conc_df[[o_conc$columns$time]]) ||
    !is.null(concu$time_reference)
  if (is_datetime_data && all(is.na(groups_units_tbl[[timeu_col]]))) {
    groups_units_tbl[[timeu_col]] <-
      as.character(pknca_datetime_time_unit(o_conc))
  }

  # Reduce to the minimal set of grouping columns that identify each unique unit
  # combination.  A simpler alternative would be to retain all grouping columns
  # (treatment, subject, analyte, specimen, ...) and skip this step entirely,
  # but that causes the output table to scale with the number of subjects rather
  # than the number of distinct unit strata.  For a study with 200 subjects x 4
  # analytes x 2 specimens and unit variation only by analyte x specimen,
  # retaining all group columns produces ~400,000 rows (200 * 8 * N_params)
  # versus ~1,000 rows (8 * N_params) here.  The combinatorial search in
  # select_minimal_grouping_cols is O(2^k) in the number of candidate grouping
  # columns k, but k is typically small (2-5) in practice.
  groups_units_tbl <- unique(select_minimal_grouping_cols(groups_units_tbl, all_unit_cols))
  groups_cols <- setdiff(names(groups_units_tbl), all_unit_cols)

  # Build one unit table per distinct unit tuple rather than once per stratum
  unit_keys <- pknca_interval_group_key(groups_units_tbl, all_unit_cols)
  unique_unit_idx <- which(!duplicated(unit_keys))
  unit_map <- match(unit_keys, unit_keys[unique_unit_idx])
  params_by_type <- pknca_units_params_by_type()

  unique_tables <- vector(mode = "list", length = length(unique_unit_idx))
  # Track user conversions that match no group so a conversion targeting one
  # stratum does not warn because another stratum lacks that unit
  unmatched_idx <- seq_len(nrow(conversions))
  concu_pref <- o_conc$units[["concu_pref"]][1]
  amountu_pref <- o_conc$units[["amountu_pref"]][1]
  timeu_pref <- o_conc$units[["timeu_pref"]][1]
  doseu_pref <- if (has_dose) o_dose$units[["doseu_pref"]][1] else NULL
  for (u_i in seq_along(unique_unit_idx)) {
    i <- unique_unit_idx[u_i]
    built_i <- pknca_units_table_build(
      concu = groups_units_tbl[[concu_col]][i],
      doseu = if (has_dose) groups_units_tbl[[doseu_col]][i] else NULL,
      amountu = groups_units_tbl[[amountu_col]][i],
      timeu = groups_units_tbl[[timeu_col]][i],
      # Preferred units are always one value (pknca_set_units()), so every unit
      # set, including one from unit columns, converts to the same units.
      concu_pref = concu_pref,
      doseu_pref = doseu_pref,
      amountu_pref = amountu_pref,
      timeu_pref = timeu_pref,
      conversions_user = conversions,
      volumeu_pref = volumeu_pref,
      auto_convert = auto_convert,
      check_unmatched = FALSE,
      params_by_type = params_by_type
    )
    pknca_units_tbl_i <- built_i$table
    unmatched_idx <- intersect(unmatched_idx, built_i$unmatched_idx)
    if (!has_dose) {
      # Remove parameters that require dose units since no dose was provided
      pknca_units_tbl_i <-
        pknca_units_tbl_i[!is.na(pknca_units_tbl_i$PPORRESU), , drop = FALSE]
    }
    unique_tables[[u_i]] <- pknca_units_tbl_i
  }
  if (length(unmatched_idx) > 0L) {
    has_pref <- any(
      !is.null(concu_pref),
      !is.null(doseu_pref),
      !is.null(amountu_pref),
      !is.null(timeu_pref)
    )
    pknca_units_report_unmatched(
      unmatched_labels = pknca_units_unmatched_labels(
        conversions[unmatched_idx, , drop = FALSE]
      ),
      has_pref = has_pref
    )
  }
  # A unit set whose units are already the preferred ones has no conversions,
  # so its table lacks the standardization columns that another set's table
  # has.  As in pknca_units_table(), its units are the ones to report, with a
  # factor of 1.
  has_std <- vapply(
    X = unique_tables,
    FUN = pknca_units_has_std_cols,
    FUN.VALUE = TRUE
  )
  if (any(has_std)) {
    for (u_i in which(!has_std)) {
      unique_tables[[u_i]]$PPSTRESU <- unique_tables[[u_i]]$PPORRESU
      unique_tables[[u_i]]$conversion_factor <- rep(
        1,
        nrow(unique_tables[[u_i]])
      )
    }
  }
  unit_tables <- unique_tables[unit_map]
  ret <- as.data.frame(dplyr::bind_rows(unit_tables))
  if (length(groups_cols) > 0L) {
    row_counts <- vapply(X = unit_tables, FUN = nrow, FUN.VALUE = 0L)
    group_idx <- rep(seq_len(nrow(groups_units_tbl)), times = row_counts)
    group_df <- groups_units_tbl[group_idx, groups_cols, drop = FALSE]
    rownames(group_df) <- NULL
    rownames(ret) <- NULL
    ret <- cbind(group_df, ret)
  }
  rownames(ret) <- NULL
  ret
}

# Whether a units table carries standardized unit columns
pknca_units_has_std_cols <- function(unit_table) {
  all(c("PPSTRESU", "conversion_factor") %in% names(unit_table))
}

# Fill rows left unconverted when tables with and without standardization
# columns are bound together: a non-NA PPORRESU with NA PPSTRESU and no
# conversion factor (or factor 1) keeps its original units with a factor of 1.
pknca_units_fill_unconverted_std <- function(units) {
  if (!pknca_units_has_std_cols(units)) {
    return(units)
  }
  mask <-
    !is.na(units$PPORRESU) &
    is.na(units$PPSTRESU) &
    (is.na(units$conversion_factor) | units$conversion_factor == 1)
  if (any(mask)) {
    units$PPSTRESU <- as.character(units$PPSTRESU)
    units$PPSTRESU[mask] <- as.character(units$PPORRESU[mask])
    units$conversion_factor[mask] <- 1
  }
  units
}

# Whether two scalar conversion factors agree within floating-point tolerance
pknca_units_factors_equal <- function(x, y, tol = 1e-9) {
  if (length(x) != 1L || length(y) != 1L || is.na(x) || is.na(y)) {
    return(FALSE)
  }
  if (!is.finite(x) || !is.finite(y)) {
    return(identical(x, y))
  }
  abs(x - y) <= tol * max(1, abs(x), abs(y))
}

# Whether any two distinct non-NA unit strings in `unit_values` convert to one
# another (reconciling a ratio or bioavailability across unit strata).
pknca_units_any_convertible_pair <- function(unit_values, factor_cache) {
  uniq <- unique(unit_values[!is.na(unit_values)])
  n_uniq <- length(uniq)
  if (n_uniq < 2L) {
    return(FALSE)
  }
  for (i in seq_len(n_uniq - 1L)) {
    for (j in seq.int(i + 1L, n_uniq)) {
      factor_ij <- pknca_unit_reconcile_factor_cached(
        cache = factor_cache,
        from = uniq[i],
        to = uniq[j]
      )
      if (!is.na(factor_ij)) {
        return(TRUE)
      }
    }
  }
  FALSE
}

# Whether any non-NA unit in `left_values` converts to a distinct non-NA unit
# in `right_values` (such as an amount and AUC for renal clearance).
pknca_units_any_cross_convertible <- function(left_values, right_values,
                                              factor_cache) {
  left_uniq <- unique(left_values[!is.na(left_values)])
  right_uniq <- unique(right_values[!is.na(right_values)])
  if (length(left_uniq) == 0L || length(right_uniq) == 0L) {
    return(FALSE)
  }
  for (u_left in left_uniq) {
    for (u_right in right_uniq) {
      if (!identical(u_left, u_right)) {
        factor_lr <- pknca_unit_reconcile_factor_cached(
          cache = factor_cache,
          from = u_left,
          to = u_right
        )
        if (!is.na(factor_lr)) {
          return(TRUE)
        }
      }
    }
  }
  FALSE
}

# Whether any cross-stratum secondary parameter would standardize across the
# strata of `units` (when `units` lacks `PPSTRESU` and `conversion_factor`).
pknca_units_table_strata_reconcile <- function(units) {
  if (nrow(units) < 2L || !pknca_has_package("units")) {
    return(FALSE)
  }
  by_type <- pknca_units_params_by_type()
  factor_cache <- new.env(parent = emptyenv())
  for (ut in c("conc", "amount", "auc", "auc_dosenorm")) {
    vals <- units$PPORRESU[units$PPTESTCD %in% by_type[[ut]]]
    if (pknca_units_any_convertible_pair(vals, factor_cache)) {
      return(TRUE)
    }
  }
  amount_vals <- units$PPORRESU[units$PPTESTCD %in% by_type[["amount"]]]
  auc_vals <- units$PPORRESU[units$PPTESTCD %in% by_type[["auc"]]]
  pknca_units_any_cross_convertible(amount_vals, auc_vals, factor_cache)
}

# What a single-stratum units table writes for a secondary parameter's own row
# from that stratum's own sides (before any automatic, user, or hand-edited
# conversion of the secondary parameter itself).
secondary_own_self_unit <- function(unit_type, is_mr, own_side, ref_side) {
  if (is_mr) {
    basis <- pknca_units_amount_basis_vec(own_side)
    ifelse(is.na(basis), "unitless", sprintf("%s/%s", basis, basis))
  } else if (identical(unit_type, "unitless")) {
    rep("unitless", length(own_side))
  } else if (identical(unit_type, "fraction")) {
    rep("fraction", length(own_side))
  } else {
    pknca_units_quotient(own_side, ref_side)
  }
}

# The two sides of the quotient a secondary parameter's units compose into,
# named by the formal arguments of its calculation function:  the requesting
# interval's own side over the reference interval's side.  A side naming two
# formals is itself a quotient (bioavailability divides an AUC by a dose on each
# side).  Any other secondary parameter -- one registered elsewhere, or one that
# is secondary only because it depends on another -- has no known composition
# and keeps the single-sided row of its own group.
secondary_unit_sides <- function(param) {
  switch(
    get.interval.cols()[[param]]$FUN,
    pk.calc.clr = list(own = "ae", ref = "auc"),
    pk.calc.ratio = list(own = "test", ref = "reference"),
    pk.calc.f = list(own = c("auc2", "dose2"), ref = c("auc1", "dose1")),
    NULL
  )
}

# One or more unit strings divided by another, in the style of the rest of the
# table; any missing numerator or denominator gives NA_character_
pknca_units_quotient <- function(numerator, denominator) {
  checkmate::assert_character(numerator)
  checkmate::assert_character(denominator)
  if (length(numerator) == 0L || length(denominator) == 0L) {
    return(character(0))
  }
  ret <- sprintf(
    "%s/%s",
    pknca_units_add_paren(numerator),
    pknca_units_add_paren(denominator)
  )
  ret[is.na(numerator) | is.na(denominator)] <- NA_character_
  ret
}

# One or more AUC (or AUMC when `moment = TRUE`) unit strings from
# concentration and time units; any missing input gives NA_character_
pknca_units_auc <- function(concu, timeu, moment = FALSE) {
  checkmate::assert_flag(moment)
  if (length(concu) == 0L || length(timeu) == 0L) {
    return(character(0))
  }
  fmt <- if (moment) "%s^2*%s" else "%s*%s"
  ret <- sprintf(fmt, pknca_units_add_paren(timeu), concu)
  ret[is.na(concu) | is.na(timeu)] <- NA_character_
  ret
}

# The units of one side of a secondary parameter's quotient under one unit set.
# `unit_table` is that unit set's table, `formals_used` names the side's formal
# arguments, `args` maps every formal of that side to the parameter it takes its
# value from, and `unit_column` chooses the original or the standardized units.
secondary_unit_side <- function(unit_table, formals_used, args, unit_column) {
  values <-
    vapply(
      X = args[formals_used],
      FUN = function(target) {
        ret <- unit_table[[unit_column]][unit_table$PPTESTCD %in% target]
        if (length(ret) == 1) as.character(ret) else NA_character_
      },
      FUN.VALUE = ""
    )
  if (anyNA(values)) {
    NA_character_
  } else if (length(values) == 1) {
    unname(values)
  } else {
    pknca_units_quotient(values[[1]], values[[2]])
  }
}

# Add the reference-keyed unit rows that describe secondary parameters
#
# A secondary parameter combines a value from the interval requesting it with
# one from a reference interval, so where units are group-stratified its units
# are a quotient of the two groups' units rather than either group's alone.
# Every row built from a single group therefore gains `<group column>_ref`
# columns holding `NA` -- "this row describes a result that names no reference"
# -- and one row per (own group, reference group) pair is added for each
# secondary parameter whose composition is known.  [pknca_unit_conversion()]
# joins on the `_ref` columns along with everything else, so a result finds the
# row describing the pair of groups it actually came from.
#
# A quotient of two convertible sides is dimensionless, and that row also gets
# `PPSTRESU` of "fraction" (for bioavailability) or "unitless" (for ratios)
# with the factor that turns the raw quotient into it.
# A quotient of two sides that are not convertible (an `mg` dose against a
# `mg/kg` dose) is reported in the composite units, which is the honest answer.
#
# @param units The table built from each unit set on its own
# @param unit_tables That same table per unit set, without the group columns
# @param group_values One row of group values per unit set, in the same order as
#   `unit_tables`
# @param pairs The pairs of unit sets to describe, a data.frame of the indexes
#   `own` and `ref` into `unit_tables`; every pair when NULL
# @param requested The secondary parameters to describe; every one when NULL
# @param own_conversions Apply a conversion on the parameter's own row (a table
#   given to PKNCAdata(); see secondary_pair_units())
# @returns `units` with the `_ref` columns and the reference-keyed rows added
# @keywords Internal
# @noRd
pknca_units_table_secondary <- function(units, unit_tables, group_values, pairs = NULL,
                                        requested = NULL, own_conversions = FALSE) {
  ref_cols <- paste0(names(group_values), "_ref")
  # Each `_ref` column has the type of its group column, as the reference
  # group's values in the pair rows do
  for (i in seq_along(ref_cols)) {
    units[[ref_cols[i]]] <- rep(group_values[[i]][NA_integer_], nrow(units))
  }
  classification <- parameter_classification()
  params <- names(classification$secondary)[classification$secondary]
  has_composition <-
    vapply(
      X = params,
      FUN = function(p) !is.null(secondary_unit_sides(p)),
      FUN.VALUE = TRUE
    )
  params <- params[has_composition]
  if (!is.null(requested)) {
    params <- intersect(params, requested)
  }
  n_sets <- nrow(group_values)
  if (is.null(pairs)) {
    pairs <- data.frame(own = rep(seq_len(n_sets), each = n_sets), ref = rep(seq_len(n_sets), times = n_sets))
  }
  has_std <- pknca_units_has_std_cols(units)
  if (has_std) {
    units <- pknca_units_fill_unconverted_std(units)
    unit_tables <- lapply(
      X = unit_tables,
      FUN = pknca_units_fill_unconverted_std
    )
  }
  std_column <- if (has_std) "PPSTRESU" else "PPORRESU"
  # The factor between one pair of unit strings is the same answer for every
  # parameter and group pair that composes them
  factor_cache <- new.env(parent = emptyenv())
  new_rows <- list()
  for (current_param in params) {
    info <- secondary_param_info(current_param)
    sides <- secondary_unit_sides(current_param)
    is_mr <- is_metabolite_ratio(current_param)
    side_units <- list()
    for (unit_column in unique(c("PPORRESU", std_column))) {
      side_units[[unit_column]] <-
        list(
          own =
            vapply(
              X = unit_tables, FUN = secondary_unit_side, FUN.VALUE = "",
              formals_used = sides$own, args = info$own_args, unit_column = unit_column
            ),
          ref =
            vapply(
              X = unit_tables, FUN = secondary_unit_side, FUN.VALUE = "",
              formals_used = sides$ref, args = info$ref_args, unit_column = unit_column
            )
        )
    }
    own_factors <-
      vapply(
        X = unit_tables, FUN = secondary_unit_side_factor, FUN.VALUE = 1,
        formals_used = sides$own, args = info$own_args, has_std = has_std
      )
    ref_factors <-
      vapply(
        X = unit_tables, FUN = secondary_unit_side_factor, FUN.VALUE = 1,
        formals_used = sides$ref, args = info$ref_args, has_std = has_std
      )
    param_spec <- get.interval.cols()[[current_param]]
    own_self_orig <- secondary_own_self_unit(
      unit_type = param_spec$unit_type,
      is_mr = is_mr,
      own_side = side_units$PPORRESU$own,
      ref_side = side_units$PPORRESU$ref
    )
    own_self_std <- secondary_own_self_unit(
      unit_type = param_spec$unit_type,
      is_mr = is_mr,
      own_side = side_units[[std_column]]$own,
      ref_side = side_units[[std_column]]$ref
    )
    own_self_factors <-
      if (identical(param_spec$unit_type, "renal_clearance")) {
        own_factors / ref_factors
      } else {
        rep(1, length(own_factors))
      }
    for (pair_i in seq_len(nrow(pairs))) {
      own_i <- pairs$own[pair_i]
      ref_i <- pairs$ref[pair_i]
      own_table <- unit_tables[[own_i]]
      base <- own_table[own_table$PPTESTCD %in% current_param, , drop = FALSE]
      if (nrow(base) != 1) {
        # The parameter has no units at all in this unit set (no dose data),
        # and a composed quotient would have none either
        next
      }
      u <- c(side_units$PPORRESU$own[[own_i]], side_units$PPORRESU$ref[[ref_i]])
      s <- c(side_units[[std_column]]$own[[own_i]], side_units[[std_column]]$ref[[ref_i]])
      if (is_mr && pknca_units_mr_pair_mixed(u[1], u[2], s[1], s[2])) {
        # Decide on standardized units when present, and original units
        # otherwise.  A mass over an amount of substance is not a metabolite
        # ratio, so the pair has no row and pknca_unit_conversion() stops
        # when a result needs it.
        next
      }
      current <-
        secondary_pair_units(
          param = current_param, base = base, u = u, s = s,
          side_factor = own_factors[[own_i]] / ref_factors[[ref_i]],
          is_mr = is_mr, has_std = has_std, factor_cache = factor_cache,
          own_conversions = own_conversions,
          own_self_orig = own_self_orig[[own_i]],
          own_self_std = own_self_std[[own_i]],
          own_self_factor = own_self_factors[[own_i]]
        )
      own_values <- group_values[own_i, , drop = FALSE]
      ref_values <- group_values[ref_i, , drop = FALSE]
      names(ref_values) <- ref_cols
      row.names(own_values) <- row.names(ref_values) <- NULL
      new_rows[[length(new_rows) + 1L]] <- cbind(own_values, ref_values, current)
    }
  }
  if (length(new_rows) == 0) {
    # No pair of groups to describe:  only the `_ref` columns are added, so
    # that a result naming a reference finds no row
    return(as.data.frame(units))
  }
  new_rows <- dplyr::bind_rows(new_rows)
  if (!has_std && all(is.na(new_rows$PPSTRESU))) {
    # Nothing standardizes, so the table keeps the two columns it never had
    new_rows$PPSTRESU <- NULL
    new_rows$conversion_factor <- NULL
  } else {
    if (!has_std) {
      units$PPSTRESU <- units$PPORRESU
      units$conversion_factor <- 1
    }
    # As in pknca_units_table(): units without a conversion of their own -- and
    # composites with no conversion to be had -- are already the units to
    # report, and a factor of 1 keeps them
    mask_unconverted <- is.na(new_rows$PPSTRESU) | is.na(new_rows$conversion_factor)
    new_rows$PPSTRESU[mask_unconverted] <- new_rows$PPORRESU[mask_unconverted]
    new_rows$conversion_factor[mask_unconverted] <- 1
  }
  as.data.frame(dplyr::bind_rows(units, new_rows))
}

# The units row of one secondary parameter for one pair of unit sets.
#
# `u` and `s` are the original and the standardized units of the own and the
# reference side, `base` is the parameter's row in the own unit set's table,
# and `side_factor` is the own side's conversion factor over the reference
# side's.  The standardized value is the quotient of the two sides'
# standardized values, so it is the raw quotient times `side_factor`; when the
# two sides' standardized units are convertible into one another, it is also
# multiplied by that conversion, which leaves a pure number.
#
# A metabolite ratio (`is_mr`) of two masses is in "g/g" and of two amounts of
# substance in "mol/mol"; the raw quotient carries that label when the two
# sides are in the same units, and the quotient of the two units otherwise.
#
# When the two sides are in the same units, or in a units table given to
# PKNCAdata() (`own_conversions`), a conversion on the parameter's own row
# ("fraction" to "%", or a clearance to "L/hr") is then applied to the
# composed standardized units when they convert to it:  with the row's own
# factor when they are the units it converts from, and otherwise as a unit
# conversion.  The table PKNCAdata() builds converts each side to the
# preferred units, so its composed units are already the ones to report,
# unless the table converts the parameter's own row automatically (a renal
# clearance to "L/hr"); it then passes `own_conversions = TRUE`.
secondary_pair_units <- function(param, base, u, s, side_factor, is_mr, has_std,
                                 factor_cache, own_conversions = FALSE,
                                 own_self_orig = NA_character_,
                                 own_self_std = NA_character_,
                                 own_self_factor = 1) {
  if (anyNA(u)) {
    # Units the two sides do not both know say nothing the parameter's
    # registered units do not
    return(
      data.frame(
        PPORRESU = base$PPORRESU,
        PPTESTCD = param,
        PPSTRESU = if (has_std) base$PPSTRESU else NA_character_,
        conversion_factor = if (has_std) base$conversion_factor else NA_real_
      )
    )
  }
  param_spec <- get.interval.cols()[[param]]
  dimless_unit <-
    if (identical(param_spec$unit_type, "unitless")) {
      "unitless"
    } else {
      "fraction"
    }
  label <- label_std <- NA_character_
  if (is_mr) {
    label <- pknca_units_amount_ratio(u[1], u[2])
    label_std <- pknca_units_amount_ratio(s[1], s[2])
  }
  std_factor <- side_factor * pknca_unit_reconcile_factor_cached(
    factor_cache, from = s[1], to = s[2]
  )
  if (identical(u[1], u[2])) {
    ret_orig <- if (is.na(label)) base$PPORRESU else label
  } else {
    ret_orig <- pknca_units_quotient(u[1], u[2])
  }
  if (!has_std) {
    ret_std <-
      if (identical(u[1], u[2]) || is.na(std_factor)) {
        NA_character_
      } else {
        dimless_unit
      }
    ret_factor <- if (is.na(ret_std)) NA_real_ else std_factor
  } else if (is.na(std_factor)) {
    ret_std <- pknca_units_quotient(s[1], s[2])
    ret_factor <- side_factor
  } else {
    ret_std <- if (is.na(label_std)) dimless_unit else label_std
    ret_factor <- std_factor
  }
  if (!has_std && !is.na(label_std) && !is.na(ret_std)) {
    ret_std <- label_std
  }
  # A user edit to `base$PPORRESU` (differing from what the own group's sides
  # compose to) overrides the composed original units.
  base_orig_edited <-
    own_conversions &&
    !is.na(own_self_orig) &&
    !is.na(base$PPORRESU) &&
    !identical(base$PPORRESU, own_self_orig)
  if (base_orig_edited) {
    ret_orig <- base$PPORRESU
  }
  # Apply an own-row conversion or user edit on `base` when it differs from
  # both an unconverted identity row and the own group's preferred-unit side
  # composition.  A conversion matching the `units` package factor from
  # `base$PPORRESU` to `base$PPSTRESU` (such as automatic conversion to "L/hr"
  # or a user `conversions` row to "mL/hr") converts `ret_std` via `units`;
  # a custom unit or hand-edited factor that does not match `units` wins
  # directly (or multiplies `ret_factor` when `base` converts from `ret_std`
  # itself, such as "unitless" to "pct").
  can_apply_own <-
    (own_conversions || identical(u[1], u[2])) &&
    has_std && !is.na(ret_std) && !is.na(base$PPSTRESU) &&
    !is.na(base$conversion_factor)
  if (can_apply_own) {
    base_is_unconverted <-
      !base_orig_edited &&
      identical(base$PPSTRESU, base$PPORRESU) &&
      pknca_units_factors_equal(base$conversion_factor, 1)
    base_is_self_std <-
      !base_orig_edited &&
      !is.na(own_self_std) &&
      identical(base$PPSTRESU, own_self_std) &&
      pknca_units_factors_equal(base$conversion_factor, own_self_factor)
    if (!base_is_unconverted && !base_is_self_std) {
      same_dimless <-
        ret_std %in% c(dimless_unit, label_std) &&
        base$PPORRESU %in% c(dimless_unit, label, "g/g", "mol/mol")
      if (identical(ret_std, base$PPORRESU) || same_dimless) {
        ret_std <- base$PPSTRESU
        ret_factor <- ret_factor * base$conversion_factor
      } else {
        base_udunits <- pknca_unit_reconcile_factor_cached(
          factor_cache,
          from = base$PPORRESU,
          to = base$PPSTRESU
        )
        base_is_udunits <-
          !base_orig_edited &&
          !identical(base$PPORRESU, base$PPSTRESU) &&
          !is.na(base_udunits) &&
          pknca_units_factors_equal(base$conversion_factor, base_udunits)
        if (base_is_udunits) {
          to_own <- pknca_unit_reconcile_factor_cached(
            factor_cache,
            from = ret_std,
            to = base$PPSTRESU
          )
          if (!is.na(to_own)) {
            ret_std <- base$PPSTRESU
            ret_factor <- ret_factor * to_own
          }
        } else {
          ret_std <- base$PPSTRESU
          ret_factor <- base$conversion_factor
        }
      }
    }
  }
  data.frame(
    PPORRESU = ret_orig,
    PPTESTCD = param,
    PPSTRESU = ret_std,
    conversion_factor = ret_factor
  )
}

# pknca_unit_reconcile_factor(), remembered in the environment `cache`
pknca_unit_reconcile_factor_cached <- function(cache, from, to) {
  key <- pknca_interval_group_key(list(from = from, to = to), c("from", "to"))
  if (is.null(cache[[key]])) {
    cache[[key]] <- pknca_unit_reconcile_factor(from = from, to = to)
  }
  cache[[key]]
}

# The conversion factor of one side of a secondary parameter's quotient under
# one unit set (1 when the table converts nothing), with the same arguments as
# secondary_unit_side()
secondary_unit_side_factor <- function(unit_table, formals_used, args, has_std) {
  if (!has_std) {
    return(1)
  }
  values <-
    vapply(
      X = args[formals_used],
      FUN = function(target) {
        ret <- unit_table$conversion_factor[unit_table$PPTESTCD %in% target]
        if (length(ret) == 1) as.numeric(ret) else NA_real_
      },
      FUN.VALUE = 1
    )
  if (length(values) == 1) {
    unname(values)
  } else {
    values[[1]] / values[[2]]
  }
}

# The kind of amount a unit measures:  "g" for a mass, "mol" for an amount of
# substance, and NA for anything else (an activity such as "IU/g", a count, an
# equivalent such as "ng eq/mL", a volume, or a missing unit).  The amount is
# read from the unit's numerator (from pknca_units_split(), so "ng/mL" and
# "ng mL-1" are both "ng"), which, apart from time units (the "hr" of
# "hr*ng/mL"), must be one symbol:  a mass or an amount of substance with an
# optional SI prefix ("ng", "mcg", "nmol", and "nM" for nmol/L), matched as
# written.  It does not need the units package.
pknca_units_amount_basis <- function(unit) {
  if (length(unit) != 1 || is.na(unit)) {
    return(NA_character_)
  }
  symbols <- unlist(strsplit(
    pknca_units_split(as.character(unit))$numerator,
    split = "[^A-Za-z\u00b5\u03bc]+"
  ))
  time_symbols <- unique(c(
    names(pknca_difftime_unit_map),
    "second", "seconds", "d", "y", "yr", "year", "years"
  ))
  symbols <- symbols[nzchar(symbols) & !(symbols %in% time_symbols)]
  if (length(symbols) != 1) {
    return(NA_character_)
  }
  prefix <- "(Y|Z|E|P|T|G|M|k|h|da|d|c|m|u|\u00b5|\u03bc|n|p|f|a|z|y)?"
  if (grepl(paste0("^", prefix, "g$"), symbols) || symbols %in% "mcg") {
    "g"
  } else if (grepl(paste0("^", prefix, "(mol|M)$"), symbols)) {
    "mol"
  } else {
    NA_character_
  }
}

# Attach a non-unitary positive exponent to each factor of a parenthesized
# group, leaving an empty vector empty
pknca_units_append_exponent <- function(factors, caret, exp_mag) {
  if (length(factors) == 0L || identical(sub("^0+", "", exp_mag), "1")) {
    return(factors)
  }
  paste0(factors, caret, exp_mag)
}

# The factors of a single unit string's numerator and denominator, for reading
# what a unit measures and what it is per.  The parser is self-contained rather
# than delegating to the `units` package because callers such as the
# metabolite-ratio amount basis must work without `units` installed, and
# udunits does not recognize molar "M"/"nM" or base-R time spellings such as
# "mins" and "wk".  Factors are separated by "*", ".", "\u00b7" or whitespace;
# "/" places the following factor or parenthesized group in the denominator
# (inverting nested divisions); and a unit factor with a negative exponent
# ("mL-1", "kg^-1") moves to the opposite side (dropping an exponent of -1 and
# keeping the magnitude of any other power).  So "ng/mL", "ng mL-1" and
# "ng.mL^-1" all have numerator "ng" and denominator "mL", "mg/kg/day" and
# "mg/(kg*day)" have denominator c("kg", "day"), and "(hr/2)*ng/mL" has
# numerator c("hr", "ng") and denominator c("2", "mL").
pknca_units_split <- function(unit) {
  checkmate::assert_string(unit, na.ok = TRUE)
  empty <- list(numerator = character(0), denominator = character(0))
  if (is.na(unit) || !nzchar(trimws(unit))) {
    return(empty)
  }
  normalized <- gsub("\\^\\(([+-]?[0-9]+)\\)", "^\\1", unit)
  # Keep "." inside decimal numbers (such as "0.1") while splitting on "."
  # between unit symbols (such as "ng.mL-1")
  token_pattern <- "[()/]|(?:[0-9]+\\.[0-9]+|[^[:space:]*.\u00b7/()])+"
  matches <- gregexpr(token_pattern, normalized, perl = TRUE)
  tokens <- regmatches(normalized, matches)[[1L]]
  if (length(tokens) == 0L) {
    return(empty)
  }
  num <- character(0)
  den <- character(0)
  paren_inv <- logical(0)
  paren_num_start <- integer(0)
  paren_den_start <- integer(0)
  div_next <- FALSE
  pure_number <-
    "^[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?$"
  group_exp <- "^\\^?([+-]?[0-9]+)$"
  neg_power <- "^([[:alpha:]\u00b5\u03bc].*?)(\\^?)-([0-9]+)$"
  pos_one <- "^([[:alpha:]\u00b5\u03bc].*?)(?:\\^\\+?1|\\+1)$"
  i <- 1L
  n_tok <- length(tokens)
  while (i <= n_tok) {
    tok <- tokens[i]
    depth <- length(paren_inv)
    current_inv <- if (depth > 0L) paren_inv[depth] else FALSE
    if (tok == "/") {
      div_next <- TRUE
    } else if (tok == "(") {
      paren_inv <- c(paren_inv, xor(current_inv, div_next))
      paren_num_start <- c(paren_num_start, length(num))
      paren_den_start <- c(paren_den_start, length(den))
      div_next <- FALSE
    } else if (tok == ")") {
      div_next <- FALSE
      if (depth > 0L) {
        num_start <- paren_num_start[depth]
        den_start <- paren_den_start[depth]
        paren_inv <- paren_inv[-depth]
        paren_num_start <- paren_num_start[-depth]
        paren_den_start <- paren_den_start[-depth]
        if (i < n_tok && grepl(group_exp, tokens[i + 1L], perl = TRUE)) {
          exp_tok <- tokens[i + 1L]
          i <- i + 1L
          g_num <-
            if (length(num) > num_start) {
              num[(num_start + 1L):length(num)]
            } else {
              character(0)
            }
          g_den <-
            if (length(den) > den_start) {
              den[(den_start + 1L):length(den)]
            } else {
              character(0)
            }
          caret <- if (startsWith(exp_tok, "^")) "^" else ""
          exp_mag <- sub("^\\^?[+-]?", "", exp_tok)
          g_num <- pknca_units_append_exponent(g_num, caret, exp_mag)
          g_den <- pknca_units_append_exponent(g_den, caret, exp_mag)
          if (grepl("-", exp_tok, fixed = TRUE)) {
            num <- c(num[seq_len(num_start)], g_den)
            den <- c(den[seq_len(den_start)], g_num)
          } else {
            num <- c(num[seq_len(num_start)], g_num)
            den <- c(den[seq_len(den_start)], g_den)
          }
        }
      }
    } else {
      in_den <- xor(current_inv, div_next)
      # A numeric scale factor after "/" (such as "mg/100 kg") keeps the
      # following unit in the denominator, matching udunits
      if (!grepl(pure_number, tok, perl = TRUE)) {
        div_next <- FALSE
      }
      if (grepl(neg_power, tok, perl = TRUE)) {
        in_den <- !in_den
        base <- sub(neg_power, "\\1", tok, perl = TRUE)
        caret <- sub(neg_power, "\\2", tok, perl = TRUE)
        exp_mag <- sub(neg_power, "\\3", tok, perl = TRUE)
        tok <- pknca_units_append_exponent(base, caret, exp_mag)
      } else if (grepl(pos_one, tok, perl = TRUE)) {
        tok <- sub(pos_one, "\\1", tok, perl = TRUE)
      }
      if (in_den) {
        den <- c(den, tok)
      } else {
        num <- c(num, tok)
      }
    }
    i <- i + 1L
  }
  list(numerator = num, denominator = den)
}

# Vectorized amount basis: parse each distinct unit string once
pknca_units_amount_basis_vec <- function(units) {
  if (length(units) == 0L) {
    return(character(0))
  }
  uniq <- unique(units)
  uniq_basis <- vapply(
    X = uniq,
    FUN = pknca_units_amount_basis,
    FUN.VALUE = NA_character_,
    USE.NAMES = FALSE
  )
  uniq_basis[match(units, uniq)]
}

# The units of a ratio of two amounts in the units `own` and `ref`:  "g/g" for
# two masses, "mol/mol" for two amounts of substance, and NA when either kind
# is unknown or they differ
pknca_units_amount_ratio <- function(own, ref) {
  if (identical(own, ref)) {
    basis <- pknca_units_amount_basis(own)
    if (is.na(basis)) NA_character_ else sprintf("%s/%s", basis, basis)
  } else {
    basis <- c(pknca_units_amount_basis(own), pknca_units_amount_basis(ref))
    if (anyNA(basis) || basis[1] != basis[2]) {
      NA_character_
    } else {
      sprintf("%s/%s", basis[1], basis[1])
    }
  }
}

# Whether one of `own` and `ref` is a mass and the other an amount of substance
pknca_units_amount_mixed <- function(own, ref) {
  if (identical(own, ref)) {
    return(FALSE)
  }
  basis <- c(pknca_units_amount_basis(own), pknca_units_amount_basis(ref))
  !anyNA(basis) && basis[1] != basis[2]
}

# Whether a metabolite ratio pair mixes mass and molar units, decided on
# standardized units when present (falling back per side to original units
# when a standardized unit is NA) and on original units otherwise
pknca_units_mr_pair_mixed <- function(own_orig, ref_orig, own_std, ref_std) {
  own_u <- choose_first(own_std, own_orig, .default = NA_character_)
  ref_u <- choose_first(ref_std, ref_orig, .default = NA_character_)
  pknca_units_amount_mixed(own_u, ref_u)
}

# The rows of a units table that describe metabolite ratios
units_rows_mr <- function(units) {
  ret <- !is.na(units$PPTESTCD) & startsWith(units$PPTESTCD, "mr.")
  if (any(ret)) {
    ret[ret] <- is_metabolite_ratio(units$PPTESTCD[ret])
  }
  ret
}

# Base parameter name of one metabolite ratio parameter
pknca_mr_base_param <- function(param, all_intervals) {
  spec <- all_intervals[[param]]
  if (identical(spec$FUN, "pk.calc.ratio") &&
      is.character(spec$formalsmap$test) &&
      length(spec$formalsmap$test) == 1L) {
    return(spec$formalsmap$test)
  }
  unname(secondary_param_info(param)$own_args[[1L]])
}

# A metabolite ratio (`mr.<base>`) within one unit set divides two values in
# the same units, so it is a ratio of masses ("g/g") or of amounts of substance
# ("mol/mol"), as its base's units say, rather than "unitless".  Its
# standardized units follow its base's standardized units in the same way,
# unless a conversion of the metabolite ratio itself (or of "unitless") was
# requested.  A base whose kind of amount is unknown leaves the row as it is.
pknca_units_table_mr <- function(units, unconverted_mask = NULL) {
  mr_mask <- units_rows_mr(units)
  params_col <- units$PPTESTCD
  dup_params <- unique(params_col[duplicated(params_col)])
  mr_params <- setdiff(unique(params_col[mr_mask]), dup_params)
  if (length(mr_params) == 0L) {
    return(units)
  }
  all_intervals <- get.interval.cols()
  base_params <- vapply(
    X = mr_params,
    FUN = pknca_mr_base_param,
    FUN.VALUE = "",
    all_intervals = all_intervals,
    USE.NAMES = FALSE
  )
  base_idx <- match(base_params, params_col)
  valid <- !(base_params %in% dup_params) & !is.na(base_idx)
  if (!any(valid)) {
    return(units)
  }
  mr_idx <- match(mr_params[valid], params_col)
  base_idx <- base_idx[valid]
  orig_basis <- pknca_units_amount_basis_vec(units$PPORRESU[base_idx])
  has_label <- !is.na(orig_basis)
  if (!any(has_label)) {
    return(units)
  }
  mr_idx <- mr_idx[has_label]
  base_idx <- base_idx[has_label]
  labels <- sprintf("%s/%s", orig_basis[has_label], orig_basis[has_label])
  units$PPORRESU[mr_idx] <- labels
  has_std <- all(c("PPSTRESU", "conversion_factor") %in% names(units))
  if (has_std) {
    update_std <- !is.na(unconverted_mask[mr_idx]) & unconverted_mask[mr_idx]
    if (any(update_std)) {
      std_basis <- pknca_units_amount_basis_vec(
        units$PPSTRESU[base_idx[update_std]]
      )
      std_labels <- ifelse(
        is.na(std_basis),
        labels[update_std],
        sprintf("%s/%s", std_basis, std_basis)
      )
      units$PPSTRESU[mr_idx[update_std]] <- std_labels
    }
  }
  units
}

pknca_units_table_single <- function(unit, unit_type, params_by_type = NULL) {
  if (useless(unit)) {
    unit <- NA_character_
  }
  data.frame(
    PPORRESU = unit,
    PPTESTCD = pknca_find_units_param(
      unit_type = unit_type,
      params_by_type = params_by_type
    )
  )
}

pknca_units_table_quotient <- function(numerator, denominator, unit_type,
                                       params_by_type = NULL) {
  unit <-
    if (useless(numerator) || useless(denominator)) {
      NA_character_
    } else {
      pknca_units_quotient(numerator, denominator)
    }
  pknca_units_table_single(unit, unit_type, params_by_type = params_by_type)
}

pknca_units_table_unitless <- function(params_by_type = NULL) {
  rbind(
    pknca_units_table_single(
      "unitless", "unitless", params_by_type = params_by_type
    ),
    pknca_units_table_single(
      "fraction", "fraction", params_by_type = params_by_type
    ),
    pknca_units_table_single("%", "%", params_by_type = params_by_type),
    pknca_units_table_single(
      "count", "count", params_by_type = params_by_type
    )
  )
}

choose_first <- function(x, y, .default = NA) {
  if (!useless(x)) {
    x
  } else if (!useless(y)) {
    y
  } else {
    .default
  }
}

useless <- function(x) {
  if (missing(x)) {
    return(TRUE)
  } else if (length(x) > 1) {
    rlang::abort(
      sprintf(
        "Only one unit may be provided at a time: %s",
        paste(x, collapse = ", ")
      ),
      class = "pknca_error_units_multiple_provided"
    )
  } else if (length(x) == 0 && !is.null(x)) {
    # NULL and NA say that there is no unit; an empty vector says nothing
    rlang::abort(
      sprintf("A unit must be one value, NA, or NULL, not a zero-length %s", class(x)[1]),
      class = "pknca_error_units_zero_length"
    )
  }
  is.null(x) || is.na(x)
}

pknca_units_table_time <- function(timeu, params_by_type = NULL) {
  rbind(
    pknca_units_table_single(timeu, "time", params_by_type = params_by_type),
    pknca_units_table_quotient(
      "1", timeu, "inverse_time", params_by_type = params_by_type
    )
  )
}

pknca_units_table_conc_dose <- function(concu, doseu, params_by_type = NULL) {
  rbind(
    pknca_units_table_quotient(
      concu, doseu, "conc_dosenorm", params_by_type = params_by_type
    ),
    pknca_units_table_quotient(
      doseu, concu, "volume", params_by_type = params_by_type
    )
  )
}

pknca_units_table_conc_time <- function(concu, timeu, params_by_type = NULL) {
  if (useless(concu) || useless(timeu)) {
    auc <- aumc <- NA_character_
  } else {
    auc <- pknca_units_auc(concu = concu, timeu = timeu)
    aumc <- pknca_units_auc(concu = concu, timeu = timeu, moment = TRUE)
  }
  rbind(
    pknca_units_table_single(auc, "auc", params_by_type = params_by_type),
    pknca_units_table_single(aumc, "aumc", params_by_type = params_by_type)
  )
}

pknca_units_table_conc_time_dose <- function(concu, timeu, doseu,
                                             params_by_type = NULL) {
  if (useless(concu) || useless(timeu) || useless(doseu)) {
    auc_dosenorm <- aumc_dosenorm <- clearance <- NA_character_
  } else {
    auc_unit <- pknca_units_auc(concu = concu, timeu = timeu)
    aumc_unit <- pknca_units_auc(concu = concu, timeu = timeu, moment = TRUE)
    auc_dosenorm <- pknca_units_quotient(auc_unit, doseu)
    aumc_dosenorm <- pknca_units_quotient(aumc_unit, doseu)
    clearance <- pknca_units_quotient(doseu, auc_unit)
  }
  rbind(
    pknca_units_table_single(
      auc_dosenorm, "auc_dosenorm", params_by_type = params_by_type
    ),
    pknca_units_table_single(
      aumc_dosenorm, "aumc_dosenorm", params_by_type = params_by_type
    ),
    pknca_units_table_single(
      clearance, "clearance", params_by_type = params_by_type
    )
  )
}

pknca_units_table_conc_time_amount <- function(concu, timeu, amountu,
                                               params_by_type = NULL) {
  renal_clearance <-
    if (useless(concu) || useless(timeu) || useless(amountu)) {
      NA_character_
    } else {
      auc_unit <- pknca_units_auc(concu = concu, timeu = timeu)
      pknca_units_quotient(amountu, auc_unit)
    }
  pknca_units_table_single(
    renal_clearance, "renal_clearance", params_by_type = params_by_type
  )
}

# Empty conversion table with the canonical keyed columns
pknca_units_empty_conversions <- function() {
  data.frame(
    PPTESTCD = character(),
    PPORRESU = character(),
    PPSTRESU = character(),
    conversion_factor = numeric()
  )
}

# Validate user-supplied `conversions`, normalizing optional `PPTESTCD` and
# `conversion_factor` columns, coercing unit/parameter columns to character,
# and rejecting unknown parameters or duplicate keys
pknca_units_validate_conversions <- function(conversions) {
  checkmate::assert_data_frame(conversions)
  if (nrow(conversions) == 0L) {
    return(pknca_units_empty_conversions())
  }
  checkmate::assert_names(
    names(conversions),
    subset.of = c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor"),
    must.include = c("PPORRESU", "PPSTRESU")
  )
  conversions$PPORRESU <- as.character(conversions$PPORRESU)
  conversions$PPSTRESU <- as.character(conversions$PPSTRESU)
  if (!("conversion_factor" %in% names(conversions))) {
    conversions$conversion_factor <- NA_real_
  }
  if (!("PPTESTCD" %in% names(conversions))) {
    conversions$PPTESTCD <- NA_character_
  } else if (all(is.na(conversions$PPTESTCD))) {
    conversions$PPTESTCD <- NA_character_
  } else {
    conversions$PPTESTCD <- as.character(conversions$PPTESTCD)
    assert_param_name(conversions$PPTESTCD[!is.na(conversions$PPTESTCD)])
  }
  mask_keyed <- !is.na(conversions$PPTESTCD)
  unkeyed <- conversions[!mask_keyed, , drop = FALSE]
  keyed <- conversions[mask_keyed, , drop = FALSE]
  if (any(duplicated(unkeyed$PPORRESU))) {
    rlang::abort(
      "conversions$PPORRESU must not have duplicated values",
      class = "pknca_error_units_pporresu_duplicated"
    )
  }
  if (any(duplicated(keyed[, c("PPTESTCD", "PPORRESU"), drop = FALSE]))) {
    rlang::abort(
      "conversions must not have duplicated PPTESTCD and PPORRESU values",
      class = "pknca_error_units_pporresu_duplicated"
    )
  }
  conversions[
    , c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor"),
    drop = FALSE
  ]
}

# Format unmatched user `conversions` rows for error and warning messages:
# "PPORRESU" for unkeyed rows and "PPTESTCD (PPORRESU)" for keyed rows
pknca_units_unmatched_labels <- function(conversions) {
  if (nrow(conversions) == 0L) {
    return(character())
  }
  mask_keyed <- !is.na(conversions$PPTESTCD)
  ifelse(
    mask_keyed,
    sprintf("%s (%s)", conversions$PPTESTCD, conversions$PPORRESU),
    conversions$PPORRESU
  )
}

# Report user `conversions` rows that matched no parameter in the table
pknca_units_report_unmatched <- function(unmatched_labels, has_pref,
                                         call = rlang::caller_env()) {
  if (length(unmatched_labels) == 0L) {
    # All callers check length(unmatched_labels) > 0L before calling
    return(invisible(NULL)) # nocov
  }
  label_text <- paste0("'", unmatched_labels, "'", collapse = ", ")
  if (has_pref) {
    rlang::abort(
      sprintf(
        paste0(
          "Cannot find PPORRESU match between conversions and preferred ",
          "unit conversions for: %s.  Check PPORRESU values in ",
          "'conversions' argument."
        ),
        label_text
      ),
      class = "pknca_error_units_pporresu_no_match",
      call = call
    )
  }
  rlang::warn(
    sprintf(
      paste0(
        "The following unit conversions were supplied but do not match ",
        "any units to convert: %s"
      ),
      label_text
    ),
    class = "pknca_warning_units_unexpected_conversions",
    call = call
  )
  invisible(NULL)
}

# Combine two keyed conversion tables, keeping `high` where a
# (PPTESTCD, PPORRESU) pair appears in both
pknca_units_layer_conversions <- function(high, low) {
  if (nrow(high) == 0L) {
    return(low)
  }
  if (nrow(low) == 0L) {
    return(high)
  }
  key_cols <- c("PPTESTCD", "PPORRESU")
  high_keys <- pknca_interval_group_key(high, key_cols)
  low_keys <- pknca_interval_group_key(low, key_cols)
  rbind(high, low[!(low_keys %in% high_keys), , drop = FALSE])
}

# Format one row of user `conversions` for conflict error messages
pknca_units_conversion_row_label <- function(idx, conversions) {
  pptestcd <- conversions$PPTESTCD[idx]
  pporresu <- conversions$PPORRESU[idx]
  ppstresu <- conversions$PPSTRESU[idx]
  if (is.na(pptestcd)) {
    sprintf("row %d ('%s' -> '%s')", idx, pporresu, ppstresu)
  } else {
    sprintf("row %d (%s: '%s' -> '%s')", idx, pptestcd, pporresu, ppstresu)
  }
}

# Abort when user `conversions` supplies both a metabolite ratio's displayed
# unit ("g/g" or "mol/mol") and its pre-relabel unit ("unitless") for the same
# parameter at the same specificity level (both keyed or both unkeyed)
pknca_units_abort_mr_conflicts <- function(conflicts, conversions,
                                           call = rlang::caller_env()) {
  if (nrow(conflicts) == 0L) {
    return(invisible(NULL))
  }
  pair_keys <- pknca_interval_group_key(conflicts, c("row1", "row2"))
  unique_keys <- unique(pair_keys)
  entries <- character()
  for (key in unique_keys) {
    idx <- which(pair_keys == key)
    r1 <- conflicts$row1[idx[1L]]
    r2 <- conflicts$row2[idx[1L]]
    lbl1 <- pknca_units_conversion_row_label(r1, conversions)
    lbl2 <- pknca_units_conversion_row_label(r2, conversions)
    params <- paste(conflicts$PPTESTCD[idx], collapse = ", ")
    entries <- c(
      entries,
      sprintf("  %s and %s:\n    %s", lbl1, lbl2, params)
    )
  }
  header <- paste0(
    "conversions must not supply both displayed and pre-relabel ",
    "('unitless') rows for the same metabolite ratio parameter:"
  )
  rlang::abort(
    paste(c(header, entries), collapse = "\n"),
    class = "pknca_error_units_pporresu_duplicated",
    call = call
  )
}

# Match user `conversions` against `ret`, expanding unkeyed rows to every
# matching (PPTESTCD, PPORRESU) pair in `ret` with keyed rows taking
# precedence.  Metabolite-ratio rows relabelled to "g/g" or "mol/mol" match
# either their displayed unit or their pre-relabel "unitless" unit; supplying
# both at the same specificity level (two keyed rows or two unkeyed rows) for
# the same parameter aborts with `pknca_error_units_pporresu_duplicated`.
pknca_units_expand_user_conversions <- function(conversions, ret,
                                                call = rlang::caller_env()) {
  if (nrow(conversions) == 0L) {
    return(list(
      matched = pknca_units_empty_conversions(),
      unmatched_idx = integer(),
      unmatched_labels = character()
    ))
  }
  key_cols <- c("PPTESTCD", "PPORRESU")
  ret_non_na <- ret[!is.na(ret$PPORRESU), key_cols, drop = FALSE]
  mr_relabelled <- ret_non_na[
    units_rows_mr(ret_non_na) & !(ret_non_na$PPORRESU %in% "unitless"),
    ,
    drop = FALSE
  ]
  row_id <- seq_len(nrow(conversions))
  mask_keyed <- !is.na(conversions$PPTESTCD)
  keyed_idx <- row_id[mask_keyed]
  unkeyed_idx <- row_id[!mask_keyed]
  user_keyed <- conversions[keyed_idx, , drop = FALSE]
  user_unkeyed <- conversions[unkeyed_idx, , drop = FALSE]
  matched_user_idx <- integer()
  conflicts <- data.frame(
    PPTESTCD = character(),
    row1 = integer(),
    row2 = integer()
  )

  ret_keys <- pknca_interval_group_key(ret_non_na, key_cols)
  matched_keyed_direct <- pknca_units_empty_conversions()
  matched_keyed_mr <- pknca_units_empty_conversions()
  if (nrow(user_keyed) > 0L) {
    keyed_keys <- pknca_interval_group_key(user_keyed, key_cols)
    mask_direct <- keyed_keys %in% ret_keys
    matched_keyed_direct <- user_keyed[mask_direct, , drop = FALSE]
    keyed_direct_rows <- keyed_idx[mask_direct]
    matched_user_idx <- c(matched_user_idx, keyed_direct_rows)
    if (any(!mask_direct) && nrow(mr_relabelled) > 0L) {
      rem_idx <- which(!mask_direct)
      mr_pos <- match(user_keyed$PPTESTCD[rem_idx], mr_relabelled$PPTESTCD)
      mask_mr <- !is.na(mr_pos) & user_keyed$PPORRESU[rem_idx] %in% "unitless"
      if (any(mask_mr)) {
        hit_local <- rem_idx[mask_mr]
        matched_keyed_mr <- user_keyed[hit_local, , drop = FALSE]
        matched_keyed_mr$PPORRESU <- mr_relabelled$PPORRESU[mr_pos[mask_mr]]
        keyed_mr_rows <- keyed_idx[hit_local]
        matched_user_idx <- c(matched_user_idx, keyed_mr_rows)
        dup_pos <- match(
          matched_keyed_mr$PPTESTCD,
          matched_keyed_direct$PPTESTCD
        )
        mask_dup <- !is.na(dup_pos)
        if (any(mask_dup)) {
          r_dir <- keyed_direct_rows[dup_pos[mask_dup]]
          r_mr <- keyed_mr_rows[mask_dup]
          conflicts <- rbind(
            conflicts,
            data.frame(
              PPTESTCD = matched_keyed_mr$PPTESTCD[mask_dup],
              row1 = pmin(r_dir, r_mr),
              row2 = pmax(r_dir, r_mr)
            )
          )
        }
      }
    }
  }

  matched_unkeyed_direct <- pknca_units_empty_conversions()
  matched_unkeyed_mr <- pknca_units_empty_conversions()
  if (nrow(user_unkeyed) > 0L) {
    matched_unkeyed_direct <-
      pknca_join_keyed(
        x = ret_non_na,
        y = user_unkeyed[
          , c("PPORRESU", "PPSTRESU", "conversion_factor"), drop = FALSE
        ],
        by = "PPORRESU",
        relationship = "many-to-one",
        type = "inner"
      )
    mask_u_direct <- user_unkeyed$PPORRESU %in% matched_unkeyed_direct$PPORRESU
    matched_user_idx <- c(matched_user_idx, unkeyed_idx[mask_u_direct])
    unitless_pos <- which(user_unkeyed$PPORRESU %in% "unitless")
    if (length(unitless_pos) == 1L && nrow(mr_relabelled) > 0L) {
      matched_unkeyed_mr <- data.frame(
        PPTESTCD = mr_relabelled$PPTESTCD,
        PPORRESU = mr_relabelled$PPORRESU,
        PPSTRESU = rep(
          user_unkeyed$PPSTRESU[unitless_pos],
          nrow(mr_relabelled)
        ),
        conversion_factor = rep(
          user_unkeyed$conversion_factor[unitless_pos],
          nrow(mr_relabelled)
        )
      )
      matched_user_idx <- c(matched_user_idx, unkeyed_idx[unitless_pos])
      dup_pos <- match(
        matched_unkeyed_mr$PPTESTCD,
        matched_unkeyed_direct$PPTESTCD
      )
      mask_dup <- !is.na(dup_pos)
      if (any(mask_dup)) {
        dir_u <- matched_unkeyed_direct$PPORRESU[dup_pos[mask_dup]]
        r_dir <- unkeyed_idx[match(dir_u, user_unkeyed$PPORRESU)]
        r_mr <- rep(unkeyed_idx[unitless_pos], sum(mask_dup))
        conflicts <- rbind(
          conflicts,
          data.frame(
            PPTESTCD = matched_unkeyed_mr$PPTESTCD[mask_dup],
            row1 = pmin(r_dir, r_mr),
            row2 = pmax(r_dir, r_mr)
          )
        )
      }
    }
  }

  pknca_units_abort_mr_conflicts(
    conflicts = conflicts,
    conversions = conversions,
    call = call
  )

  matched_keyed <- rbind(matched_keyed_direct, matched_keyed_mr)
  matched_unkeyed <- rbind(matched_unkeyed_direct, matched_unkeyed_mr)
  unmatched_idx <- setdiff(row_id, matched_user_idx)
  list(
    matched = pknca_units_layer_conversions(
      high = matched_keyed,
      low = matched_unkeyed
    ),
    unmatched_idx = unmatched_idx,
    unmatched_labels = pknca_units_unmatched_labels(
      conversions[unmatched_idx, , drop = FALSE]
    )
  )
}

# The conventional reporting units of the volume and clearance families:  "L"
# and "L/<time>", or "mL/kg" and "mL/kg/<time>" when the dose is per kg; renal
# clearance is "L/<time>" and a collected volume "L" (neither is per kg); and
# an amount over a dose (`fe`) is a "fraction".  `volumeu` (the preferred volume
# units) replaces "L" and "mL" in all of them.  Each parameter is converted on
# its own whenever its units convert to its target.
pknca_units_auto_conversions <- function(units, doseu, timeu, volumeu = NULL) {
  ret <- pknca_units_empty_conversions()
  weight_based <-
    !useless(doseu) && "kg" %in% pknca_units_split(doseu)$denominator
  time_std <- if (useless(timeu)) NA_character_ else timeu
  volume_raw <- if (useless(volumeu)) NA_character_ else volumeu
  volume_std <- choose_first(volume_raw, if (weight_based) "mL" else "L")
  renal_volume_std <- choose_first(volume_raw, "L")
  volume_target <-
    if (weight_based) {
      pknca_units_quotient(volume_std, "kg")
    } else {
      volume_std
    }
  clearance_std <-
    if (is.na(time_std)) {
      NA_character_
    } else if (weight_based) {
      sprintf(
        "%s/kg/%s",
        pknca_units_add_paren(volume_std),
        pknca_units_add_paren(time_std)
      )
    } else {
      pknca_units_quotient(volume_std, time_std)
    }
  renal_clearance_std <-
    if (is.na(time_std)) {
      NA_character_
    } else {
      pknca_units_quotient(renal_volume_std, time_std)
    }
  targets <-
    data.frame(
      unit_type = c(
        "volume", "clearance", "renal_clearance",
        "collected_volume", "amount_dose"
      ),
      PPSTRESU = c(
        volume_target,
        clearance_std,
        renal_clearance_std,
        renal_volume_std,
        "fraction"
      )
    )
  # The units to convert to; a fraction is dimensionless
  targets$to <- ifelse(targets$PPSTRESU %in% "fraction", "1", targets$PPSTRESU)
  all_cols <- get.interval.cols()
  unit_type <- vapply(
    X = all_cols[units$PPTESTCD],
    FUN = "[[",
    FUN.VALUE = "",
    "unit_type",
    USE.NAMES = FALSE
  )
  row_target <- match(unit_type, targets$unit_type)
  mask_cand <-
    !is.na(row_target) &
    !is.na(units$PPORRESU) &
    !is.na(targets$PPSTRESU[row_target])
  cand_idx <- which(mask_cand)
  if (length(cand_idx) == 0L) {
    return(ret)
  }
  if (!pknca_has_package("units")) {
    # Reached only where the Suggests-level `units` package is not installed
    rlang::inform( # nocov start
      paste0(
        "Volumes and clearances are not converted automatically without ",
        "the units package (version 1.1-0 or later) installed"
      ),
      class = "pknca_message_units_auto_convert_unavailable",
      .frequency = "once",
      .frequency_id = "pknca_units_auto_convert_unavailable"
    )
    return(ret) # nocov end
  }
  cand_from <- units$PPORRESU[cand_idx]
  cand_std <- targets$PPSTRESU[row_target[cand_idx]]
  cand_to <- targets$to[row_target[cand_idx]]
  factor_cache <- new.env(parent = emptyenv())
  factors <- rep(NA_real_, length(cand_idx))
  for (i in seq_along(cand_idx)) {
    factors[i] <- pknca_unit_reconcile_factor_cached(
      cache = factor_cache,
      from = cand_from[i],
      to = cand_to[i]
    )
  }
  keep <- !is.na(factors)
  if (!any(keep)) {
    return(ret)
  }
  data.frame(
    PPTESTCD = units$PPTESTCD[cand_idx[keep]],
    PPORRESU = cand_from[keep],
    PPSTRESU = cand_std[keep],
    conversion_factor = factors[keep]
  )
}

# Preferred volume units must be a volume, because they set the volume part of
# the automatic volume and clearance units.  Checked only with the `units`
# package, which is what does the conversion.
pknca_units_assert_volume <- function(volumeu) {
  if (!useless(volumeu) && pknca_has_package("units") &&
      is.na(pknca_unit_reconcile_factor(from = "L", to = volumeu))) {
    rlang::abort(
      sprintf("`volumeu_pref` must be a unit of volume, not '%s'", volumeu),
      class = "pknca_error_units_volumeu_pref_not_volume"
    )
  }
  invisible(volumeu)
}

# `volumeu_pref` is used only by automatic conversion
pknca_units_warn_volumeu_pref_unused <- function(volumeu_pref, auto_convert) {
  if (!auto_convert && !useless(volumeu_pref)) {
    rlang::warn(
      "`volumeu_pref` sets the units of automatic conversions only, so it is ignored with `auto_convert = FALSE`",
      class = "pknca_warning_volumeu_pref_without_auto_convert"
    )
  }
  invisible(NULL)
}

# Group registered parameter names by their `unit_type` in one pass
pknca_units_params_by_type <- function(all_intervals = get.interval.cols()) {
  unit_types <- vapply(
    X = all_intervals,
    FUN = "[[",
    FUN.VALUE = "",
    "unit_type",
    USE.NAMES = FALSE
  )
  split(names(all_intervals), unit_types)
}

#' Find NCA parameters with a given unit type
#'
#' @param unit_type The type of unit as assigned with `add.interval.col`
#' @param params_by_type Optional precomputed list mapping each `unit_type` to
#'   its parameter names (from `pknca_units_params_by_type()`)
#' @returns A character vector of parameters with a given unit type
#' @keywords Internal
pknca_find_units_param <- function(unit_type, params_by_type = NULL) {
  checkmate::assert_string(unit_type)
  if (is.null(params_by_type)) {
    params_by_type <- pknca_units_params_by_type()
  }
  ret <- params_by_type[[unit_type]]
  if (length(ret) == 0L) {
    rlang::abort(
      sprintf(
        "No parameters found for unit_type=%s",
        unit_type
      ),
      class = "pknca_error_units_no_params_for_type"
    )
  }
  ret
}

# Whether a single non-NA unit string is already enclosed in one matching pair
# of outer parentheses (for example "(ng/mL)", but not "(ng/mL)/(mg/kg)")
pknca_units_is_parenthesized <- function(unit) {
  if (!startsWith(unit, "(") || !endsWith(unit, ")")) {
    return(FALSE)
  }
  chars <- strsplit(unit, split = "", fixed = TRUE)[[1L]]
  n <- length(chars)
  depth <- cumsum((chars == "(") - (chars == ")"))
  all(depth[-n] >= 1L) && depth[n] == 0L
}

#' Add parentheses to a unit value, if needed
#'
#' Wraps any unit string that is not a single bare unit token (anything
#' containing whitespace, `*`, `.`, a middle dot, `/`, `^`, `(`, `)`, or a
#' signed exponent following a letter, such as `"ng mL-1"`, `"ng.mL"`, or
#' `"mL-1"`), leaving single tokens and strings already enclosed in a matching
#' pair of outer parentheses unchanged.  A positive exponent written as a bare
#' digit (`"cm3"`, `"m2"`) binds more tightly than `/`, so it is not wrapped.
#'
#' @param unit A character vector of unit strings
#' @returns A character vector of the same length, with compound unit strings
#'   wrapped in parentheses and `NA` values preserved
#' @keywords Internal
pknca_units_add_paren <- function(unit) {
  checkmate::assert_character(unit)
  if (length(unit) == 0L) {
    return(character(0))
  }
  pattern <- "[[:space:]*./^()\u00b7]|[[:alpha:]\u00b5\u03bc][+-][0-9]"
  mask_paren <- !is.na(unit) & grepl(pattern = pattern, x = unit)
  if (any(mask_paren)) {
    already_wrapped <- vapply(
      X = unit[mask_paren],
      FUN = pknca_units_is_parenthesized,
      FUN.VALUE = logical(1L),
      USE.NAMES = FALSE
    )
    mask_paren[mask_paren] <- !already_wrapped
  }
  ret <- unit
  ret[mask_paren] <- paste0("(", unit[mask_paren], ")")
  ret
}

# Whether the `units` package can parse a single unit string
pknca_units_can_read <- function(unit) {
  if (length(unit) != 1L || is.na(unit)) {
    return(FALSE)
  }
  parsed <- tryCatch(
    units::set_units(1, unit, mode = "standard"),
    error = identity
  )
  !inherits(parsed, "condition")
}

# Classify why a unit conversion failed without inspecting the `units`
# package's message text
pknca_units_conversion_failure_reason <- function(from, to) {
  from_ok <- pknca_units_can_read(from)
  to_ok <- pknca_units_can_read(to)
  if (!from_ok || !to_ok) {
    from_lbl <- if (is.na(from)) "NA" else sprintf("'%s'", from)
    to_lbl <- if (is.na(to)) "NA" else sprintf("'%s'", to)
    if (!from_ok && !to_ok && !identical(from_lbl, to_lbl)) {
      sprintf("cannot read %s or %s", from_lbl, to_lbl)
    } else if (!from_ok) {
      sprintf("cannot read %s", from_lbl)
    } else {
      sprintf("cannot read %s", to_lbl)
    }
  } else {
    "units measure different quantities"
  }
}

# Compute a single conversion factor, capturing any error condition and a
# version-independent failure reason
pknca_units_try_conversion_factor <- function(from, to) {
  res <- tryCatch(
    pknca_units_conversion_factor(from = from, to = to),
    error = identity
  )
  if (inherits(res, "condition")) {
    list(
      ok = FALSE,
      error = res,
      reason = pknca_units_conversion_failure_reason(from = from, to = to)
    )
  } else {
    list(ok = TRUE, factor = res)
  }
}

# Format the classed conversion-factor error message, putting advice first and
# grouping failing parameters by (PPORRESU, PPSTRESU, reason) with every line
# wrapped to at most 80 characters
pknca_units_conversion_error_message <- function(pptestcd, pporresu, ppstresu,
                                                 reasons) {
  advice <- strwrap(
    paste0(
      "The units package could not convert the following unit(s). Give ",
      "`PPORRESU`, `PPSTRESU`, and `conversion_factor` in `conversions` ",
      "(and optionally `PPTESTCD` to target one parameter):"
    ),
    width = 80L
  )
  group_df <- data.frame(
    PPORRESU = pporresu,
    PPSTRESU = ppstresu,
    reason = reasons,
    stringsAsFactors = FALSE
  )
  group_keys <- pknca_interval_group_key(
    group_df,
    c("PPORRESU", "PPSTRESU", "reason")
  )
  unique_keys <- unique(group_keys)
  entry_lines <- character()
  for (key in unique_keys) {
    idx <- which(group_keys == key)
    first_i <- idx[1L]
    header <- strwrap(
      sprintf(
        "%s -> %s (%s):",
        pporresu[first_i],
        ppstresu[first_i],
        reasons[first_i]
      ),
      width = 80L,
      indent = 2L,
      exdent = 4L
    )
    params <- strwrap(
      paste(pptestcd[idx], collapse = ", "),
      width = 80L,
      indent = 4L,
      exdent = 4L
    )
    entry_lines <- c(entry_lines, header, params)
  }
  paste(c(advice, entry_lines), collapse = "\n")
}

# Compute every missing `conversion_factor` in `conversions`, collecting all
# rows that fail and aborting once with a classed error
pknca_units_fill_conversion_factors <- function(conversions,
                                                call = rlang::caller_env()) {
  na_idx <- which(is.na(conversions$conversion_factor))
  if (length(na_idx) == 0L) {
    return(conversions)
  }
  if (!pknca_has_package("units")) {
    # Reached only where the Suggests-level `units` package is not installed
    rlang::abort( # nocov start
      paste0(
        "The units package (version 1.1-0 or later) is required for ",
        "automatic unit conversion"
      ),
      class = "pknca_error_missing_units_package",
      call = call
    ) # nocov end
  }
  cache_keys <- pknca_interval_group_key(
    conversions[na_idx, , drop = FALSE],
    c("PPORRESU", "PPSTRESU")
  )
  conv_cache <- new.env(parent = emptyenv())
  failed_idx <- integer()
  failed_reasons <- character()
  first_error <- NULL
  for (i in seq_along(na_idx)) {
    idx <- na_idx[i]
    from_u <- as.character(conversions$PPORRESU[idx])
    to_u <- as.character(conversions$PPSTRESU[idx])
    cache_key <- cache_keys[i]
    if (is.null(conv_cache[[cache_key]])) {
      conv_cache[[cache_key]] <- pknca_units_try_conversion_factor(
        from = from_u,
        to = to_u
      )
    }
    entry <- conv_cache[[cache_key]]
    if (entry$ok) {
      conversions$conversion_factor[idx] <- entry$factor
    } else {
      failed_idx <- c(failed_idx, idx)
      failed_reasons <- c(failed_reasons, entry$reason)
      if (is.null(first_error)) {
        first_error <- entry$error
      }
    }
  }
  if (length(failed_idx) > 0L) {
    msg <- pknca_units_conversion_error_message(
      pptestcd = conversions$PPTESTCD[failed_idx],
      pporresu = conversions$PPORRESU[failed_idx],
      ppstresu = conversions$PPSTRESU[failed_idx],
      reasons = failed_reasons
    )
    rlang::abort(
      msg,
      class = c(
        "pknca_error_units_conversion_factor_needed",
        "pknca_error_units_conversion"
      ),
      parent = first_error,
      call = call
    )
  }
  conversions
}

#' Find the factor converting a value from one unit to another
#'
#' @param from,to Single unit strings, as they appear in the "PPORRESU" and
#'   "PPSTRESU" columns of a unit conversion table
#' @returns The number that a value in `from` units is multiplied by to express
#'   it in `to` units.  Units that the `units` package cannot convert between
#'   are an error.
#' @keywords Internal
pknca_units_conversion_factor <- function(from, to) {
  as.numeric(
    units::set_units(
      units::set_units(1, from, mode = "standard"),
      to, mode = "standard"
    )
  )
}

#' Find the conversion factor between two units, when there is one
#'
#' The conversions of [pknca_units_table()] are requested by the user and so
#' fail loudly when they cannot be made.  This answers the different question of
#' whether two units PKNCA derived itself can be reconciled -- units that are
#' unrelated (a concentration and an amount) or outside udunits (`"IU/mL"`) are
#' an expected answer of "no" rather than a mistake.
#'
#' @inheritParams pknca_units_conversion_factor
#' @returns The number that a value in `from` units is multiplied by to express
#'   it in `to` units, or `NA_real_` when the two are not convertible or the
#'   `units` package (version 1.1-0 or later) is not installed.
#' @seealso [pknca_units_table()]
#' @keywords Internal
pknca_unit_reconcile_factor <- function(from, to) {
  if (length(from) != 1 || length(to) != 1 || is.na(from) || is.na(to)) {
    NA_real_
  } else if (identical(as.character(from), as.character(to))) {
    # Identical units need no conversion, so an analysis whose two sides already
    # agree does not need the `units` package installed.
    1
  } else if (!pknca_has_package("units")) {
    # Reached only where the Suggests-level `units` package is not installed
    NA_real_ # nocov
  } else {
    ret <- try(pknca_units_conversion_factor(from = from, to = to), silent = TRUE)
    if (inherits(ret, "try-error") || length(ret) != 1 || !is.finite(ret)) {
      NA_real_
    } else {
      ret
    }
  }
}

#' Assign units to PKNCA results and convert them to the preferred units
#'
#' [pk.nca()] runs this as the last step of making its results, with the units
#' table of the [PKNCAdata()] object.  Run it again on the results to report
#' them in other units without recalculating:  give a new `units` table, made
#' with [pknca_units_table()] (for example with its `conversions` argument).
#'
#' The original results (`PPORRES`) are never changed.  The units columns
#' (`PPORRESU`, `PPSTRESU`) and the converted results (`PPSTRES`) are replaced
#' each time, so a conversion is always from the original results and a second
#' conversion does not compound the first.  Normalized parameters added to a
#' `PKNCAresults` object by [normalize()] or [normalize_by_col()] take the
#' units and conversion factor of the nearest parameter in the normalization
#' chain that has a row in `units` (the normalized parameter itself if `units`
#' provides a row for it), and divide each unit by the recorded normalization
#' unit(s) of any remaining step(s).  A normalization table without a `unit`
#' column gives no unit for the normalized parameter, so
#' `pknca_unit_conversion()` stops with `pknca_error_units_partial_missing`
#' unless missing units are allowed.
#'
#' @param object The results:  a `PKNCAresults` object or a data.frame with
#'   `PPTESTCD` and `PPORRES` columns (and the grouping columns of the units
#'   table, if it has any)
#' @param units The units table, as made by [pknca_units_table()].  For a
#'   `PKNCAresults` object, the default is the units table of the `PKNCAdata`
#'   object used to calculate it.  When `NULL`, `object` is returned unchanged.
#' @param allow_partial_missing_units Should missing units be allowed for some
#'   but not all parameters?  For a `PKNCAresults` object, the default is the
#'   option of the `PKNCAdata` object used to calculate it (see
#'   [PKNCA.options()]).
#' @param ... Passed to the methods.  Must be empty for the `PKNCAresults` and
#'   `data.frame` methods; unknown arguments signal
#'   `pknca_error_unknown_argument`.
#' @returns `object` with its units assigned and converted.  For a
#'   `PKNCAresults` object, `units` also becomes the units table of its
#'   `PKNCAdata` object, so that the object describes its own units, and its
#'   provenance stays that of the session that created the object.
#' @examples
#' d_conc <- as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1, ]
#' o_conc <- PKNCAconc(d_conc, conc~Time|Subject, concu = "mg/L", timeu = "hr")
#' o_dose <- PKNCAdose(d_conc[d_conc$Time == 0, ], Dose~Time|Subject, doseu = "mg/kg")
#' o_nca <- pk.nca(PKNCAdata(o_conc, o_dose))
#' if (requireNamespace("units", quietly = TRUE) &&
#'     utils::packageVersion("units") >= "1.1-0") {
#'   # Report the concentrations in ng/mL instead of mg/L
#'   units_ng <-
#'     pknca_units_table(
#'       as_PKNCAdata(o_nca),
#'       conversions = data.frame(PPORRESU = "mg/L", PPSTRESU = "ng/mL")
#'     )
#'   o_nca_ng <- pknca_unit_conversion(o_nca, units = units_ng)
#'   as.data.frame(o_nca_ng)[as.data.frame(o_nca_ng)$PPTESTCD == "cmax", ]
#' }
#' @seealso [pknca_units_table()]
#' @export
pknca_unit_conversion <- function(object, ...) {
  UseMethod("pknca_unit_conversion")
}

#' @rdname pknca_unit_conversion
#' @export
pknca_unit_conversion.PKNCAresults <- function(
  object,
  units = object$data$units,
  ...,
  allow_partial_missing_units = PKNCA.choose.option(
    name = "allow_partial_missing_units",
    options = object$data$options
  )
) {
  assert_unknown_dots("pknca_unit_conversion", ...)
  if (is.null(units)) {
    return(object)
  }
  ret <- object
  ret$result <-
    pknca_unit_conversion_df(
      object = ret$result,
      units = units,
      allow_partial_missing_units = allow_partial_missing_units,
      normalized_parameters = object$normalized_parameters,
      normalization_units = object$normalization_units
    )
  ret$data$units <- units
  ret
}

#' @rdname pknca_unit_conversion
#' @export
pknca_unit_conversion.data.frame <- function(
  object,
  units,
  ...,
  allow_partial_missing_units = FALSE
) {
  assert_unknown_dots("pknca_unit_conversion", ...)
  pknca_unit_conversion_df(
    object = object,
    units = units,
    allow_partial_missing_units = allow_partial_missing_units
  )
}

# Assign and convert units on a results data.frame, optionally deriving units
# for normalized parameters from the nearest ancestor in `units` and remaining
# normalizer unit steps
pknca_unit_conversion_df <- function(object,
                                     units,
                                     allow_partial_missing_units = FALSE,
                                     normalized_parameters = NULL,
                                     normalization_units = NULL) {
  ret <- object
  if (!is.null(units)) {
    # Units from an earlier conversion are replaced, never joined beside the new
    # ones
    ret <- ret[
      ,
      setdiff(names(ret), c("PPORRESU", "PPSTRESU", "PPSTRES")),
      drop = FALSE
    ]
    unit_value_cols <- c("PPORRESU", "PPSTRESU", "conversion_factor")
    assert_units_has_key_cols(units, unit_value_cols)
    units <- pknca_units_fill_unconverted_std(units)
    derived_params <- character(0)
    norm_mask <- rep(FALSE, nrow(ret))
    orig_pptestcd <- NULL
    norm_unit_steps <- normalization_units
    if (length(normalized_parameters) > 0L && nrow(ret) > 0L) {
      units_params <- if ("PPTESTCD" %in% names(units)) {
        unique(as.character(units$PPTESTCD))
      } else {
        character(0)
      }
      derived_params <- setdiff(names(normalized_parameters), units_params)
      pptestcd_chr <- as.character(ret$PPTESTCD)
      norm_mask <- pptestcd_chr %in% derived_params
      if (any(norm_mask)) {
        orig_pptestcd <- ret$PPTESTCD
        norm_plan <- resolve_normalization_unit_plan(
          derived_params = derived_params,
          normalized_parameters = normalized_parameters,
          normalization_units = normalization_units,
          units_params = units_params
        )
        pptestcd_chr[norm_mask] <- unname(
          norm_plan$base[pptestcd_chr[norm_mask]]
        )
        ret$PPTESTCD <- pptestcd_chr
        norm_unit_steps <- norm_plan$steps
      }
    }
    units <- pknca_units_table_join_pairs(units, ret)
    # A result that names no reference group (nothing linked two intervals, or a
    # secondary parameter was calculated within one interval) can only be
    # described by the rows that name no reference either.  Matching it against
    # the reference-keyed rows as well would give it one row per reference group.
    # Every `_ref` column of `units` absent from `ret` is dropped along with
    # its reference-keyed rows, even when `units` lacks its base column: a
    # real grouping column ending in `_ref` (such as `arm_ref`) is present in
    # `ret` and so is never touched here.
    ref_cols <- grep(pattern = "_ref$", x = names(units), value = TRUE)
    for (col in setdiff(ref_cols, names(ret))) {
      units <-
        units[is.na(units[[col]]), setdiff(names(units), col), drop = FALSE]
    }
    # Key explicitly by PPTESTCD and any group/_ref columns of `units`, never
    # by unit-value columns.  The units table that PKNCAdata() builds holds
    # group values as character, so keys are matched as character.
    unit_key_cols <- assert_units_has_key_cols(units, unit_value_cols)
    ret <- pknca_join_keyed(
      x = ret,
      y = units,
      by = unit_key_cols,
      relationship = "many-to-one",
      type = "left",
      match_as_character = TRUE
    )
    abort_mr_units_unmatched(
      ret,
      units,
      allow_partial_missing_units = allow_partial_missing_units
    )
    if (!is.null(orig_pptestcd)) {
      ret$PPTESTCD <- orig_pptestcd
      ret <- apply_normalization_units(
        result = ret,
        derived_params = intersect(
          derived_params,
          unique(as.character(orig_pptestcd[norm_mask]))
        ),
        normalization_units = norm_unit_steps
      )
    }
    mask_missing_units <- is.na(ret$PPORRESU)
    if (any(mask_missing_units)) {
      msg_missing <-
        paste(
          "Units are provided for some but not all parameters; missing for:",
          paste(sort(unique(ret$PPTESTCD[mask_missing_units])), collapse = ", ")
        )
      if (allow_partial_missing_units) {
        rlang::warn(msg_missing, class = "pknca_warning_units_partial_missing")
      } else {
        rlang::abort(
          sprintf(
            "%s\nThis error can be converted to a warning using `PKNCA.options(allow_partial_missing_units = TRUE)`",
            msg_missing
          ),
          class = "pknca_error_units_partial_missing"
        )
      }
    }
    if ("conversion_factor" %in% names(units)) {
      ret$PPSTRES <- ret$PPORRES * ret$conversion_factor
      # Drop the conversion factor column, since it shouldn't be in the output.
      ret <- ret[, setdiff(names(ret), "conversion_factor"), drop = FALSE]
    }
  }
  ret
}

# Extract key columns of a units table (columns other than unit-value columns)
# and abort when none remain so the join never falls back to a cross join.
assert_units_has_key_cols <- function(
  units,
  unit_value_cols = c("PPORRESU", "PPSTRESU", "conversion_factor"),
  call = rlang::caller_env()
) {
  unit_key_cols <- setdiff(names(units), unit_value_cols)
  if (length(unit_key_cols) == 0L) {
    rlang::abort(
      paste0(
        "`units` must have a `PPTESTCD` column (and may have group ",
        "columns) to say which results each unit applies to."
      ),
      class = "pknca_error_units_missing_cols",
      call = call
    )
  }
  unit_key_cols
}

# The units table to join to `result`, with the reference-keyed rows of the
# secondary parameters added to a per-group table that has no `_ref` columns.
# Each distinct combination of its group values is a unit set, so that a
# secondary result finds the units of the pair of groups it came from.  The
# table stored in the PKNCAdata object is not changed.
pknca_units_table_join_pairs <- function(units, result) {
  group_cols <- setdiff(names(units), c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor"))
  if (length(group_cols) == 0) {
    return(pknca_units_table_compose_single(units, result))
  }
  has_ref_cols <-
    length(
      secondary_ref_group_col_names(units[, group_cols, drop = FALSE])
    ) > 0L
  needs_pairs <-
    length(group_cols) > 0 &&
    !has_ref_cols &&
    all(paste0(group_cols, "_ref") %in% names(result))
  if (!needs_pairs) {
    return(units)
  }
  with_ref <- rowSums(
    !is.na(result[, paste0(group_cols, "_ref"), drop = FALSE])
  ) > 0L
  if (!any(with_ref)) {
    return(units)
  }
  group_values <- unique(units[, group_cols, drop = FALSE])
  row.names(group_values) <- NULL
  # Only the pairs of groups that secondary results came from, since a table
  # given per subject would otherwise describe every pair of subjects
  set_keys <- pknca_interval_group_key(group_values, group_cols)
  ref_groups <- stats::setNames(
    result[with_ref, paste0(group_cols, "_ref"), drop = FALSE],
    group_cols
  )
  own_keys <- pknca_interval_group_key(
    result[with_ref, group_cols, drop = FALSE],
    group_cols
  )
  ref_keys <- pknca_interval_group_key(ref_groups, group_cols)
  pairs <- unique(data.frame(
    own = match(own_keys, set_keys),
    ref = match(ref_keys, set_keys)
  ))
  pairs <- pairs[!is.na(pairs$own) & !is.na(pairs$ref), , drop = FALSE]
  active_sets <- sort(unique(c(pairs$own, pairs$ref)))
  value_cols <- setdiff(names(units), group_cols)
  if (length(active_sets) > 0L) {
    active_group_values <- group_values[active_sets, , drop = FALSE]
    rownames(active_group_values) <- NULL
    active_keys <- set_keys[active_sets]
    unit_keys <- pknca_interval_group_key(units, group_cols)
    keep_rows <- unit_keys %in% active_keys
    split_tables <- split(
      units[keep_rows, value_cols, drop = FALSE],
      factor(unit_keys[keep_rows], levels = active_keys)
    )
    unit_tables <- unname(split_tables)
    pairs$own <- match(pairs$own, active_sets)
    pairs$ref <- match(pairs$ref, active_sets)
  } else {
    active_group_values <- group_values[0L, , drop = FALSE]
    unit_tables <- list()
  }
  joined <- pknca_units_table_secondary(
    units, unit_tables, active_group_values,
    pairs = pairs, requested = unique(result$PPTESTCD[with_ref]),
    own_conversions = TRUE
  )
  # When `units` has no conversions of its own (`auto_convert = FALSE`), any
  # convertible pair of strata would standardize a cross-stratum secondary
  # parameter, so linked results still carry `PPSTRESU` and `PPSTRES`.
  if (!pknca_units_has_std_cols(joined) &&
      pknca_units_table_strata_reconcile(units)) {
    joined$PPSTRESU <- joined$PPORRESU
    joined$conversion_factor <- rep(1, nrow(joined))
  }
  joined
}

# A units table without group columns is one unit set:  the secondary
# parameters of the results that name a reference group are composed from
# their two sides in it, as in a table per group, so that a conversion of one
# side (the amount excreted in ug) reaches them and the two layouts give the
# same units.  The composed rows are keyed on the results' `_ref` columns; a
# result naming no reference (a renal clearance within one interval) keeps the
# row the table gives it.
pknca_units_table_compose_single <- function(units, result) {
  ref_cols <- secondary_ref_group_col_names(result)
  with_ref <- rowSums(!is.na(result[, ref_cols, drop = FALSE])) > 0
  if (length(ref_cols) == 0 || !any(with_ref)) {
    return(units)
  }
  units_set <- units
  units_set$pknca_unit_set <- 1L
  composed <-
    pknca_units_table_secondary(
      units_set, unit_tables = list(units), group_values = data.frame(pknca_unit_set = 1L),
      pairs = data.frame(own = 1L, ref = 1L),
      requested = unique(result$PPTESTCD[with_ref]), own_conversions = TRUE
    )
  mask_pair <- !is.na(composed$pknca_unit_set_ref)
  if (!any(mask_pair)) {
    return(units)
  }
  composed$pknca_unit_set <- NULL
  composed$pknca_unit_set_ref <- NULL
  refs <- unique(result[with_ref, ref_cols, drop = FALSE])
  pair_rows <- merge(composed[mask_pair, , drop = FALSE], refs, by = NULL)
  single_rows <- composed[!mask_pair, , drop = FALSE]
  for (col in ref_cols) {
    single_rows[[col]] <- rep(refs[[col]][NA_integer_], nrow(single_rows))
  }
  ret <- as.data.frame(dplyr::bind_rows(single_rows, pair_rows))
  row.names(ret) <- NULL
  ret
}

# A metabolite ratio result that found no units row names a pair of groups the
# units table cannot describe:  the two analytes' units are a mass and an amount
# of substance (`pknca_error_mr_units_mixed`), or the table lacks the units of
# one of them (`pknca_error_units_secondary_missing`, which is also a
# `pknca_error_units_partial_missing`, the error of any other result without
# units).  Either is an error, not a ratio reported in the wrong units, except
# that `allow_partial_missing_units` lets units be missing, as for any other
# result (pknca_unit_conversion() then warns).
abort_mr_units_unmatched <- function(result, units, allow_partial_missing_units = FALSE) {
  ref_cols <- secondary_ref_group_col_names(result)
  ref_cols <- ref_cols[ref_cols %in% names(units)]
  if (length(ref_cols) == 0) {
    return(invisible(NULL))
  }
  mask <- is.na(result$PPORRESU) & units_rows_mr(result)
  mask <- mask & rowSums(!is.na(result[, ref_cols, drop = FALSE])) > 0
  group_cols <- sub("_ref$", "", ref_cols)
  single <- units[rowSums(!is.na(units[, ref_cols, drop = FALSE])) == 0, , drop = FALSE]
  for (i in which(mask)) {
    param <- result$PPTESTCD[i]
    own_group <- result[i, group_cols, drop = FALSE]
    ref_group <- stats::setNames(result[i, ref_cols, drop = FALSE], group_cols)
    base <- unname(secondary_param_info(param)$own_args[[1]])
    own_units <- units_of_group(single, own_group, base)
    ref_units <- units_of_group(single, ref_group, base)
    mixed <- pknca_units_mr_pair_mixed(
      own_orig = own_units[["PPORRESU"]],
      ref_orig = ref_units[["PPORRESU"]],
      own_std = own_units[["PPSTRESU"]],
      ref_std = ref_units[["PPSTRESU"]]
    )
    if (mixed) {
      rlang::abort(
        sprintf(
          "Metabolite ratio '%s' would divide a mass by an amount of substance:  '%s' of %s is in %s and of %s in %s.  Give both analytes mass units or both molar units.",
          param, base, name_value_text(own_group), units_text(own_units),
          name_value_text(ref_group), units_text(ref_units)
        ),
        class = "pknca_error_mr_units_mixed"
      )
    }
    if (!isTRUE(allow_partial_missing_units)) {
      rlang::abort(
        sprintf(
          "The units table has no units for metabolite ratio '%s' of %s to %s:  it needs the units of '%s' for both.\nThis error can be converted to a warning using `PKNCA.options(allow_partial_missing_units = TRUE)`",
          param, name_value_text(own_group), name_value_text(ref_group), base
        ),
        class = c("pknca_error_units_secondary_missing", "pknca_error_units_partial_missing")
      )
    }
  }
  invisible(NULL)
}

# The original and standardized units of `param` for the group `group` in a
# units table of rows that name no reference group:  a character vector named
# PPORRESU and PPSTRESU (the latter NA when the table converts nothing), or NA
# when the table has no single row for it
units_of_group <- function(units, group, param) {
  mask <- units$PPTESTCD %in% param
  for (col in intersect(names(group), names(units))) {
    mask <- mask & as.character(units[[col]]) %in% as.character(group[[col]])
  }
  if (sum(mask) != 1) {
    return(c(PPORRESU = NA_character_, PPSTRESU = NA_character_))
  }
  c(
    PPORRESU = as.character(units$PPORRESU[mask]),
    PPSTRESU =
      if (pknca_units_has_std_cols(units)) {
        as.character(units$PPSTRESU[mask])
      } else {
        NA_character_
      }
  )
}

# The units from units_of_group() as text
units_text <- function(units) {
  if (is.na(units[["PPSTRESU"]]) || identical(units[["PPSTRESU"]], units[["PPORRESU"]])) {
    sprintf("'%s'", units[["PPORRESU"]])
  } else {
    sprintf("'%s' (standardized '%s')", units[["PPORRESU"]], units[["PPSTRESU"]])
  }
}

# Map each unit role to the user's column name when units came from a column,
# or to the role name when units were synthesised from a scalar or left NA.
pknca_unit_display_labels <- function(o_conc, o_dose = NULL) {
  conc_roles <- c("concu", "amountu", "timeu")
  labels <- stats::setNames(conc_roles, conc_roles)
  for (role in conc_roles) {
    if (!is.null(o_conc$columns[[role]])) {
      labels[[role]] <- o_conc$columns[[role]]
    }
  }
  if (!is.null(o_dose)) {
    labels[["doseu"]] <-
      if (!is.null(o_dose$columns[["doseu"]])) {
        o_dose$columns[["doseu"]]
      } else {
        "doseu"
      }
  }
  labels
}

# Abort with a units-specific error when a shared dose group has more than one
# dose unit value before joining onto the concentration unit table.
assert_dose_units_unique <- function(d_doseu, join_cols, doseu_col,
                                     doseu_label) {
  keys <- d_doseu[, join_cols, drop = FALSE]
  dup_idx <- which(duplicated(keys))
  if (length(dup_idx) == 0L) {
    return(invisible(NULL))
  }
  first_group <- keys[dup_idx[1L], , drop = FALSE]
  first_group_msg <- name_value_text(first_group)
  mask_first <- group_row_mask(keys, first_group)
  offending_units <- unique(as.character(d_doseu[[doseu_col]][mask_first]))
  offending_units_text <- paste(
    ifelse(is.na(offending_units), "NA", offending_units),
    collapse = ", "
  )
  rlang::abort(
    sprintf(
      paste0(
        "Dose units in `%s` must be uniform within each group; ",
        "found multiple values (%s) for: %s"
      ),
      doseu_label,
      offending_units_text,
      first_group_msg
    ),
    class = "pknca_error_units_nonuniform_groups"
  )
}

# Prefix internal unit column names and disambiguate against `existing_cols`
# so they cannot collide with user group or unit columns.
pknca_internal_unit_cols <- function(existing_cols, unit_names) {
  checkmate::assert_character(existing_cols, any.missing = FALSE)
  checkmate::assert_character(
    unit_names,
    any.missing = FALSE,
    min.chars = 1L,
    unique = TRUE
  )
  if (length(unit_names) == 0L) {
    return(stats::setNames(character(0), character(0)))
  }
  prefixed <- paste0(".pknca_unit_", unit_names)
  stats::setNames(
    pknca_unique_names(existing_names = existing_cols, new_names = prefixed),
    unit_names
  )
}

#' Ensure Unit Columns Exist in PKNCA Object
#'
#' Checks if specified unit columns exist in a PKNCA object (either PKNCAconc or PKNCAdose).
#' If the columns do not exist, it creates them and assigns default values (NA or existing units).
#'
#' @param pknca_obj A PKNCA object (either PKNCAconc or PKNCAdose).
#' @param unit_name A character vector of unit column names to ensure (concu, amountu, timeu...).
#' @returns The updated PKNCA object with ensured unit columns.
#'
#' @details
#' The function performs the following steps:
#' 1. Checks if the specified unit columns exist in the PKNCA object.
#' 2. If a column does not exist, it creates the column and assigns default values.
#' 3. If not default values are provided, it assigns NA to the new column.
#' @keywords Internal
ensure_column_unit_exists <- function(pknca_obj, unit_name) {
  dataname <- getDataName(pknca_obj)
  for (unit in unit_name) {
    if (is.null(pknca_obj$columns[[unit]])) {
      cur_names <- names(pknca_obj[[dataname]])
      unit_colname <- pknca_internal_unit_cols(cur_names, unit)[[unit]]
      pknca_obj$columns[[unit]] <- unit_colname
      if (!is.null(pknca_obj$units[[unit]])) {
        pknca_obj[[dataname]][[unit_colname]] <- pknca_obj$units[[unit]]
      } else {
        pknca_obj[[dataname]][[unit_colname]] <- NA_character_
      }
    }
  }
  pknca_obj
}

#' Find Minimal Grouping Columns for Strata Reconstruction
#'
#' This function identifies the smallest set of columns in a data frame whose unique combinations
#' can reconstruct the grouping structure defined by the specified strata columns.
#' It removes duplicate, constant, and redundant columns, then searches for the minimal combination
#' that uniquely identifies each stratum.
#'
#' @param df A data frame.
#' @param strata_cols Column names in df whose unique combination defines the strata.
#' @returns A data frame containing the strata columns and their minimal set of grouping columns.
#' @keywords Internal
select_minimal_grouping_cols <- function(df, strata_cols) {
  # If there is no strata_cols specified, simply return the original df
  if (length(strata_cols) == 0) return(df)

  # Build collision-free keys for the target strata columns
  strata_vals <- pknca_interval_group_key(df, strata_cols)

  # If the target column(s) only has one level, there are no relevant columns
  if (length(unique(strata_vals)) == 1) {
    return(df[strata_cols])
  }

  candidate_cols <- setdiff(names(df), strata_cols)
  # 1. Remove columns that are duplicates in levels terms
  candidate_levels <- lapply(
    df[candidate_cols], function(x) as.numeric(factor(x, levels = unique(x)))
  )
  candidate_cols <- candidate_cols[!duplicated(candidate_levels)]

  # 2. Remove columns with only 1 level
  candidate_n_levels <- sapply(df[candidate_cols], function(x) length(unique(x)))
  candidate_cols <- candidate_cols[candidate_n_levels > 1]

  # 3. Check combinations of columns to find minimal key combination to level group strata_cols
  for (n in seq_len(length(candidate_cols))) {
    all_candidate_combs <- utils::combn(candidate_cols, n, simplify = FALSE)
    for (comb in all_candidate_combs) {
      comb_vals <- pknca_interval_group_key(df, comb)
      if (all(tapply(strata_vals, comb_vals, FUN = function(x) length(unique(x)) == 1))) {
        return(df[c(comb, strata_cols)])
      }
    }
  }
  df[strata_cols]
}

# Convert a `units` vector to plain numbers.  With a `reference`, a `units` `x`
# is first expressed in the reference's unit, and a plain-number `x` is taken
# to be in that unit already.  A `units` `x` with a plain-number reference is an
# error, because its unit cannot be reconciled with the reference's and
# dropping it would silently change the scale.
units_as_numeric <- function(x, reference = NULL, arg = "x", reference_arg = "reference",
                             call = rlang::caller_env()) {
  # A mixed_units object holds a different unit per element; no single unit
  # can be checked or converted, and it does not inherit from "units".
  mixed <- c(x = inherits(x, "mixed_units"), reference = inherits(reference, "mixed_units"))
  if (any(mixed)) {
    rlang::abort(
      sprintf(
        "`%s` has mixed units; give it one unit",
        c(x = arg, reference = reference_arg)[mixed][1]
      ),
      class = "pknca_error_units_mixed",
      call = call
    )
  }
  if (!inherits(x, "units")) {
    return(x)
  }
  if (!is.null(reference)) {
    if (!inherits(reference, "units")) {
      rlang::abort(
        sprintf(
          "`%s` has units (%s), so `%s` must have units, too",
          arg, units::deparse_unit(x), reference_arg
        ),
        class = "pknca_error_units_without_reference",
        call = call
      )
    }
    x_unit <- units::deparse_unit(x)
    reference_unit <- units::deparse_unit(reference)
    if (!units::ud_are_convertible(x_unit, reference_unit)) {
      rlang::abort(
        sprintf(
          "`%s` (%s) cannot be converted to the unit of `%s` (%s)",
          arg, x_unit, reference_arg, reference_unit
        ),
        class = "pknca_error_units_incompatible",
        call = call
      )
    }
    x <- units::set_units(x, units(reference), mode = "standard")
  }
  as.numeric(x)
}
