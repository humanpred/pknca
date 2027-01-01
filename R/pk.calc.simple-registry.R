# Table-driven registrations for the eight combinatorial parameter families in
# R/pk.calc.simple.R (thalf.eff, kel, cl, f, mrt, vz, vss, cav).
# R/pk.calc.simple.R calls register_simple_family() and
# register_simple_summaries() at load time.

# Family metadata and LaTeX templates (<v> = parameter subscript, <in> = input
# subscript, <b> = infinite-AUC subscript, <dose>/<mit> from simple_contexts).
simple_families <- tibble::tribble(
  ~family, ~fun, ~unit_type, ~label, ~formula,
  "thalf.eff", "pk.calc.thalf.eff", "time", "Effective half-life",
    "$t_{1/2,\\text{eff},<v>} = \\ln(2) \\cdot MRT_{<v>}$",
  "kel", "pk.calc.kel", "inverse_time", "Kel",
    "$k_{el,<v>} = \\frac{1}{MRT_{<v>}}$",
  "cl", "pk.calc.cl", "clearance", "CL",
    "$CL_{<v>} = \\frac{<dose>}{AUC_{<v>}}$",
  "f", "pk.calc.f", "fraction", "Bioavailability",
    "$F_{<v>} = \\frac{AUC_{<v>,2} / Dose_2}{AUC_{<v>,1} / Dose_1}$",
  "mrt", "pk.calc.mrt", "time", "MRT",
    "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}}<mit>$",
  "vz", "pk.calc.vz", "volume", "Vz",
    "$V_{z,<v>} = \\frac{CL_{<v>}}{\\lambda_z}$",
  "vss", "pk.calc.vss", "volume", "Vss",
    "$V_{ss,<v>} = CL_{<in>} \\cdot MRT_{<v>}$",
  "cav", "pk.calc.cav", "conc", "Cav",
    "$C_{av,<v>} = \\frac{AUC_{<v>}}{t_{\\text{end}} - t_{\\text{start}}}$"
)

simple_mrt_md_formula <- paste0(
  "$MRT_{<v>} = \\frac{AUMC_{<in>}}{AUC_{<in>}} + ",
  "\\tau \\cdot \\frac{AUC_{<b>} - AUC_{<in>}}{AUC_{<in>}}<mit>$"
)

# Dosing contexts: variant prefix, MRT function, labels, and formula terms.
simple_contexts <- tibble::tribble(
  ~context, ~mrt_fun, ~desc, ~pretty, ~dose, ~mit,
  "", "pk.calc.mrt", "", "", "Dose", "",
  "int", "pk.calc.mrt", "", "", "Dose", "",
  "iv", "pk.calc.mrt.iv", "IV, ", "for IV dosing, ",
    "Dose_{\\text{iv}}", " - \\text{MIT}",
  "ivint", "pk.calc.mrt.iv", "IV, ", "for IV dosing, ",
    "Dose_{\\text{iv}}", " - \\text{MIT}",
  "md", "pk.calc.mrt.md", "multi-dose, ", "for multiple dosing, ", "Dose", "",
  "ivmd", "pk.calc.mrt.md.iv", "IV, multi-dose, ",
    "for multiple dosing of an IV infusion, ",
    "Dose_{\\text{iv}}", " - \\text{MIT}",
  "sparse", "pk.calc.mrt", "sparse, ", "for sparse data, ", "Dose", ""
)

# Parameters that exist in the eight families (canonical variant order x
# families) and their CDISC PPTESTCD codes: "-" = absent; "=" = uncoded
# (defaults to parameter name); "*" = route-keyed pair below.
simple_parameter_grid <- utils::read.table(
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
  FAB = "Absolute Bioavailability",
  CLFLST = "CL by F (based on AUClast)", CLLST = "CL (based on AUClast)",
  CLFALL = "CL by F (based on AUCall)", CLALL = "CL (based on AUCall)",
  CLFO = "Total CL Obs by F", CLO = "Total CL Obs",
  CLFP = "Total CL Pred by F", CLP = "Total CL Pred",
  MRTEVFO = "MRT Extravasc Infinity Obs",
  MRTICFO = "MRT IV Cont Inf Infinity Obs",
  MRTEVFP = "MRT Extravasc Infinity Pred",
  MRTICFP = "MRT IV Cont Inf Infinity Pred",
  MRTEVLST = "MRT Extravasc to Last Nonzero Conc",
  MRTICLST = "MRT IV Cont Inf to Last Nonzero Conc",
  MRTIBIFO = "MRT Intravasc Infinity Obs",
  MRTIBIFP = "MRT Intravasc Infinity Pred",
  MRTIBLST = "MRT Intravasc to Last Nonzero Conc",
  VZFO = "Vz by F Obs", VZO = "Vz Obs", VZFP = "Vz by F Pred", VZP = "Vz Pred",
  VSSFO = "Vss by F Obs", VSSO = "Vol Dist Steady State Obs",
  VSSFP = "Vss by F Pred", VSSP = "Vol Dist Steady State Pred",
  VSSFLST = "Vss by F (based on AUClast)", VSSLST = "Vss (based on AUClast)",
  CAVG = "Average Conc", CAVGINT = "Average Conc from T1 to T2"
)

simple_auc_variants <- grep(
  "^(iv)?md\\.", rownames(simple_parameter_grid), value = TRUE, invert = TRUE
)

simple_inf_variant <- function(variant) sub("^(iv)md|^md\\.", "\\1", variant)

# Map a variant suffix to its AUC parameter name (or AUMC via prefix = "aumc").
simple_auc_param <- function(variant, prefix = "auc") {
  if (!checkmate::test_string(variant) || !(variant %in% simple_auc_variants)) {
    rlang::abort(
      sprintf(
        "Unknown simple-parameter variant: '%s'",
        paste(variant, collapse = ",")
      ),
      class = "pknca_error_simple_registry_variant"
    )
  }
  if (variant == "sparse.last") return(paste0("sparse_", prefix, "last"))
  paste0(prefix, sub("^iv\\.", "iv", variant))
}

# Formalsmap and depends for one (family, variant).
simple_param_inputs <- function(family, variant) {
  if (family == "f") {
    auc <- simple_auc_param(variant)
    fm <- list(
      dose1 = pknca_ref("totdose"), auc1 = pknca_ref(auc),
      dose2 = "totdose", auc2 = auc
    )
    return(list(formalsmap = fm, depends = c("totdose", auc)))
  }
  is_md <- grepl("^(iv)?md\\.", variant)
  src <- if (is_md) sub("md\\.", "int.", variant) else variant
  fm <- switch(family,
    thalf.eff = , kel = list(mrt = paste0("mrt.", variant)),
    cl = , cav = list(auc = simple_auc_param(src)),
    vz = list(cl = paste0("cl.", src)),
    vss = list(cl = paste0("cl.", src), mrt = paste0("mrt.", variant)),
    mrt = if (is_md) list(
      auctau = simple_auc_param(src), aumctau = simple_auc_param(src, "aumc"),
      aucinf = simple_auc_param(simple_inf_variant(variant))
    ) else list(
      auc = simple_auc_param(src), aumc = simple_auc_param(src, "aumc")
    )
  )
  deps <- c(unlist(fm, use.names = FALSE), if (family == "vz") "lambda.z")
  list(formalsmap = fm, depends = deps)
}

# --- IV bolus/infusion by_route rule (self-contained block) ------------------
# mrt.* and vss.* on these variants default to the plain infusion basis and
# switch to the C0-back-extrapolated IV basis under by_route$iv_bolus.
simple_apply_iv_by_route <- function(reg) {
  iv_variants <- c(
    "iv.last", "iv.inf.obs", "iv.inf.pred", "ivmd.inf.obs", "ivmd.inf.pred"
  )
  idx <- which(reg$family %in% c("mrt", "vss") & reg$variant %in% iv_variants)
  for (i in idx) {
    fam <- reg$family[[i]]
    v <- reg$variant[[i]]
    reg$by_route[[i]] <- list(iv_bolus = list(
      formalsmap = reg$formalsmap[[i]], depends = reg$depends[[i]]
    ))
    plain <- simple_param_inputs(fam, sub("^iv\\.?", "", v))
    if (fam == "vss") {
      plain$formalsmap$mrt <- paste0("mrt.", v)
      plain$depends <- unlist(plain$formalsmap, use.names = FALSE)
    }
    reg$formalsmap[[i]] <- plain$formalsmap
    reg$depends[[i]] <- plain$depends
  }
  reg$in_var[idx] <- sub("^iv\\.?", "", reg$in_var[idx])
  reg$inf_var[idx] <- sub("^iv\\.?", "", reg$inf_var[idx])
  reg
}
# --- end IV bolus/infusion by_route rule -------------------------------------

# LaTeX subscript for variant(s) (e.g. "ivint.inf.obs" ->
# "\text{iv},\text{int},\infty,\text{obs}").
simple_tex_sub <- function(variant) {
  x <- sub("^iv(int|md)\\.", "iv.\\1.", variant)
  x <- paste0("\\text{", gsub(".", "},\\text{", x, fixed = TRUE), "}")
  gsub("\\text{inf}", "\\infty", x, fixed = TRUE)
}

simple_route_pair <- function(name, lookup = NULL) {
  pair <- strsplit(simple_cdisc_route_codes[[name]], "/", fixed = TRUE)[[1]]
  if (!is.null(lookup)) pair <- c(lookup[[pair[[1]]]], lookup[[pair[[2]]]])
  list(route = list(extravascular = pair[[1]], intravascular = pair[[2]]))
}

simple_cdisc_code <- function(cell, name) {
  if (identical(cell, "=")) return(NULL)
  if (identical(cell, "*")) simple_route_pair(name) else cell
}

simple_cdisc_text <- function(cell, name) {
  if (identical(cell, "*")) return(simple_route_pair(name, simple_cdisc_texts))
  if (cell %in% names(simple_cdisc_texts)) simple_cdisc_texts[[cell]]
}

simple_build_variants <- function() {
  grid <- as.matrix(simple_parameter_grid)
  present <- grid != "-"
  family <- rep(colnames(grid), colSums(present))
  variant <- rownames(grid)[row(present)[present]]
  ctx_re <- "^(ivint|ivmd|iv|int|md|sparse)\\."
  context <- ifelse(grepl(ctx_re, variant), sub("\\..*$", "", variant), "")
  fam <- simple_families[match(family, simple_families$family), ]
  ctx <- simple_contexts[match(context, simple_contexts$context), ]
  is_sparse <- variant == "sparse.last"
  base_fun <- ifelse(family == "mrt", ctx$mrt_fun, fam$fun)
  tibble::tibble(
    family = family, variant = variant, name = paste0(family, ".", variant),
    FUN = ifelse(is_sparse, NA_character_, base_fun),
    FUN_sparse = ifelse(is_sparse, base_fun, NA_character_),
    unit_type = fam$unit_type, cell = grid[present],
    context = context, basis = sub(ctx_re, "", variant)
  )
}

simple_add_labels <- function(reg) {
  fam <- simple_families[match(reg$family, simple_families$family), ]
  ctx <- simple_contexts[match(reg$context, simple_contexts$context), ]
  auc_lbl <- paste0(
    ifelse(reg$context %in% c("int", "ivint"), "AUCint,", "AUC"),
    sub(".", ",", reg$basis, fixed = TRUE)
  )
  is_thalf <- reg$family == "thalf.eff"
  p_basis <- auc_lbl
  p_basis[is_thalf] <- sub("^AUC(inf)?", "MRT", p_basis[is_thalf])
  md_vss <- reg$family == "vss" & reg$context %in% c("md", "ivmd")
  p_basis[md_vss] <- sub("^AUCinf,", "Clast,", p_basis[md_vss])
  reg$pretty_name <- paste0(
    fam$label, " (", ctx$pretty, "based on ", p_basis, ")"
  )
  reg$desc <- paste0(
    ifelse(is_thalf, "Effective HL", fam$label), " (", ctx$desc, auc_lbl, ")"
  )
  reg
}

simple_add_inputs <- function(reg) {
  is_sparse <- reg$variant == "sparse.last"
  inputs <- unname(Map(simple_param_inputs, reg$family, reg$variant))
  fm <- lapply(inputs, "[[", "formalsmap")
  empty <- rep(list(list()), nrow(reg))
  reg$depends <- lapply(inputs, "[[", "depends")
  reg$formalsmap <- fm
  reg$formalsmap[is_sparse] <- list(list())
  reg$formalsmap_sparse <- empty
  reg$formalsmap_sparse[is_sparse] <- fm[is_sparse]
  reg$by_route <- empty
  reg$in_var <- sub("md\\.", "int.", reg$variant)
  reg$inf_var <- simple_inf_variant(reg$variant)
  reg
}

simple_add_selection_and_cdisc <- function(reg) {
  empty <- vector("list", nrow(reg))
  reg$selection <- empty
  reg$selection[reg$family == "f"] <- list(list(secondary = TRUE))
  needs_steady_state <-
    (reg$family == "cl" & reg$context %in% c("int", "ivint")) |
    (reg$family == "mrt" & reg$context %in% c("md", "ivmd"))
  reg$selection[needs_steady_state] <- list(list(dosing = "steady_state"))
  reg$tier <- ifelse(
    reg$family == "cl" & reg$basis == "inf.obs", "common", "uncommon"
  )
  reg$historical_names <- empty
  has_short <- reg$basis %in% c("inf.obs", "inf.pred") &
    (reg$context %in% c("", "iv", "md", "ivmd") |
      (reg$family == "f" & reg$context == "int"))
  reg$historical_names[has_short] <- as.list(paste0(
    reg$family[has_short], ".", sub("inf\\.", "", reg$variant[has_short])
  ))
  reg$historical_names[reg$name == "cav.last"] <- list("cav")
  reg$pptestcd_cdisc <- unname(Map(simple_cdisc_code, reg$cell, reg$name))
  reg$pptest_cdisc <- unname(Map(simple_cdisc_text, reg$cell, reg$name))
  reg
}

simple_add_formulas <- function(reg) {
  fam <- simple_families[match(reg$family, simple_families$family), ]
  ctx <- simple_contexts[match(reg$context, simple_contexts$context), ]
  tpl <- ifelse(
    reg$family == "mrt" & reg$context %in% c("md", "ivmd"),
    simple_mrt_md_formula, fam$formula
  )
  subs <- list(
    "<v>" = simple_tex_sub(reg$variant), "<in>" = simple_tex_sub(reg$in_var),
    "<b>" = simple_tex_sub(reg$inf_var), "<dose>" = ctx$dose, "<mit>" = ctx$mit
  )
  for (tag in names(subs)) {
    tpl <- mapply(gsub, tag, subs[[tag]], tpl, fixed = TRUE, USE.NAMES = FALSE)
  }
  reg$formula <- tpl
  reg
}

# Build the combined registry table for all eight combinatorial families.
build_simple_param_registry <- function() {
  reg <- simple_build_variants()
  reg <- simple_add_labels(reg)
  reg <- simple_add_inputs(reg)
  reg <- simple_apply_iv_by_route(reg)
  reg <- simple_add_selection_and_cdisc(reg)
  reg <- simple_add_formulas(reg)
  reg[setdiff(names(reg), c("cell", "context", "basis", "in_var", "inf_var"))]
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
    do.call(add.interval.col, c(
      list(values = c(FALSE, TRUE)), lapply(rows[i, arg_cols], "[[", 1L)
    ))
  }
  invisible(rows$name)
}

# Register geometric mean and CV summaries for every parameter in registry.
register_simple_summaries <- function(registry = simple_param_registry) {
  if (nrow(registry) > 0L) {
    PKNCA.set.summary(
      name = registry$name,
      description = "geometric mean and geometric coefficient of variation",
      point = business.geomean, spread = business.geocv
    )
  }
  invisible(registry$name)
}
