# Table-driven registrations for AUC/AUMC parameters (and sparse _se/_df
# companions) in R/auc.R, R/aucint.R, and R/auciv.R, plus helpers shared with
# R/pk.calc.simple-registry.R (this file collates first).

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

# Context templates: <kind>, <KIND>, <basis>, <b_lbl>, <v>, <plain>, <extrap>.
auc_contexts <- tibble::tribble(
  ~context, ~fun, ~pretty, ~desc, ~pptest, ~formula, ~formula_note,
  "", "pk.calc.<kind>.<basis>", "<KIND><b_lbl>", "<p_desc>", "",
    "$<KIND>_{<v>} = \\sum_{k} <KIND>_k(C_k, C_{k+1}, t_k, t_{k+1})$",
    "Trapezoidal rule (linear-up/log-down by default)",
  "int", "pk.calc.<kind>int.<basis>",
    "<KIND>int (based on <KIND><b_lbl> extrapolation)",
    "<KIND> from T1 to T2 (<extrap> extrap)",
    "<KIND>int (<KIND><b_lbl> extrapolation)",
    "$<KIND>_{<v>} = \\sum_{k} <KIND>_k(C_k, C_{k+1}, t_k, t_{k+1})$",
    "Trapezoidal rule with interpolation at interval boundaries",
  "iv", "pk.calc.<kind>iv", "<KIND><b_lbl> (IV dosing)",
    "<KIND><b_lbl>, IV back-extrap C0", "<KIND><b_lbl> (IV dosing)",
    paste0("$<KIND>_{<v>} = <KIND>_{<plain>} + ",
      "<KIND>_{\\text{last}}(C_0) - <KIND>_{\\text{last}}(C(0))$"),
    NA_character_,
  "ivint", "pk.calc.<kind>iv.int", "<KIND>int,<b_lbl> (IV dosing)",
    "<KIND>int,<b_lbl>, IV back-extrap C0", "<KIND>int,<b_lbl> (IV dosing)",
    paste0("$<KIND>_{<v>} = <KIND>_{<plain>} + ",
      "<KIND>_{<plain>}(C_0) - <KIND>_{<plain>}(C_{\\text{start}})$"),
    NA_character_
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
auc_se_formula <- paste0(
  "$SE(<KIND>_{<v>}) = \\sqrt{\\sum_{i,j} g_i g_j ",
  "\\hat{\\sigma}<sig>_{ij} r_{ij} / (r_i r_j)}$"
)
auc_df_formula <- paste0(
  "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}",
  "{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
)
auc_df_note <- paste0(
  "Satterthwaite approximation for any sampling design ",
  "(Nedelman and Jia 1998, eq. 6)"
)
auc_int_formalsmap <- list(
  conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
  route = "route.group", duration.dose = "duration.dose.group"
)
auc_iv_formalsmap <- c(auc_int_formalsmap, list(
  conc.measured = "conc.group.measured", time.measured = "time.group.measured"
))

# Shared with R/pk.calc.simple-registry.R and R/interval-table.R.
simple_auc_variants <- c(rownames(auc_parameter_grid), "sparse.last")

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

auc_main_inputs <- function(kind, context, basis, has_sparse) {
  clast <- switch(basis, inf.obs = "clast.obs", inf.pred = "clast.pred", NULL)
  auc_type <- switch(basis, last = "AUClast", all = "AUCall", "AUCinf")
  if (context %in% c("", "int")) {
    return(list(
      fm = if (context == "int") auc_int_formalsmap else list(),
      fm_sparse = list(), deps = if (!is.null(clast)) c("lambda.z", clast)
    ))
  }
  plain <- simple_auc_param(
    if (context == "ivint") paste0("int.", basis) else basis, kind
  )
  if (context == "iv") {
    fm <- c(
      stats::setNames(list(NULL), kind), auc_iv_formalsmap,
      list(c0 = NULL, auc.type = I(auc_type), clast = clast)
    )
    fm_sp <- if (has_sparse) auc_iv_formalsmap[-(1:2)] else list()
    return(list(fm = fm, fm_sparse = fm_sp, deps = c(plain, "lambda.z", clast)))
  }
  fm_tail <- switch(basis,
    last = list(lambda.z = "lambda.z"),
    all = list(auc.type = I("AUCall"), lambda.z = "lambda.z"),
    list(auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = clast)
  )
  list(
    fm = c(auc_iv_formalsmap, fm_tail), fm_sparse = list(),
    deps = if (is.null(clast)) c(plain, "lambda.z") else plain
  )
}

build_auc_param_registry <- function() {
  variants <- rownames(auc_parameter_grid)
  ctx_re <- "^(ivint|iv|int)\\."
  kind <- rep(c("auc", "aumc"), each = length(variants))
  KIND <- toupper(kind)
  variant <- rep(variants, 2L)
  context <- ifelse(grepl(ctx_re, variant), sub("\\..*$", "", variant), "")
  basis <- sub(ctx_re, "", variant)
  b_lbl <- sub(".", ",", basis, fixed = TRUE)
  name <- mapply(simple_auc_param, variant, kind, USE.NAMES = FALSE)
  ctx <- auc_contexts[match(context, auc_contexts$context), ]
  code <- c(auc_parameter_grid$auc, auc_parameter_grid$aumc)
  se_cd <- c(auc_parameter_grid$auc_se, auc_parameter_grid$aumc_se)
  df_cd <- c(auc_parameter_grid$auc_df, auc_parameter_grid$aumc_df)
  has_sp <- se_cd != "-"
  is_plain_inf <- context == "" & startsWith(basis, "inf.")
  plain_desc <- c(
    last = "<KIND> start to last conc above LOQ",
    all = "<KIND>last plus triangle, 0 at BLQ",
    inf.obs = "<KIND> start to inf, obs Clast extrap",
    inf.pred = "<KIND> start to inf, pred Clast extrap"
  )
  subs <- list(
    "<p_desc>" = unname(plain_desc[basis]),
    "<extrap>" = ifelse(basis == "last", "zero", paste0(KIND, b_lbl)),
    "<kind>" = kind, "<KIND>" = KIND, "<basis>" = basis, "<b_lbl>" = b_lbl,
    "<v>" = simple_tex_sub(variant),
    "<plain>" = simple_tex_sub(
      ifelse(context == "ivint", paste0("int.", basis), basis)
    ),
    "<obs>" = sub("^inf\\.", "", basis)
  )
  f_note <- ifelse(is_plain_inf, NA_character_, ctx$formula_note)
  note_list <- vector("list", length(name))
  note_list[!is.na(f_note)] <- as.list(f_note[!is.na(f_note)])
  inputs <- unname(Map(auc_main_inputs, kind, context, basis, has_sp))
  pptest <- as.list(ifelse(
    code %in% names(auc_cdisc_texts),
    unname(auc_cdisc_texts[code]), registry_subst(ctx$pptest, subs)
  ))
  pptest[name == "aumclast"] <- list(list(
    dense = auc_cdisc_texts[["AUMCLST"]], sparse = "Sparse AUMClast"
  ))
  sel <- vector("list", length(name))
  sel[context %in% c("iv", "ivint")] <- list(list(route = "iv_bolus"))
  hist <- vector("list", length(name))
  hist[context == "int"] <- as.list(paste0(name[context == "int"], ".dose"))
  is_common <- kind == "auc" &
    (basis == "inf.obs" | (basis == "last" & context %in% c("", "iv")))
  fun_sp <- ifelse(has_sp, paste0("pk.calc.", name, "_sparse"), NA_character_)
  main <- tibble::tibble(
    context = context, variant = variant, role = "main", name = name,
    FUN = registry_subst(ctx$fun, subs), FUN_sparse = fun_sp, unit_type = kind,
    pretty_name = registry_subst(ctx$pretty, subs),
    desc = registry_subst(ctx$desc, subs),
    formalsmap = lapply(inputs, "[[", "fm"),
    formalsmap_sparse = lapply(inputs, "[[", "fm_sparse"),
    depends = lapply(inputs, "[[", "deps"), selection = sel,
    tier = ifelse(is_common, "common", "uncommon"), historical_names = hist,
    pptestcd_cdisc = as.list(code), pptest_cdisc = pptest,
    formula = registry_subst(
      ifelse(is_plain_inf, auc_inf_formulas[kind], ctx$formula), subs
    ),
    formula_note = note_list
  )
  # Sparse _se and _df companions, interleaved right after their parent.
  sp_idx <- which(has_sp)
  n_sp <- length(sp_idx)
  sp_name <- name[sp_idx]
  sp_var <- variant[sp_idx]
  sp_k <- kind[sp_idx]
  sp_c <- context[sp_idx]
  sp_b <- basis[sp_idx]
  sp_lbl <- paste0(KIND[sp_idx], b_lbl[sp_idx])
  iv <- ifelse(sp_c == "iv", " IV", "")
  cd_lbl <- gsub(",", " ", sp_lbl, fixed = TRUE)
  se_note <- paste0(
    ifelse(sp_k == "auc", "Weighted covariance across subjects",
      "Weighted covariance of the moment curve across subjects"),
    " (Nedelman and Jia 1998, Holder 2001); weights g are the trapezoidal ",
    "weights", ifelse(sp_b == "all", " to the time after tlast", ""),
    ifelse(sp_c != "iv", "", ifelse(
      sp_k == "auc",
      " plus the delta-method gradient of the back-extrapolated C0",
      " (C0 does not change the AUMC with the linear trapezoidal rule)"
    )),
    ifelse(sp_b == "inf.obs", paste0(
      ", plus the extrapolation weight at tlast (Yuan 1993) and the ",
      "delta-method gradient for lambda.z when the sparse_lambda_z_se ",
      "option is \"delta\""
    ), "")
  )
  empty_fm <- rep(list(list()), n_sp)
  empty_null <- vector("list", n_sp)
  se <- tibble::tibble(
    context = sp_c, variant = sp_var, role = "se",
    name = paste0(sp_name, "_se"), FUN = NA_character_,
    FUN_sparse = NA_character_, unit_type = sp_k,
    pretty_name = paste0(main$pretty_name[sp_idx], " standard error"),
    desc = paste0("SE of ", sp_lbl, iv, " (sparse PK only)"),
    formalsmap = empty_fm, formalsmap_sparse = empty_fm,
    depends = as.list(sp_name), selection = empty_null, tier = "uncommon",
    historical_names = empty_null, pptestcd_cdisc = as.list(se_cd[sp_idx]),
    pptest_cdisc = as.list(paste0("Sparse ", cd_lbl, iv, " standard error")),
    formula = registry_subst(auc_se_formula, list(
      "<KIND>" = KIND[sp_idx], "<v>" = simple_tex_sub(sp_var),
      "<sig>" = ifelse(sp_k == "aumc", "^{m}", "")
    )),
    formula_note = as.list(se_note)
  )
  df <- se
  df$role <- "df"
  df$name <- paste0(sp_name, "_df")
  df$unit_type <- "count"
  df$pretty_name <- paste0(main$pretty_name[sp_idx], " degrees of freedom")
  df$desc <- paste0("DF for ", sp_lbl, iv, " (sparse PK only)")
  df$pptestcd_cdisc <- as.list(df_cd[sp_idx])
  df$pptest_cdisc <- as.list(
    paste0("Sparse ", cd_lbl, iv, " degrees of freedom")
  )
  df$formula <- auc_df_formula
  df$formula_note <- rep(list(auc_df_note), n_sp)
  all_rows <- rbind(main, se, df)
  all_rows[order(c(seq_len(nrow(main)), sp_idx + 0.1, sp_idx + 0.2)), ]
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
