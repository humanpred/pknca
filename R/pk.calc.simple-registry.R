# Table-driven registrations for the eight combinatorial parameter families in
# R/pk.calc.simple.R (thalf.eff, kel, cl, f, mrt, vz, vss, cav).
# R/pk.calc.simple.R calls register_simple_family() and
# register_simple_summaries() at load time.

# Family metadata and LaTeX formula templates (<v> = parameter subscript,
# <in> = input subscript, <b> = infinite-AUC subscript in multi-dose MRT).
simple_families <- tibble::tribble(
  ~family, ~fun, ~unit_type, ~label, ~needs, ~formula,
  "thalf.eff", "pk.calc.thalf.eff", "time", "Effective half-life", "mrt",
    "$t_{1/2,\\text{eff},<v>} = \\ln(2) \\cdot MRT_{<v>}$",
  "kel", "pk.calc.kel", "inverse_time", "Kel", "mrt",
    "$k_{el,<v>} = \\frac{1}{MRT_{<v>}}$",
  "cl", "pk.calc.cl", "clearance", "CL", "auc",
    "$CL_{<v>} = \\frac{Dose}{AUC_{<v>}}$",
  "f", "pk.calc.f", "fraction", "Bioavailability", "auc",
    "$F_{<v>} = \\frac{AUC_{<v>,2} / Dose_2}{AUC_{<v>,1} / Dose_1}$",
  "mrt", "pk.calc.mrt", "time", "MRT", "auc aumc",
    "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}}$",
  "vz", "pk.calc.vz", "volume", "Vz", "cl",
    "$V_{z,<v>} = \\frac{CL_{<v>}}{\\lambda_z}$",
  "vss", "pk.calc.vss", "volume", "Vss", "cl mrt",
    "$V_{ss,<v>} = CL_{<in>} \\cdot MRT_{<v>}$",
  "cav", "pk.calc.cav", "conc", "Cav", "auc",
    "$C_{av,<v>} = \\frac{AUC_{<v>}}{t_{\\text{end}} - t_{\\text{start}}}$"
)

# Formula templates that override simple_families$formula for specific contexts.
simple_formula_exceptions <- tibble::tribble(
  ~family, ~context, ~formula,
  "cl",  "iv",    "$CL_{<v>} = \\frac{Dose_{\\text{iv}}}{AUC_{<v>}}$",
  "cl",  "ivint", "$CL_{<v>} = \\frac{Dose_{\\text{iv}}}{AUC_{<v>}}$",
  "mrt", "iv",    "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}} - \\text{MIT}$",
  "mrt", "ivint", "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}} - \\text{MIT}$",
  "mrt", "md", paste0(
    "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}} + ",
    "\\tau \\cdot \\frac{AUC_{<b>} - AUC_{<in>}}{AUC_{<in>}}$"
  ),
  "mrt", "ivmd", paste0(
    "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}} + ",
    "\\tau \\cdot \\frac{AUC_{<b>} - AUC_{<in>}}{AUC_{<in>}} - \\text{MIT}$"
  )
)

# Dosing contexts: variant prefix, MRT function, desc text, pretty_name text.
simple_contexts <- tibble::tribble(
  ~prefix,  ~mrt_fun,            ~desc,              ~pretty,
  "",       "pk.calc.mrt",       "",                 "",
  "int",    "pk.calc.mrt",       "",                 "",
  "iv",     "pk.calc.mrt.iv",    "IV, ",             "for IV dosing, ",
  "ivint",  "pk.calc.mrt.iv",    "IV, ",             "for IV dosing, ",
  "md",     "pk.calc.mrt.md",    "multi-dose, ",     "for multiple dosing, ",
  "ivmd",   "pk.calc.mrt.md.iv", "IV, multi-dose, ",
    "for multiple dosing of an IV infusion, ",
  "sparse", "pk.calc.mrt",       "sparse, ",         "for sparse data, "
)

# CDISC PPTESTCD grid (canonical variant order x families).
# "-" = absent; "=" = uncoded (defaults to name); "*" = route-keyed pair below.
simple_cdisc_grid <- utils::read.table(
  header = TRUE, row.names = 1, check.names = FALSE, stringsAsFactors = FALSE,
  text = "
variant        thalf.eff kel     cl   f   mrt      vz   vss      cav
last           EFFHL     KELLST  *    FAB *        =    *        CAVG
all            EFFAHL    =       *    FAB =        =    =        CAVGALL
inf.obs        EFFOHL    KELOS   *    FAB *        *    *        -
inf.pred       EFFPHL    KELP    *    FAB *        *    *        -
int.last       EFFILHL   KELIL   CLIL FAB MRTIL    VZIL VSSIL    CAVGINT
int.all        EFFIAHL   KELIA   CLIA FAB MRTIA    VZIA VSSIA    CAVGINA
int.inf.obs    EFFIOHL   KELIO   CLIO FAB MRTIO    VZIO VSSIO    CAVGINO
int.inf.pred   EFFIPHL   KELIP   CLIP FAB MRTIP    VZIP VSSIP    CAVGINP
iv.last        EFFIVLHL  KELIVLT CLVL -   MRTIBLST VZVL VSSIVLST CAVGIVL
iv.all         EFFIVAHL  KELVA   CLVA -   MRTVA    VZVA VSSVA    CAVGIVA
iv.inf.obs     EFFIVOHL  KELIVOS CLO  -   MRTIBIFO VZO  VSSIVO   -
iv.inf.pred    EFFIVPHL  KELIVP  CLP  -   MRTIBIFP VZP  VSSIVP   -
ivint.last     EFFWLHL   KELWL   CLWL -   MRTWL    VZWL VSSWL    CAVGIVIL
ivint.all      EFFWAHL   KELWA   CLWA -   MRTWA    VZWA VSSWA    CAVGIVIA
ivint.inf.obs  EFFWOHL   KELWO   CLWO -   MRTWO    VZWO VSSWO    CAVGIVIO
ivint.inf.pred EFFWPHL   KELWP   CLWP -   MRTWP    VZWP VSSWP    CAVGIVIP
md.inf.obs     -         -       -    -   MRTMDO   -    VSSMDO   -
md.inf.pred    -         -       -    -   MRTMDP   -    VSSMDP   -
ivmd.inf.obs   -         -       -    -   MRTMO    -    VSSMO    -
ivmd.inf.pred  -         -       -    -   MRTMP    -    VSSMP    -
sparse.last    -         KELSL   CLSL -   MRTSL    VZSL VSSSL    -
"
)

# Route-keyed CDISC PPTESTCD pairs (extravascular/intravascular).
simple_cdisc_route_codes <- c(
  cl.last = "CLFLST/CLLST", cl.all = "CLFALL/CLALL",
  cl.inf.obs = "CLFO/CLO", cl.inf.pred = "CLFP/CLP",
  mrt.inf.obs = "MRTEVFO/MRTICFO", mrt.inf.pred = "MRTEVFP/MRTICFP",
  mrt.last = "MRTEVLST/MRTICLST",
  vz.inf.obs = "VZFO/VZO", vz.inf.pred = "VZFP/VZP",
  vss.inf.obs = "VSSFO/VSSO", vss.inf.pred = "VSSFP/VSSP",
  vss.last = "VSSFLST/VSSLST"
)

# Published CDISC PPTEST texts keyed by PPTESTCD (PKNCA-defined codes use desc).
simple_cdisc_texts <- c(
  EFFHL = "Effective Half-Life (based on AUClast)",
  CLFLST = "CL by F (based on AUClast)", CLLST = "CL (based on AUClast)",
  CLFALL = "CL by F (based on AUCall)", CLALL = "CL (based on AUCall)",
  CLFO = "Total CL Obs by F", CLO = "Total CL Obs",
  CLFP = "Total CL Pred by F", CLP = "Total CL Pred",
  FAB = "Absolute Bioavailability",
  MRTEVFO = "MRT Extravasc Infinity Obs",
  MRTICFO = "MRT IV Cont Inf Infinity Obs",
  MRTEVFP = "MRT Extravasc Infinity Pred",
  MRTICFP = "MRT IV Cont Inf Infinity Pred",
  MRTEVLST = "MRT Extravasc to Last Nonzero Conc",
  MRTICLST = "MRT IV Cont Inf to Last Nonzero Conc",
  MRTIBIFO = "MRT Intravasc Infinity Obs",
  MRTIBIFP = "MRT Intravasc Infinity Pred",
  MRTIBLST = "MRT Intravasc to Last Nonzero Conc",
  VZFO = "Vz by F Obs", VZO = "Vz Obs",
  VZFP = "Vz by F Pred", VZP = "Vz Pred",
  VSSFO = "Vss by F Obs", VSSO = "Vol Dist Steady State Obs",
  VSSFP = "Vss by F Pred", VSSP = "Vol Dist Steady State Pred",
  VSSFLST = "Vss by F (based on AUClast)", VSSLST = "Vss (based on AUClast)",
  CAVG = "Average Conc", CAVGINT = "Average Conc from T1 to T2"
)

simple_auc_variants <- rownames(simple_cdisc_grid)[
  !grepl("^(iv)?md\\.", rownames(simple_cdisc_grid))
]

# Map a variant suffix to its AUC parameter name (or AUMC via prefix = "aumc").
simple_auc_param <- function(variant, prefix = "auc") {
  if (!(variant %in% simple_auc_variants)) {
    rlang::abort(
      sprintf("Unknown simple-parameter variant: '%s'", variant),
      class = "pknca_error_simple_registry_variant"
    )
  }
  if (identical(variant, "sparse.last")) {
    return(paste0("sparse_", prefix, "last"))
  }
  paste0(prefix, sub("^iv\\.", "iv", variant))
}

# Formalsmap and depends for one (family, variant).
simple_param_inputs <- function(family, variant) {
  if (identical(family, "f")) {
    auc <- simple_auc_param(variant)
    return(list(
      formalsmap = list(
        dose1 = pknca_ref("totdose"), auc1 = pknca_ref(auc),
        dose2 = "totdose", auc2 = auc
      ),
      depends = c("totdose", auc)
    ))
  }
  is_md <- grepl("^(iv)?md\\.", variant)
  src <- if (is_md) sub("md\\.", "int.", variant) else variant
  needs <- strsplit(
    simple_families$needs[simple_families$family == family], " ", fixed = TRUE
  )[[1]]
  fm <- list()
  for (nm in needs) {
    v_in <- if (identical(nm, "mrt")) variant else src
    fm[[nm]] <- if (nm %in% c("auc", "aumc")) {
      simple_auc_param(v_in, prefix = nm)
    } else {
      paste0(nm, ".", v_in)
    }
  }
  if (is_md && identical(family, "mrt")) {
    names(fm) <- c("auctau", "aumctau")
    fm$aucinf <- simple_auc_param(
      sub("^ivmd\\.", "iv.", sub("^md\\.", "", variant))
    )
  }
  deps <- unlist(fm, use.names = FALSE)
  if (identical(family, "vz")) deps <- c(deps, "lambda.z")
  list(formalsmap = fm, depends = deps)
}

# --- IV bolus/infusion by_route rule (self-contained block) ------------------
# mrt.* and vss.* on these variants default to the plain infusion basis and
# switch to the C0-back-extrapolated IV basis under by_route$iv_bolus.
simple_iv_route_variants <- c(
  "iv.last", "iv.inf.obs", "iv.inf.pred", "ivmd.inf.obs", "ivmd.inf.pred"
)

simple_apply_iv_by_route <- function(family, variant, in_var, inf_var, inputs) {
  by_route <- rep(list(list()), length(variant))
  idx <- which(
    family %in% c("mrt", "vss") & variant %in% simple_iv_route_variants
  )
  for (i in idx) {
    fam <- family[[i]]
    v <- variant[[i]]
    by_route[[i]] <- list(iv_bolus = inputs[[i]])
    plain <- simple_param_inputs(fam, sub("^iv\\.?", "", v))
    if (identical(fam, "vss")) {
      plain$formalsmap$mrt <- paste0("mrt.", v)
      plain$depends <- unlist(plain$formalsmap, use.names = FALSE)
    }
    inputs[[i]] <- plain
    in_var[[i]] <- sub("^iv\\.?", "", in_var[[i]])
    inf_var[[i]] <- sub("^iv\\.?", "", inf_var[[i]])
  }
  list(in_var = in_var, inf_var = inf_var, inputs = inputs, by_route = by_route)
}
# --- end IV bolus/infusion by_route rule -------------------------------------

# LaTeX subscript for a variant (e.g. "ivint.inf.obs" ->
# "\text{iv},\text{int},\infty,\text{obs}").
simple_tex_sub <- function(variant) {
  parts <- strsplit(
    sub("^iv(int|md)\\.", "iv.\\1.", variant), ".", fixed = TRUE
  )[[1]]
  paste(
    ifelse(parts == "inf", "\\infty", paste0("\\text{", parts, "}")),
    collapse = ","
  )
}

simple_fill_formula <- function(template, sub_v, sub_in, sub_inf) {
  out <- gsub("<v>", sub_v, template, fixed = TRUE)
  out <- gsub("<in>", sub_in, out, fixed = TRUE)
  gsub("<b>", sub_inf, out, fixed = TRUE)
}

simple_cdisc_code <- function(cell, name) {
  if (identical(cell, "=")) return(NULL)
  if (!identical(cell, "*")) return(cell)
  pair <- strsplit(simple_cdisc_route_codes[[name]], "/", fixed = TRUE)[[1]]
  list(route = list(extravascular = pair[[1]], intravascular = pair[[2]]))
}

simple_cdisc_text <- function(cell, name) {
  if (identical(cell, "*")) {
    pair <- strsplit(simple_cdisc_route_codes[[name]], "/", fixed = TRUE)[[1]]
    return(list(route = list(
      extravascular = simple_cdisc_texts[[pair[[1]]]],
      intravascular = simple_cdisc_texts[[pair[[2]]]]
    )))
  }
  if (cell %in% names(simple_cdisc_texts)) simple_cdisc_texts[[cell]] else NULL
}

# Build the combined registry table for all eight combinatorial families.
build_simple_param_registry <- function() {
  grid <- as.matrix(simple_cdisc_grid)
  present <- grid != "-"
  family <- rep(colnames(grid), colSums(present))
  variant <- rownames(grid)[row(present)[present]]
  cell <- grid[present]
  ctx_re <- "^(ivint|ivmd|iv|int|md|sparse)\\."
  context <- ifelse(grepl(ctx_re, variant), sub("\\..*$", "", variant), "")
  basis <- sub(ctx_re, "", variant)
  fam <- simple_families[match(family, simple_families$family), ]
  ctx <- simple_contexts[match(context, simple_contexts$prefix), ]
  is_sp <- variant == "sparse.last"
  base_fun <- ifelse(family == "mrt", ctx$mrt_fun, fam$fun)

  out <- tibble::tibble(
    family = family, variant = variant, name = paste0(family, ".", variant),
    FUN = ifelse(is_sp, NA_character_, base_fun),
    FUN_sparse = ifelse(is_sp, base_fun, NA_character_),
    unit_type = fam$unit_type
  )

  auc_lbl <- paste0(
    ifelse(context %in% c("int", "ivint"), "AUCint,", "AUC"),
    sub(".", ",", basis, fixed = TRUE)
  )
  p_basis <- ifelse(
    family == "thalf.eff",
    sub("^AUC", "MRT", sub("^AUCinf,", "MRT,", auc_lbl)),
    ifelse(
      family == "vss" & context %in% c("md", "ivmd"),
      sub("^AUCinf,", "Clast,", auc_lbl), auc_lbl
    )
  )
  desc_lbl <- ifelse(family == "thalf.eff", "Effective HL", fam$label)
  out$pretty_name <- paste0(
    fam$label, " (", ctx$pretty, "based on ", p_basis, ")"
  )
  out$desc <- paste0(desc_lbl, " (", ctx$desc, auc_lbl, ")")

  routed <- simple_apply_iv_by_route(
    family, variant,
    sub("md\\.", "int.", variant),
    sub("^ivmd\\.", "iv.", sub("^md\\.", "", variant)),
    unname(Map(simple_param_inputs, family, variant))
  )
  fm <- lapply(routed$inputs, "[[", "formalsmap")
  out$depends <- lapply(routed$inputs, "[[", "depends")
  out$formalsmap <- fm
  out$formalsmap[is_sp] <- list(list())
  out$formalsmap_sparse <- rep(list(list()), nrow(out))
  out$formalsmap_sparse[is_sp] <- fm[is_sp]
  out$by_route <- routed$by_route

  out$selection <- vector("list", nrow(out))
  out$selection[family == "f"] <- list(list(secondary = TRUE))
  is_ss <- (family == "cl" & context %in% c("int", "ivint")) |
    (family == "mrt" & context %in% c("md", "ivmd"))
  out$selection[is_ss] <- list(list(dosing = "steady_state"))
  out$tier <- ifelse(family == "cl" & basis == "inf.obs", "common", "uncommon")

  out$historical_names <- vector("list", nrow(out))
  has_short <- basis %in% c("inf.obs", "inf.pred") &
    (context %in% c("", "iv", "md", "ivmd") |
      (family == "f" & context == "int"))
  out$historical_names[has_short] <- as.list(paste0(
    family[has_short], ".", sub("inf\\.", "", variant[has_short])
  ))
  out$historical_names[out$name == "cav.last"] <- list("cav")

  out$pptestcd_cdisc <- unname(Map(simple_cdisc_code, cell, out$name))
  out$pptest_cdisc <- unname(Map(simple_cdisc_text, cell, out$name))

  exc_key <- paste(
    simple_formula_exceptions$family, simple_formula_exceptions$context
  )
  exc_idx <- match(paste(family, context), exc_key)
  tpl <- ifelse(
    is.na(exc_idx), fam$formula, simple_formula_exceptions$formula[exc_idx]
  )
  out$formula <- mapply(
    simple_fill_formula, tpl,
    vapply(variant, simple_tex_sub, character(1)),
    vapply(routed$in_var, simple_tex_sub, character(1)),
    vapply(routed$inf_var, simple_tex_sub, character(1)),
    USE.NAMES = FALSE
  )
  out
}

simple_param_registry <- build_simple_param_registry()

# Register all rows of one family from simple_param_registry in table order.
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
  arg_cols <- setdiff(names(rows), c("family", "variant"))
  for (i in seq_len(nrow(rows))) {
    do.call(
      add.interval.col,
      c(list(values = c(FALSE, TRUE)), lapply(rows[i, arg_cols], "[[", 1L))
    )
  }
  invisible(rows$name)
}

# Register geometric mean and CV summaries for every parameter in registry.
register_simple_summaries <- function(registry = simple_param_registry) {
  if (nrow(registry) > 0L) {
    PKNCA.set.summary(
      name = registry$name,
      description = "geometric mean and geometric coefficient of variation",
      point = business.geomean,
      spread = business.geocv
    )
  }
  invisible(registry$name)
}
