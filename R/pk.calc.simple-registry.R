# Table-driven registrations for the combinatorial parameter families in
# R/pk.calc.simple.R (thalf.eff, kel, cl, f, mrt, vz, vss, cav).
#
# Each family is a product of a base calculation and a set of AUC/MRT variants
# (plain, interval, IV, IV-interval, multiple-dose, IV multiple-dose, sparse).
# Defining the family x variant table in one place derives each parameter's
# calculation function, dependencies, formalsmap, route overrides, selection,
# pretty name, formula, and summary settings from a single source, while
# R/pk.calc.simple.R calls register_simple_family() in the existing
# registration order after each calculation function is defined.

# Variant-suffix to AUC parameter name table shared by simple_auc_param() and
# pknca_auc_roots().
simple_auc_param_map <- c(
  last = "auclast",
  all = "aucall",
  inf.obs = "aucinf.obs",
  inf.pred = "aucinf.pred",
  int.last = "aucint.last",
  int.all = "aucint.all",
  int.inf.obs = "aucint.inf.obs",
  int.inf.pred = "aucint.inf.pred",
  iv.last = "aucivlast",
  iv.all = "aucivall",
  iv.inf.obs = "aucivinf.obs",
  iv.inf.pred = "aucivinf.pred",
  ivint.last = "aucivint.last",
  ivint.all = "aucivint.all",
  ivint.inf.obs = "aucivint.inf.obs",
  ivint.inf.pred = "aucivint.inf.pred",
  sparse.last = "sparse_auclast"
)

# Map a variant suffix to the AUC parameter it depends on.
simple_auc_param <- function(variant) {
  if (
    is.character(variant) &&
      length(variant) == 1L &&
      variant %in% names(simple_auc_param_map)
  ) {
    return(unname(simple_auc_param_map[[variant]]))
  }
  rlang::abort(
    sprintf(
      "Unknown simple-parameter variant: '%s'",
      paste(variant, collapse = ", ")
    ),
    class = "pknca_error_simple_registry_variant"
  )
}

# Map a variant suffix to the AUMC parameter it depends on.
simple_aumc_param <- function(variant) {
  sub("auc", "aumc", simple_auc_param(variant), fixed = TRUE)
}

# Calculation function name for a (family, variant) pair.
simple_param_fun <- function(family, variant) {
  if (identical(family, "mrt")) {
    if (grepl("^ivmd\\.", variant)) {
      return("pk.calc.mrt.md.iv")
    }
    if (grepl("^md\\.", variant)) {
      return("pk.calc.mrt.md")
    }
    if (grepl("^iv(int)?\\.", variant)) {
      return("pk.calc.mrt.iv")
    }
    return("pk.calc.mrt")
  }
  paste0("pk.calc.", family)
}

# Unit type shared by every variant in a family.
simple_param_unit_type <- function(family) {
  switch(
    family,
    thalf.eff = "time",
    kel = "inverse_time",
    cl = "clearance",
    f = "fraction",
    mrt = "time",
    vz = "volume",
    vss = "volume",
    cav = "conc",
    rlang::abort(
      sprintf("Unknown simple-parameter family: '%s'", family),
      class = "pknca_error_simple_registry_family"
    )
  )
}

# Build formalsmap, formalsmap_sparse, depends, and by_route for a row.
simple_param_wiring <- function(family, variant) {
  is_sparse <- identical(variant, "sparse.last")
  fm <- list()
  fm_sparse <- list()
  deps <- NULL
  by_route <- list()

  if (family %in% c("thalf.eff", "kel")) {
    mrt_dep <- paste0("mrt.", variant)
    deps <- mrt_dep
    if (is_sparse) {
      fm_sparse <- list(mrt = mrt_dep)
    } else {
      fm <- list(mrt = mrt_dep)
    }
  } else if (family %in% c("cl", "cav")) {
    auc_dep <- simple_auc_param(variant)
    deps <- auc_dep
    if (is_sparse) {
      fm_sparse <- list(auc = auc_dep)
    } else {
      fm <- list(auc = auc_dep)
    }
  } else if (identical(family, "f")) {
    auc_dep <- simple_auc_param(variant)
    fm <- list(
      dose1 = pknca_ref("totdose"),
      auc1 = pknca_ref(auc_dep),
      dose2 = "totdose",
      auc2 = auc_dep
    )
    deps <- c("totdose", auc_dep)
  } else if (identical(family, "mrt")) {
    if (grepl("^(iv)?md\\.", variant)) {
      clast <- sub("^(iv)?md\\.inf\\.", "", variant)
      auctau <- paste0("aucint.inf.", clast)
      aumctau <- paste0("aumcint.inf.", clast)
      aucinf <- paste0("aucinf.", clast)
      fm <- list(auctau = auctau, aumctau = aumctau, aucinf = aucinf)
      deps <- c(auctau, aumctau, aucinf)
      if (grepl("^ivmd\\.", variant)) {
        bolus_auctau <- paste0("aucivint.inf.", clast)
        bolus_aumctau <- paste0("aumcivint.inf.", clast)
        bolus_aucinf <- paste0("aucivinf.", clast)
        by_route <- list(
          iv_bolus = list(
            formalsmap = list(
              auctau = bolus_auctau,
              aumctau = bolus_aumctau,
              aucinf = bolus_aucinf
            ),
            depends = c(bolus_auctau, bolus_aumctau, bolus_aucinf)
          )
        )
      }
    } else if (variant %in% c("iv.inf.obs", "iv.inf.pred", "iv.last")) {
      plain_var <- sub("^iv\\.", "", variant)
      auc_plain <- simple_auc_param(plain_var)
      aumc_plain <- simple_aumc_param(plain_var)
      auc_iv <- simple_auc_param(variant)
      aumc_iv <- simple_aumc_param(variant)
      fm <- list(auc = auc_plain, aumc = aumc_plain)
      deps <- c(auc_plain, aumc_plain)
      by_route <- list(
        iv_bolus = list(
          formalsmap = list(auc = auc_iv, aumc = aumc_iv),
          depends = c(auc_iv, aumc_iv)
        )
      )
    } else {
      auc_dep <- simple_auc_param(variant)
      aumc_dep <- simple_aumc_param(variant)
      deps <- c(auc_dep, aumc_dep)
      if (is_sparse) {
        fm_sparse <- list(auc = auc_dep, aumc = aumc_dep)
      } else {
        fm <- list(auc = auc_dep, aumc = aumc_dep)
      }
    }
  } else if (identical(family, "vz")) {
    cl_dep <- paste0("cl.", variant)
    deps <- c(cl_dep, "lambda.z")
    if (is_sparse) {
      fm_sparse <- list(cl = cl_dep)
    } else {
      fm <- list(cl = cl_dep)
    }
  } else if (identical(family, "vss")) {
    mrt_dep <- paste0("mrt.", variant)
    if (variant %in% c("iv.inf.obs", "iv.inf.pred", "iv.last")) {
      plain_var <- sub("^iv\\.", "", variant)
      cl_plain <- paste0("cl.", plain_var)
      cl_iv <- paste0("cl.", variant)
      fm <- list(cl = cl_plain, mrt = mrt_dep)
      deps <- c(cl_plain, mrt_dep)
      by_route <- list(
        iv_bolus = list(
          formalsmap = list(cl = cl_iv, mrt = mrt_dep),
          depends = c(cl_iv, mrt_dep)
        )
      )
    } else if (grepl("^(iv)?md\\.", variant)) {
      clast <- sub("^(iv)?md\\.inf\\.", "", variant)
      cl_int <- paste0("cl.int.inf.", clast)
      fm <- list(cl = cl_int, mrt = mrt_dep)
      deps <- c(cl_int, mrt_dep)
      if (grepl("^ivmd\\.", variant)) {
        cl_ivint <- paste0("cl.ivint.inf.", clast)
        by_route <- list(
          iv_bolus = list(
            formalsmap = list(cl = cl_ivint, mrt = mrt_dep),
            depends = c(cl_ivint, mrt_dep)
          )
        )
      }
    } else {
      cl_dep <- paste0("cl.", variant)
      deps <- c(cl_dep, mrt_dep)
      if (is_sparse) {
        fm_sparse <- list(cl = cl_dep, mrt = mrt_dep)
      } else {
        fm <- list(cl = cl_dep, mrt = mrt_dep)
      }
    }
  }

  list(
    formalsmap = fm,
    formalsmap_sparse = fm_sparse,
    depends = deps,
    by_route = by_route
  )
}

# Build the selection declaration for a (family, variant) pair.
simple_param_selection <- function(family, variant) {
  if (identical(family, "f")) {
    return(list(secondary = TRUE))
  }
  if (identical(family, "cl") && grepl("^(iv)?int\\.", variant)) {
    return(list(dosing = "steady_state"))
  }
  if (identical(family, "mrt") && grepl("^(iv)?md\\.", variant)) {
    return(list(dosing = "steady_state"))
  }
  NULL
}

# Reporting tier for a (family, variant) pair.
simple_param_tier <- function(family, variant) {
  is_common_cl <-
    identical(family, "cl") &&
    variant %in% c("inf.obs", "int.inf.obs", "iv.inf.obs", "ivint.inf.obs")
  if (is_common_cl) "common" else "uncommon"
}

# Earlier parameter names (aliases) for a (family, variant) pair.
simple_param_historical_names <- function(family, variant) {
  if (identical(family, "cav") && identical(variant, "last")) {
    return("cav")
  }
  if (identical(family, "f") && grepl("^(int\\.)?inf\\.(obs|pred)$", variant)) {
    return(paste0("f.", sub("inf\\.", "", variant)))
  }
  if (grepl("^(iv|md|ivmd)?\\.?inf\\.(obs|pred)$", variant)) {
    return(paste0(family, ".", sub("inf\\.", "", variant)))
  }
  NULL
}

# Pretty name template for a (family, variant) pair.
simple_pretty_name <- function(family, variant) {
  base <- sub("^(ivint|ivmd|iv|int|md|sparse)\\.", "", variant)
  is_int <- grepl("^(iv)?int\\.", variant)
  is_iv <- grepl("^iv(int)?\\.", variant)
  is_md <- grepl("^md\\.", variant)
  is_ivmd <- grepl("^ivmd\\.", variant)
  is_sparse <- grepl("^sparse\\.", variant)

  prefix <- if (is_iv) {
    "for IV dosing, "
  } else if (is_md) {
    "for multiple dosing, "
  } else if (is_ivmd) {
    "for multiple dosing of an IV infusion, "
  } else if (is_sparse) {
    "for sparse data, "
  } else {
    ""
  }

  if (identical(family, "thalf.eff")) {
    mrt_lbl <- switch(
      base,
      inf.obs = if (is_int) "MRTint,inf,obs" else "MRT,obs",
      inf.pred = if (is_int) "MRTint,inf,pred" else "MRT,pred",
      last = if (is_int) "MRTint,last" else "MRTlast",
      all = if (is_int) "MRTint,all" else "MRTall"
    )
    return(sprintf("Effective half-life (%sbased on %s)", prefix, mrt_lbl))
  }

  if (identical(family, "vss") && (is_md || is_ivmd)) {
    clast_lbl <- if (identical(base, "inf.obs")) "Clast,obs" else "Clast,pred"
    return(sprintf("Vss (%sbased on %s)", prefix, clast_lbl))
  }

  auc_lbl <- switch(
    base,
    inf.obs = if (is_int) "AUCint,inf,obs" else "AUCinf,obs",
    inf.pred = if (is_int) "AUCint,inf,pred" else "AUCinf,pred",
    last = if (is_int) "AUCint,last" else "AUClast",
    all = if (is_int) "AUCint,all" else "AUCall"
  )
  fam_lbl <- switch(
    family,
    kel = "Kel",
    cl = "CL",
    f = "Bioavailability",
    mrt = "MRT",
    vz = "Vz",
    vss = "Vss",
    cav = "Cav"
  )
  sprintf("%s (%sbased on %s)", fam_lbl, prefix, auc_lbl)
}

# LaTeX subscript fragment for a variant, parameterized by family convention.
simple_tex_subscript <- function(variant, style = "std") {
  switch(
    variant,
    inf.obs = switch(
      style,
      inf = "\\infty,\\text{obs}",
      f = "\\infty,obs",
      "\\text{obs}"
    ),
    inf.pred = switch(
      style,
      inf = "\\infty,\\text{pred}",
      f = "\\infty,pred",
      "\\text{pred}"
    ),
    last = if (identical(style, "f")) "last" else "\\text{last}",
    all = if (identical(style, "f")) "all" else "\\text{all}",
    int.last = if (identical(style, "f")) "int,last" else "\\text{int,last}",
    int.all = if (identical(style, "f")) "int,all" else "\\text{int,all}",
    int.inf.obs = switch(
      style,
      thalf = "\\text{int,inf,obs}",
      f = "int,\\infty,obs",
      "\\text{int,}\\infty\\text{,obs}"
    ),
    int.inf.pred = switch(
      style,
      thalf = "\\text{int,inf,pred}",
      f = "int,\\infty,pred",
      "\\text{int,}\\infty\\text{,pred}"
    ),
    iv.last = "\\text{iv,last}",
    iv.all = "\\text{iv,all}",
    iv.inf.obs = if (identical(style, "inf")) {
      "\\text{iv,}\\infty\\text{,obs}"
    } else {
      "\\text{iv,obs}"
    },
    iv.inf.pred = if (identical(style, "inf")) {
      "\\text{iv,}\\infty\\text{,pred}"
    } else {
      "\\text{iv,pred}"
    },
    ivint.last = if (identical(style, "cav")) {
      "\\text{ivint,last}"
    } else {
      "\\text{iv,int,last}"
    },
    ivint.all = if (identical(style, "cav")) {
      "\\text{ivint,all}"
    } else {
      "\\text{iv,int,all}"
    },
    ivint.inf.obs = if (identical(style, "cav")) {
      "\\text{ivint,}\\infty\\text{,obs}"
    } else {
      "\\text{iv,int,inf,obs}"
    },
    ivint.inf.pred = if (identical(style, "cav")) {
      "\\text{ivint,}\\infty\\text{,pred}"
    } else {
      "\\text{iv,int,inf,pred}"
    },
    md.inf.obs = "\\text{md,obs}",
    md.inf.pred = "\\text{md,pred}",
    ivmd.inf.obs = "\\text{ivmd,obs}",
    ivmd.inf.pred = "\\text{ivmd,pred}",
    sparse.last = "\\text{sparse,last}"
  )
}

# LaTeX formula template for a (family, variant) pair.
simple_formula <- function(family, variant) {
  if (identical(family, "thalf.eff")) {
    sub_tex <- simple_tex_subscript(variant, "thalf")
    inner <- sub("^\\\\text\\{(.*)\\}$", "\\1", sub_tex)
    return(
      sprintf(
        "$t_{1/2,\\text{eff,%s}} = \\ln(2) \\cdot MRT_{%s}$",
        inner, sub_tex
      )
    )
  }
  if (identical(family, "kel")) {
    sub_tex <- simple_tex_subscript(variant, "std")
    return(sprintf("$k_{el,%s} = \\frac{1}{MRT_{%s}}$", sub_tex, sub_tex))
  }
  if (identical(family, "cl")) {
    sub_cl <- simple_tex_subscript(variant, "std")
    sub_auc <- simple_tex_subscript(variant, "inf")
    dose_tex <- if (grepl("^iv", variant)) "Dose_{\\text{iv}}" else "Dose"
    return(
      sprintf("$CL_{%s} = \\frac{%s}{AUC_{%s}}$", sub_cl, dose_tex, sub_auc)
    )
  }
  if (identical(family, "f")) {
    sub_f <- simple_tex_subscript(variant, "f")
    return(
      sprintf(
        "$F = \\frac{AUC_{%s,2} / Dose_2}{AUC_{%s,1} / Dose_1}$",
        sub_f, sub_f
      )
    )
  }
  if (identical(family, "mrt")) {
    if (grepl("^(iv)?md\\.", variant)) {
      clast <- sub("^(iv)?md\\.inf\\.", "", variant)
      sub_mrt <- simple_tex_subscript(variant, "std")
      sub_int <- sprintf("\\text{int,}\\infty\\text{,%s}", clast)
      sub_inf <- sprintf("\\infty,\\text{%s}", clast)
      mit <- if (grepl("^ivmd\\.", variant)) " - \\text{MIT}" else ""
      return(
        sprintf(
          paste0(
            "$MRT_{%s} = \\frac{AUMC_{%s}}{AUC_{%s}} + ",
            "\\tau \\cdot \\frac{AUC_{%s} - AUC_{%s}}{AUC_{%s}}%s$"
          ),
          sub_mrt, sub_int, sub_int, sub_inf, sub_int, sub_int, mit
        )
      )
    }
    sub_mrt <- simple_tex_subscript(variant, "std")
    plain_var <- sub("^iv\\.", "", variant)
    sub_auc <- simple_tex_subscript(plain_var, "inf")
    mit <- if (grepl("^iv\\.", variant)) " - \\text{MIT}" else ""
    return(
      sprintf(
        "$MRT_{%s} = \\frac{AUMC_{%s}}{AUC_{%s}}%s$",
        sub_mrt, sub_auc, sub_auc, mit
      )
    )
  }
  if (identical(family, "vz")) {
    sub_tex <- simple_tex_subscript(variant, "std")
    return(
      sprintf("$V_{z,%s} = \\frac{CL_{%s}}{\\lambda_z}$", sub_tex, sub_tex)
    )
  }
  if (identical(family, "vss")) {
    sub_vss <- simple_tex_subscript(variant, "std")
    if (grepl("^(iv)?md\\.", variant)) {
      clast <- sub("^(iv)?md\\.inf\\.", "", variant)
      sub_cl <- sprintf("\\text{int,}\\infty\\text{,%s}", clast)
      return(
        sprintf(
          "$V_{ss,%s} = CL_{%s} \\cdot MRT_{%s}$",
          sub_vss, sub_cl, sub_vss
        )
      )
    }
    plain_var <- sub("^iv\\.", "", variant)
    sub_cl <- simple_tex_subscript(plain_var, "std")
    return(
      sprintf("$V_{ss,%s} = CL_{%s} \\cdot MRT_{%s}$", sub_vss, sub_cl, sub_vss)
    )
  }
  if (identical(family, "cav")) {
    sub_tex <- simple_tex_subscript(variant, "cav")
    return(
      sprintf(
        "$C_{av,%s} = \\frac{AUC_{%s}}{t_{end} - t_{start}}$",
        sub_tex, sub_tex
      )
    )
  }
  # Defensive fallback for a family with no formula template
  NULL # nocov
}

# Route-keyed CDISC code/test entry for add.interval.col().
simple_cdisc_route <- function(extravascular, intravascular) {
  list(
    route = list(
      extravascular = extravascular,
      intravascular = intravascular
    )
  )
}

# Compact row constructor for per-family specifications.
simple_row <- function(variant, desc, cd = NULL, test = NULL,
                       has_formula = TRUE) {
  list(
    variant = variant,
    desc = desc,
    pptestcd_cdisc = cd,
    pptest_cdisc = test,
    has_formula = has_formula
  )
}

# Expand a family's row specs into a tibble of fully resolved registry rows.
simple_family_table <- function(family, rows, summary_group = "geomean_geocv") {
  n <- length(rows)
  unit_type <- simple_param_unit_type(family)
  variants <- character(n)
  names_col <- character(n)
  fun_col <- character(n)
  fun_sparse_col <- character(n)
  pretty_col <- character(n)
  desc_col <- character(n)
  tier_col <- character(n)
  depends_col <- vector("list", n)
  fm_col <- vector("list", n)
  fm_sparse_col <- vector("list", n)
  by_route_col <- vector("list", n)
  selection_col <- vector("list", n)
  hist_col <- vector("list", n)
  cd_col <- vector("list", n)
  test_col <- vector("list", n)
  formula_col <- vector("list", n)

  for (i in seq_len(n)) {
    row <- rows[[i]]
    v <- row$variant
    is_sparse <- identical(v, "sparse.last")
    base_fun <- simple_param_fun(family, v)
    wiring <- simple_param_wiring(family, v)

    variants[[i]] <- v
    names_col[[i]] <- paste0(family, ".", v)
    fun_col[[i]] <- if (is_sparse) NA_character_ else base_fun
    fun_sparse_col[[i]] <- if (is_sparse) base_fun else NA_character_
    pretty_col[[i]] <- simple_pretty_name(family, v)
    desc_col[[i]] <- row$desc
    tier_col[[i]] <- simple_param_tier(family, v)
    if (!is.null(wiring$depends)) {
      depends_col[[i]] <- wiring$depends
    }
    fm_col[[i]] <- wiring$formalsmap
    fm_sparse_col[[i]] <- wiring$formalsmap_sparse
    by_route_col[[i]] <- wiring$by_route
    sel <- simple_param_selection(family, v)
    if (!is.null(sel)) {
      selection_col[[i]] <- sel
    }
    hist <- simple_param_historical_names(family, v)
    if (!is.null(hist)) {
      hist_col[[i]] <- hist
    }
    if (!is.null(row$pptestcd_cdisc)) {
      cd_col[[i]] <- row$pptestcd_cdisc
    }
    if (!is.null(row$pptest_cdisc)) {
      test_col[[i]] <- row$pptest_cdisc
    }
    if (isTRUE(row$has_formula)) {
      formula_col[[i]] <- simple_formula(family, v)
    }
  }

  tibble::tibble(
    family = rep(family, n),
    variant = variants,
    name = names_col,
    FUN = fun_col,
    FUN_sparse = fun_sparse_col,
    unit_type = rep(unit_type, n),
    pretty_name = pretty_col,
    desc = desc_col,
    depends = depends_col,
    formalsmap = fm_col,
    formalsmap_sparse = fm_sparse_col,
    by_route = by_route_col,
    selection = selection_col,
    tier = tier_col,
    historical_names = hist_col,
    pptestcd_cdisc = cd_col,
    pptest_cdisc = test_col,
    formula = formula_col,
    summary_group = rep(summary_group, n)
  )
}

# Per-family row specifications in the exact registration order.

simple_rows_thalf_eff <- function() {
  list(
    simple_row(
      "inf.obs", "Effective half-life, MRTobs",
      "EFFOHL", "Effective Half-Life Obs"
    ),
    simple_row(
      "inf.pred", "Effective half-life, MRTpred",
      "EFFPHL", "Effective Half-Life Pred"
    ),
    simple_row(
      "last", "Effective half-life, MRTlast",
      "EFFHL", "Effective Half-Life (based on AUClast)"
    ),
    simple_row(
      "int.inf.pred", "Effective half-life, MRTint,inf,pred",
      "EFFIPHL", "Effective HL (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.inf.obs", "Effective half-life, MRTint,inf,obs",
      "EFFIOHL", "Effective HL (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.all", "Effective half-life, MRTint,all",
      "EFFIAHL", "Effective HL (based on AUCint,all)"
    ),
    simple_row(
      "int.last", "Effective half-life, MRTint,last",
      "EFFILHL", "Effective HL (based on AUCint,last)"
    ),
    simple_row(
      "all", "Effective half-life, MRTall",
      "EFFAHL", "Effective Half-Life (based on AUCall)"
    ),
    simple_row(
      "iv.inf.obs", "Effective half-life, IV MRTobs",
      "EFFIVOHL", "Effective HL (IV dosing, MRT Obs)"
    ),
    simple_row(
      "iv.inf.pred", "Effective half-life, IV MRTpred",
      "EFFIVPHL", "Effective HL (IV dosing, MRT Pred)"
    ),
    simple_row(
      "iv.last", "Effective half-life, IV MRTlast",
      "EFFIVLHL", "Effective HL (IV dosing, MRT last)"
    ),
    simple_row(
      "ivint.inf.pred", "Effective half-life, IV MRTint,inf,pred",
      "EFFWPHL", "Effective HL (IV, MRTint,inf,pred)"
    ),
    simple_row(
      "ivint.inf.obs", "Effective half-life, IV MRTint,inf,obs",
      "EFFWOHL", "Effective HL (IV, MRTint,inf,obs)"
    ),
    simple_row(
      "ivint.all", "Effective half-life, IV MRTint,all",
      "EFFWAHL", "Effective HL (IV, MRTint,all)"
    ),
    simple_row(
      "ivint.last", "Effective half-life, IV MRTint,last",
      "EFFWLHL", "Effective HL (IV, MRTint,last)"
    ),
    simple_row(
      "iv.all", "Effective half-life, IV MRTall",
      "EFFIVAHL", "Effective HL (IV dosing, MRT all)"
    )
  )
}

simple_rows_kel <- function() {
  list(
    simple_row(
      "inf.obs", "Elim rate, MRT w/ obs Clast",
      "KELOS", "Kel (based on AUCinf,obs)"
    ),
    simple_row(
      "inf.pred", "Elim rate, MRT w/ pred Clast",
      "KELP", "Kel (based on AUCinf,pred)"
    ),
    simple_row(
      "last", "Elim rate, MRT via AUClast",
      "KELLST", "Kel (based on AUClast)"
    ),
    simple_row(
      "iv.inf.obs", "Elim rate, IV MRTobs",
      "KELIVOS", "Kel (for IV dosing, based on AUCinf,obs)"
    ),
    simple_row(
      "iv.inf.pred", "Elim rate, IV MRTpred",
      "KELIVP", "Kel (for IV dosing, AUCinf,pred)"
    ),
    simple_row(
      "iv.last", "Elim rate, IV MRTlast",
      "KELIVLT", "Kel (for IV dosing, based on AUClast)"
    ),
    simple_row("all", "Elim rate, MRTall"),
    simple_row(
      "int.all", "Elim rate, MRTint,all",
      "KELIA", "Kel (based on AUCint,all)"
    ),
    simple_row(
      "int.inf.obs", "Elim rate, MRTint,inf,obs",
      "KELIO", "Kel (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.inf.pred", "Elim rate, MRTint,inf,pred",
      "KELIP", "Kel (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.last", "Elim rate, MRTint,last",
      "KELIL", "Kel (based on AUCint,last)"
    ),
    simple_row(
      "iv.all", "Elim rate, IV MRTall",
      "KELVA", "Kel (for IV dosing, AUCall)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.all", "Elim rate, IV MRTint,all",
      "KELWA", "Kel (IV dose interval, AUCint,all)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.last", "Elim rate, IV MRTint,last",
      "KELWL", "Kel (IV dose interval, AUCint,last)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.pred", "Elim rate, IV MRTint,inf,pred",
      "KELWP", "Kel (IV dose interval, AUCint,inf,pred)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.obs", "Elim rate, IV MRTint,inf,obs",
      "KELWO", "Kel (IV dose interval, AUCint,inf,obs)",
      has_formula = FALSE
    ),
    simple_row(
      "sparse.last", "Elim rate, sparse MRTlast",
      "KELSL", "Kel (for sparse data, AUClast)",
      has_formula = FALSE
    )
  )
}

simple_rows_cl <- function() {
  list(
    simple_row(
      "last", "Clearance, AUClast",
      simple_cdisc_route("CLFLST", "CLLST"),
      simple_cdisc_route(
        "CL by F (based on AUClast)",
        "CL (based on AUClast)"
      )
    ),
    simple_row(
      "all", "Clearance, AUCall",
      simple_cdisc_route("CLFALL", "CLALL"),
      simple_cdisc_route(
        "CL by F (based on AUCall)",
        "CL (based on AUCall)"
      )
    ),
    simple_row(
      "inf.obs", "Clearance, observed Clast",
      simple_cdisc_route("CLFO", "CLO"),
      simple_cdisc_route("Total CL Obs by F", "Total CL Obs")
    ),
    simple_row(
      "inf.pred", "Clearance, predicted Clast",
      simple_cdisc_route("CLFP", "CLP"),
      simple_cdisc_route("Total CL Pred by F", "Total CL Pred")
    ),
    simple_row(
      "int.all", "Clearance, AUCint,all",
      "CLIA", "CL (based on AUCint,all)"
    ),
    # No CDISC PKPARMCD code exists for a clearance based on an interval AUC
    # (only tau-, last-, all-, and inf-basis whole-profile clearances are
    # coded); CLIO and CLWO are sponsor-defined codes despite the common tier.
    simple_row(
      "int.inf.obs", "Clearance, AUCint,inf,obs",
      "CLIO", "CL (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.inf.pred", "Clearance, AUCint,inf,pred",
      "CLIP", "CL (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.last", "Clearance, AUCint,last",
      "CLIL", "CL (based on AUCint,last)"
    ),
    simple_row(
      "iv.all", "IV clearance, AUCall",
      "CLVA", "CL (for IV dosing, AUCall)"
    ),
    simple_row(
      "iv.last", "IV clearance, AUClast",
      "CLVL", "CL (for IV dosing, AUClast)"
    ),
    # Shares the plain intravascular cl.inf.obs / cl.inf.pred CDISC codes
    simple_row("iv.inf.obs", "IV clearance, AUCinf,obs", "CLO", "Total CL Obs"),
    simple_row(
      "iv.inf.pred", "IV clearance, AUCinf,pred", "CLP", "Total CL Pred"
    ),
    simple_row(
      "ivint.all", "IV clearance, AUCint,all",
      "CLWA", "CL (IV dose interval, AUCint,all)"
    ),
    simple_row(
      "ivint.last", "IV clearance, AUCint,last",
      "CLWL", "CL (IV dose interval, AUCint,last)"
    ),
    simple_row(
      "ivint.inf.pred", "IV clearance, AUCint,inf,pred",
      "CLWP", "CL (IV dose interval, AUCint,inf,pred)"
    ),
    simple_row(
      "ivint.inf.obs", "IV clearance, AUCint,inf,obs",
      "CLWO", "CL (IV dose interval, AUCint,inf,obs)"
    ),
    simple_row(
      "sparse.last", "Clearance, sparse AUClast",
      "CLSL", "CL (for sparse data, AUClast)"
    )
  )
}

# The AUC a bioavailability is built on is a choice of the analysis, so each
# basis is its own parameter; they share the CDISC code, as the clr.* family
# shares RENALCL.
simple_rows_f <- function() {
  list(
    simple_row(
      "inf.obs", "Bioavailability from AUCinf,obs",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "inf.pred", "Bioavailability from AUCinf,pred",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "last", "Bioavailability from AUClast",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "all", "Bioavailability from AUCall",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "int.last", "Bioavailability from AUCint,last",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "int.all", "Bioavailability from AUCint,all",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "int.inf.obs", "Bioavailability from AUCint,inf,obs",
      "FAB", "Absolute Bioavailability"
    ),
    simple_row(
      "int.inf.pred", "Bioavailability from AUCint,inf,pred",
      "FAB", "Absolute Bioavailability"
    )
  )
}

simple_rows_mrt <- function() {
  list(
    simple_row(
      "inf.obs", "MRT to inf, observed Clast",
      simple_cdisc_route("MRTEVFO", "MRTICFO"),
      simple_cdisc_route(
        "MRT Extravasc Infinity Obs",
        "MRT IV Cont Inf Infinity Obs"
      )
    ),
    simple_row(
      "inf.pred", "MRT to inf, predicted Clast",
      simple_cdisc_route("MRTEVFP", "MRTICFP"),
      simple_cdisc_route(
        "MRT Extravasc Infinity Pred",
        "MRT IV Cont Inf Infinity Pred"
      )
    ),
    simple_row(
      "last", "MRT, AUClast/AUMClast",
      simple_cdisc_route("MRTEVLST", "MRTICLST"),
      simple_cdisc_route(
        "MRT Extravasc to Last Nonzero Conc",
        "MRT IV Cont Inf to Last Nonzero Conc"
      )
    ),
    simple_row("all", "MRT, AUCall/AUMCall"),
    simple_row(
      "int.all", "MRT, interval AUCall/AUMCall",
      "MRTIA", "MRT (based on AUCint,all)"
    ),
    simple_row(
      "int.inf.obs", "MRT, interval AUCinf,obs/AUMCinf,obs",
      "MRTIO", "MRT (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.inf.pred", "MRT, interval AUCinf,pred/AUMCinf,pred",
      "MRTIP", "MRT (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.last", "MRT, interval AUClast/AUMClast",
      "MRTIL", "MRT (based on AUCint,last)"
    ),
    simple_row(
      "sparse.last", "MRT, sparse AUClast/AUMClast",
      "MRTSL", "MRT (for sparse data, AUClast)",
      has_formula = FALSE
    ),
    simple_row(
      "iv.inf.obs", "IV MRT, AUCinf,obs/AUMCinf,obs",
      "MRTIBIFO", "MRT Intravasc Infinity Obs"
    ),
    simple_row(
      "iv.inf.pred", "IV MRT, AUCinf,pred/AUMCinf,pred",
      "MRTIBIFP", "MRT Intravasc Infinity Pred"
    ),
    simple_row(
      "iv.last", "IV MRT, AUClast/AUMClast",
      "MRTIBLST", "MRT Intravasc to Last Nonzero Conc"
    ),
    simple_row(
      "iv.all", "IV MRT, AUCall/AUMCall",
      "MRTVA", "MRT (for IV dosing, AUCall)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.all", "IV MRT, interval AUCall/AUMCall",
      "MRTWA", "MRT (IV dose interval, AUCint,all)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.last", "IV MRT, interval AUClast/AUMClast",
      "MRTWL", "MRT (IV dose interval, AUCint,last)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.pred", "IV MRT, AUCint/AUMCint,inf,pred",
      "MRTWP", "MRT (IV dose interval, AUCint,inf,pred)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.obs", "IV MRT, AUCint/AUMCint,inf,obs",
      "MRTWO", "MRT (IV dose interval, AUCint,inf,obs)",
      has_formula = FALSE
    ),
    simple_row(
      "md.inf.obs", "MRT, multi-dose AUCinf,obs/AUMCinf,obs",
      "MRTMDO", "MRT (multiple dosing, AUCinf,obs)"
    ),
    simple_row(
      "md.inf.pred", "MRT, multi-dose AUCinf,pred/AUMCinf,pred",
      "MRTMDP", "MRT (multiple dosing, AUCinf,pred)"
    ),
    simple_row(
      "ivmd.inf.obs", "IV MRT, multi-dose, AUCinf,obs",
      "MRTMO", "MRT (IV infusion, MD, AUCinf,obs)"
    ),
    simple_row(
      "ivmd.inf.pred", "IV MRT, multi-dose, AUCinf,pred",
      "MRTMP", "MRT (IV infusion, MD, AUCinf,pred)"
    )
  )
}

simple_rows_vz <- function() {
  list(
    simple_row(
      "inf.obs", "Vz, observed Clast",
      simple_cdisc_route("VZFO", "VZO"),
      simple_cdisc_route("Vz by F Obs", "Vz Obs")
    ),
    simple_row(
      "inf.pred", "Vz, predicted Clast",
      simple_cdisc_route("VZFP", "VZP"),
      simple_cdisc_route("Vz by F Pred", "Vz Pred")
    ),
    simple_row("all", "Vz, AUCall-based CL"),
    simple_row(
      "int.all", "Vz, interval AUCint,all",
      "VZIA", "Vz (based on AUCint,all)"
    ),
    simple_row(
      "int.inf.obs", "Vz, interval AUCint,inf,obs",
      "VZIO", "Vz (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.inf.pred", "Vz, interval AUCint,inf,pred",
      "VZIP", "Vz (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.last", "Vz, interval AUCint,last",
      "VZIL", "Vz (based on AUCint,last)"
    ),
    simple_row(
      "iv.all", "IV Vz, AUCall",
      "VZVA", "Vz (for IV dosing, AUCall)"
    ),
    simple_row(
      "iv.last", "IV Vz, AUClast",
      "VZVL", "Vz (for IV dosing, AUClast)"
    ),
    # Shares the plain intravascular vz.inf.obs / vz.inf.pred CDISC codes
    simple_row("iv.inf.obs", "IV Vz, observed AUCinf", "VZO", "Vz Obs"),
    simple_row("iv.inf.pred", "IV Vz, predicted AUCinf", "VZP", "Vz Pred"),
    simple_row(
      "ivint.all", "IV Vz, interval AUCint,all",
      "VZWA", "Vz (IV dose interval, AUCint,all)"
    ),
    simple_row(
      "ivint.last", "IV Vz, interval AUCint,last",
      "VZWL", "Vz (IV dose interval, AUCint,last)"
    ),
    simple_row(
      "ivint.inf.pred", "IV Vz, interval AUCint,inf,pred",
      "VZWP", "Vz (IV dose interval, AUCint,inf,pred)"
    ),
    simple_row(
      "ivint.inf.obs", "IV Vz, interval AUCint,inf,obs",
      "VZWO", "Vz (IV dose interval, AUCint,inf,obs)"
    ),
    simple_row("last", "Vz, AUClast-based CL"),
    simple_row(
      "sparse.last", "Vz from sparse sampling",
      "VZSL", "Vz (for sparse data, AUClast)"
    )
  )
}

simple_rows_vss <- function() {
  list(
    simple_row(
      "inf.obs", "Vss, observed Clast",
      simple_cdisc_route("VSSFO", "VSSO"),
      simple_cdisc_route("Vss by F Obs", "Vol Dist Steady State Obs")
    ),
    simple_row(
      "inf.pred", "Vss, predicted Clast",
      simple_cdisc_route("VSSFP", "VSSP"),
      simple_cdisc_route("Vss by F Pred", "Vol Dist Steady State Pred")
    ),
    simple_row(
      "last", "Vss, calc from AUClast",
      simple_cdisc_route("VSSFLST", "VSSLST"),
      simple_cdisc_route(
        "Vss by F (based on AUClast)",
        "Vss (based on AUClast)"
      )
    ),
    simple_row(
      "iv.inf.obs", "IV Vss, observed Clast",
      "VSSIVO", "Vss (for IV dosing, based on AUCinf,obs)"
    ),
    simple_row(
      "iv.inf.pred", "IV Vss, predicted Clast",
      "VSSIVP", "Vss (for IV dosing, AUCinf,pred)"
    ),
    simple_row(
      "iv.last", "IV Vss, calc from AUClast",
      "VSSIVLST", "Vss (for IV dosing, based on AUClast)"
    ),
    simple_row(
      "md.inf.obs", "Vss, multi-dose, obs",
      "VSSMDO", "Vss (multiple-dose, AUCinf,obs)"
    ),
    simple_row(
      "md.inf.pred", "Vss, multi-dose, pred",
      "VSSMDP", "Vss (multiple-dose, AUCinf,pred)"
    ),
    simple_row(
      "ivmd.inf.obs", "IV Vss, multi-dose, obs",
      "VSSMO", "Vss (IV infusion, MD, AUCinf,obs)"
    ),
    simple_row(
      "ivmd.inf.pred", "IV Vss, multi-dose, pred",
      "VSSMP", "Vss (IV infusion, MD, AUCinf,pred)"
    ),
    simple_row("all", "Vss, calc from AUCall"),
    simple_row(
      "int.all", "Vss, calc from interval AUCint,all",
      "VSSIA", "Vss (based on AUCint,all)"
    ),
    simple_row(
      "int.inf.obs", "Vss, calc from interval AUCint,inf,obs",
      "VSSIO", "Vss (based on AUCint,inf,obs)"
    ),
    simple_row(
      "int.inf.pred", "Vss, calc from interval AUCint,inf,pred",
      "VSSIP", "Vss (based on AUCint,inf,pred)"
    ),
    simple_row(
      "int.last", "Vss, calc from interval AUCint,last",
      "VSSIL", "Vss (based on AUCint,last)"
    ),
    simple_row(
      "iv.all", "IV Vss, calc from AUCall",
      "VSSVA", "Vss (for IV dosing, AUCall)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.all", "IV Vss, calc from interval AUCint,all",
      "VSSWA", "Vss (IV dose interval, AUCint,all)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.last", "IV Vss, calc from interval AUCint,last",
      "VSSWL", "Vss (IV dose interval, AUCint,last)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.pred", "IV Vss, from AUCint,inf,pred",
      "VSSWP", "Vss (IV dose interval, AUCint,inf,pred)",
      has_formula = FALSE
    ),
    simple_row(
      "ivint.inf.obs", "IV Vss, from AUCint,inf,obs",
      "VSSWO", "Vss (IV dose interval, AUCint,inf,obs)",
      has_formula = FALSE
    ),
    simple_row(
      "sparse.last", "Vss, calc from sparse AUClast",
      "VSSSL", "Vss (for sparse data, AUClast)",
      has_formula = FALSE
    )
  )
}

# CDISC PKPARMCD has codes only for CAVG (AUClast) and CAVGINT (AUCint,last);
# the remaining Cav variants keep sponsor-defined codes.  There is no Cav from
# AUCinf,obs or AUCinf,pred because those include area past the interval end.
simple_rows_cav <- function() {
  list(
    simple_row(
      "last", "Avg conc in interval (AUClast)",
      "CAVG", "Average Conc"
    ),
    simple_row(
      "int.last", "Avg conc in interval (AUCint,last)",
      "CAVGINT", "Average Conc from T1 to T2"
    ),
    simple_row(
      "int.all", "Avg conc in interval (AUCint,all)",
      "CAVGINA", "Cavg All"
    ),
    simple_row(
      "int.inf.obs", "Avg conc in interval (AUCint,inf,obs)",
      "CAVGINO", "Cavg Infinity Obs"
    ),
    simple_row(
      "int.inf.pred", "Avg conc in interval (AUCint,inf,pred)",
      "CAVGINP", "Cavg Infinity Pred"
    ),
    simple_row(
      "all", "Avg conc in interval (AUCall)",
      "CAVGALL", "Average Conc (AUCall)"
    ),
    simple_row(
      "iv.last", "Avg conc in interval (IV AUClast)",
      "CAVGIVL", "Average Conc (IV, AUClast)"
    ),
    simple_row(
      "iv.all", "Avg conc in interval (IV AUCall)",
      "CAVGIVA", "Average Conc (IV, AUCall)"
    ),
    simple_row(
      "ivint.last", "Avg conc in interval (IV AUCint,last)",
      "CAVGIVIL", "Average Conc (IV, AUCint,last)"
    ),
    simple_row(
      "ivint.all", "Avg conc in interval (IV AUCint,all)",
      "CAVGIVIA", "Average Conc (IV, AUCint,all)"
    ),
    simple_row(
      "ivint.inf.obs", "Avg conc in intvl (IV AUCint,inf,obs)",
      "CAVGIVIO", "Average Conc (IV, AUCint,inf,obs)"
    ),
    simple_row(
      "ivint.inf.pred", "Avg conc in intvl (IV AUCint,inf,pred)",
      "CAVGIVIP", "Average Conc (IV, AUCint,inf,pred)"
    )
  )
}

# Build the combined top-level registry table for all combinatorial families.
build_simple_param_registry <- function() {
  dplyr::bind_rows(
    simple_family_table("thalf.eff", simple_rows_thalf_eff()),
    simple_family_table("kel", simple_rows_kel()),
    simple_family_table("cl", simple_rows_cl()),
    simple_family_table("f", simple_rows_f()),
    simple_family_table("mrt", simple_rows_mrt()),
    simple_family_table("vz", simple_rows_vz()),
    simple_family_table("vss", simple_rows_vss()),
    simple_family_table("cav", simple_rows_cav())
  )
}

simple_param_registry <- build_simple_param_registry()

# Register all rows of one family from simple_param_registry with
# add.interval.col() in table order.
register_simple_family <- function(family_name,
                                   registry = simple_param_registry) {
  checkmate::assert_string(family_name, min.chars = 1, na.ok = FALSE)
  rows <- registry[registry$family == family_name, , drop = FALSE]
  if (nrow(rows) == 0L) {
    rlang::abort(
      sprintf("Unknown simple-parameter family: '%s'", family_name),
      class = "pknca_error_simple_registry_family"
    )
  }
  for (i in seq_len(nrow(rows))) {
    add.interval.col(
      name = rows$name[[i]],
      FUN = rows$FUN[[i]],
      FUN_sparse = rows$FUN_sparse[[i]],
      values = c(FALSE, TRUE),
      unit_type = rows$unit_type[[i]],
      pretty_name = rows$pretty_name[[i]],
      desc = rows$desc[[i]],
      formalsmap = rows$formalsmap[[i]],
      formalsmap_sparse = rows$formalsmap_sparse[[i]],
      depends = rows$depends[[i]],
      by_route = rows$by_route[[i]],
      selection = rows$selection[[i]],
      tier = rows$tier[[i]],
      historical_names = rows$historical_names[[i]],
      pptestcd_cdisc = rows$pptestcd_cdisc[[i]],
      pptest_cdisc = rows$pptest_cdisc[[i]],
      formula = rows$formula[[i]]
    )
  }
  invisible(rows$name)
}

# Register PKNCA.set.summary() instructions for every parameter in
# simple_param_registry, grouped by summary_group.
register_simple_summaries <- function(registry = simple_param_registry) {
  groups <- unique(registry$summary_group)
  for (grp in groups) {
    param_names <- registry$name[registry$summary_group == grp]
    if (identical(grp, "geomean_geocv")) {
      PKNCA.set.summary(
        name = param_names,
        description = "geometric mean and geometric coefficient of variation",
        point = business.geomean,
        spread = business.geocv
      )
    } else {
      rlang::abort(
        sprintf("Unknown summary group in simple registry: '%s'", grp),
        class = "pknca_error_simple_registry_summary_group"
      )
    }
  }
  invisible(registry$name)
}
