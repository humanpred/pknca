# Table-driven registrations for AUC/AUMC parameters (and sparse _se/_df
# companions) in R/auc.R, R/aucint.R, and R/auciv.R.

# Helpers shared with R/pk.calc.simple-registry.R and R/interval-table.R.
# They live here because R/auc-registry.R collates before both files:
# - simple_auc_variants: canonical AUC/AUMC variant names plus "sparse.last".
# - simple_auc_param(): map a variant and prefix ("auc"/"aumc") to a name.
# - simple_tex_sub(): format a variant name as a LaTeX subscript.
# - registry_subst(): substitute placeholder tags in a template vector.
# - register_registry_rows(): pass each row of a registry tibble to
#   add.interval.col().

simple_auc_variants <- c(
  "last", "all", "inf.obs", "inf.pred",
  "int.last", "int.all", "int.inf.obs", "int.inf.pred",
  "iv.last", "iv.all", "iv.inf.obs", "iv.inf.pred",
  "ivint.last", "ivint.all", "ivint.inf.obs", "ivint.inf.pred",
  "sparse.last"
)

simple_auc_param <- function(variant, prefix = "auc") {
  if (!checkmate::test_string(variant) || !(variant %in% simple_auc_variants)) {
    rlang::abort(
      sprintf(
        "Unknown simple-parameter variant: '%s'", paste(variant, collapse = ",")
      ),
      class = "pknca_error_simple_registry_variant"
    )
  }
  if (variant == "sparse.last") return(paste0("sparse_", prefix, "last"))
  paste0(prefix, sub("^iv\\.", "iv", variant))
}

simple_tex_sub <- function(variant) {
  x <- sub("^iv(int|md)\\.", "iv.\\1.", variant)
  x <- paste0("\\text{", gsub(".", "},\\text{", x, fixed = TRUE), "}")
  gsub("\\text{inf}", "\\infty", x, fixed = TRUE)
}

registry_subst <- function(tpl, subs) {
  for (tag in names(subs)) {
    tpl <- mapply(gsub, tag, subs[[tag]], tpl, fixed = TRUE, USE.NAMES = FALSE)
  }
  tpl
}

register_registry_rows <- function(rows, meta_cols) {
  arg_cols <- setdiff(names(rows), meta_cols)
  for (i in seq_len(nrow(rows))) {
    do.call(add.interval.col, c(
      list(values = c(FALSE, TRUE)), lapply(rows[i, arg_cols], "[[", 1L)
    ))
  }
  invisible(rows$name)
}

# Canonical 16-variant order and CDISC PPTESTCD codes ("-" = no sparse _se/_df).
auc_parameter_grid <- utils::read.table(
  header = TRUE, row.names = 1, check.names = FALSE, stringsAsFactors = FALSE,
  text = "
variant        auc      auc_se   auc_df   aumc     aumc_se  aumc_df
last           AUCLST   SPARSEAS SPARSEAD AUMCLST  AUMCLSES AUMCLSED
all            AUCALL   AUCALLSE AUCALLDF AUMCALL  AUMCALSE AUMCALDF
inf.obs        AUCIFO   AUCIFOSE AUCIFODF AUMCIFO  AUMIFOSE AUMIFODF
inf.pred       AUCIFP   -        -        AUMCIFP  -        -
int.last       AUCINT   -        -        AUMCINTL -        -
int.all        AUCINTA  -        -        AUMCINTA -        -
int.inf.obs    AUCINT   -        -        AUMCINTS -        -
int.inf.pred   AUCINTIP -        -        AUMCINTP -        -
iv.last        AUCLST   AUCIVLSE AUCIVLDF AUMCLST  AUMIVLSE AUMIVLDF
iv.all         AUCALL   AUCIVASE AUCIVADF AUMCIVA  AUMIVASE AUMIVADF
iv.inf.obs     AUCIFO   AUCIVISE AUCIVIDF AUMCIFO  AUMIVISE AUMIVIDF
iv.inf.pred    AUCIFP   -        -        AUMCIFP  -        -
ivint.last     AUCINT   -        -        AUMCIVIL -        -
ivint.all      AUCINT   -        -        AUMCIVIA -        -
ivint.inf.obs  AUCINT   -        -        AUMIVIIO -        -
ivint.inf.pred AUCINT   -        -        AUMIVIIP -        -
"
)

# Published CDISC PPTEST texts keyed by PPTESTCD (aumclast overrides sparse).
auc_cdisc_texts <- c(
  AUCLST = "AUC to Last Nonzero Conc", AUCALL = "AUC All",
  AUCIFO = "AUC Infinity Obs", AUCIFP = "AUC Infinity Pred",
  AUCINT = "AUC from T1 to T2", AUMCLST = "AUMC to Last Nonzero Conc",
  AUMCALL = "AUMC All", AUMCIFO = "AUMC Infinity Obs",
  AUMCIFP = "AUMC Infinity Pred"
)

auc_int_formalsmap <- list(
  conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
  route = "route.group", duration.dose = "duration.dose.group"
)
auc_iv_formalsmap <- c(auc_int_formalsmap, list(
  conc.measured = "conc.group.measured", time.measured = "time.group.measured"
))
auc_iv_sparse_formalsmap <- auc_iv_formalsmap[-(1:2)]

# Dosing contexts: calculation function template and base formalsmap entries.
auc_contexts <- tibble::tribble(
  ~context, ~fun, ~base_fm, ~sparse_fm,
  "", "pk.calc.<kind>.<basis>", list(), list(),
  "int", "pk.calc.<kind>int.<basis>", auc_int_formalsmap, list(),
  "iv", "pk.calc.<kind>iv", auc_iv_formalsmap, auc_iv_sparse_formalsmap,
  "ivint", "pk.calc.<kind>iv.int", auc_iv_formalsmap, list()
)

# Text and formula templates for all four main contexts plus _se and _df rows.
auc_templates <- tibble::tribble(
  ~key, ~pretty, ~desc, ~pptest, ~formula, ~formula_note,
  "", "<KIND><b_lbl>", "<p_desc>", "",
    "$<KIND>_{<v>} = \\sum_{k} <KIND>_k(C_k, C_{k+1}, t_k, t_{k+1})$",
    "Trapezoidal rule (linear-up/log-down by default)",
  "int", "<KIND>int (based on <KIND><b_lbl> extrapolation)",
    "<KIND> from T1 to T2 (<extrap> extrap)",
    "<KIND>int (<KIND><b_lbl> extrapolation)",
    "$<KIND>_{<v>} = \\sum_{k} <KIND>_k(C_k, C_{k+1}, t_k, t_{k+1})$",
    "Trapezoidal rule with interpolation at interval boundaries",
  "iv", "<KIND><b_lbl> (IV dosing)", "<KIND><b_lbl>, IV back-extrap C0",
    "<KIND><b_lbl> (IV dosing)",
    paste0(
      "$<KIND>_{<v>} = <KIND>_{<plain>} + ",
      "<KIND>_{\\text{last}}(C_0) - <KIND>_{\\text{last}}(C(0))$"
    ),
    NA_character_,
  "ivint", "<KIND>int,<b_lbl> (IV dosing)",
    "<KIND>int,<b_lbl>, IV back-extrap C0", "<KIND>int,<b_lbl> (IV dosing)",
    paste0(
      "$<KIND>_{<v>} = <KIND>_{<plain>} + ",
      "<KIND>_{<plain>}(C_0) - <KIND>_{<plain>}(C_{\\text{start}})$"
    ),
    NA_character_,
  "se", "<KIND><b_lbl><iv_pretty> standard error",
    "SE of <KIND><b_lbl><iv_tag> (sparse PK only)",
    "Sparse <KIND><b_cd><iv_tag> standard error",
    paste0(
      "$SE(<KIND>_{<v>}) = \\sqrt{\\sum_{i,j} g_i g_j ",
      "\\hat{\\sigma}<sig>_{ij} r_{ij} / (r_i r_j)}$"
    ),
    paste0(
      "Weighted covariance across subjects ",
      "(Nedelman and Jia 1998, Holder 2001)<se_inf>"
    ),
  "df", "<KIND><b_lbl><iv_pretty> degrees of freedom",
    "DF for <KIND><b_lbl><iv_tag> (sparse PK only)",
    "Sparse <KIND><b_cd><iv_tag> degrees of freedom",
    paste0(
      "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}",
      "{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
    ),
    paste0(
      "Satterthwaite approximation for any sampling design ",
      "(Nedelman and Jia 1998, eq. 6)"
    )
)

auc_plain_desc <- c(
  last = "<KIND> start to last conc above LOQ",
  all = "<KIND>last plus triangle, 0 at BLQ",
  inf.obs = "<KIND> start to inf, obs Clast extrap",
  inf.pred = "<KIND> start to inf, pred Clast extrap"
)

auc_inf_formulas <- c(
  auc = paste0(
    "$AUC_{<v>} = AUC_{0-\\text{last}} + ",
    "\\frac{C_{\\text{last,<obs>}}}{\\lambda_z}$"
  ),
  aumc = paste0(
    "$AUMC_{<v>} = AUMC_{0-\\text{last}} + \\frac{C_{\\text{last,<obs>}} ",
    "T_{\\text{last}}}{\\lambda_z} + ",
    "\\frac{C_{\\text{last,<obs>}}}{\\lambda_z^2}$"
  )
)

auc_se_inf_note <- paste0(
  ". Extrapolation follows Yuan (1993) with optional delta-method ",
  "lambda.z uncertainty (sparse_lambda_z_se)."
)

# Build one row per parameter in final order (AUC then AUMC, with _se and _df
# right after their parent).
auc_build_rows <- function() {
  roles <- c("main", "se", "df")
  variants <- rownames(auc_parameter_grid)
  n_var <- length(variants)
  codes <- c(
    t(as.matrix(auc_parameter_grid[, c("auc", "auc_se", "auc_df")])),
    t(as.matrix(auc_parameter_grid[, c("aumc", "aumc_se", "aumc_df")]))
  )
  keep <- codes != "-"
  kind <- rep(c("auc", "aumc"), each = 3L * n_var)[keep]
  variant <- rep(rep(variants, each = 3L), 2L)[keep]
  role <- rep(roles, 2L * n_var)[keep]
  ctx_re <- "^(ivint|iv|int)\\."
  parent <- mapply(simple_auc_param, variant, kind, USE.NAMES = FALSE)
  suffix <- c(main = "", se = "_se", df = "_df")[role]
  tibble::tibble(
    kind = kind,
    variant = variant,
    context = ifelse(grepl(ctx_re, variant), sub("\\..*$", "", variant), ""),
    basis = sub(ctx_re, "", variant),
    role = role,
    name = paste0(parent, unname(suffix)),
    code = codes[keep],
    parent = parent
  )
}

auc_row_templates <- function(reg) {
  key <- ifelse(reg$role == "main", reg$context, reg$role)
  auc_templates[match(key, auc_templates$key), ]
}

auc_subst_map <- function(reg) {
  KIND <- toupper(reg$kind)
  b_lbl <- sub(".", ",", reg$basis, fixed = TRUE)
  plain_var <- ifelse(
    reg$context == "ivint", paste0("int.", reg$basis), reg$basis
  )
  list(
    "<p_desc>" = unname(auc_plain_desc[reg$basis]),
    "<extrap>" = ifelse(reg$basis == "last", "zero", paste0(KIND, b_lbl)),
    "<kind>" = reg$kind, "<KIND>" = KIND, "<basis>" = reg$basis,
    "<b_lbl>" = b_lbl, "<b_cd>" = sub(".", " ", reg$basis, fixed = TRUE),
    "<iv_pretty>" = ifelse(reg$context == "iv", " (IV dosing)", ""),
    "<iv_tag>" = ifelse(reg$context == "iv", " IV", ""),
    "<v>" = simple_tex_sub(reg$variant), "<plain>" = simple_tex_sub(plain_var),
    "<obs>" = sub("^inf\\.", "", reg$basis),
    "<sig>" = ifelse(reg$kind == "aumc", "^{m}", ""),
    "<se_inf>" = ifelse(reg$basis == "inf.obs", auc_se_inf_note, "")
  )
}

auc_add_functions_and_units <- function(reg) {
  is_main <- reg$role == "main"
  ctx <- auc_contexts[match(reg$context, auc_contexts$context), ]
  fun <- registry_subst(
    ctx$fun, list("<kind>" = reg$kind, "<basis>" = reg$basis)
  )
  has_sparse <- is_main & paste0(reg$name, "_se") %in% reg$name
  reg$FUN <- ifelse(is_main, fun, NA_character_)
  reg$FUN_sparse <- ifelse(
    has_sparse, paste0("pk.calc.", reg$name, "_sparse"), NA_character_
  )
  reg$unit_type <- ifelse(reg$role == "df", "count", reg$kind)
  reg
}

auc_add_labels <- function(reg) {
  tpl <- auc_row_templates(reg)
  subs <- auc_subst_map(reg)
  reg$pretty_name <- registry_subst(tpl$pretty, subs)
  reg$desc <- registry_subst(tpl$desc, subs)
  reg
}

auc_row_inputs <- function(kind, context, basis, role, parent, has_sparse) {
  if (role != "main") {
    return(list(fm = list(), fm_sparse = list(), deps = parent))
  }
  ctx_idx <- match(context, auc_contexts$context)
  base_fm <- auc_contexts$base_fm[[ctx_idx]]
  sparse_fm <- if (has_sparse) auc_contexts$sparse_fm[[ctx_idx]] else list()
  clast <- switch(basis, inf.obs = "clast.obs", inf.pred = "clast.pred", NULL)
  auc_type <- switch(basis, last = "AUClast", all = "AUCall", "AUCinf")
  inf_deps <- if (!is.null(clast)) c("lambda.z", clast)
  switch(
    if (nzchar(context)) context else "plain",
    plain = list(fm = base_fm, fm_sparse = sparse_fm, deps = inf_deps),
    int = list(fm = base_fm, fm_sparse = sparse_fm, deps = inf_deps),
    iv = list(
      fm = c(
        stats::setNames(list(NULL), kind), base_fm,
        list(c0 = NULL, auc.type = I(auc_type), clast = clast)
      ),
      fm_sparse = sparse_fm,
      deps = c(simple_auc_param(basis, kind), "lambda.z", clast)
    ),
    ivint = list(
      fm = c(
        base_fm,
        if (basis != "last") list(auc.type = I(auc_type)),
        list(lambda.z = "lambda.z"),
        if (!is.null(clast)) list(clast = clast)
      ),
      fm_sparse = sparse_fm,
      deps = c(
        simple_auc_param(paste0("int.", basis), kind),
        if (is.null(clast)) "lambda.z"
      )
    )
  )
}

auc_add_inputs <- function(reg) {
  has_sparse <- !is.na(reg$FUN_sparse)
  inputs <- unname(Map(
    auc_row_inputs,
    reg$kind, reg$context, reg$basis, reg$role, reg$parent, has_sparse
  ))
  reg$formalsmap <- lapply(inputs, "[[", "fm")
  reg$formalsmap_sparse <- lapply(inputs, "[[", "fm_sparse")
  reg$depends <- lapply(inputs, "[[", "deps")
  reg
}

auc_add_selection_and_cdisc <- function(reg) {
  is_main <- reg$role == "main"
  empty <- vector("list", nrow(reg))
  reg$selection <- empty
  reg$selection[is_main & reg$context %in% c("iv", "ivint")] <-
    list(list(route = "iv_bolus"))
  is_common <- is_main & reg$kind == "auc" &
    (reg$basis == "inf.obs" |
      (reg$basis == "last" & reg$context %in% c("", "iv")))
  reg$tier <- ifelse(is_common, "common", "uncommon")
  reg$historical_names <- empty
  is_int <- is_main & reg$context == "int"
  reg$historical_names[is_int] <- as.list(paste0(reg$name[is_int], ".dose"))
  reg$pptestcd_cdisc <- as.list(reg$code)
  tpl <- auc_row_templates(reg)
  subs <- auc_subst_map(reg)
  is_pub <- reg$code %in% names(auc_cdisc_texts)
  pptest <- as.list(ifelse(
    is_pub, unname(auc_cdisc_texts[reg$code]), registry_subst(tpl$pptest, subs)
  ))
  pptest[reg$name == "aumclast"] <- list(list(
    dense = auc_cdisc_texts[["AUMCLST"]], sparse = "Sparse AUMClast"
  ))
  reg$pptest_cdisc <- pptest
  reg
}

auc_add_formulas <- function(reg) {
  tpl <- auc_row_templates(reg)
  subs <- auc_subst_map(reg)
  is_plain_inf <-
    reg$role == "main" & reg$context == "" & startsWith(reg$basis, "inf.")
  f_tpl <- ifelse(is_plain_inf, auc_inf_formulas[reg$kind], tpl$formula)
  reg$formula <- registry_subst(f_tpl, subs)
  note_tpl <- ifelse(is_plain_inf, NA_character_, tpl$formula_note)
  note_txt <- registry_subst(note_tpl, subs)
  note_list <- vector("list", nrow(reg))
  note_list[!is.na(note_txt)] <- as.list(note_txt[!is.na(note_txt)])
  reg$formula_note <- note_list
  reg
}

build_auc_param_registry <- function() {
  reg <- auc_build_rows()
  reg <- auc_add_functions_and_units(reg)
  reg <- auc_add_labels(reg)
  reg <- auc_add_inputs(reg)
  reg <- auc_add_selection_and_cdisc(reg)
  reg <- auc_add_formulas(reg)
  reg[setdiff(names(reg), c("kind", "basis", "code", "parent"))]
}

auc_param_registry <- build_auc_param_registry()

register_auc_context <- function(contexts, registry = auc_param_registry) {
  checkmate::assert_character(
    contexts, min.len = 1L, min.chars = 0L, any.missing = FALSE
  )
  bad <- setdiff(contexts, auc_contexts$context)
  if (length(bad) > 0L) {
    rlang::abort(
      sprintf("Unknown AUC registry context: '%s'", paste(bad, collapse = ",")),
      class = "pknca_error_auc_registry_context"
    )
  }
  rows <- registry[registry$context %in% contexts, , drop = FALSE]
  register_registry_rows(rows, c("context", "variant", "role"))
}

register_auc_summaries <- function(contexts = auc_contexts$context,
                                   registry = auc_param_registry) {
  rows <- registry[registry$context %in% contexts, , drop = FALSE]
  main <- rows$name[rows$role == "main"]
  if (length(main) > 0L) {
    PKNCA.set.summary(
      name = main,
      description = "geometric mean and geometric coefficient of variation",
      point = business.geomean, spread = business.geocv
    )
  }
  se_rows <- rows[rows$role == "se", , drop = FALSE]
  for (i in seq_len(nrow(se_rows))) {
    PKNCA.set.summary(
      name = se_rows$name[[i]], description = "estimate and standard error",
      point = business.mean, spread = summary_spread_one_se,
      spread_for = se_rows$depends[[i]]
    )
  }
  dfs <- rows$name[rows$role == "df"]
  if (length(dfs) > 0L) {
    PKNCA.set.summary(
      name = dfs, description = "arithmetic mean and standard deviation",
      point = business.mean, spread = business.sd
    )
  }
  invisible(rows$name)
}
