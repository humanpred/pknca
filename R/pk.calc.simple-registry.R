# Compact, rule-driven registrations for the eight combinatorial parameter
# families in R/pk.calc.simple.R (thalf.eff, kel, cl, f, mrt, vz, vss, cav).
# R/pk.calc.simple.R calls register_simple_family() in the package's
# registration order and register_simple_summaries() at load time.

# Family metadata: base function, unit type, display label, and input roles.
simple_families <- utils::read.table(
  header = TRUE, sep = "|", strip.white = TRUE, stringsAsFactors = FALSE,
  text = "
family    | fun               | unit_type    | label               | needs
thalf.eff | pk.calc.thalf.eff | time         | Effective half-life | mrt
kel       | pk.calc.kel       | inverse_time | Kel                 | mrt
cl        | pk.calc.cl        | clearance    | CL                  | auc
f         | pk.calc.f         | fraction     | Bioavailability     | auc
mrt       | pk.calc.mrt       | time         | MRT                 | auc aumc
vz        | pk.calc.vz        | volume       | Vz                  | cl
vss       | pk.calc.vss       | volume       | Vss                 | cl mrt
cav       | pk.calc.cav       | conc         | Cav                 | auc
"
)

simple_bases <- c("last", "all", "inf.obs", "inf.pred")
simple_auc_variants <- c(
  simple_bases, paste0("int.", simple_bases),
  paste0("iv.", simple_bases), paste0("ivint.", simple_bases), "sparse.last"
)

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

# CDISC PPTESTCD grid (variants x families).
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

# Registration order per family (each family's historical order is irregular).
simple_family_order <- local({
  opl <- c("inf.obs", "inf.pred", "last")
  int <- paste0("int.", c("all", "inf.obs", "inf.pred", "last"))
  iv <- paste0("iv.", c("all", "last", "inf.obs", "inf.pred"))
  ivint <- paste0("ivint.", c("all", "last", "inf.pred", "inf.obs"))
  md <- c("md.inf.obs", "md.inf.pred", "ivmd.inf.obs", "ivmd.inf.pred")
  te <- c("inf.pred", "inf.obs", "all", "last")
  list(
    thalf.eff = c(
      opl, paste0("int.", te), "all",
      paste0("iv.", opl), paste0("ivint.", te), "iv.all"
    ),
    kel = c(
      opl, paste0("iv.", opl), "all", int, "iv.all", ivint, "sparse.last"
    ),
    cl = c(simple_bases, int, iv, ivint, "sparse.last"),
    f = c(opl, "all", paste0("int.", simple_bases)),
    mrt = c(
      opl, "all", int, "sparse.last", paste0("iv.", opl), "iv.all", ivint, md
    ),
    vz = c(
      "inf.obs", "inf.pred", "all", int, iv, ivint, "last", "sparse.last"
    ),
    vss = c(
      opl, paste0("iv.", opl), md, "all", int, "iv.all", ivint, "sparse.last"
    ),
    cav = c(
      "last", paste0("int.", simple_bases), "all",
      "iv.last", "iv.all", paste0("ivint.", simple_bases)
    )
  )
})

# Variants where mrt.* and vss.* default to the plain infusion basis and switch
# to the C0-back-extrapolated IV basis under by_route$iv_bolus (mrt.iv.all and
# vss.iv.all have no by_route override).
simple_iv_route_variants <- c(
  "iv.last", "iv.inf.obs", "iv.inf.pred", "ivmd.inf.obs", "ivmd.inf.pred"
)

# Formalsmap and depends for one (family, variant), for the default/infusion
# basis (bolus = FALSE) or the IV bolus route override (bolus = TRUE).
simple_param_inputs <- function(family, variant, bolus = FALSE) {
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
  basis <- sub("^(iv)?md\\.", "", variant)
  src <- if (is_md) {
    paste0(if (bolus) "ivint." else "int.", basis)
  } else if (
    family %in% c("mrt", "vss") &&
      variant %in% simple_iv_route_variants && !bolus
  ) {
    sub("^iv\\.", "", variant)
  } else {
    variant
  }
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
    fm$aucinf <- simple_auc_param(paste0(if (bolus) "iv." else "", basis))
  }
  deps <- unlist(fm, use.names = FALSE)
  if (identical(family, "vz")) deps <- c(deps, "lambda.z")
  list(formalsmap = fm, depends = deps)
}

# LaTeX subscript for a variant suffix (e.g. "ivint.inf.obs" ->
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

# Build the combined registry table for all eight combinatorial families.
build_simple_param_registry <- function() {
  basis_lbl <- c(
    last = "last", all = "all", inf.obs = "inf,obs", inf.pred = "inf,pred"
  )
  desc_ctx <- c(
    iv = "IV, ", ivint = "IV, ", md = "multi-dose, ",
    ivmd = "IV, multi-dose, ", sparse = "sparse, "
  )
  pretty_ctx <- c(
    iv = "for IV dosing, ", ivint = "for IV dosing, ",
    md = "for multiple dosing, ",
    ivmd = "for multiple dosing of an IV infusion, ",
    sparse = "for sparse data, "
  )
  mrt_fun <- c(
    ivmd = "pk.calc.mrt.md.iv", md = "pk.calc.mrt.md",
    iv = "pk.calc.mrt.iv", ivint = "pk.calc.mrt.iv"
  )

  fam_vec <- rep(names(simple_family_order), lengths(simple_family_order))
  var_vec <- unlist(simple_family_order, use.names = FALSE)
  n <- length(var_vec)
  name_vec <- paste0(fam_vec, ".", var_vec)
  fam_idx <- match(fam_vec, simple_families$family)
  is_sp <- var_vec == "sparse.last"
  ctx <- ifelse(
    grepl("^(ivint|ivmd|iv|int|md|sparse)\\.", var_vec),
    sub("\\..*$", "", var_vec), ""
  )
  base <- sub("^(ivint|ivmd|iv|int|md|sparse)\\.", "", var_vec)
  auc_lbl <- paste0(
    ifelse(ctx %in% c("int", "ivint"), "AUCint,", "AUC"), basis_lbl[base]
  )
  lbl <- simple_families$label[fam_idx]
  base_fun <- ifelse(
    fam_vec == "mrt" & ctx %in% names(mrt_fun),
    mrt_fun[ctx], simple_families$fun[fam_idx]
  )
  p_basis <- ifelse(
    fam_vec == "thalf.eff",
    sub("^AUC", "MRT", sub("^AUCinf,", "MRT,", auc_lbl)),
    ifelse(
      fam_vec == "vss" & ctx %in% c("md", "ivmd"),
      sub("^AUCinf,", "Clast,", auc_lbl), auc_lbl
    )
  )
  desc_vec <- sprintf(
    "%s (%s%s)",
    ifelse(fam_vec == "thalf.eff", "Effective HL", lbl),
    ifelse(ctx %in% names(desc_ctx), desc_ctx[ctx], ""),
    auc_lbl
  )
  pretty_vec <- sprintf(
    "%s (%sbased on %s)",
    lbl, ifelse(ctx %in% names(pretty_ctx), pretty_ctx[ctx], ""), p_basis
  )

  deps_col <- vector("list", n)
  fm_col <- vector("list", n)
  fm_sp_col <- vector("list", n)
  route_col <- vector("list", n)
  sel_col <- vector("list", n)
  hist_col <- vector("list", n)
  cd_col <- vector("list", n)
  test_col <- vector("list", n)
  form_col <- vector("list", n)

  for (i in seq_len(n)) {
    fam <- fam_vec[[i]]
    v <- var_vec[[i]]
    nm <- name_vec[[i]]
    ci <- ctx[[i]]
    inp <- simple_param_inputs(fam, v, bolus = FALSE)
    deps_col[[i]] <- inp$depends
    fm_col[[i]] <- if (is_sp[[i]]) list() else inp$formalsmap
    fm_sp_col[[i]] <- if (is_sp[[i]]) inp$formalsmap else list()
    route_col[[i]] <- if (
      fam %in% c("mrt", "vss") && v %in% simple_iv_route_variants
    ) {
      list(iv_bolus = simple_param_inputs(fam, v, bolus = TRUE))
    } else {
      list()
    }

    s <- simple_tex_sub(v)
    form_col[[i]] <- switch(
      fam,
      thalf.eff = sprintf(
        "$t_{1/2,\\text{eff},%s} = \\ln(2) \\cdot MRT_{%s}$", s, s
      ),
      kel = sprintf("$k_{el,%s} = \\frac{1}{MRT_{%s}}$", s, s),
      cl = sprintf(
        "$CL_{%s} = \\frac{%s}{AUC_{%s}}$",
        s, if (grepl("^iv", v)) "Dose_{\\text{iv}}" else "Dose", s
      ),
      f = sprintf(
        "$F_{%s} = \\frac{AUC_{%s,2} / Dose_2}{AUC_{%s,1} / Dose_1}$",
        s, s, s
      ),
      mrt = if (ci %in% c("md", "ivmd")) {
        ts <- simple_tex_sub(paste0("int.", base[[i]]))
        is <- simple_tex_sub(base[[i]])
        mit <- if (identical(ci, "ivmd")) " - \\text{MIT}" else ""
        sprintf(
          paste0(
            "$MRT_{%s} = \\frac{AUMC_{%s}}{AUC_{%s}} + ",
            "\\tau \\cdot \\frac{AUC_{%s} - AUC_{%s}}{AUC_{%s}}%s$"
          ),
          s, ts, ts, is, ts, ts, mit
        )
      } else {
        as <- simple_tex_sub(
          if (v %in% simple_iv_route_variants) sub("^iv\\.", "", v) else v
        )
        mit <- if (ci %in% c("iv", "ivint")) " - \\text{MIT}" else ""
        sprintf(
          "$MRT_{%s} = \\frac{AUMC_{%s}}{AUC_{%s}}%s$", s, as, as, mit
        )
      },
      vz = sprintf("$V_{z,%s} = \\frac{CL_{%s}}{\\lambda_z}$", s, s),
      vss = sprintf(
        "$V_{ss,%s} = CL_{%s} \\cdot MRT_{%s}$",
        s, simple_tex_sub(sub("^cl\\.", "", inp$formalsmap$cl)), s
      ),
      cav = sprintf(
        "$C_{av,%s} = \\frac{AUC_{%s}}{t_{\\text{end}} - t_{\\text{start}}}$",
        s, s
      )
    )

    if (identical(fam, "f")) {
      sel_col[[i]] <- list(secondary = TRUE)
    } else if (
      (identical(fam, "cl") && ci %in% c("int", "ivint")) ||
        (identical(fam, "mrt") && ci %in% c("md", "ivmd"))
    ) {
      sel_col[[i]] <- list(dosing = "steady_state")
    }
    if (identical(nm, "cav.last")) {
      hist_col[[i]] <- "cav"
    } else if (
      (identical(fam, "f") && grepl("^(int\\.)?inf\\.(obs|pred)$", v)) ||
        grepl("^(iv|md|ivmd)?\\.?inf\\.(obs|pred)$", v)
    ) {
      hist_col[[i]] <- paste0(fam, ".", sub("inf\\.", "", v))
    }

    cell <- simple_cdisc_grid[v, fam]
    if (identical(cell, "*")) {
      pair <- strsplit(simple_cdisc_route_codes[[nm]], "/", fixed = TRUE)[[1]]
      cd_col[[i]] <- list(route = list(
        extravascular = pair[[1]], intravascular = pair[[2]]
      ))
      test_col[[i]] <- list(route = list(
        extravascular = simple_cdisc_texts[[pair[[1]]]],
        intravascular = simple_cdisc_texts[[pair[[2]]]]
      ))
    } else if (!identical(cell, "=")) {
      cd_col[[i]] <- cell
      if (cell %in% names(simple_cdisc_texts)) {
        test_col[[i]] <- simple_cdisc_texts[[cell]]
      }
    }
  }

  tibble::tibble(
    family = fam_vec,
    variant = var_vec,
    name = name_vec,
    FUN = ifelse(is_sp, NA_character_, base_fun),
    FUN_sparse = ifelse(is_sp, base_fun, NA_character_),
    unit_type = simple_families$unit_type[fam_idx],
    pretty_name = pretty_vec,
    desc = desc_vec,
    depends = deps_col,
    formalsmap = fm_col,
    formalsmap_sparse = fm_sp_col,
    by_route = route_col,
    selection = sel_col,
    tier = ifelse(
      fam_vec == "cl" &
        var_vec %in% c("inf.obs", "int.inf.obs", "iv.inf.obs", "ivint.inf.obs"),
      "common", "uncommon"
    ),
    historical_names = hist_col,
    pptestcd_cdisc = cd_col,
    pptest_cdisc = test_col,
    formula = form_col,
    summary_group = rep("geomean_geocv", n)
  )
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
  arg_cols <- setdiff(names(rows), c("family", "variant", "summary_group"))
  for (i in seq_len(nrow(rows))) {
    do.call(
      add.interval.col,
      c(list(values = c(FALSE, TRUE)), lapply(rows[i, arg_cols], "[[", 1L))
    )
  }
  invisible(rows$name)
}

# Register PKNCA.set.summary() instructions for every parameter in
# simple_param_registry, grouped by summary_group.
register_simple_summaries <- function(registry = simple_param_registry) {
  for (grp in unique(registry$summary_group)) {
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
