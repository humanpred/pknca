# Bioequivalence assessment ---------------------------------------------------
#
# A single calculation path turns NCA results into a regulatory pass/fail table
# for every major framework: average bioequivalence (ABE), EMA average
# bioequivalence with expanding limits (ABEL), Health Canada (HC), the Gulf
# Cooperation Council (GCC), and the FDA reference-scaled average bioequivalence
# (RSABE) family (RSABE, narrow therapeutic index drugs (NTID), and highly
# variable NTID (HVNTID)).
#
# The public verbs be_assess()/be_compare() call the coordinator be_fit_models(),
# which runs: be_dataset -> be_fit_model_single -> be_extract_param -> be_table.
#
# Every regulatory constant and formula is internalized here with a citation to
# the source guidance; PKNCA does not depend on PowerTOST or replicateBE.  The
# constants were cross-checked against those packages during development.

#' Regulatory framework constants for bioequivalence assessment
#'
#' `be_regulator()` returns the scaling type, switching and capping rules, and
#' regulatory constants that define a bioequivalence (BE) assessment framework.
#' It is the single source of truth for these values: [be_assess()] and the
#' internal decision functions pull every constant from here rather than
#' hard-coding it.
#'
#' @details
#' The supported frameworks, the acceptance limits each applies to each
#' endpoint, and their sources are:
#'
#' * **ABE** -- average bioequivalence; the 90% confidence interval of the
#'   geometric mean ratio within 80.00-125.00% for Cmax and AUC, with no
#'   reference scaling
#'   ([ICH M13A](https://database.ich.org/sites/default/files/ICH_M13A_Step4_Final_Guideline_2024_0723.pdf),
#'   section 2.2.4).
#' * **EMA** -- average bioequivalence with expanding limits (ABEL) for
#'   **Cmax** and the parameters judged like it (see below); AUC and the
#'   parameters judged like it keep the 90% confidence interval within
#'   80.00-125.00% whatever their variability
#'   ([EMA Guideline on the Investigation of Bioequivalence, Rev. 1](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-investigation-bioequivalence-rev1_en.pdf),
#'   sections 4.1.8 and 4.1.10).  Cmax limits widen when the within-reference
#'   coefficient of variation (`CVwR`) exceeds 30% (`cvswitch = 0.30`), as
#'   `exp(+/- k * swR)` with the regulatory constant `k = 0.760`, capped at
#'   `CVwR = 50%` (limits 69.84-143.19%), and the geometric mean ratio must lie
#'   within 80.00-125.00%.  The constant is `log(1.25) / sqrt(log(1 + 0.30^2))`
#'   rounded to three decimals.  Following section 4.1.8, the default
#'   `model_type` for `"EMA"` is `"anova"` (fixed-effects ANOVA; an explicit
#'   `model_type` overrides it), and the pass/fail decision compares the
#'   confidence limits, the 80.00-125.00% point-estimate constraint, and the
#'   conventional or widened acceptance limits after rounding to two decimal
#'   places (half away from zero, so 79.995% rounds to 80.00% and passes,
#'   79.994% fails, 125.004% passes, and 125.005% fails); reported values keep
#'   their full precision.  For modified-release products the EMA also
#'   allows the same widening for Cmax,ss, Ctau,ss, and partial AUCs
#'   ([EMA Guideline on the Pharmacokinetic and Clinical Evaluation of Modified Release Dosage Forms](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-pharmacokinetic-and-clinical-evaluation-modified-release-dosage-forms_en.pdf),
#'   section 6.8.2.2).  Cmax,ss and Ctau,ss are judged like Cmax; PKNCA cannot
#'   tell a partial AUC from AUC(0-tau) by its name, so name it in the
#'   `widen_endpoints` argument of [be_assess()].
#' * **HC** -- Health Canada, following the
#'   [Notice to stakeholders - Implementation of ICH M13A](https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/announcements/notice-ich-m13a-bioequivalence-immediate-release-solid-oral-dosage-forms.html)
#'   (27 December 2025, for submissions filed after that date), which modifies
#'   [Comparative Bioavailability Standards: Formulations Used for Systemic Effects](https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/applications-submissions/guidance-documents/bioavailability-bioequivalence/comparative-bioavailability-standards-formulations-used-systemic-effects.html)
#'   (effective 2018).  Single-dose immediate- and modified-release products
#'   follow ICH M13A section 2.2.4 (90% confidence interval of Cmax and of AUC
#'   within 80.00-125.00%).  For highly variable drugs (section 2.1.1.8), ABEL
#'   applies to **Cmax and the applicable AUC** (and the parameters judged like
#'   them, except Cmin and Ctrough): the 90% confidence interval must lie
#'   within, inclusive, 80.0-125.0% when `swR <= 0.294` (`CVwR <= 30.0%`),
#'   `exp(+/- 0.76 * swR) * 100%` when `0.294 < swR <= 0.534` (clamped so
#'   limits never go beyond 66.7-150.0% and never narrow below 80.0-125.0%),
#'   and 66.7-150.0% when `swR > 0.534` (`CVwR > 57.4%`), with the ratio of
#'   geometric means within 80.0-125.0% inclusive.  At steady state (section
#'   2.1.1.1), the 90% confidence interval of AUCtau and of Cmax must lie
#'   within 80.00-125.00%, while the relative mean **Cmin** must be at least
#'   80.0%, with no confidence interval requirement and no upper limit
#'   (`limit_upper = Inf`); the notice names Cmin only, and `ctrough` (and
#'   their dose-normalized forms) is judged like Cmin by PKNCA's choice.
#'   Because PKNCA cannot tell that data are from steady state and widens Cmax
#'   and AUC by default for replicated data, give `widen_default = FALSE` in
#'   [be_assess()] for steady-state data.
#'   Submissions filed before 27 December 2025 followed the earlier 2018 rule
#'   (Cmax judged by its ratio of geometric means alone within 80.0-125.0%,
#'   and only AUC widened).  Critical dose drugs (section 2.1.1.6) are not
#'   superseded by the notice and are not offered by PKNCA.  Health Canada no
#'   longer uses urinary data.
#' * **GCC** -- Gulf Cooperation Council; ABEL for **Cmax** and the parameters
#'   judged like it, with `k = 0.760`, the 30% switch, the 69.84-143.19% cap,
#'   and the geometric mean ratio within 80.00-125.00%; AUC and the parameters
#'   judged like it keep 80.00-125.00%
#'   ([GCC Guidelines for Bioequivalence, version 3.2](https://sfda.gov.sa/sites/default/files/2024-05/GCC_Guidelines_Bioequivalence32.pdf),
#'   sections 3.1.8 and 3.1.10).  Unlike `"EMA"`, `"GCC"` uses the
#'   design-selected default `model_type` (`"lmer"` for crossovers and
#'   replicates) and compares limits without rounding.
#' * **FDA** -- reference-scaled average bioequivalence (RSABE) for both AUC
#'   and Cmax
#'   ([FDA Draft Guidance on Progesterone](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Progesterone_caps_19781_RC02-11.pdf)).
#'   The linearized (Howe/Hyslop) criterion uses
#'   `r_const = log(1.25) / 0.25 = 0.8926` (`theta = r_const^2`) and switches
#'   from unscaled ABE (90% confidence interval within 80.00-125.00%) when
#'   `swR >= 0.294` (`CVwR` of about 30%).
#' * **NTID** -- FDA narrow therapeutic index drugs, for both AUC and Cmax
#'   ([FDA Draft Guidance on Warfarin Sodium](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Warfarin_Sodium_tab_09218_RC12-12.pdf)):
#'   the scaled criterion with `r_const = -log(0.9) / 0.1 = 1.0536` (always
#'   applied), the 90% confidence interval within 80.00-125.00%, and the upper
#'   90% confidence bound of swT/swR at most 2.5 (a fully replicated design is
#'   required).
#' * **HVNTID** -- FDA highly variable narrow therapeutic index drugs, for both
#'   AUC and Cmax
#'   ([FDA Draft Guidance on Dabigatran Etexilate Mesylate](https://www.accessdata.fda.gov/drugsatfda_docs/psg/Dabigatran%20etexilate%20mesylate_oral%20capsule_NDA%20022512_RV05-17.pdf)):
#'   unscaled, with the 90% confidence interval within 80.00-125.00% and the
#'   upper 90% confidence bound of swT/swR at most 2.5.
#'
#' * **descriptive** -- no regulatory decision.  The geometric means, their
#'   ratio, and its confidence interval are estimated exactly as for ABE, but no
#'   acceptance limits are applied and no pass/fail is reported.  Use it for
#'   comparisons that are estimated rather than judged, such as food effect and
#'   drug-drug interaction studies.
#'
#' All decision frameworks additionally impose the point-estimate constraint
#' that the geometric mean ratio fall within 80.00-125.00% (except Health
#' Canada's one-sided `>= 80.0%` point-estimate rule for Cmin and Ctrough).
#'
#' The guidances name more parameters than Cmax and AUC and judge each like
#' one of them.  An endpoint is matched by its PKNCA parameter name or its
#' CDISC `PPTESTCD` code (see [pknca_cdisc_codes()]).  Judged like Cmax:
#'
#' * `cmax`: Cmax, and Cmax,ss at steady state (EMA section 4.1.8; Health Canada
#'   27 December 2025 notice);
#' * `cmin` and `ctrough`: Cmin,ss and Ctau,ss (widened like Cmax under EMA
#'   modified-release guideline section 6.8.2.2 and GCC; under Health Canada
#'   section 2.1.1.1, Cmin -- and Ctrough by PKNCA's choice -- is judged by its
#'   point estimate alone, at least 80.0% with no upper limit);
#' * `ermax`: Rmax, the maximal rate of urinary excretion, "analysed using the
#'   same acceptance interval as for Cmax" (EMA section 4.1.8; GCC section
#'   3.1.8);
#' * and their dose-normalized forms.
#'
#' Judged like AUC:
#'
#' * the AUCs: `auclast` (AUC(0-t)), `aucall`, `aucinf.obs` and `aucinf.pred`
#'   (AUC(0-inf)), `aucint.*` (for example AUC(0-tau) at steady state and
#'   AUC(0-72h); EMA section 4.1.8, Health Canada section 2.1.1.4), the
#'   IV-extrapolated `auciv*`, and `sparse_auclast`;
#' * `cav*`: the average concentration at steady state, AUC(0-tau)/tau;
#' * `ae`: Ae(0-t), the amount excreted in urine, "analysed using the same
#'   acceptance interval as stated above for AUC(0-t)" (EMA section 4.1.8; GCC
#'   section 3.1.8), and `fe`, Ae as a fraction of the dose;
#' * and their dose-normalized forms.
#'
#' Other endpoints, such as `tmax`, use the 90% confidence interval within
#' 80.00-125.00%.  An endpoint that is neither a PKNCA parameter nor a CDISC
#' code keeps 80.00-125.00% under the expanding-limits frameworks, with a
#' warning, unless it is named in `widen_endpoints`.
#'
#' @references
#' International Council for Harmonisation.  ICH M13A: Bioequivalence for
#' immediate-release solid oral dosage forms.  Step 4, 23 July 2024.
#' <https://database.ich.org/sites/default/files/ICH_M13A_Step4_Final_Guideline_2024_0723.pdf>
#'
#' European Medicines Agency.  Guideline on the investigation of
#' bioequivalence.  CPMP/EWP/QWP/1401/98 Rev. 1/Corr**, 2010.
#' <https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-investigation-bioequivalence-rev1_en.pdf>
#'
#' European Medicines Agency.  Guideline on the pharmacokinetic and clinical
#' evaluation of modified release dosage forms.  EMA/CHMP/EWP/280/96 Rev1,
#' 2014.
#' <https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-pharmacokinetic-and-clinical-evaluation-modified-release-dosage-forms_en.pdf>
#'
#' Health Canada.  Notice to stakeholders - Implementation of ICH M13A.
#' 27 December 2025 (modifies the 2018 Comparative bioavailability standards
#' below for submissions filed after that date).
#' <https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/announcements/notice-ich-m13a-bioequivalence-immediate-release-solid-oral-dosage-forms.html>
#'
#' Health Canada.  Comparative bioavailability standards: Formulations used for
#' systemic effects.  Revised 8 June 2018, effective 1 September 2018 (section
#' 2.1.1.8 incorporates the 2016 Notice: Policy on bioequivalence standards for
#' highly variable drug products).
#' <https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/applications-submissions/guidance-documents/bioavailability-bioequivalence/comparative-bioavailability-standards-formulations-used-systemic-effects.html>
#' (archived copy:
#' <https://web.archive.org/web/20261215074241/https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/applications-submissions/guidance-documents/bioavailability-bioequivalence/comparative-bioavailability-standards-formulations-used-systemic-effects.html>).
#'
#' Health Canada.  Notice: Policy on bioequivalence standards for highly
#' variable drug products.  18 April 2016 (superseded 1 September 2018 by
#' section 2.1.1.8 above; archived copy:
#' <https://web.archive.org/web/20211105155902/https://www.canada.ca/en/health-canada/services/drugs-health-products/drug-products/announcements/notice-policy-bioequivalence-standards-highly-variable-drug-products.html>).
#'
#' Gulf Cooperation Council.  The GCC guidelines for bioequivalence.  Version
#' 3.2, 2024.
#' <https://sfda.gov.sa/sites/default/files/2024-05/GCC_Guidelines_Bioequivalence32.pdf>
#'
#' US Food and Drug Administration.  Draft guidance on progesterone.  2011.
#' <https://www.accessdata.fda.gov/drugsatfda_docs/psg/Progesterone_caps_19781_RC02-11.pdf>
#'
#' US Food and Drug Administration.  Draft guidance on warfarin sodium.  2012.
#' <https://www.accessdata.fda.gov/drugsatfda_docs/psg/Warfarin_Sodium_tab_09218_RC12-12.pdf>
#'
#' US Food and Drug Administration.  Draft guidance on dabigatran etexilate
#' mesylate.  2012, revised 2017.
#' <https://www.accessdata.fda.gov/drugsatfda_docs/psg/Dabigatran%20etexilate%20mesylate_oral%20capsule_NDA%20022512_RV05-17.pdf>
#'
#' @param name The regulatory framework, one of `"ABE"`, `"EMA"`, `"HC"`,
#'   `"GCC"`, `"FDA"`, `"NTID"`, `"HVNTID"`, or `"descriptive"`.
#' @returns An object of class `be_regulator`: a list with elements `name`,
#'   `scaling` (one of `"none"`, `"abel"`, `"rsabe"`, `"ntid"`, `"hvntid"`),
#'   `cvswitch`, `r_const`, `cvcap`, `switch_swr`, `est_method` (`"anova"` or
#'   `"isc"`), `widen_like` (for the expanding-limits frameworks, whether the
#'   endpoints judged like `"cmax"` and/or like `"auc"` widen), `pe_only_like`
#'   (those judged by the point estimate alone, `"cmin"` for Health Canada
#'   `cmin*` and `ctrough*`), `reference` (the source guidance, or `NA`),
#'   `pe_constr`, `decision` (`FALSE` only for `"descriptive"`), `cap_swr`
#'   (`swR` above which limits are capped, for `"HC"`), `limit_cap` (named
#'   numeric `c(lower, upper)` percentage cap on widened limits, for `"HC"`),
#'   `sw_ratio_cap`, `switch_basis`, `default_model_type` (`"anova"` for
#'   `"EMA"`, `"isc"` for `"FDA"`, `"NTID"`, and `"HVNTID"`, and
#'   `NA_character_` when the design selects the default model), and
#'   `decision_digits` (`2L` for `"EMA"`, where confidence limits, point
#'   estimate, and acceptance limits are rounded to two decimal places, half
#'   away from zero, before the pass/fail comparison, and `NA_integer_` for all
#'   other frameworks).
#' @family Bioequivalence
#' @seealso [be_expand_limits()] for the ABEL acceptance limits and [be_assess()]
#'   for the full assessment.
#' @examples
#' be_regulator("EMA")
#' be_regulator("FDA")
#' be_regulator("descriptive")
#' @export
be_regulator <- function(name = c("ABE", "EMA", "HC", "GCC", "FDA", "NTID", "HVNTID", "descriptive")) {
  name <- match.arg(name)
  # Regulatory constants, each with its source (full citations and links are in
  # the documentation above).  These are intentionally internalized (not pulled
  # from PowerTOST) so PKNCA stands alone.  `widen_like` and `pe_only_like`
  # name the endpoints judged like Cmax ("cmax"), Cmin/Ctrough ("cmin"), or
  # AUC ("auc"); see .be_cmax_like_params(), .be_cmin_like_params(), and
  # .be_auc_like_params().
  reg <-
    switch(
      name,
      # ICH M13A section 2.2.4: the 90% CI within 80.00-125.00% for Cmax and AUC.
      ABE = list(
        scaling = "none", cvswitch = NA_real_, r_const = NA_real_,
        cvcap = NA_real_, switch_swr = NA_real_, est_method = "anova",
        widen_like = character(), pe_only_like = character(),
        reference = "ICH M13A (2024), section 2.2.4"
      ),
      # EMA Guideline on the Investigation of Bioequivalence (CPMP/EWP/QWP/1401/98
      # Rev. 1, 2010), sections 4.1.8 and 4.1.10: Cmax only, k = 0.760, scale
      # above CVwR 30%, cap at 50% (69.84-143.19%); AUC stays at 80.00-125.00%.
      EMA = list(
        scaling = "abel", cvswitch = 0.30, r_const = 0.76,
        cvcap = 0.50, switch_swr = NA_real_, est_method = "anova",
        widen_like = "cmax", pe_only_like = character(),
        reference = "EMA Guideline on the Investigation of Bioequivalence (CPMP/EWP/QWP/1401/98 Rev. 1), sections 4.1.8 and 4.1.10"
      ),
      # Health Canada Notice to stakeholders - Implementation of ICH M13A
      # (27 December 2025), modifying Comparative Bioavailability Standards
      # (2018): Cmax and AUC widen when swR > 0.294 with k = 0.76, capped at
      # 66.7-150.0% (swR > 0.534); Cmin (and Ctrough by PKNCA's choice) uses a
      # one-sided point-estimate rule (>= 80.0%, no upper limit).
      HC = list(
        scaling = "abel", cvswitch = NA_real_, r_const = 0.76,
        cvcap = NA_real_, switch_swr = 0.294, est_method = "anova",
        widen_like = c("cmax", "auc"), pe_only_like = "cmin",
        reference = paste(
          "Health Canada Notice to stakeholders - Implementation of ICH M13A",
          "(27 December 2025), modifying Comparative Bioavailability",
          "Standards: Formulations Used for Systemic Effects (2018),",
          "sections 2.1.1.1 and 2.1.1.8"
        )
      ),
      # GCC Guidelines for Bioequivalence version 3.2 (2024), sections 3.1.8 and
      # 3.1.10: the EMA rules (Cmax only, k = 0.760, cap at 69.84-143.19%).
      GCC = list(
        scaling = "abel", cvswitch = 0.30, r_const = 0.76,
        cvcap = 0.50, switch_swr = NA_real_, est_method = "anova",
        widen_like = "cmax", pe_only_like = character(),
        reference = "GCC Guidelines for Bioequivalence, version 3.2 (2024), sections 3.1.8 and 3.1.10"
      ),
      # FDA Draft Guidance on Progesterone (RSABE, AUC and Cmax):
      # r_const = log(1.25)/0.25, switch to scaling when swR >= 0.294
      # (regulatory sigma_w0 = 0.25).
      FDA = list(
        scaling = "rsabe", cvswitch = 0.30, r_const = log(1.25) / 0.25,
        cvcap = Inf, switch_swr = 0.294, est_method = "isc",
        widen_like = character(), pe_only_like = character(),
        reference = "FDA Draft Guidance on Progesterone (2011)"
      ),
      # FDA Draft Guidance on Warfarin Sodium (NTID, AUC and Cmax):
      # r_const = -log(0.9)/0.1, the scaled criterion always applies, plus a
      # swT/swR ratio constraint.
      NTID = list(
        scaling = "ntid", cvswitch = NA_real_, r_const = -log(0.9) / 0.1,
        cvcap = Inf, switch_swr = NA_real_, est_method = "isc",
        widen_like = character(), pe_only_like = character(),
        reference = "FDA Draft Guidance on Warfarin Sodium (2012)"
      ),
      # FDA Draft Guidance on Dabigatran Etexilate Mesylate (highly variable
      # NTID, AUC and Cmax): unscaled (conventional limits) plus the swT/swR
      # ratio constraint; reference scaling does not apply.
      HVNTID = list(
        scaling = "hvntid", cvswitch = NA_real_, r_const = NA_real_,
        cvcap = Inf, switch_swr = NA_real_, est_method = "isc",
        widen_like = character(), pe_only_like = character(),
        reference = "FDA Draft Guidance on Dabigatran Etexilate Mesylate (2012, revised 2017)"
      ),
      # No regulatory decision: the ABE estimates without limits or pass/fail.
      descriptive = list(
        scaling = "none", cvswitch = NA_real_, r_const = NA_real_,
        cvcap = NA_real_, switch_swr = NA_real_, est_method = "anova",
        widen_like = character(), pe_only_like = character(),
        reference = NA_character_
      )
    )
  decision <- name != "descriptive"
  structure(
    c(
      list(name = name),
      reg,
      list(
        pe_constr = decision,
        decision = decision,
        cap_swr = if (name == "HC") 0.534 else NA_real_,
        limit_cap =
          if (name == "HC") {
            c(lower = 66.7, upper = 150)
          } else {
            c(lower = NA_real_, upper = NA_real_)
          },
        # Upper-confidence-bound cap on the swT/swR ratio (narrow therapeutic
        # index frameworks only).
        sw_ratio_cap = if (name %in% c("NTID", "HVNTID")) 2.5 else NA_real_,
        switch_basis =
          if (!is.na(reg$switch_swr)) {
            "swr"
          } else {
            switch(
              reg$scaling,
              none = NA_character_,
              abel = "cvwr",
              rsabe = "swr",
              ntid = "always",
              hvntid = "always"
            )
          },
        default_model_type =
          if (identical(name, "EMA")) {
            "anova"
          } else if (identical(reg$est_method, "isc")) {
            "isc"
          } else {
            NA_character_
          },
        decision_digits = if (identical(name, "EMA")) 2L else NA_integer_
      )
    ),
    class = "be_regulator"
  )
}

#' @export
print.be_regulator <- function(x, ...) {
  cat(sprintf("Bioequivalence regulator: %s\n", x$name))
  cat(sprintf("  Scaling:            %s\n", x$scaling))
  if (!is.na(x$cvswitch)) {
    cat(sprintf("  CV switch:          %.4g%%\n", x$cvswitch * 100))
  }
  if (!is.na(x$switch_swr)) {
    cat(sprintf("  swR switch:         %.4g\n", x$switch_swr))
  }
  if (!is.na(x$r_const)) {
    cat(sprintf("  Regulatory const.:  %.7g\n", x$r_const))
  }
  if (!is.na(x$cvcap) && is.finite(x$cvcap)) {
    cat(sprintf("  CV cap:             %.5g%%\n", x$cvcap * 100))
  }
  if (!is.na(x$cap_swr)) {
    cat(sprintf("  swR cap:            %.4g\n", x$cap_swr))
  }
  if (length(x$limit_cap) == 2L && !any(is.na(x$limit_cap))) {
    cat(sprintf(
      "  Limit cap:          %.1f-%.1f%%\n",
      x$limit_cap[["lower"]], x$limit_cap[["upper"]]
    ))
  }
  if (length(x$widen_like) > 0) {
    cat(sprintf(
      "  Widened endpoints:  %s\n",
      paste(.be_like_label(x$widen_like), collapse = ", ")
    ))
  }
  if (length(x$pe_only_like) > 0) {
    cat(sprintf(
      "  Point estimate only: %s (>= 80.0%%, no upper limit)\n",
      paste(.be_like_label(x$pe_only_like), collapse = ", ")
    ))
  }
  pe_text <-
    if (!x$pe_constr) {
      "none"
    } else if (length(x$pe_only_like) > 0L) {
      "80.00-125.00% (does not apply to Cmin and Ctrough)"
    } else {
      "80.00-125.00%"
    }
  cat(sprintf("  PE constraint:      %s\n", pe_text))
  cat(sprintf("  Point estimate:     %s\n", x$est_method))
  if (!is.na(x$default_model_type)) {
    cat(sprintf("  Default model:      %s\n", x$default_model_type))
  }
  if (!is.na(x$decision_digits)) {
    cat(sprintf(
      "  Decision rounding:  %d decimal places (half away from zero)\n",
      x$decision_digits
    ))
  }
  if (!x$decision) {
    cat("  Decision:           none (descriptive; no acceptance limits or pass/fail)\n")
  }
  if (!is.na(x$reference)) {
    cat(sprintf("  Reference:          %s\n", x$reference))
  }
  invisible(x)
}

# Readable names for the groups of endpoints that the regulators treat
# specially (see be_regulator()).
.be_like_label <- function(like) {
  labels <- c(
    cmax = "Cmax and the parameters judged like it",
    cmin = "Cmin and Ctrough (and their dose-normalized forms)",
    auc = "AUC and the parameters judged like it"
  )
  unname(labels[like])
}

#' Reference-scaled acceptance limits for bioequivalence
#'
#' `be_expand_limits()` computes the (possibly widened) bioequivalence
#' acceptance limits for a scaled-ABE framework given the within-reference
#' standard deviation.  The limits widen geometrically with `swR` as
#' `exp(+/- k * swR)` and are capped; below the switching variability they
#' remain the conventional 80.00-125.00%, and widened limits never narrow below
#' 80.00-125.00%.  EMA and GCC switch on `CVwR > 30%` and cap at `CVwR = 50%`
#' (69.84-143.19%); Health Canada switches on `swR > 0.294` and caps at
#' `swR > 0.534` with limits clamped to 66.7-150.0%.  They apply to the
#' endpoints the framework widens (Cmax for the EMA and GCC, Cmax and AUC for
#' Health Canada; see [be_regulator()] for the sources); [be_assess()] keeps
#' the other endpoints at 80.00-125.00% (or at least 80.0% by point estimate
#' for Health Canada `cmin*` and `ctrough*`).
#'
#' @param swR The within-reference standard deviation of the log-transformed
#'   endpoint (for example from [be_within_var()]).
#' @param regulator A regulator name (see [be_regulator()]) or a `be_regulator`
#'   object.  Only the ABEL frameworks (`"EMA"`, `"HC"`, `"GCC"`) widen; `"ABE"`
#'   always returns 80.00-125.00%, and `"descriptive"` (which has no limits) is
#'   an error.
#' @returns A named numeric vector `c(lower, upper)` of acceptance limits as
#'   percentages.
#' @family Bioequivalence
#' @seealso [be_regulator()], [be_assess()]
#' @examples
#' be_expand_limits(0.485, "EMA") # capped expansion (69.84-143.19%)
#' be_expand_limits(0.20, "EMA")  # below the switch: 80-125%
#' be_expand_limits(0.60, "HC")   # Health Canada cap (66.7-150.0%)
#' @export
be_expand_limits <- function(swR, regulator) {
  reg <- if (inherits(regulator, "be_regulator")) regulator else be_regulator(regulator)
  if (!reg$decision) {
    rlang::abort(
      "The descriptive framework has no acceptance limits.",
      class = "pknca_error_be_expand_limits_descriptive"
    )
  }
  checkmate::assert_number(swR, lower = 0, finite = TRUE)
  default <- c(lower = 80, upper = 125)
  # Only the expanding-limits frameworks widen; everything else uses 80-125%.
  if (!identical(reg$scaling, "abel")) {
    return(default)
  }
  if (identical(reg$switch_basis, "swr")) {
    if (swR <= reg$switch_swr) {
      return(default)
    }
    has_cap <- length(reg$limit_cap) == 2L && !any(is.na(reg$limit_cap))
    if (!is.na(reg$cap_swr) && swR > reg$cap_swr && has_cap) {
      return(reg$limit_cap)
    }
    lo <- exp(-reg$r_const * swR) * 100
    hi <- exp(reg$r_const * swR) * 100
    if (has_cap) {
      lo <- max(lo, reg$limit_cap[["lower"]])
      hi <- min(hi, reg$limit_cap[["upper"]])
    }
    return(c(
      lower = min(lo, default[["lower"]]),
      upper = max(hi, default[["upper"]])
    ))
  }
  cvwr <- sqrt(exp(swR^2) - 1)
  if (cvwr <= reg$cvswitch) {
    return(default)
  }
  # Widen as exp(+/- k * swR), capping swR at the value implied by the
  # framework's CV cap.  k = 0.76 is rounded down from
  # log(1.25) / sqrt(log(1 + 0.30^2)) = 0.76012, so just above the switch the
  # formula is fractionally narrower than 80-125%; the limits never narrow
  # below the conventional ones (PowerTOST's scABEL() does not clamp).
  swr_cap <- sqrt(log(1 + reg$cvcap^2))
  swr_eff <- min(swR, swr_cap)
  c(
    lower = min(exp(-reg$r_const * swr_eff) * 100, default[["lower"]]),
    upper = max(exp(reg$r_const * swr_eff) * 100, default[["upper"]])
  )
}

# Replication counts for one formulation `level`: the median administrations per
# subject, the count of subjects who received `level` at least twice and another
# formulation at least once, and whether any sequence does so.  Repeats in a
# subject who never crosses over (the RR and TT sequences of Balaam's design)
# give no within-subject contrast with the other formulation, so they do not
# replicate it.  Subjects who never received `level` count as zero.
.be_rep_counts <- function(level, trt, subj, subj_seq) {
  given <- !is.na(trt)
  by_subj <- as.integer(tapply(given & trt == level, subj, sum))
  other_by_subj <- as.integer(tapply(given & trt != level, subj, sum))
  crossing_rep <- by_subj >= 2L & other_by_subj >= 1L
  list(
    median = as.numeric(stats::median(by_subj)),
    n_replicated = sum(crossing_rep),
    replicated = any(tapply(crossing_rep, subj_seq, any))
  )
}

# TRUE when no subject receives more than one treatment (a parallel design,
# single-period or repeated-measures such as RR/TT).
.be_no_crossover <- function(trt, subj) {
  trt_per_subj <- tapply(
    as.character(trt), as.character(subj), dplyr::n_distinct, na.rm = TRUE
  )
  max(as.numeric(trt_per_subj)) <= 1
}

# Convert a period vector `x` to an unordered factor whose level order matches
# the values: factor level order for factors (dropping unused levels), value
# order for numbers, dates, and date-times, numeric order for character strings
# that all parse as finite numbers or share a non-digit prefix followed by a
# whole number (such as `"P1"` to `"P10"`), and character order otherwise.
.be_period_factor <- function(x) {
  if (!is.character(x)) {
    if (is.double(x)) x[is.nan(x)] <- NA
    return(factor(x, ordered = FALSE))
  }
  u <- unique(x[!is.na(x)])
  num <- suppressWarnings(as.numeric(u))
  if (
    !all(is.finite(num)) &&
      all(grepl("^[^0-9]*[0-9]+$", u)) &&
      length(unique(sub("[0-9]+$", "", u))) == 1L
  ) {
    num <- suppressWarnings(as.numeric(sub("^[^0-9]*", "", u)))
  }
  ord <- if (all(is.finite(num))) order(num, u) else order(u)
  factor(x, levels = u[ord])
}

# TRUE when the data describe a crossover design: some subject receives more
# than one treatment, or (across multiple periods) a sequence receives more
# than one treatment, or (with one row per subject) a treatment appears in more
# than one period.  Single-period parallel designs, repeated-measures parallel
# designs (RR/TT), and parallel designs with one period per arm return FALSE.
.be_is_crossover <- function(trt, subj, seq = NULL, per = NULL) {
  ok <- !is.na(trt) & !is.na(subj)
  if (!any(ok)) return(FALSE)
  trt_ok <- as.character(trt[ok])
  subj_ok <- as.character(subj[ok])
  if (!.be_no_crossover(trt_ok, subj_ok)) return(TRUE)
  if (is.null(per)) return(FALSE)
  per_ok <- as.character(per[ok])
  if (dplyr::n_distinct(per_ok, na.rm = TRUE) <= 1L) return(FALSE)
  if (!is.null(seq)) {
    seq_ok <- as.character(seq[ok])
    has_seq <- !is.na(seq_ok)
    if (any(has_seq)) {
      n_trt <- tapply(trt_ok[has_seq], seq_ok[has_seq], dplyr::n_distinct)
      if (max(as.numeric(n_trt)) > 1) return(TRUE)
    }
  }
  if (max(as.integer(table(subj_ok))) > 1L) return(FALSE)
  has_per <- !is.na(per_ok)
  n_per <- tapply(per_ok[has_per], trt_ok[has_per], dplyr::n_distinct)
  max(as.numeric(n_per)) > 1
}

# Build a subject's treatment pattern (for example "TRTR"), ordering the
# subject's rows by period.  `idx` are the subject's row indices into the
# period (`per`) and treatment (`trt`) vectors.
.be_subject_pattern <- function(idx, per, trt) {
  idx <- idx[order(per[idx])]
  paste(trt[idx], collapse = "")
}

# Stop when a subject has more than one row in a period.  The design and the
# within-subject variances are defined for one endpoint, with one row per
# subject and period; the long data of several endpoints (several `PPTESTCD`
# values) would otherwise read as replicated administrations.  `subj` and `per`
# are the subject and period of each row (a missing period counts as a period),
# and `msg` is a sprintf() format whose one `%s` receives the subjects (the
# first five).
.be_check_one_row_per_period <- function(subj, per, class, msg) {
  dup <- duplicated(data.frame(subj = subj, per = as.character(per)))
  if (any(dup)) {
    rlang::abort(
      sprintf(msg, paste(utils::head(unique(subj[dup]), 5), collapse = ", ")),
      class = class
    )
  }
}

# The message of .be_check_one_row_per_period() for a function given the rows
# of one endpoint
.be_one_endpoint_msg <-
  "Subject(s) %s have more than one row in a period; give one row per subject and period, such as the rows of one endpoint (`PPTESTCD`) and one interval."

#' Classify a bioequivalence crossover design
#'
#' `be_design()` inspects the treatment-by-period pattern of a crossover study
#' and reports the design type, the replication of the reference and test
#' formulations, and which regulatory frameworks are feasible.  Reference
#' scaling (EMA/HC/GCC/FDA) requires the reference to be replicated; the narrow
#' therapeutic index frameworks additionally require the test to be replicated.
#'
#' @param data A long data.frame with one row per subject and period for a
#'   single endpoint (filter long NCA results to one `PPTESTCD` first).
#' @param subject,sequence,period,treatment Column names (length-1 character)
#'   identifying the subject, randomization sequence, period, and treatment.
#'   `sequence` may be `NA` to derive it from the treatment-by-period pattern.
#'   Period values keep their value order, including numeric order for numeric
#'   text and text with a shared non-digit prefix followed by a whole number
#'   (such as `"P1"` to `"P10"`).
#' @param reference_value The value of `treatment` that is the reference
#'   formulation.
#' @returns An object of class `be_design`: a list with elements `design` (one
#'   of `"parallel"`, `"2x2x2"`, `"full_replicate"`, `"partial_replicate"`,
#'   `"other"`), `n_sequences`, `n_periods`, `n_treatments`, `n_subjects`,
#'   `sequences`, `treatments`, `reference`, `replicate_reference`,
#'   `replicate_test`, `reps_reference`, `reps_test`, `n_replicated_reference`,
#'   `n_replicated_test`, `balanced`, `feasible` (a named logical vector for
#'   `abe`, `abel`, `rsabe`, `ntid`, `hvntid`), and `recommended_model_type`.
#'   A formulation is replicated when at least one sequence gives it two or
#'   more times together with another formulation (`replicate_reference` for
#'   the reference, and `replicate_test` when every test formulation is
#'   replicated in at least one sequence); the RR and TT sequences of Balaam's
#'   design do not replicate, so it is `"2x2x2"`.  A design where no subject
#'   receives two formulations (RR/TT) is `"parallel"`, with repeated measures.
#'   `n_replicated_reference` is the number of subjects who received the
#'   reference at least twice and another formulation at least once;
#'   `n_replicated_test` is the same count per test formulation (the smallest
#'   across test formulations when there are
#'   several).  `reps_reference` and `reps_test` are informational medians,
#'   over subjects, of the number of administrations (the smallest
#'   per-formulation median for `reps_test`).  When `replicate_reference` is
#'   `TRUE` and `n_replicated_reference < 12`, a warning of class
#'   `pknca_warning_be_few_replicated_subjects` is signaled without changing
#'   `design` or `feasible`.
#' @family Bioequivalence
#' @seealso [be_assess()]
#' @examples
#' d <- data.frame(
#'   subject = rep(1:12, each = 4),
#'   period = rep(1:4, times = 12),
#'   sequence = rep(c("TRTR", "RTRT"), each = 24),
#'   treatment = c(
#'     rep(c("T", "R", "T", "R"), 6),
#'     rep(c("R", "T", "R", "T"), 6)
#'   )
#' )
#' be_design(d, "subject", "sequence", "period", "treatment", reference_value = "R")
#' @export
be_design <- function(data, subject, sequence, period, treatment, reference_value) {
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_string(subject)
  checkmate::assert_string(sequence, na.ok = TRUE)
  checkmate::assert_string(period)
  checkmate::assert_string(treatment)
  for (col in c(subject, period, treatment, if (!is.na(sequence)) sequence)) {
    checkmate::assert_choice(col, choices = names(data))
  }
  reference_value <- as.character(reference_value)
  treatments <- sort(unique(as.character(data[[treatment]])))
  if (!(reference_value %in% treatments)) {
    rlang::abort(
      sprintf("Reference value '%s' not found in column '%s'.", reference_value, treatment),
      class = "pknca_error_be_design_ref_not_found"
    )
  }

  subj <- as.character(data[[subject]])
  trt <- as.character(data[[treatment]])
  per <- .be_period_factor(data[[period]])
  .be_check_one_row_per_period(subj, per, "pknca_error_be_design_duplicate_period", .be_one_endpoint_msg)
  # Per-subject treatment pattern, ordered by period -- the realized sequence.
  patterns <- tapply(seq_len(nrow(data)), subj, .be_subject_pattern, per = per, trt = trt)

  n_subjects <- length(unique(subj))
  n_periods <- length(unique(per))
  n_treatments <- length(treatments)
  seq_values <-
    if (!is.na(sequence)) {
      sort(unique(as.character(data[[sequence]])))
    } else {
      sort(unique(as.character(patterns)))
    }
  n_sequences <- length(seq_values)

  subj_seq <-
    if (!is.na(sequence)) {
      tapply(as.character(data[[sequence]]), subj, `[`, 1)
    } else {
      patterns
    }
  seq_for_rep <- ifelse(
    is.na(subj_seq), as.character(patterns), as.character(subj_seq)
  )

  # A formulation is replicated when at least one sequence gives it two or more
  # times together with another formulation.  Test replication is evaluated per
  # test formulation so that a three-treatment crossover giving each
  # formulation once is not marked test-replicated.
  ref_rep <- .be_rep_counts(reference_value, trt, subj, seq_for_rep)
  reps_reference <- ref_rep$median
  n_replicated_reference <- ref_rep$n_replicated
  replicate_reference <- ref_rep$replicated

  test_levels <- setdiff(treatments, reference_value)
  if (length(test_levels) == 0L) {
    reps_test <- 0
    n_replicated_test <- 0L
    replicate_test <- FALSE
  } else {
    test_rep <- lapply(
      test_levels, .be_rep_counts,
      trt = trt, subj = subj, subj_seq = seq_for_rep
    )
    reps_test <- min(vapply(test_rep, "[[", numeric(1), "median"))
    n_replicated_test <- min(vapply(test_rep, "[[", integer(1), "n_replicated"))
    replicate_test <- all(vapply(test_rep, "[[", logical(1), "replicated"))
  }

  if (replicate_reference && n_replicated_reference < 12L) {
    rlang::warn(
      sprintf(
        paste(
          "Only %d subject(s) received the reference formulation at least",
          "twice (minimum 12 recommended for reference-scaled",
          "bioequivalence)."
        ),
        n_replicated_reference
      ),
      class = "pknca_warning_be_few_replicated_subjects"
    )
  }

  # A parallel design has a single measurement per subject (no within-subject
  # repeated measures); it is analyzed by a fixed-effects model, while any design
  # with repeated measures (crossover or replicate) uses a mixed model.
  obs_per_subj <- table(subj)
  parallel <- max(as.numeric(obs_per_subj)) <= 1
  # Without a subject who receives two formulations (RR/TT) and without
  # crossover sequence/period structure, treatments are compared between
  # subjects as in a parallel design.
  no_crossover <- !.be_is_crossover(
    trt, subj,
    seq = if (!is.na(sequence)) data[[sequence]] else NULL,
    per = per
  )

  design <-
    if (n_treatments != 2) {
      "other"
    } else if (replicate_reference && replicate_test) {
      "full_replicate"
    } else if (replicate_reference && !replicate_test) {
      "partial_replicate"
    } else if (no_crossover) {
      "parallel"
    } else if (n_periods == 2) {
      "2x2x2"
    } else {
      "other"
    }

  # Balanced when every sequence has the same number of subjects and every
  # subject contributes the modal number of observations.
  seq_sizes <- table(subj_seq)
  balanced <-
    length(unique(as.numeric(seq_sizes))) == 1 &&
    length(unique(as.numeric(obs_per_subj))) == 1

  feasible <- c(
    abe = n_treatments >= 2,
    abel = replicate_reference,
    rsabe = replicate_reference,
    ntid = replicate_reference && replicate_test,
    hvntid = replicate_reference && replicate_test
  )

  # Model recommended by the design alone: a parallel design (one measurement per
  # subject) uses a fixed-effects ANOVA, while a design with within-subject
  # repeated measures (crossover or replicate) uses the mixed model "lmer".  The
  # regulator can override this (see be_assess()).
  recommended_model_type <- if (parallel && no_crossover) "anova" else "lmer"

  structure(
    list(
      design = design,
      n_sequences = n_sequences,
      n_periods = n_periods,
      n_treatments = n_treatments,
      n_subjects = n_subjects,
      sequences = seq_values,
      treatments = treatments,
      reference = reference_value,
      replicate_reference = replicate_reference,
      replicate_test = replicate_test,
      reps_reference = reps_reference,
      reps_test = reps_test,
      n_replicated_reference = n_replicated_reference,
      n_replicated_test = n_replicated_test,
      balanced = balanced,
      feasible = feasible,
      recommended_model_type = recommended_model_type
    ),
    class = "be_design"
  )
}

#' @export
print.be_design <- function(x, ...) {
  cat(sprintf("Bioequivalence design: %s\n", x$design))
  cat(sprintf(
    "  %d sequence(s) (%s), %d period(s), %d treatment(s), %d subject(s)%s\n",
    x$n_sequences, paste(x$sequences, collapse = ", "), x$n_periods,
    x$n_treatments, x$n_subjects, if (x$balanced) ", balanced" else ", unbalanced"
  ))
  cat(sprintf(
    paste0(
      "  Reference \"%s\" replicated: %s (%d subject(s) >= 2, median %g); ",
      "test replicated: %s (%d subject(s) >= 2, median %g)\n"
    ),
    x$reference, x$replicate_reference, x$n_replicated_reference,
    x$reps_reference, x$replicate_test, x$n_replicated_test, x$reps_test
  ))
  feasible_names <- toupper(names(x$feasible))[x$feasible]
  cat(sprintf("  Feasible frameworks: %s\n", paste(feasible_names, collapse = ", ")))
  invisible(x)
}

# Empty within-formulation variance, used when a formulation is not replicated
# (`df = NA`) or when its replicates leave no residual degrees of freedom
# (`df = 0`).
.be_arm_var_na <- function(df = NA_real_) {
  list(s2w = NA_real_, sw = NA_real_, df = df, cv = NA_real_)
}

# Build a within-formulation variance bundle from variance `s2w` and residual
# degrees of freedom `df`.
.be_arm_var_from_s2w <- function(s2w, df) {
  list(s2w = s2w, sw = sqrt(s2w), df = df, cv = sqrt(exp(s2w) - 1) * 100)
}

# ANOVA within-formulation variance on a single formulation's replicate rows.
# With `by_sequence = FALSE` the model is lm(log(value) ~ subject + period); the
# subject factor absorbs sequence, so the residual mean square is the
# within-subject variance, and this reproduces replicateBE's CV.calc exactly.
# With `by_sequence = TRUE` the period effects differ by sequence
# (lm(log(value) ~ subject + sequence:period)), which reproduces the FDA
# progesterone and warfarin guidance estimator sum((D - mean D within
# sequence)^2) / (2 (n - m)) for D, a subject's first minus second
# administration.  The two agree for TRTR/RTRT and differ for TRR/RTR/RRT.
# `arm` carries the `.subject`, `.period`, and `.logval` columns, and
# `.sequence` for `by_sequence = TRUE`.
.be_arm_var <- function(arm, by_sequence = FALSE) {
  if (nrow(arm) == 0 || max(table(arm$.subject)) < 2) {
    return(.be_arm_var_na())
  }
  arm$.subject <- droplevels(arm$.subject)
  arm$.period <- droplevels(arm$.period)
  # One subject leaves no residual degrees of freedom
  if (nlevels(arm$.subject) <= 1) {
    return(.be_arm_var_na(df = 0))
  }
  if (by_sequence) {
    arm$.sequence <- droplevels(factor(arm$.sequence))
  }
  fit_formula <-
    if (nlevels(arm$.period) <= 1) {
      .logval ~ .subject
    } else if (by_sequence && nlevels(arm$.sequence) > 1) {
      .logval ~ .subject + .sequence:.period
    } else {
      # Also for one sequence, where period within sequence is the period
      .logval ~ .subject + .period
    }
  arm <- .be_set_factor_contrasts(arm, include_subject = TRUE)
  fit <- tryCatch(stats::lm(fit_formula, data = arm), error = identity)
  if (inherits(fit, "error")) {
    .be_abort_model_failed(
      fit, arm,
      model = "The linear model (stats::lm())",
      class = "pknca_error_be_lm_failed"
    )
  }
  df <- fit$df.residual
  if (df < 1) {
    return(.be_arm_var_na(df = 0))
  }
  # The residual mean square of the ANOVA, without anova()'s F-tests.
  s2w <- stats::deviance(fit) / df
  .be_arm_var_from_s2w(s2w, df)
}

#' Within-subject variability for reference-scaled bioequivalence
#'
#' `be_within_var()` estimates the within-subject standard deviations of the
#' log-transformed endpoint separately for the reference (`swR`) and test
#' (`swT`) formulations, the quantities that reference-scaling frameworks need.
#' Unlike [be_assess()], which excludes incomplete crossover subjects before
#' fitting non-FDA frameworks, `be_within_var()` uses all usable replicate
#' administrations of each formulation (and accepts reference-only data).
#' The default `model_type = "anova"` is an analysis of variance (ANOVA) of the
#' replicate observations within each formulation with subject and period
#' effects; this is the estimator used by both Method A and Method B of the EMA
#' `replicateBE` reference implementation, and it works for full and partial
#' replicate designs.  `model_type = "isc"` is the estimator of the FDA
#' progesterone and warfarin guidances, used by the FDA frameworks in
#' [be_assess()]: each subject's difference between its two administrations of
#' a formulation, centered within sequence, so that
#' `s2wR = sum((D - mean D within sequence)^2) / (2 * (n - m))` on `n - m`
#' degrees of freedom for `n` subjects in `m` sequences.  It equals the
#' `"anova"` estimate for a two-sequence full replicate (`TRTR`/`RTRT`) and
#' differs for a partial replicate (`TRR`/`RTR`/`RRT`), where the period effects of the
#' reference administrations differ by sequence.  `model_type = "nlme"` instead
#' fits a single mixed model with treatment-specific residual variances and
#' requires a fully replicated design; it can differ slightly from `"anova"`.
#'
#' @param data A long data.frame with one row per observation for a *single*
#'   endpoint (subject, period, treatment, and the endpoint value).
#' @param value The column name of the (untransformed) endpoint value; it is
#'   log-transformed internally.
#' @param subject,period,treatment Column names identifying the subject, period,
#'   and treatment.  Period values keep their value order, including numeric
#'   order for numeric text and text with a shared non-digit prefix followed by
#'   a whole number (such as `"P1"` to `"P10"`).
#' @param reference_value The value of `treatment` that is the reference.
#' @param model_type `"anova"` (the default; the EMA estimator), `"isc"` (the
#'   FDA estimator), or `"nlme"` (mixed model with treatment-specific residual
#'   variances; full replicate only).
#' @param alpha The significance level for the `swT`/`swR` ratio confidence
#'   bound (default `0.10` gives the 90% upper bound used for narrow therapeutic
#'   index drugs).
#' @param sequence The column name of the randomization sequence, used by
#'   `model_type = "isc"`.  When `NULL`, a subject's sequence is its
#'   treatment-by-period pattern (derived within each reference-test subset
#'   under `comparison = "pairwise"`).
#' @param comparison How studies with more than two treatment arms are
#'   analyzed: `"pairwise"` (the default, matching [be_assess()]) subsets
#'   `data` to the reference and each test formulation in turn (including
#'   derived sequences for `model_type = "isc"` with `sequence = NULL`, and
#'   the full-replicate requirement of `model_type = "nlme"`), while
#'   `"all_arms"` analyzes all formulations together (fitting a single mixed
#'   model for `model_type = "nlme"`).  Two-arm studies are unaffected.
#' @returns An object of class `be_within_var`: a list with `swR`, `swT`,
#'   `s2wR`, `s2wT`, `cvwr_percent`, `cvwt_percent`, `df_wR`, `df_wT`,
#'   `sw_ratio` (= `swT`/`swR`), `sw_ratio_ci_upper` (the upper `1 - alpha`
#'   confidence bound of the ratio), `model_type`, `alpha`, and `comparison`.
#'   When `data` contains a single test formulation (or only the reference),
#'   every element is an unnamed scalar under either `comparison`.  When
#'   `data` contains more than one test formulation, multi-arm outputs are
#'   named and ordered by the sorted test levels: under `comparison =
#'   "pairwise"`, both the reference quantities (`swR`, `s2wR`,
#'   `cvwr_percent`, `df_wR`) and the test-arm quantities (`swT`, `s2wT`,
#'   `cvwt_percent`, `df_wT`, `sw_ratio`, `sw_ratio_ci_upper`) are named
#'   vectors with one element per test level (for `"anova"` and `"isc"` with
#'   a fixed `sequence`, the reference values repeat across test levels; for
#'   `"nlme"`, and for `"isc"` with `sequence = NULL` when derived sequences
#'   differ by pair, they are computed per pair); under `comparison =
#'   "all_arms"`, the reference quantities remain unnamed scalars and only
#'   the test-arm quantities are named vectors.  `swT` and the ratio are `NA`
#'   for any test formulation that is not replicated (for example a partial
#'   replicate design), with `NA` degrees of freedom; a formulation that is
#'   replicated but whose replicates leave no residual degrees of freedom
#'   (too few subjects with replicate administrations) also has `NA`
#'   variances, with 0 degrees of freedom.  For `model_type = "nlme"` under
#'   `comparison = "pairwise"`, when a test arm is not estimable (not
#'   replicated or with 0 residual degrees of freedom), that pair's
#'   reference values (`swR`, `s2wR`, `cvwr_percent`, and `df_wR`) are `NA`
#'   too (the reference variance comes from the pair's joint fit) without
#'   stopping estimable pairs, and an error is signaled only if no pair is
#'   estimable.
#' @family Bioequivalence
#' @seealso [be_assess()]
#' @export
be_within_var <- function(data, value, subject, period, treatment,
                          reference_value,
                          model_type = c("anova", "nlme", "isc"),
                          alpha = 0.10, sequence = NULL,
                          comparison = c("pairwise", "all_arms")) {
  model_type <- match.arg(model_type)
  comparison <- .be_check_comparison(comparison)
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_string(value)
  checkmate::assert_string(subject)
  checkmate::assert_string(period)
  checkmate::assert_string(treatment)
  checkmate::assert_string(sequence, null.ok = TRUE)
  for (col in c(value, subject, period, treatment, sequence)) {
    checkmate::assert_choice(col, choices = names(data))
  }
  assert_numeric_between(alpha, lower = 0, upper = 1)
  reference_value <- as.character(reference_value)
  per <- .be_period_factor(data[[period]])
  .be_check_one_row_per_period(
    as.character(data[[subject]]), per,
    "pknca_error_be_within_var_duplicate_period", .be_one_endpoint_msg
  )

  work <- data.frame(
    .subject = factor(as.character(data[[subject]])),
    .sequence = if (is.null(sequence)) NA_character_ else as.character(data[[sequence]]),
    .period = per,
    .trt = as.character(data[[treatment]]),
    .val = data[[value]]
  )
  work <- work[!is.na(work$.val) & work$.val > 0, , drop = FALSE]
  work$.logval <- log(work$.val)
  if (!(reference_value %in% work$.trt)) {
    rlang::abort(
      sprintf("Reference value '%s' not found in data.", reference_value),
      class = "pknca_error_be_within_var_ref_not_found"
    )
  }
  work$.trt <- .be_trt_factor(
    work$.trt, reference_value, drop = TRUE, contrasts = FALSE
  )

  # Within-formulation variance on each formulation's replicate rows (see
  # .be_arm_var() and .be_isc_arm_var()).
  arm_var <- if (model_type == "isc") .be_isc_arm_var else .be_arm_var_level
  split_work <- .be_comparison_subsets(work, comparison)
  if (split_work$pairwise) {
    res <- .be_within_var_pairwise(split_work$sets, model_type, arm_var)
    ref_v <- res$ref_v
    test_v <- res$test_v
  } else {
    res <- .be_within_var_one(split_work$sets[[1L]], model_type, arm_var)
    ref_v <- res$ref_var
    test_v <- .be_collect_arm_vars(res$test_vars)
  }

  sw_ratio <- .be_sw_ratio(test_v$sw, ref_v$sw)
  structure(
    list(
      swR = ref_v$sw, swT = test_v$sw,
      s2wR = ref_v$s2w, s2wT = test_v$s2w,
      cvwr_percent = ref_v$cv, cvwt_percent = test_v$cv,
      df_wR = ref_v$df, df_wT = test_v$df,
      sw_ratio = sw_ratio,
      sw_ratio_ci_upper =
        .be_sw_ratio_ci_upper(sw_ratio, test_v$df, ref_v$df, alpha),
      model_type = model_type, alpha = alpha, comparison = comparison
    ),
    class = "be_within_var"
  )
}

# Compute within-formulation variances on one dataset `work` (two-arm,
# reference-only, or all-arm joint).  Returns `list(ref_var, test_vars)`.
.be_within_var_one <- function(work, model_type, arm_var) {
  reference_value <- levels(work$.trt)[1]
  test_levels <- setdiff(levels(work$.trt), reference_value)
  within <- .be_fit_within(work, scaling = TRUE, arm_var = arm_var)
  ref_v <- within$ref_var
  test_vars <- within$test_vars
  if (model_type == "nlme") {
    # Mixed model with treatment-specific residual variances (full replicate
    # only).  Variances come from the model; degrees of freedom are kept from
    # the ANOVA above (the design-based within-subject replication).
    test_sw <- vapply(test_vars, "[[", numeric(1), "sw")
    test_df <- unlist(lapply(test_vars, "[[", "df"))
    if (is.na(ref_v$sw) || length(test_vars) == 0L || anyNA(test_sw)) {
      .be_within_unavailable(
        c(ref_v$df, test_df),
        paste(
          "model_type = 'nlme' requires a fully replicated design with every",
          "formulation replicated; use model_type = 'anova'."
        ),
        "pknca_error_be_within_var_nlme_not_replicated"
      )
    }
    mixed <- .be_within_var_mixed(work, reference_value, test_levels)
    ref_v <- .be_arm_var_from_s2w(mixed$s2wR, ref_v$df)
    test_vars <- stats::setNames(
      Map(.be_arm_var_from_s2w, mixed$s2wT, lapply(test_vars, "[[", "df")),
      test_levels
    )
  }
  list(ref_var = ref_v, test_vars = test_vars)
}

# Compute within-formulation variances per reference-test subset in `sets`
# (from .be_comparison_subsets()).  For `model_type = "nlme"`, the
# not-replicated guard applies per pair so an unreplicated test arm yields NA
# without stopping replicated pairs; if no pair is replicated, aborts via
# .be_within_unavailable().
.be_within_var_pairwise <- function(sets, model_type, arm_var) {
  test_levels <- names(sets)
  ref_vars <- stats::setNames(vector("list", length(test_levels)), test_levels)
  test_vars <- stats::setNames(vector("list", length(test_levels)), test_levels)
  pair_ok <- stats::setNames(logical(length(test_levels)), test_levels)
  failed_dfs <- numeric(0)
  for (tl in test_levels) {
    sub_work <- sets[[tl]]
    reference_value <- levels(sub_work$.trt)[1]
    within <- .be_fit_within(sub_work, scaling = TRUE, arm_var = arm_var)
    ref_v <- within$ref_var
    test_v <- within$test_vars[[tl]]
    if (model_type == "nlme") {
      if (is.na(ref_v$sw) || is.na(test_v$sw)) {
        failed_dfs <- c(failed_dfs, ref_v$df, test_v$df)
        ref_v <- .be_arm_var_na(df = if (ref_v$df %in% 0) 0 else NA_real_)
      } else {
        mixed <- .be_within_var_mixed(sub_work, reference_value, tl)
        ref_v <- .be_arm_var_from_s2w(mixed$s2wR, ref_v$df)
        test_v <- .be_arm_var_from_s2w(mixed$s2wT[[tl]], test_v$df)
        pair_ok[[tl]] <- TRUE
      }
    }
    ref_vars[[tl]] <- ref_v
    test_vars[[tl]] <- test_v
  }
  if (model_type == "nlme" && !any(pair_ok)) {
    .be_within_unavailable(
      failed_dfs,
      paste(
        "model_type = 'nlme' requires a fully replicated design with every",
        "formulation replicated; use model_type = 'anova'."
      ),
      "pknca_error_be_within_var_nlme_not_replicated"
    )
  }
  list(
    ref_v = .be_collect_arm_vars(ref_vars),
    test_v = .be_collect_arm_vars(test_vars)
  )
}

# Collect per-arm variance bundles into `be_within_var` fields: unnamed scalars
# when there are zero or one entries, and vectors named by test level when
# there is more than one.
.be_collect_arm_vars <- function(arm_vars) {
  if (length(arm_vars) == 0L) {
    return(.be_arm_var_na())
  }
  if (length(arm_vars) == 1L) {
    return(arm_vars[[1L]])
  }
  list(
    s2w = vapply(arm_vars, "[[", numeric(1), "s2w"),
    sw = vapply(arm_vars, "[[", numeric(1), "sw"),
    df = unlist(lapply(arm_vars, "[[", "df")),
    cv = vapply(arm_vars, "[[", numeric(1), "cv")
  )
}

# The ANOVA within-formulation variance (.be_arm_var()) of the rows of `work`
# given formulation `level`.
.be_arm_var_level <- function(work, level) {
  .be_arm_var(work[work$.trt %in% level, , drop = FALSE])
}

# The FDA within-formulation variance (.be_arm_var() with sequence-specific
# period effects) of the rows of `work` given formulation `level`.  The sequence
# is the `.sequence` column, or each subject's treatment-by-period pattern when
# `.sequence` is all missing (see .be_isc_sequence()).
.be_isc_arm_var <- function(work, level) {
  subj <- droplevels(factor(work$.subject))
  seq_id <- .be_isc_sequence(work, subj, derived = all(is.na(work$.sequence)))
  work$.sequence <- seq_id[as.integer(subj)]
  .be_arm_var(work[work$.trt %in% level, , drop = FALSE], by_sequence = TRUE)
}

# Ratio of the test to the reference within-subject standard deviation, NA
# when either is unavailable.  Vectorized.
.be_sw_ratio <- function(swt, swr) {
  ifelse(!is.na(swt) & !is.na(swr) & swr > 0, swt / swr, NA_real_)
}

# Upper limit of the equal-tailed 1 - alpha confidence interval of swT/swR (FDA
# warfarin guidance): the ratio divided by the square root of the F quantile
# with probability 1 - alpha/2 to its right.  Vectorized; `df_wr` may be a
# scalar shared across test arms.
.be_sw_ratio_ci_upper <- function(sw_ratio, df_wt, df_wr, alpha) {
  if (length(df_wr) == 1L && length(sw_ratio) > 1L) {
    df_wr <- rep(df_wr, length(sw_ratio))
  }
  ok <- !is.na(sw_ratio) & !is.na(df_wt) & !is.na(df_wr)
  out <- rep(NA_real_, length(sw_ratio))
  names(out) <- names(sw_ratio)
  out[ok] <- sw_ratio[ok] / sqrt(stats::qf(1 - alpha / 2, df_wt[ok], df_wr[ok], lower.tail = FALSE))
  out
}

# Mixed model with treatment-specific residual variances (nlme::lme +
# varIdent).  Returns the within-subject variances for the reference and each
# test formulation.  nlme is a hard dependency of PKNCA (in Imports).
.be_within_var_mixed <- function(work, reference_value, test_levels) {
  work$.trt <- .be_trt_factor(work$.trt, reference_value, drop = TRUE)
  work$.period <- droplevels(work$.period)
  work <- .be_set_factor_contrasts(work)
  model <- tryCatch(
    nlme::lme(
      .logval ~ .trt + .period,
      random = ~ 1 | .subject,
      weights = nlme::varIdent(form = ~ 1 | .trt),
      data = work,
      control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
    ),
    error = identity
  )
  if (inherits(model, "error")) {
    .be_abort_model_failed(
      model, work,
      model = "The mixed model (nlme::lme())",
      class = "pknca_error_be_nlme_failed"
    )
  }
  sigma <- model$sigma
  mult <- stats::coef(model$modelStruct$varStruct, unconstrained = FALSE, allCoef = TRUE)
  list(
    s2wR = (sigma * mult[[reference_value]])^2,
    s2wT = stats::setNames((sigma * mult[test_levels])^2, test_levels)
  )
}

# Print the test-arm lines of a `be_within_var` object for one test arm.
.be_print_within_var_test <- function(label, swt, cvwt, df_wt, sw_ratio,
                                      sw_ratio_ci_upper, alpha, ratio_indent) {
  if (!is.na(swt)) {
    cat(sprintf(
      "%s swT = %.5f, CVwT = %.4g%% (df = %g)\n",
      label, swt, cvwt, df_wt
    ))
    cat(sprintf(
      "%sswT/swR = %.5f (upper %g%% confidence bound = %.5f)\n",
      ratio_indent, sw_ratio, (1 - alpha) * 100, sw_ratio_ci_upper
    ))
  } else if (df_wt %in% 0) {
    cat(sprintf(
      "%s no residual degrees of freedom (df = 0; swT unavailable)\n",
      label
    ))
  } else {
    cat(sprintf("%s not replicated (swT unavailable)\n", label))
  }
}

#' @export
print.be_within_var <- function(x, ...) {
  cat(sprintf(
    "Within-subject variability (model_type %s, comparison %s):\n",
    x$model_type, x$comparison
  ))
  per_pair_ref <- length(x$swR) > 1L
  if (!per_pair_ref) {
    cat(sprintf(
      "  Reference: swR = %.5f, CVwR = %.4g%% (df = %g)\n",
      x$swR, x$cvwr_percent, x$df_wR
    ))
  }
  if (length(x$swT) > 1L) {
    nms <- names(x$swT)
    for (i in seq_along(x$swT)) {
      if (per_pair_ref) {
        cat(sprintf(
          "  Reference (%s): swR = %.5f, CVwR = %.4g%% (df = %g)\n",
          nms[i], x$swR[i], x$cvwr_percent[i], x$df_wR[i]
        ))
      }
      .be_print_within_var_test(
        label = sprintf("  Test (%s):", nms[i]),
        swt = x$swT[i], cvwt = x$cvwt_percent[i], df_wt = x$df_wT[i],
        sw_ratio = x$sw_ratio[i],
        sw_ratio_ci_upper = x$sw_ratio_ci_upper[i],
        alpha = x$alpha, ratio_indent = "    "
      )
    }
  } else {
    .be_print_within_var_test(
      label = "  Test:     ",
      swt = x$swT, cvwt = x$cvwt_percent, df_wt = x$df_wT,
      sw_ratio = x$sw_ratio, sw_ratio_ci_upper = x$sw_ratio_ci_upper,
      alpha = x$alpha, ratio_indent = "  "
    )
  }
  invisible(x)
}

# Per-framework decision functions --------------------------------------------
#
# Each `.be_*` decider takes the average-BE estimate `est` (a list with
# `pe_log`, `se`, `df`, `n`, `gmr_percent`, `ci_lower`, `ci_upper`), a
# `be_within_var` object `wv`, a `be_regulator` object `reg`, `alpha`, and
# `unscaled`, the model estimate (same fields) whose interval decides the
# unscaled 80.00-125.00% criterion of the FDA frameworks; for the other
# frameworks `est` is the model estimate.  It returns the decision fragment
# `list(limit_lower, limit_upper, criterion, pass, report, rule)` that becomes
# one row of the [be_assess()] result, where `report` is the estimate whose
# ratio and interval the row shows and `rule` names the criterion the decision
# used ("ABE", "ABEL", "PE", "RSABE", "NTID", or "HVNTID").

# Within-subject contrast for one subject: mean log test minus mean log
# reference, or NA if the subject lacks either formulation.  `s` carries the
# `.trt` and `.logval` columns.
.be_subject_ilat <- function(s, reference_value, test_level) {
  t_val <- s$.logval[s$.trt == test_level]
  r_val <- s$.logval[s$.trt == reference_value]
  if (length(t_val) == 0 || length(r_val) == 0) {
    NA_real_
  } else {
    mean(t_val) - mean(r_val)
  }
}

# ISC estimate with the same fields as .be_isc(), all missing.  Used when the
# contrasts cannot be estimated: no subject received both formulations (a
# parallel design), too few subjects have complete data, or a subject's sequence
# is missing.  The argument is the condition from tryCatch().
.be_isc_na <- function(cnd = NULL) {
  list(
    pe_log = NA_real_, se = NA_real_, df = NA_real_, n = 0L,
    gmr_percent = NA_real_, ci_lower = NA_real_, ci_upper = NA_real_,
    period_weights = stats::setNames(numeric(0), character(0))
  )
}

# Tolerance for checking whether a net period weight in .be_isc() cancels to 0.
.be_isc_period_weight_tol <- sqrt(.Machine$double.eps)

# Net weight of each period in the .be_isc() point estimate, computed from the
# subjects and sequences that enter the estimate (`use`).  Each used subject i
# in sequence s (of size n_s among m sequences) contributes
# +1 / (m * n_s * n_{T,i}) per test observation and
# -1 / (m * n_s * n_{R,i}) per reference observation, so summing by period
# gives the exact coefficient of each additive period effect in pe_log.
.be_isc_period_weights <- function(work, subj, seq_id, use,
                                   reference_value, test_level) {
  empty <- stats::setNames(numeric(0), character(0))
  if (nrow(work) == 0L || length(use) == 0L || !any(use)) {
    return(empty)
  }
  if (anyNA(seq_id[use])) {
    return(empty)
  }
  used_idx <- which(use)
  keep_row <- use[as.integer(subj)] &
    (work$.trt %in% c(reference_value, test_level))
  if (!any(keep_row)) {
    return(empty)
  }
  per <- droplevels(work$.period[keep_row])
  if (nlevels(per) == 0L) {
    return(empty)
  }
  row_u <- match(as.integer(subj)[keep_row], used_idx)
  is_test <- work$.trt[keep_row] == test_level
  n_used <- length(used_idx)
  n_test_u <- tabulate(row_u[is_test], nbins = n_used)
  n_ref_u <- tabulate(row_u[!is_test], nbins = n_used)
  sq <- factor(seq_id[use])
  m <- nlevels(sq)
  sq_int <- as.integer(sq)
  n_seq <- tabulate(sq_int, nbins = m)
  n_arm <- ifelse(is_test, n_test_u[row_u], n_ref_u[row_u])
  w_row <- ifelse(is_test, 1, -1) / (m * n_seq[sq_int[row_u]] * n_arm)
  weights <- tapply(w_row, per, sum)
  weights[is.na(weights)] <- 0
  stats::setNames(as.numeric(weights), names(weights))
}

# Period labels whose net weight in .be_isc() does not cancel to zero within
# `.be_isc_period_weight_tol`.
.be_isc_unbalanced_periods <- function(period_weights) {
  if (length(period_weights) == 0L) {
    return(character(0))
  }
  names(period_weights)[
    !is.na(period_weights) & abs(period_weights) > .be_isc_period_weight_tol
  ]
}

# .be_isc(), or all-missing values when it cannot be estimated (see
# .be_isc_na()).  be_table() errors if a regulator that needs the ISC estimate
# gets the missing values.
.be_isc_or_na <- function(work, reference_value, test_level, alpha = 0.10) {
  tryCatch(
    .be_isc(work, reference_value, test_level, alpha),
    pknca_error_be_isc_insufficient = .be_isc_na
  )
}

# The sequence of each subject, one value per level of `subj`: the `.sequence`
# column, or with `derived = TRUE` the subject's treatment-by-period pattern (as
# in be_design()).
.be_isc_sequence <- function(work, subj, derived) {
  if (derived) {
    return(as.character(tapply(
      seq_len(nrow(work)), subj, .be_subject_pattern,
      per = work$.period, trt = as.character(work$.trt)
    )))
  }
  if (anyNA(work$.sequence)) {
    rlang::abort(
      "Intra-subject contrasts need the sequence of every subject.",
      class = c(
        "pknca_error_be_isc_sequence_missing",
        "pknca_error_be_isc_insufficient",
        "pknca_error_be_not_estimable"
      )
    )
  }
  labels <- unique(data.frame(subj = subj, sequence = as.character(work$.sequence)))
  if (anyDuplicated(labels$subj) > 0) {
    rlang::abort(
      "Intra-subject contrasts need a single sequence for each subject.",
      class = c(
        "pknca_error_be_isc_sequence_inconsistent",
        "pknca_error_be_isc_insufficient",
        "pknca_error_be_not_estimable"
      )
    )
  }
  as.character(tapply(as.character(work$.sequence), subj, `[`, 1))
}

# Whether each subject (one value per level of `subj`) has every test and
# reference administration its sequence calls for: as many as the most seen in
# that sequence, and no administration of unknown (missing) treatment.  The
# counts are inferred from the subjects of each sequence, so a sequence in which
# every subject lacks the same administration counts as complete.  A derived
# sequence cannot tell a subject who missed a period from a different sequence,
# so with `derived = TRUE` every period of the design is also required.
.be_isc_complete <- function(work, subj, seq_id, reference_value, test_level, derived) {
  n_ref <- as.vector(tapply(work$.trt %in% reference_value, subj, sum))
  n_test <- as.vector(tapply(work$.trt %in% test_level, subj, sum))
  known_trt <- !as.vector(tapply(is.na(work$.trt), subj, any))
  complete <-
    known_trt &
    n_ref == stats::ave(n_ref, seq_id, FUN = max) &
    n_test == stats::ave(n_test, seq_id, FUN = max)
  if (derived) {
    n_obs <- as.vector(table(subj))
    complete <- complete & n_obs == max(n_obs)
  }
  complete
}

# Intra-subject contrasts (ISC), the estimate for the FDA reference-scaled
# frameworks (FDA draft guidances on progesterone, 2011, and warfarin sodium,
# 2012).  Each subject's contrast is its mean log test minus its mean log
# reference, from subjects with every test and reference administration their
# sequence calls for.  The estimate is the unweighted mean of the sequence means
# of the contrasts (SAS `model ilat = seq; estimate 'average' intercept 1 seq
# 1/m ... 1/m`) with n - m degrees of freedom (n subjects, m sequences).  Each
# sequence mean carries that sequence's period effects; the unweighted mean
# cancels them for the standard designs (TRTR/RTRT, TRR/RTR/RRT, TR/RT) for any
# number of subjects per sequence, and the one-way model keeps them out of the
# standard error.  `work` carries `.subject`, `.sequence`, `.period`, `.trt`,
# and `.logval`; an all-missing `.sequence` is derived from the treatment
# pattern.
.be_isc <- function(work, reference_value, test_level, alpha = 0.10) {
  subj <- droplevels(factor(work$.subject))
  derived <- all(is.na(work$.sequence))
  seq_id <- .be_isc_sequence(work, subj, derived)
  ilat <- vapply(split(work, subj), .be_subject_ilat, numeric(1), reference_value, test_level)
  use <- !is.na(ilat) & .be_isc_complete(work, subj, seq_id, reference_value, test_level, derived)
  ilat <- unname(ilat[use])
  sq <- factor(seq_id[use])
  n <- length(ilat)
  m <- nlevels(sq)
  if (n - m < 1) {
    rlang::abort(
      "The intra-subject contrast estimate needs complete test and reference data from more subjects than there are sequences.",
      class = c(
        "pknca_error_be_isc_insufficient",
        "pknca_error_be_not_estimable"
      )
    )
  }
  # The one-way model on sequence: its residual mean square gives the variance
  # of each sequence mean, and the estimate weights each sequence mean by 1/m.
  # With a single sequence this is the mean, sd / sqrt(n), and n - 1.
  seq_mean <- as.vector(tapply(ilat, sq, mean))
  df <- n - m
  mse <- sum((ilat - seq_mean[as.integer(sq)])^2) / df
  pe_log <- mean(seq_mean)
  se <- sqrt(mse * sum(1 / as.vector(table(sq)))) / m
  ci <- exp(pe_log + c(-1, 1) * stats::qt(1 - alpha / 2, df) * se) * 100
  period_weights <- .be_isc_period_weights(
    work, subj, seq_id, use, reference_value, test_level
  )
  list(
    pe_log = pe_log, se = se, df = df, n = n,
    gmr_percent = exp(pe_log) * 100, ci_lower = ci[1], ci_upper = ci[2],
    period_weights = period_weights
  )
}

# Linearized (Howe/Hyslop) reference-scaled criterion.  The one-sided 95% upper
# confidence bound of (point-estimate^2 - theta * s2wR) must be <= 0.  This uses
# the FDA's one-sided alpha = 0.05 regardless of the user's confidence-interval
# alpha.  The half-width uses the point-estimate degrees of freedom (`df_pe`),
# and the within-reference variance bound uses `dfRR`.  Matches the criterion in
# PowerTOST's RSABE/NTID power functions.
.be_rsabe_bound <- function(pe_log, se, df_pe, s2wR, dfRR, r_const, alpha = 0.05) {
  hw <- stats::qt(1 - alpha, df_pe) * se
  Em <- pe_log^2 - se^2
  Es <- r_const^2 * s2wR
  Cm <- (abs(pe_log) + hw)^2
  Cs <- Es * dfRR / stats::qchisq(1 - alpha, dfRR)
  Em - Es + sqrt((Cm - Em)^2 + (Cs - Es)^2)
}

# Round a numeric percentage for a regulatory pass/fail comparison using
# round-half-away-from-zero to `digits` decimal places, or return `x` unchanged
# when `digits` is `NA` or `NULL`.  A 4-ULP relative tolerance absorbs binary
# floating-point representation error in exact decimal halves (such as 69.835
# or exp(log(0.79995)) * 100) without shifting values below the half.
.be_round_decision <- function(x, digits) {
  if (is.null(digits) || is.na(digits)) {
    return(x)
  }
  out <- as.numeric(x)
  ok <- is.finite(out)
  if (!any(ok)) {
    return(out)
  }
  scale <- 10^digits
  xf <- out[ok]
  ax <- abs(xf) * scale
  tol <- 4 * .Machine$double.eps * pmax(1, ax)
  out[ok] <- sign(xf) * floor(ax + 0.5 + tol) / scale
  out
}

# Whether the geometric mean ratio satisfies the point-estimate constraint.
.be_pe_ok <- function(reg, gmr_percent) {
  if (!reg$pe_constr) {
    return(TRUE)
  }
  digits <- reg$decision_digits
  gmr <- .be_round_decision(gmr_percent, digits)
  lo <- .be_round_decision(80, digits)
  hi <- .be_round_decision(125, digits)
  gmr >= lo & gmr <= hi
}

# Average bioequivalence: conventional 80-125% on the 90% confidence interval.
.be_abe <- function(est, wv, reg, alpha, unscaled = est) {
  .be_check_finite(est, c("gmr_percent", "ci_lower", "ci_upper"))
  digits <- reg$decision_digits
  ci_lo <- .be_round_decision(est$ci_lower, digits)
  ci_hi <- .be_round_decision(est$ci_upper, digits)
  lim_lo <- .be_round_decision(80, digits)
  lim_hi <- .be_round_decision(125, digits)
  list(
    limit_lower = 80, limit_upper = 125, criterion = NA_real_,
    pass = isTRUE(ci_lo >= lim_lo && ci_hi <= lim_hi),
    report = est, rule = "ABE"
  )
}

# Average bioequivalence with expanding limits (EMA / HC / GCC), for the
# endpoints the framework widens.  Below the switching variability the limits
# are the conventional ones, so the rule is "ABE".
.be_abel <- function(est, wv, reg, alpha, unscaled = est) {
  if (is.na(wv$swR)) {
    .be_within_unavailable(
      wv$df_wR,
      "Reference scaling requires a replicated reference; the reference is not replicated.",
      "pknca_error_be_abel_reference_not_replicated"
    )
  }
  .be_check_finite(est, c("gmr_percent", "ci_lower", "ci_upper"))
  lim <- be_expand_limits(wv$swR, reg)
  digits <- reg$decision_digits
  ci_lo <- .be_round_decision(est$ci_lower, digits)
  ci_hi <- .be_round_decision(est$ci_upper, digits)
  lim_lo <- .be_round_decision(lim[["lower"]], digits)
  lim_hi <- .be_round_decision(lim[["upper"]], digits)
  ci_ok <- ci_lo >= lim_lo && ci_hi <= lim_hi
  list(
    limit_lower = unname(lim[["lower"]]),
    limit_upper = unname(lim[["upper"]]),
    criterion = NA_real_,
    pass = isTRUE(ci_ok && .be_pe_ok(reg, est$gmr_percent)),
    report = est,
    rule = if (lim[["lower"]] < 80) "ABEL" else "ABE"
  )
}

# One-sided point-estimate rule: the geometric mean ratio must be at least
# 80.0%, with no upper limit and no requirement on its confidence interval
# (Health Canada steady-state Cmin, and Ctrough by PKNCA's choice).
.be_pe <- function(est, wv, reg, alpha, unscaled = est) {
  .be_check_finite(est, "gmr_percent")
  list(
    limit_lower = 80, limit_upper = Inf, criterion = NA_real_,
    pass = isTRUE(est$gmr_percent >= 80),
    report = est, rule = "PE"
  )
}

# FDA reference-scaled average bioequivalence (RSABE).  Below the switching
# variability (swR < 0.294) it falls back to unscaled average bioequivalence on
# the `unscaled` estimate (the FDA mixed model by default).
.be_rsabe <- function(est, wv, reg, alpha, unscaled = est) {
  if (is.na(wv$swR)) {
    .be_within_unavailable(
      wv$df_wR,
      "Reference scaling requires a replicated reference; the reference is not replicated.",
      "pknca_error_be_rsabe_reference_not_replicated"
    )
  }
  if (!is.na(reg$switch_swr) && wv$swR < reg$switch_swr) {
    # Unscaled average bioequivalence fallback.
    .be_check_unscaled(unscaled)
    .be_check_finite(unscaled, c("gmr_percent", "ci_lower", "ci_upper"))
    list(
      limit_lower = 80, limit_upper = 125, criterion = NA_real_,
      pass = isTRUE(
        unscaled$ci_lower >= 80 && unscaled$ci_upper <= 125 && .be_pe_ok(reg, unscaled$gmr_percent)
      ),
      report = unscaled, rule = "ABE", uses_isc = FALSE
    )
  } else {
    .be_check_finite(est, c("pe_log", "se", "gmr_percent"))
    bound <- .be_rsabe_bound(est$pe_log, est$se, est$df, wv$s2wR, wv$df_wR, reg$r_const)
    list(
      limit_lower = NA_real_, limit_upper = NA_real_, criterion = bound,
      pass = isTRUE(bound <= 0 && .be_pe_ok(reg, est$gmr_percent)),
      report = est, rule = "RSABE", uses_isc = TRUE
    )
  }
}

# FDA narrow therapeutic index drugs (NTID): the scaled criterion (on the
# intra-subject contrasts) must pass, the conventional 90% CI of the `unscaled`
# estimate must lie within 80-125%, and the upper 90% confidence bound of
# swT/swR must be at most the regulator's ratio cap (2.5), as in the FDA
# warfarin guidance.
.be_ntid <- function(est, wv, reg, alpha, unscaled = est) {
  if (is.na(wv$swR) || is.na(wv$swT)) {
    .be_within_unavailable(
      c(wv$df_wR, wv$df_wT),
      "NTID assessment requires a fully replicated design (both formulations replicated).",
      "pknca_error_be_ntid_not_replicated"
    )
  }
  .be_check_unscaled(unscaled)
  .be_check_finite(est, c("pe_log", "se", "gmr_percent"))
  .be_check_finite(unscaled, c("ci_lower", "ci_upper"))
  bound <- .be_rsabe_bound(est$pe_log, est$se, est$df, wv$s2wR, wv$df_wR, reg$r_const)
  list(
    limit_lower = 80, limit_upper = 125, criterion = bound,
    pass = isTRUE(
      bound <= 0 &&
        unscaled$ci_lower >= 80 && unscaled$ci_upper <= 125 &&
        !is.na(wv$sw_ratio_ci_upper) && wv$sw_ratio_ci_upper <= reg$sw_ratio_cap &&
        .be_pe_ok(reg, est$gmr_percent)
    ),
    report = unscaled, rule = "NTID", uses_isc = TRUE
  )
}

# FDA highly variable narrow therapeutic index drugs (HVNTID): unscaled --
# the conventional 90% CI of the `unscaled` estimate must lie within 80-125%
# and the upper 90% confidence bound of swT/swR must be at most the regulator's
# ratio cap (2.5).  There is no reference-scaled bound (reference scaling does
# not apply to highly variable NTIDs).
.be_hvntid <- function(est, wv, reg, alpha, unscaled = est) {
  if (is.na(wv$swR) || is.na(wv$swT)) {
    .be_within_unavailable(
      c(wv$df_wR, wv$df_wT),
      "HVNTID assessment requires a fully replicated design (both formulations replicated).",
      "pknca_error_be_hvntid_not_replicated"
    )
  }
  .be_check_unscaled(unscaled)
  .be_check_finite(unscaled, c("gmr_percent", "ci_lower", "ci_upper"))
  list(
    limit_lower = 80, limit_upper = 125, criterion = NA_real_,
    pass = isTRUE(
      unscaled$ci_lower >= 80 && unscaled$ci_upper <= 125 &&
        !is.na(wv$sw_ratio_ci_upper) && wv$sw_ratio_ci_upper <= reg$sw_ratio_cap &&
        .be_pe_ok(reg, unscaled$gmr_percent)
    ),
    report = unscaled, rule = "HVNTID", uses_isc = FALSE
  )
}

# Stop because a within-subject variance that a decision needs is missing.
# `df` holds the degrees of freedom of the variances involved: 0 means a
# formulation is replicated but its replicates leave no residual degrees of
# freedom (too few subjects with replicate administrations); otherwise a
# formulation is not replicated, reported with `msg` and `class`.
.be_within_unavailable <- function(df, msg, class) {
  if (any(df %in% 0)) {
    rlang::abort(
      paste(
        "A within-subject variance has no residual degrees of freedom:",
        "too few subjects have replicate administrations of the formulation."
      ),
      class = c("pknca_error_be_within_var_no_df", "pknca_error_be_no_df", "pknca_error_be_not_estimable")
    )
  }
  rlang::abort(msg, class = class)
}

# Stop when an estimate that a decision uses is missing or not finite, so
# that the decision is never a FAIL by default.  `fields` names the elements of
# `est` the decision reads.
.be_check_finite <- function(est, fields) {
  bad <- fields[!vapply(fields, .be_finite_field, logical(1), est = est)]
  if (length(bad) > 0) {
    rlang::abort(
      sprintf(
        "The bioequivalence decision needs a finite %s, which the estimate does not have.",
        paste(bad, collapse = ", ")
      ),
      class = c("pknca_error_be_estimate_not_finite", "pknca_error_be_not_estimable")
    )
  }
  invisible(est)
}

# Whether element `field` of `est` is one finite number.
.be_finite_field <- function(field, est) {
  value <- est[[field]]
  length(value) == 1 && is.numeric(value) && is.finite(value)
}

# Stop when the unscaled criterion needs the model estimate but the model
# (the FDA mixed model) could not be fit; `unscaled$error` is its message.
.be_check_unscaled <- function(unscaled) {
  if (!is.null(unscaled$error) && !is.na(unscaled$error)) {
    rlang::abort(
      paste("The unscaled criterion needs the FDA mixed model, which failed:", unscaled$error),
      class = c(
        "pknca_error_be_fda_model_unavailable",
        "pknca_error_be_fda_model",
        "pknca_error_be_not_estimable"
      )
    )
  }
  invisible(unscaled)
}

# Dispatch to the decider for a regulator's scaling type.  The expanding-limits
# frameworks decide each endpoint by its `endpoint_rule` (see
# .be_endpoint_rules()).  The descriptive framework makes no decision.
.be_decide <- function(est, wv, reg, alpha, unscaled = est, endpoint_rule = NA_character_) {
  if (!reg$decision) {
    return(list(
      limit_lower = NA_real_, limit_upper = NA_real_, criterion = NA_real_, pass = NA, report = est,
      rule = NA_character_
    ))
  }
  switch(
    reg$scaling,
    none = .be_abe(est, wv, reg, alpha, unscaled),
    abel =
      switch(
        endpoint_rule,
        abel = .be_abel(est, wv, reg, alpha, unscaled),
        pe = .be_pe(est, wv, reg, alpha, unscaled),
        abe = .be_abe(est, wv, reg, alpha, unscaled)
      ),
    rsabe = .be_rsabe(est, wv, reg, alpha, unscaled),
    ntid = .be_ntid(est, wv, reg, alpha, unscaled),
    hvntid = .be_hvntid(est, wv, reg, alpha, unscaled)
  )
}

# The acceptance rule of an expanding-limits framework for each endpoint, as a
# character vector named by endpoint: "abel" (widened limits on the confidence
# interval) for the endpoints that widen, "pe" (the point estimate alone) for
# the endpoints the framework judges by the point estimate, and "abe"
# (80.00-125.00% on the confidence interval) otherwise.  The endpoints that
# widen are those judged like the group the framework widens (when
# `widen_default` is TRUE; see .be_endpoint_like()) and those in
# `widen_endpoints`.  Endpoints that name no PKNCA parameter, and are not in
# `widen_endpoints`, are listed in the "unclassified" attribute when the
# framework's own rules could apply to them.  Other frameworks get NA for every
# endpoint.
.be_endpoint_rules <- function(endpoints, reg, widen_endpoints = NULL,
                               widen_default = TRUE) {
  endpoints <- unique(as.character(endpoints))
  rules <- stats::setNames(rep(NA_character_, length(endpoints)), endpoints)
  if (!identical(reg$scaling, "abel")) {
    return(rules)
  }
  like <- vapply(endpoints, .be_endpoint_like, character(1), USE.NAMES = FALSE)
  named <- endpoints %in% widen_endpoints
  pe_only <- vapply(
    endpoints, .be_endpoint_matches_group, logical(1),
    group = reg$pe_only_like, USE.NAMES = FALSE
  )
  widen <- (widen_default & !pe_only & like %in% reg$widen_like) | named
  rules[] <- ifelse(widen, "abel", ifelse(pe_only, "pe", "abe"))
  own_rules_apply <- widen_default || length(reg$pe_only_like) > 0
  attr(rules, "unclassified") <-
    if (own_rules_apply) endpoints[is.na(like) & !named] else character()
  rules
}

# Concepts of PKNCA parameters that the bioequivalence guidances judge like
# Cmax or like AUC (see be_regulator() for the guidance sections).  Companion
# parameters without a calculation function of their own (such as the sparse
# AUC standard errors and degrees of freedom) are excluded below.
.be_concept_like_map <- c(
  peak_conc = "cmax",
  min_conc = "cmax",
  trough_conc = "cmax",
  peak_excretion_rate = "cmax",
  auc = "auc",
  average_conc = "auc",
  excreted_amount = "auc",
  excreted_fraction = "auc"
)

# Concepts of PKNCA parameters judged like Cmin/Ctrough under Health Canada
# steady-state section 2.1.1.1 (the notice names Cmin; Ctrough is judged like
# it by PKNCA's choice).
.be_cmin_concepts <- c("min_conc", "trough_conc")

# Registered PKNCA parameters judged like `like` ("cmax", "cmin", or "auc"),
# derived from the parameter classification and excluding companion outputs
# that have no calculation function of their own (sparse SE and df companions).
.be_like_params <- function(like) {
  checkmate::assert_choice(like, choices = c("cmax", "cmin", "auc"))
  concepts <-
    if (identical(like, "cmin")) {
      .be_cmin_concepts
    } else {
      names(.be_concept_like_map)[.be_concept_like_map == like]
    }
  all_concepts <- parameter_classification()$concept
  candidates <- names(all_concepts)[all_concepts %in% concepts]
  all_intervals <- get.interval.cols()
  funs <- vapply(
    X = all_intervals[candidates],
    FUN = interval_col_fun,
    FUN.VALUE = NA_character_
  )
  candidates[!is.na(funs)]
}

.be_cmax_like_params <- function() {
  .be_like_params("cmax")
}

.be_cmin_like_params <- function() {
  .be_like_params("cmin")
}

.be_auc_like_params <- function() {
  .be_like_params("auc")
}

# Whether `endpoint` (by PKNCA name or CDISC PPTESTCD code) names any
# parameter in the `group` set (`"cmax"`, `"cmin"`, or `"auc"`).
.be_endpoint_matches_group <- function(endpoint, group) {
  params <- .be_endpoint_parameters(endpoint)
  if (length(params) == 0L || length(group) == 0L) {
    return(FALSE)
  }
  target <- unlist(lapply(group, .be_like_params), use.names = FALSE)
  any(params %in% target)
}

# Whether an endpoint is judged like Cmax ("cmax"), like AUC ("auc"), or like
# neither ("other"), from the PKNCA parameter it names directly or by its CDISC
# PPTESTCD code; NA when it names no PKNCA parameter.
.be_endpoint_like <- function(endpoint) {
  params <- .be_endpoint_parameters(endpoint)
  if (length(params) == 0) {
    return(NA_character_)
  }
  like <- c(
    if (any(params %in% .be_cmax_like_params())) "cmax",
    if (any(params %in% .be_auc_like_params())) "auc"
  )
  if (length(like) == 1) like else "other"
}

# The PKNCA parameters an endpoint names: the parameter of that name, or else
# the parameters whose CDISC PPTESTCD code it is (several parameters can share
# a code, such as the dense and sparse AUClast).
.be_endpoint_parameters <- function(endpoint) {
  all_intervals <- get.interval.cols()
  if (endpoint %in% names(all_intervals)) {
    return(endpoint)
  }
  names(all_intervals)[vapply(all_intervals, .be_has_cdisc_code, logical(1), code = endpoint)]
}

# Whether an add.interval.col() specification has the CDISC PPTESTCD code
# `code` (in any of its dense, sparse, or route variants).
.be_has_cdisc_code <- function(spec, code) {
  code %in% cdisc_value_variants(spec$pptestcd_cdisc)
}

# Check `widen_endpoints` and `widen_default` against the endpoints assessed
# and the framework.  Both change only the expanding-limits frameworks, so
# changing them for another framework is an error.
.be_check_widening <- function(widen_endpoints, widen_default, endpoints, reg = NULL) {
  checkmate::assert_flag(widen_default)
  checkmate::assert_character(widen_endpoints, any.missing = FALSE, unique = TRUE, null.ok = TRUE)
  unknown <- setdiff(widen_endpoints, endpoints)
  if (length(unknown) > 0) {
    rlang::abort(
      sprintf(
        "`widen_endpoints` names endpoints that are not assessed: %s.",
        paste(unknown, collapse = ", ")
      ),
      class = "pknca_error_be_widen_endpoints_unknown"
    )
  }
  if (!is.null(reg) && !identical(reg$scaling, "abel") && (length(widen_endpoints) > 0 || !widen_default)) {
    rlang::abort(
      sprintf(
        "`widen_endpoints` and `widen_default` apply to the expanding-limits frameworks (EMA, HC, and GCC), not %s.",
        reg$name
      ),
      class = "pknca_error_be_widen_endpoints_not_abel"
    )
  }
  invisible(widen_endpoints)
}

# Find a column name: use `given` if supplied, otherwise the first of
# `candidates` present in the data.
.be_find_col <- function(given, data, candidates, what, required = TRUE) {
  # The subject column of a PKNCAresults object without groups is
  # character(0):  no column is given, so the candidates are searched
  if (length(given) == 0) {
    given <- NULL
  }
  abort_check(
    checkmate::check_string(given, na.ok = TRUE, null.ok = TRUE),
    what,
    class = "pknca_error_be_column_invalid"
  )
  if (!is.null(given) && !is.na(given)) {
    checkmate::assert_choice(given, choices = names(data))
    return(given)
  }
  hit <- candidates[candidates %in% names(data)]
  if (length(hit) >= 1) {
    return(hit[1])
  }
  if (required) {
    rlang::abort(
      sprintf(
        "Could not determine the %s column; supply it explicitly (tried: %s).",
        what, paste(candidates, collapse = ", ")
      ),
      class = paste0("pknca_error_be_", what, "_column_not_found")
    )
  }
  NA_character_
}


# Tolerance below `min_df` when `min_df > 0` in `.be_check_contrast_df()`.
# Satterthwaite degrees of freedom come from an iterative REML fit, so a
# design with essentially 1 degree of freedom can land slightly below 1 or
# vary across platforms by a small amount.
.be_min_df_tolerance <- 1e-3

# Stop when the confidence interval of the test-versus-reference contrast has
# no usable degrees of freedom (not finite, non-positive, or more than
# `.be_min_df_tolerance` below `min_df` when `min_df > 0`); its interval would
# be NaN or unidentifiable.
.be_check_contrast_df <- function(df, test_level, reference_value,
                                  model_desc, min_df = 0) {
  if (length(df) != 1L || !is.finite(df)) {
    rlang::abort(
      sprintf(
        paste(
          "The confidence interval of treatment '%s' versus '%s' cannot be",
          "estimated: the %s gives no finite degrees of freedom."
        ),
        test_level, reference_value, model_desc
      ),
      class = c(
        "pknca_error_be_contrast_no_df",
        "pknca_error_be_no_df",
        "pknca_error_be_not_estimable"
      )
    )
  }
  too_small <-
    if (min_df > 0) {
      df < min_df - .be_min_df_tolerance
    } else {
      df <= 0
    }
  if (too_small) {
    rlang::abort(
      sprintf(
        paste(
          "The confidence interval of treatment '%s' versus '%s' cannot be",
          "estimated: the %s gives %s degrees of freedom",
          "(too few observations)."
        ),
        test_level, reference_value, model_desc, format(df)
      ),
      class = c(
        "pknca_error_be_contrast_no_df",
        "pknca_error_be_no_df",
        "pknca_error_be_not_estimable"
      )
    )
  }
  invisible(df)
}

# Build a treatment factor with `reference_value` as its first level and
# explicit treatment contrasts so model fits do not depend on
# `options("contrasts")`.  Converting through `as.character()` preserves
# numeric-looking levels (such as "0" and "1").  When `drop` is FALSE and `x`
# is already a factor, its existing levels are kept.  `contrasts = FALSE`
# leaves the contrasts unset, for the data that `be_dataset()` returns; the
# fitting paths set them.
.be_trt_factor <- function(x, reference_value, drop = FALSE,
                           contrasts = TRUE) {
  ref <- as.character(reference_value)
  x_chr <- as.character(x)
  out <-
    if (!drop && is.factor(x)) {
      stats::relevel(factor(x_chr, levels = levels(x)), ref = ref)
    } else {
      stats::relevel(factor(x_chr), ref = ref)
    }
  if (contrasts && nlevels(out) >= 2) {
    # Pass the matrix so contrast columns carry the level names on every
    # supported R version.
    stats::contrasts(out) <- stats::contr.treatment(levels(out))
  }
  out
}

# Set explicit treatment contrasts on unordered modeling factor columns in
# `data` (`.trt`, `.sequence`, `.period`, unordered `.cov_*` columns without
# explicit contrasts, and `.subject` when `include_subject` is TRUE) so model
# fits and numerical optimizers do not depend on `options("contrasts")`.
.be_set_factor_contrasts <- function(data, include_subject = FALSE) {
  design_cols <- c(
    ".trt", ".sequence", ".period",
    if (include_subject) ".subject"
  )
  cov_cols <- grep("^\\.cov_", names(data), value = TRUE)
  for (nm in intersect(c(design_cols, cov_cols), names(data))) {
    col <- data[[nm]]
    if (!is.factor(col) || is.ordered(col) || nlevels(col) < 2) {
      next
    }
    if (nm %in% design_cols || is.null(attr(col, "contrasts"))) {
      # Pass the matrix so contrast columns carry the level names on every
      # supported R version.
      stats::contrasts(data[[nm]]) <- stats::contr.treatment(levels(col))
    }
  }
  data
}

# Prepare `ds_ep` for fitting or extraction by ensuring `.trt` (reference
# level first) and the other unordered modeling factors carry explicit
# treatment contrasts.  Unused levels of `.sequence` and `.period` are dropped
# first so model frames do not drop their contrasts.
.be_prepare_model_data <- function(ds_ep) {
  if (".trt" %in% names(ds_ep) && nlevels(ds_ep$.trt) >= 1) {
    ds_ep$.trt <- .be_trt_factor(ds_ep$.trt, levels(ds_ep$.trt)[1])
  }
  for (nm in intersect(c(".sequence", ".period"), names(ds_ep))) {
    if (is.factor(ds_ep[[nm]])) {
      ds_ep[[nm]] <- droplevels(ds_ep[[nm]])
    }
  }
  .be_set_factor_contrasts(ds_ep)
}

# Contrast vector for `test_level` minus `reference_value` in the columns of
# the fixed-effects design matrix defined by `terms_obj` and `data`, built
# from two model-matrix rows that differ only in `.trt` rather than by
# pasting coefficient names.
.be_trt_contrast_vec <- function(terms_obj, data, test_level, reference_value,
                                 contrasts_arg = NULL, xlev = NULL) {
  ref <- as.character(reference_value)
  test <- as.character(test_level)
  if (nrow(data) == 0L || !(".trt" %in% names(data))) {
    rlang::abort(
      paste(
        "Cannot build a treatment contrast vector without a non-empty model",
        "frame containing `.trt`."
      ),
      class = c(
        "pknca_error_be_trt_not_estimable",
        "pknca_error_be_not_estimable"
      )
    )
  }
  trt_levels <-
    if (!is.null(xlev) && ".trt" %in% names(xlev)) {
      xlev[[".trt"]]
    } else {
      levels(data$.trt)
    }
  if (!(ref %in% trt_levels) || !(test %in% trt_levels)) {
    rlang::abort(
      sprintf(
        paste(
          "Cannot build treatment contrast '%s' versus '%s':",
          "level not present in the model."
        ),
        test, ref
      ),
      class = c(
        "pknca_error_be_trt_not_estimable",
        "pknca_error_be_not_estimable"
      )
    )
  }
  nd <- data[c(1L, 1L), , drop = FALSE]
  nd$.trt <- factor(c(ref, test), levels = trt_levels)
  if (!is.null(attr(data$.trt, "contrasts"))) {
    stats::contrasts(nd$.trt) <- attr(data$.trt, "contrasts")
  }
  mm <- stats::model.matrix(
    stats::delete.response(terms_obj),
    data = nd,
    contrasts.arg = contrasts_arg,
    xlev = xlev
  )
  drop(mm[2L, , drop = FALSE] - mm[1L, , drop = FALSE])
}

# TRUE when contrast vector `cvec` lies in the row space of design matrix `X`
# (i.e. is estimable) given the full-rank column indices `keep`.
.be_contrast_estimable <- function(X, cvec, keep) {
  p <- ncol(X)
  if (length(keep) == p) {
    return(TRUE)
  }
  if (length(keep) == 0L) {
    return(all(cvec == 0))
  }
  drop_idx <- setdiff(seq_len(p), keep)
  coef_drop <- qr.coef(
    qr(X[, keep, drop = FALSE]),
    X[, drop_idx, drop = FALSE]
  )
  diff_val <- cvec[drop_idx] - drop(crossprod(coef_drop, cvec[keep]))
  # Scaled by the design so that a large-valued covariate column does not
  # turn the least-squares rounding error into a false "not estimable"
  tol <- 1e-10 * max(1, max(abs(cvec))) * max(1, max(abs(X[, keep])))
  all(is.finite(diff_val)) && max(abs(diff_val)) <= tol
}

# Build the covariate-free fixed-effects design matrix of `ds_ep` (from
# .be_model_formula()), its full-rank column indices `keep`, each test-arm
# contrast vector versus the reference, and whether each contrast is estimable
# separately from the design's period and sequence terms.
.be_design_trt_contrasts <- function(ds_ep) {
  ds_nocov <- ds_ep[, !startsWith(names(ds_ep), ".cov_"), drop = FALSE]
  fixed <- .be_model_formula(ds_nocov, random = FALSE)
  rhs_terms <- stats::delete.response(stats::terms(fixed))
  mf <- stats::model.frame(rhs_terms, data = ds_nocov)
  trms <- stats::terms(mf)
  X_full <- stats::model.matrix(trms, data = mf)
  qx <- qr(X_full)
  keep <- sort(qx$pivot[seq_len(qx$rank)])
  ref_level <- levels(ds_nocov$.trt)[1L]
  test_levels <- levels(ds_nocov$.trt)[-1L]
  cvecs <- stats::setNames(
    vector("list", length(test_levels)),
    test_levels
  )
  estimable <- stats::setNames(logical(length(test_levels)), test_levels)
  for (tl in test_levels) {
    cvec <- .be_trt_contrast_vec(
      trms, mf, test_level = tl, reference_value = ref_level
    )
    cvecs[[tl]] <- cvec
    estimable[[tl]] <- .be_contrast_estimable(X_full, cvec, keep)
  }
  list(
    X_full = X_full,
    keep = keep,
    ref_level = ref_level,
    cvecs = cvecs,
    estimable = estimable
  )
}

# Identify treatment contrasts in `ds_ep` that cannot be separated from the
# period (and sequence) terms of the design model.  Returns NULL when no
# contrast is aliased (including parallel designs with one observation per
# subject and single-period designs), or list(aliased, ref_level).
.be_trt_aliased_period <- function(ds_ep) {
  if (
    nrow(ds_ep) == 0L ||
      nlevels(droplevels(ds_ep$.trt)) < 2L ||
      .be_is_parallel(ds_ep) ||
      nlevels(droplevels(ds_ep$.period)) <= 1L
  ) {
    return(NULL)
  }
  des <- .be_design_trt_contrasts(ds_ep)
  aliased <- names(des$estimable)[!des$estimable]
  if (length(aliased) == 0L) {
    return(NULL)
  }
  list(aliased = aliased, ref_level = des$ref_level)
}

# Format the endpoint and comparison prefix shared by reported-ratio warnings.
.be_comparison_prefix <- function(arms, ref_level, endpoint = "") {
  pair_str <- sprintf(
    "%s vs '%s'",
    paste(sprintf("'%s'", arms), collapse = ", "),
    ref_level
  )
  if (nzchar(endpoint)) {
    sprintf("Endpoint '%s' (%s)", endpoint, pair_str)
  } else {
    sprintf("Treatment comparison (%s)", pair_str)
  }
}

# Signal `pknca_warning_be_trt_aliased_period` naming `endpoint` (when
# non-empty) and the aliased treatment comparison(s) against `ref_level`.
.be_warn_trt_aliased_period <- function(aliased, ref_level, endpoint = "") {
  rlang::warn(
    sprintf(
      paste(
        "%s: treatment cannot be separated from period, so the reported ratio",
        "includes any period effect (for example, every subject has the same",
        "sequence)."
      ),
      .be_comparison_prefix(aliased, ref_level, endpoint = endpoint)
    ),
    class = "pknca_warning_be_trt_aliased_period"
  )
}

# Signal `warn_fn` for each record in `records` whose endpoint and test arm(s)
# (under `arm_field`) have a finite reported ratio in `tbl`.
.be_signal_reported_warnings <- function(tbl, records, arm_field, warn_fn) {
  if (
    is.null(records) ||
      length(records) == 0L ||
      nrow(tbl) == 0L
  ) {
    return(invisible(NULL))
  }
  tbl_ep <- as.character(tbl$endpoint)
  tbl_test <- as.character(tbl$test)
  tbl_ok <- is.finite(tbl$gmr_percent)
  for (entry in records) {
    arms <- entry[[arm_field]]
    ep <- entry$endpoint
    if (is.null(ep) || is.na(ep)) {
      ep_rows <- tbl_test %in% arms & tbl_ok
      if (!any(ep_rows)) {
        next
      }
      for (e_i in unique(tbl_ep[ep_rows])) {
        mask <-
          if (is.na(e_i)) {
            is.na(tbl_ep) & tbl_ok
          } else {
            !is.na(tbl_ep) & tbl_ep == e_i & tbl_ok
          }
        reported <- arms[arms %in% tbl_test[mask]]
        warn_fn(
          reported, entry$ref_level,
          endpoint = if (is.na(e_i)) "" else e_i
        )
      }
    } else {
      mask <- !is.na(tbl_ep) & tbl_ep == ep & tbl_ok
      reported <- arms[arms %in% tbl_test[mask]]
      if (length(reported) > 0L) {
        warn_fn(reported, entry$ref_level, endpoint = ep)
      }
    }
  }
  invisible(NULL)
}

# Signal `pknca_warning_be_trt_aliased_period` for each aliasing record in
# `aliased_period` whose endpoint and test arm(s) have a finite reported ratio
# in `tbl`.
.be_signal_aliased_period <- function(tbl, aliased_period) {
  .be_signal_reported_warnings(
    tbl, aliased_period, "aliased", .be_warn_trt_aliased_period
  )
}

# Signal `pknca_warning_be_isc_period_unbalanced` naming `endpoint` (when
# non-empty), the comparison `arm` against `ref_level`, the `periods` whose
# net weights in the intra-subject contrast estimate do not cancel, and the
# affected `quantity` (`"the ratio"` for RSABE, `"the scaled criterion"` for
# NTID).
.be_warn_isc_period_unbalanced <- function(arm, ref_level, periods,
                                           endpoint = "",
                                           quantity = "the ratio") {
  period_str <- paste(periods, collapse = ", ")
  period_label <- ngettext(
    length(periods),
    sprintf("period %s", period_str),
    sprintf("periods %s", period_str)
  )
  rlang::warn(
    sprintf(
      paste(
        "%s: period effects do not cancel in the intra-subject contrast",
        "estimate (non-zero net weight for %s), so %s may carry a",
        "period effect."
      ),
      .be_comparison_prefix(arm, ref_level, endpoint = endpoint),
      period_label,
      quantity
    ),
    class = "pknca_warning_be_isc_period_unbalanced"
  )
}

# Signal `pknca_warning_be_isc_period_unbalanced` for each record in
# `isc_period_unbalanced` whose endpoint and test arm used the intra-subject
# contrast estimate (`uses_isc` is TRUE for that row of `tbl`).  `quantity`
# names the affected number (`"the ratio"` for RSABE, `"the scaled criterion"`
# for NTID).
.be_signal_isc_period_unbalanced <- function(tbl, isc_period_unbalanced,
                                             uses_isc,
                                             quantity = "the ratio") {
  if (
    is.null(isc_period_unbalanced) ||
      length(isc_period_unbalanced) == 0L ||
      nrow(tbl) == 0L ||
      !any(uses_isc)
  ) {
    return(invisible(NULL))
  }
  tbl_ep <- as.character(tbl$endpoint)
  tbl_test <- as.character(tbl$test)
  for (entry in isc_period_unbalanced) {
    if (length(entry$periods) == 0L) {
      next
    }
    ep <- entry$endpoint
    arm_match <- !is.na(tbl_test) & tbl_test == entry$arm & uses_isc
    if (is.null(ep) || is.na(ep)) {
      if (!any(arm_match)) {
        next
      }
      for (e_i in unique(tbl_ep[arm_match])) {
        .be_warn_isc_period_unbalanced(
          entry$arm, entry$ref_level, entry$periods,
          endpoint = if (is.na(e_i)) "" else e_i,
          quantity = quantity
        )
      }
    } else if (any(!is.na(tbl_ep) & tbl_ep == ep & arm_match)) {
      .be_warn_isc_period_unbalanced(
        entry$arm, entry$ref_level, entry$periods,
        endpoint = ep, quantity = quantity
      )
    }
  }
  invisible(NULL)
}

# Upper bound on the column count of the fixed-effects ANOVA design matrix for
# repeated-measures `ds_ep`.  When complete rows exceed this bound, residual
# degrees of freedom are strictly positive without running `lm()`.
.be_anova_max_params <- function(ds_ep) {
  n_subj <- nlevels(droplevels(as.factor(ds_ep$.subject)))
  n_per <- nlevels(droplevels(as.factor(ds_ep$.period)))
  n_trt <- nlevels(droplevels(as.factor(ds_ep$.trt)))
  p <- 1L + max(n_subj - 1L, 0L) + max(n_per - 1L, 0L) + max(n_trt - 1L, 0L)
  cov_cols <- grep("^\\.cov_", names(ds_ep), value = TRUE)
  for (nm in cov_cols) {
    col <- ds_ep[[nm]]
    if (is.factor(col) || is.character(col)) {
      p <- p + max(nlevels(droplevels(as.factor(col))) - 1L, 0L)
    } else {
      p <- p + NCOL(col)
    }
  }
  p
}

# Stop with the fixed-effects ANOVA error (`pknca_error_be_trt_not_estimable`
# when the treatment contrast is aliased, `pknca_error_be_contrast_no_df`
# otherwise) when a crossover dataset `ds_ep` leaves zero residual degrees of
# freedom in the fixed-effects design with a subject effect.  Parallel designs
# (single-period or repeated-measures such as RR/TT, where no subject crosses
# over) and degenerate inputs return NULL so each model's own error path
# handles them.
.be_check_within_df <- function(ds_ep) {
  trt_fac <- as.factor(ds_ep$.trt)
  if (
    nlevels(droplevels(trt_fac)) < 2L ||
      .be_is_parallel(ds_ep) ||
      .be_no_crossover(ds_ep$.trt, ds_ep$.subject) ||
      !all(is.finite(ds_ep$.logval))
  ) {
    return(invisible(NULL))
  }
  if (!(".period" %in% names(ds_ep))) {
    ds_ep$.period <- factor(1L)
  }
  cov_cols <- grep("^\\.cov_", names(ds_ep), value = TRUE)
  complete_rows <-
    !anyNA(ds_ep$.subject) &&
    !anyNA(ds_ep$.trt) &&
    (nlevels(droplevels(as.factor(ds_ep$.period))) <= 1L ||
      !anyNA(ds_ep$.period)) &&
    !any(vapply(ds_ep[cov_cols], anyNA, logical(1)))
  if (complete_rows && nrow(ds_ep) > .be_anova_max_params(ds_ep)) {
    return(invisible(NULL))
  }
  ref_level <- levels(trt_fac)[1L]
  test_levels <- setdiff(levels(droplevels(trt_fac)), ref_level)
  fit <- tryCatch(
    .be_anova_fit(ds_ep, reference_value = ref_level),
    pknca_error_be_trt_not_estimable = .be_fda_null
  )
  if (is.null(fit)) {
    return(invisible(NULL))
  }
  df <- fit$df.residual
  if (!is.finite(df) || df > 0) {
    return(invisible(NULL))
  }
  .be_trt_contrast(fit, test_levels[1L], ref_level)
  .be_check_contrast_df(df, test_levels[1L], ref_level, "fixed-effects ANOVA")
}

# Append endpoint-stamped warning records from `entries` onto `records`.
.be_append_endpoint_records <- function(records, entries, ep) {
  if (is.null(entries)) {
    return(records)
  }
  for (entry in entries) {
    entry$endpoint <- ep
    records[[length(records) + 1L]] <- entry
  }
  records
}

# Extract the log-scale treatment contrast (`test_level` minus
# `reference_value`), its variance, standard error, and degrees of freedom
# from a fitted `lm` model using a contrast vector applied to `coef()` and
# `vcov()`.
.be_trt_contrast <- function(model, test_level, reference_value) {
  mf <- stats::model.frame(model)
  cvec <- .be_trt_contrast_vec(
    stats::terms(model),
    data = mf,
    test_level = test_level,
    reference_value = reference_value,
    contrasts_arg = model$contrasts,
    xlev = model$xlevels
  )
  X <- stats::model.matrix(model)
  beta <- stats::coef(model)
  keep <- which(!is.na(beta))
  if (!.be_contrast_estimable(X, cvec, keep)) {
    rlang::abort(
      sprintf(
        paste(
          "The effect of treatment '%s' is not estimable;",
          "it is aliased with a design term or covariate."
        ),
        as.character(test_level)
      ),
      class = c(
        "pknca_error_be_trt_not_estimable",
        "pknca_error_be_not_estimable"
      )
    )
  }
  c_keep <- cvec[keep]
  vc <- stats::vcov(model)[keep, keep, drop = FALSE]
  est <- sum(c_keep * beta[keep])
  var <- drop(crossprod(c_keep, vc %*% c_keep))
  list(
    estimate = est,
    variance = var,
    se = sqrt(var),
    df = model$df.residual
  )
}

# Fit the fixed-effects ANOVA linear model (EMA Method A) on `work`.
# Repeated-measures designs include `.subject` as a fixed effect (sequence is
# nested in subject and omitted), while parallel designs (one observation per
# subject) omit `.subject` and `.period`.  `context`, when given, names the
# comparison in covariate aliasing errors.
.be_anova_fit <- function(work, reference_value = levels(work$.trt)[1],
                          context = NULL) {
  if (is.null(context)) {
    context <- attr(work, "be_comparison_context")
  }
  w <- work
  ref <- as.character(reference_value)
  ok <- !is.na(w$.logval) & is.finite(w$.logval) & !is.na(w$.trt)
  present <- unique(as.character(w$.trt[ok]))
  if (
    nrow(w) == 0L ||
      length(ref) != 1L ||
      is.na(ref) ||
      !(ref %in% present) ||
      length(present) < 2L
  ) {
    rlang::abort(
      sprintf(
        paste(
          "The fixed-effects ANOVA needs finite observations for reference",
          "'%s' and at least one test formulation."
        ),
        if (length(ref) == 1L && !is.na(ref)) ref else "NA"
      ),
      class = c(
        "pknca_error_be_trt_not_estimable",
        "pknca_error_be_not_estimable"
      )
    )
  }
  w$.trt <- .be_trt_factor(w$.trt, ref, drop = TRUE)
  w$.subject <- droplevels(as.factor(w$.subject))
  w$.period <- droplevels(w$.period)
  w <- .be_set_factor_contrasts(w, include_subject = TRUE)
  design_terms <-
    if (.be_is_parallel(w)) {
      ".trt"
    } else if (nlevels(w$.period) > 1) {
      c(".subject", ".period", ".trt")
    } else {
      c(".subject", ".trt")
    }
  covariate_terms <- .be_covariate_terms(w)
  if (length(covariate_terms) > 0) {
    # A covariate estimable across all arms can be aliased within one pair;
    # lm() would then drop it for that test level only.  A subject-level
    # covariate is absorbed by the subject fixed effect, which still adjusts
    # for it, so the check leaves `.subject` out.
    .be_check_covariates_estimable(
      w, c(setdiff(design_terms, ".subject"), covariate_terms),
      context = context
    )
  }
  fit_formula <- stats::reformulate(
    c(design_terms, covariate_terms),
    response = ".logval"
  )
  fit <- tryCatch(stats::lm(fit_formula, data = w), error = identity)
  if (inherits(fit, "error")) {
    .be_abort_model_failed(
      fit, w,
      model = "The linear model (stats::lm())",
      class = "pknca_error_be_lm_failed"
    )
  }
  fit
}

# Extract the fixed-effects ANOVA geometric mean ratio and confidence interval
# for `test_level` versus `reference_value` from a fitted `lm` model.
.be_anova_contrast_est <- function(model, reference_value, test_level, alpha) {
  ctr <- .be_trt_contrast(model, test_level, reference_value)
  est <- ctr$estimate
  se <- ctr$se
  df <- ctr$df
  .be_check_contrast_df(df, test_level, reference_value, "fixed-effects ANOVA")
  ci <- exp(est + c(-1, 1) * stats::qt(1 - alpha / 2, df) * se) * 100
  list(
    pe_log = est, se = se, df = df, n = NA_integer_,
    gmr_percent = exp(est) * 100, ci_lower = ci[1], ci_upper = ci[2]
  )
}

# TRUE when `model` is a fitted parallel-design `lm` over the same rows,
# treatments, and covariates as `ds_ep` with no extra design terms (such as
# `.period` or `.sequence`), so a two-arm parallel contrast can reuse
# `fit$model` instead of refitting the same model.
.be_anova_model_matches <- function(model, ds_ep) {
  if (!inherits(model, "lm") || !.be_is_parallel(ds_ep)) {
    return(FALSE)
  }
  mf <- stats::model.frame(model)
  cov_cols <- grep("^\\.cov_", names(ds_ep), value = TRUE)
  expected_terms <- attr(
    stats::terms(
      stats::reformulate(
        c(".trt", if (length(cov_cols) > 0L) paste0("`", cov_cols, "`")),
        response = ".logval"
      )
    ),
    "term.labels"
  )
  nrow(mf) == nrow(ds_ep) &&
    setequal(attr(stats::terms(model), "term.labels"), expected_terms) &&
    identical(model$xlevels[[".trt"]], levels(droplevels(ds_ep$.trt))) &&
    identical(as.character(mf$.trt), as.character(ds_ep$.trt)) &&
    isTRUE(all.equal(
      mf[, cov_cols, drop = FALSE],
      ds_ep[, cov_cols, drop = FALSE],
      check.attributes = FALSE
    )) &&
    isTRUE(all.equal(unname(mf$.logval), unname(ds_ep$.logval)))
}

# Single calculation pipeline -------------------------------------------------
#
# be_assess()/be_compare() are thin public verbs over be_fit_models(), the
# coordinator, which runs one ordered path per endpoint:
#   be_dataset -> be_fit_model_single (-> be_fit_model_<type>)
#     -> be_extract_param (-> be_extract_param_<type>) -> be_table
# Primary model fitting happens in be_fit_model_<type>; be_extract_param() also
# fits the fixed-subject ANOVA contrast and lmer arm-mean model for
# repeated-measures "anova"/"isc" and the FDA within-formulation variances; all
# regulator decisions happen in be_table (which calls the .be_* deciders).

# NCA parameters that are not log-normal exposure metrics, for which the
# log-transformed average-BE model is inappropriate (be_dataset() warns).
.be_nonlognormal_params <- c(
  "tmax", "tlst", "tlag", "tmin", "tlast", "tfirst", "tmax.last",
  "half.life", "lambda.z", "lambda.z.n.points", "lambda.z.time.first",
  "span.ratio", "r.squared", "adj.r.squared"
)

#' Build and validate a bioequivalence dataset
#'
#' `be_dataset()` prepares a noncompartmental result for bioequivalence
#' calculation: it accepts a `PKNCAresults` object or a tidy long data.frame,
#' resolves the value column, filters to the requested `endpoints`, drops
#' excluded/invalid rows, detects the subject/sequence/period columns,
#' validates the reference, and sets the reference formulation as the first
#' factor level.  It standardizes the modeling columns (`.subject`,
#' `.sequence`, `.period`, `.trt`, `.logval`) used by the downstream fitters.
#'
#' The endpoint value is taken from the `PPSTRES` column when present, otherwise
#' `PPORRES`.  The measurement units are read from the matching units column --
#' `PPSTRESU` for `PPSTRES`, or `PPORRESU` for `PPORRES` -- which a
#' `PKNCAresults` object provides automatically; a plain data.frame supplies
#' units the same way by including the corresponding `PPSTRESU`/`PPORRESU`
#' column.  Units may differ between endpoints, but every analyzed row of a
#' given endpoint must share one unit:  more than one distinct non-`NA` unit
#' within an endpoint stops with `pknca_error_be_units_mixed` (no conversion is
#' performed), and a mix of `NA` and non-`NA` units within an endpoint stops
#' with `pknca_error_be_units_partial_missing` (a subclass of
#' `pknca_error_be_units_mixed`).  When no units column is present or all units
#' are `NA`, units are unavailable, a `pknca_warning_be_units_missing` warning
#' is signaled, and the `units` column of the assessment table is `NA`.
#'
#' The subject, period, treatment, and (when present) sequence may not be
#' missing in any row of the requested endpoints that is analyzed, and each
#' subject must have a single sequence; otherwise `be_dataset()` stops with an
#' error rather than letting a model drop those rows.  In a parallel design
#' (one row per subject and endpoint) only the subject and treatment are
#' checked, because the sequence and period enter no model.  Such data need no
#' period column: without one, they are a single period, `.period` is 1 for
#' every row, and `columns$period` is `".period"`.
#'
#' Each covariate is copied to a standardized column named `.cov_<name>`
#' (character columns become factors).  A covariate may not be one of the
#' subject, sequence, period, treatment, or value columns, and it may not be
#' missing (or, for a numeric covariate, not finite) in any row that is
#' analyzed (`pknca_error_be_covariate_missing`, with subclass
#' `pknca_error_be_covariate_not_finite` for non-finite numeric values).
#'
#' Non-positive (`<= 0`) values in the requested endpoints are dropped with a
#' `pknca_warning_be_nonpositive_dropped` warning naming the number dropped.
#' Non-reference treatment arms with no usable (positive, non-missing) values
#' across the requested endpoints are omitted from both `data` and
#' `design_rows` with a `pknca_warning_be_unusable_arms_dropped` warning
#' (combined into one warning inheriting both classes when non-positive values
#' are also dropped).  If no usable (positive, non-missing) values remain for
#' the reference formulation, `be_dataset()` stops with
#' `pknca_error_be_reference_unusable`; if no test formulations with usable
#' values remain, it stops with `pknca_error_be_no_test_levels` (both inherit
#' from `pknca_error_be_not_estimable`).
#'
#' @inheritParams be_assess
#' @returns An object of class `be_dataset`: a list with `data` (the
#'   standardized long frame for the requested endpoints, including a `.units`
#'   column and one `.cov_<name>` column per covariate), `columns` (the
#'   resolved column names, including `units` and `covariates`),
#'   `reference_value`, `test_levels`, `endpoints` (those present), and
#'   `design_rows` (the distinct subject, sequence, period, and treatment
#'   combinations of the requested endpoints for treatments with at least one
#'   usable value among the requested endpoints, including administrations of
#'   those treatments whose value is missing or non-positive, from which
#'   [be_design()] classifies the study).
#'   For the results of a sparse bootstrap (see
#'   [sparse_bootstrap()]), `data` has one row per bootstrap replicate, group,
#'   and endpoint instead of one per subject and period.
#' @family Bioequivalence
#' @export
be_dataset <- function(object, ...) {
  UseMethod("be_dataset")
}

#' @rdname be_dataset
#' @export
be_dataset.default <- function(object, reference_col, reference_value,
                               endpoints = c("cmax", "aucinf.obs", "aucinf.pred", "auclast"),
                               subject = NULL, sequence = NULL, period = NULL, covariates = NULL, ...) {
  assert_unknown_dots("be_dataset", ...)
  if (inherits(object, "PKNCAresults")) {
    assert_PKNCAresults(object)
    data <- as.data.frame(as.data.frame(object, filter_excluded = TRUE))
    if (is.null(subject)) {
      subject <- as_PKNCAconc(object)$columns$subject
    }
  } else if (is.data.frame(object)) {
    data <- as.data.frame(object)
  } else {
    rlang::abort(
      "`object` must be a PKNCAresults object or a data.frame.",
      class = "pknca_error_be_invalid_object"
    )
  }
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_subset("PPTESTCD", choices = names(data))
  checkmate::assert_string(reference_col)
  checkmate::assert_choice(reference_col, choices = names(data))
  checkmate::assert_character(endpoints, min.len = 1, any.missing = FALSE)
  checkmate::assert_character(covariates, min.len = 1, any.missing = FALSE, unique = TRUE, null.ok = TRUE)
  checkmate::assert_subset(covariates, choices = names(data))
  value_unit_cols <- .be_value_unit_cols(data)
  value_col <- value_unit_cols$value
  unit_col <- value_unit_cols$units
  subject <- .be_find_col(subject, data, c("USUBJID", "subject", "Subject", "ID", "id"), "subject")
  # Without a period column, data with one row per subject and endpoint (a
  # parallel design) are a single period.
  single_period <- .be_one_row_per_subject(
    .be_filter_endpoints(data, endpoints), subject
  )
  period <-
    .be_find_col(period, data, c("period", "Period", "PERIOD", "PER", "per"), "period", required = !single_period)
  if (is.na(period)) {
    period <- ".period"
    data[[period]] <- 1L
  }
  sequence <-
    .be_find_col(sequence, data, c("sequence", "Sequence", "SEQUENCE", "SEQ", "seq"), "sequence", required = FALSE)
  reference_value <- .be_check_reference(data, reference_col, reference_value)

  covariates <- if (is.null(covariates)) character() else covariates
  design_cols <- c(subject, sequence, period, reference_col, value_col, "PPTESTCD")
  bad_cov <- intersect(covariates, design_cols)
  if (length(bad_cov) > 0) {
    rlang::abort(
      sprintf(
        "Covariate(s) %s are design or value columns and cannot also be covariates.",
        paste(bad_cov, collapse = ", ")
      ),
      class = "pknca_error_be_covariate_design_col"
    )
  }

  data <- .be_filter_endpoints(data, endpoints)
  has_value <- .be_positive_mask(
    data, value_col, endpoints,
    reference_col = reference_col, reference_value = reference_value
  )
  design_rows <- .be_design_rows(
    data,
    has_value = has_value,
    cols = c(subject, if (!is.na(sequence)) sequence, period, reference_col),
    treatment = reference_col
  )
  data <- data[has_value, , drop = FALSE]
  rownames(data) <- NULL
  .be_check_design_cols(
    data,
    subject = subject, sequence = sequence, period = period,
    treatment = reference_col
  )
  .be_check_one_row_per_period(
    sprintf("%s for %s", data[[subject]], data$PPTESTCD), data[[period]],
    "pknca_error_be_dataset_duplicate_period",
    paste(
      "Subject(s) %s have more than one value in a period; the results may",
      "hold several intervals for an endpoint. Filter them to one interval",
      "per endpoint before the bioequivalence assessment."
    )
  )
  .be_check_one_row_per_period(
    design_rows[[subject]], design_rows[[period]],
    "pknca_error_be_dataset_design_conflict",
    paste(
      "Subject(s) %s have a period whose treatment or sequence differs",
      "between endpoints."
    )
  )
  cov_issue <- vapply(
    data[covariates], .be_covariate_issue, character(1)
  )
  bad_cov <- covariates[cov_issue != "ok"]
  if (length(bad_cov) > 0L) {
    has_not_finite <- any(cov_issue == "not_finite")
    has_missing <- any(cov_issue == "missing")
    if (has_not_finite) {
      issue_desc <-
        if (has_missing) {
          "missing values or values that are not finite"
        } else {
          "values that are not finite"
        }
      rlang::abort(
        sprintf(
          "Covariate(s) %s have %s in rows that would be analyzed.",
          paste(bad_cov, collapse = ", "),
          issue_desc
        ),
        class = c(
          "pknca_error_be_covariate_not_finite",
          "pknca_error_be_covariate_missing"
        )
      )
    }
    rlang::abort(
      sprintf(
        "Covariate(s) %s have missing values in rows that would be analyzed.",
        paste(bad_cov, collapse = ", ")
      ),
      class = "pknca_error_be_covariate_missing"
    )
  }
  .be_check_usable_treatments(data, reference_col, reference_value)
  # Only covariates requested here become standardized `.cov_` columns.
  data <- data[, !startsWith(names(data), ".cov_"), drop = FALSE]
  for (cv in covariates) {
    data[[paste0(".cov_", cv)]] <-
      if (is.character(data[[cv]])) {
        factor(data[[cv]])
      } else if (is.factor(data[[cv]])) {
        droplevels(data[[cv]])
      } else {
        data[[cv]]
      }
  }
  data$.subject <- factor(as.character(data[[subject]]))
  data$.sequence <-
    if (!is.na(sequence)) factor(as.character(data[[sequence]])) else factor(rep(NA_character_, nrow(data)))
  data$.period <- .be_period_factor(data[[period]])
  data$.trt <- .be_trt_factor(
    data[[reference_col]], reference_value, drop = TRUE, contrasts = FALSE
  )
  data$.logval <- log(data[[value_col]])
  data$.units <- if (!is.na(unit_col)) as.character(data[[unit_col]]) else NA_character_

  present <- .be_check_endpoints(data, endpoints)
  .be_check_units(data, present)
  structure(
    list(
      data = data,
      columns = list(
        subject = subject, sequence = sequence, period = period,
        treatment = reference_col, value = value_col, units = unit_col,
        covariates = covariates
      ),
      reference_value = reference_value,
      test_levels = setdiff(levels(data$.trt), reference_value),
      endpoints = present,
      design_rows = design_rows
    ),
    class = "be_dataset"
  )
}

# Keep only rows whose `PPTESTCD` matches one of the requested `endpoints`
# (PKNCA names, CDISC codes, or custom labels, matched as strings).
.be_filter_endpoints <- function(data, endpoints) {
  out <- data[as.character(data$PPTESTCD) %in% endpoints, , drop = FALSE]
  rownames(out) <- NULL
  out
}

# TRUE when each subject has at most one row per endpoint (`PPTESTCD`) in
# `data`, as in a parallel design
.be_one_row_per_subject <- function(data, subject) {
  !anyDuplicated(data[c(subject, "PPTESTCD")])
}

# The rows that define the study design: the distinct subject, sequence,
# period, and treatment combinations (`cols`) of the requested endpoints'
# rows, `data`, restricted to treatments that have at least one usable
# (`has_value`) value among the requested endpoints.  A row of an analyzed
# treatment whose value is missing or non-positive (`has_value` is FALSE)
# still counts when its design columns are complete, so an unestimable
# administration inside an analyzed arm does not change the design.
.be_design_rows <- function(data, has_value, cols, treatment) {
  trt <- as.character(data[[treatment]])
  usable_trts <- unique(trt[has_value & !is.na(trt)])
  keep <- has_value |
    (stats::complete.cases(data[cols]) & trt %in% usable_trts)
  rows <- droplevels(unique(data[keep, cols, drop = FALSE]))
  rownames(rows) <- NULL
  rows
}

# Stop when a design column (subject, sequence, period, or treatment) is
# missing in a row that would be analyzed, or when a subject has more than one
# sequence.  The model fits would otherwise drop those rows while the subject
# counts still include them.  `data` holds the rows of the requested endpoints,
# and `sequence` is NA when the data have no sequence column.  In a parallel
# design (one row per subject and endpoint) the sequence and period do not
# enter any model, so only the subject and treatment are checked.
.be_check_design_cols <- function(data, subject, sequence, period, treatment) {
  parallel <- .be_one_row_per_subject(data, subject)
  cols <-
    if (parallel) {
      c(subject, treatment)
    } else {
      c(subject, if (!is.na(sequence)) sequence, period, treatment)
    }
  missing_cols <- cols[vapply(data[cols], anyNA, logical(1))]
  if (length(missing_cols) > 0) {
    rlang::abort(
      sprintf(
        "Design column(s) %s have missing values in rows that would be analyzed.",
        paste(missing_cols, collapse = ", ")
      ),
      class = "pknca_error_be_design_missing"
    )
  }
  if (!parallel && !is.na(sequence)) {
    labels <- unique(data[c(subject, sequence)])
    multi <- unique(labels[[subject]][duplicated(labels[[subject]])])
    if (length(multi) > 0) {
      rlang::abort(
        sprintf("Subject(s) %s have more than one sequence.", paste(multi, collapse = ", ")),
        class = "pknca_error_be_sequence_inconsistent"
      )
    }
  }
  invisible(data)
}

# Classify a covariate vector in analyzed rows: "not_finite" when a covariate
# stored as numbers (including Date, POSIXct, and difftime) has a non-finite
# value (Inf, -Inf, or NaN), "missing" when it has NA, or "ok".
.be_covariate_issue <- function(x) {
  xx <- unclass(x)
  if (is.numeric(xx) && any(is.infinite(xx) | is.nan(xx))) {
    "not_finite"
  } else if (anyNA(x)) {
    "missing"
  } else {
    "ok"
  }
}

# The value column (PPSTRES when present, otherwise PPORRES) and the units
# column matching it (PKNCAresults provides PPSTRESU / PPORRESU).  The units
# may be absent, in which case they are unavailable (NA).
.be_value_unit_cols <- function(data) {
  value_col <-
    if ("PPSTRES" %in% names(data)) {
      "PPSTRES"
    } else if ("PPORRES" %in% names(data)) {
      "PPORRES"
    } else {
      rlang::abort(
        "The data must contain a `PPORRES` or `PPSTRES` column of results.",
        class = "pknca_error_be_missing_value_col"
      )
    }
  unit_col <-
    if (value_col == "PPSTRES" && "PPSTRESU" %in% names(data)) {
      "PPSTRESU"
    } else if (value_col == "PPORRES" && "PPORRESU" %in% names(data)) {
      "PPORRESU"
    } else {
      NA_character_
    }
  list(value = value_col, units = unit_col)
}

# Non-reference treatment arms in `data` that have no usable (`has_value`)
# values, when the reference and at least one test arm still have usable
# values (otherwise `.be_check_usable_treatments()` aborts).
.be_omitted_arms <- function(data, has_value, reference_col, reference_value) {
  trt <- as.character(data[[reference_col]])
  all_trts <- unique(trt[!is.na(trt)])
  usable_trts <- unique(trt[has_value & !is.na(trt)])
  has_usable_comparison <-
    reference_value %in% usable_trts &&
    length(setdiff(usable_trts, reference_value)) > 0L
  if (!has_usable_comparison) {
    return(character())
  }
  sort(setdiff(all_trts, usable_trts))
}

# Logical mask of rows with a positive, non-missing value in `value_col`.
# None of the requested `endpoints` in the data is the endpoints error.
# Signals `pknca_warning_be_nonpositive_dropped` when any rows of the
# requested `endpoints` have non-positive (<= 0) values that are dropped, and
# `pknca_warning_be_unusable_arms_dropped` when whole non-reference treatment
# arms have no usable values and are omitted (combined into one warning with
# both classes when both occur).
.be_positive_mask <- function(data, value_col, endpoints,
                              reference_col, reference_value) {
  if (!any(endpoints %in% as.character(data$PPTESTCD))) {
    .be_check_endpoints(data[0, , drop = FALSE], endpoints)
  }
  in_ep <- as.character(data$PPTESTCD) %in% endpoints
  val <- data[[value_col]]
  has_value <- !is.na(val) & val > 0
  nonpositive <- in_ep & !is.na(val) & val <= 0
  n_dropped <- sum(nonpositive)
  omitted_arms <- .be_omitted_arms(
    data[in_ep, , drop = FALSE], has_value[in_ep],
    reference_col, reference_value
  )
  n_omitted <- length(omitted_arms)
  if (n_omitted > 0L) {
    arms_str <- paste(encodeString(omitted_arms, quote = "'"), collapse = ", ")
    arm_clause <- sprintf(
      ngettext(
        n_omitted,
        "treatment arm %s has no usable values and was omitted",
        "treatment arms %s have no usable values and were omitted"
      ),
      arms_str
    )
  }
  if (n_dropped > 0L && n_omitted > 0L) {
    rlang::warn(
      sprintf(
        ngettext(
          n_dropped,
          paste(
            "Dropped %d non-positive (<= 0) value from the bioequivalence",
            "dataset; %s."
          ),
          paste(
            "Dropped %d non-positive (<= 0) values from the bioequivalence",
            "dataset; %s."
          )
        ),
        n_dropped, arm_clause
      ),
      class = c(
        "pknca_warning_be_nonpositive_dropped",
        "pknca_warning_be_unusable_arms_dropped"
      )
    )
  } else if (n_dropped > 0L) {
    rlang::warn(
      sprintf(
        ngettext(
          n_dropped,
          paste(
            "Dropped %d non-positive (<= 0) value from the bioequivalence",
            "dataset."
          ),
          paste(
            "Dropped %d non-positive (<= 0) values from the bioequivalence",
            "dataset."
          )
        ),
        n_dropped
      ),
      class = "pknca_warning_be_nonpositive_dropped"
    )
  } else if (n_omitted > 0L) {
    rlang::warn(
      sprintf(
        ngettext(
          n_omitted,
          paste(
            "Treatment arm %s has no usable (positive, non-missing) values",
            "for the requested endpoints and was omitted from the",
            "bioequivalence dataset."
          ),
          paste(
            "Treatment arms %s have no usable (positive, non-missing) values",
            "for the requested endpoints and were omitted from the",
            "bioequivalence dataset."
          )
        ),
        arms_str
      ),
      class = "pknca_warning_be_unusable_arms_dropped"
    )
  }
  has_value
}

# Stop when, after filtering to positive, non-missing rows of the requested
# endpoints, the reference has no usable values or no test levels remain.
# Both errors inherit from `pknca_error_be_not_estimable`.
.be_check_usable_treatments <- function(data, reference_col, reference_value) {
  present_trts <- unique(as.character(data[[reference_col]]))
  present_trts <- present_trts[!is.na(present_trts)]
  if (!(reference_value %in% present_trts)) {
    .be_abort_reference_unusable(
      sprintf("%s (column '%s')", reference_value, reference_col),
      "the requested endpoints"
    )
  }
  if (length(setdiff(present_trts, reference_value)) == 0L) {
    rlang::abort(
      sprintf(
        paste(
          "No test levels with usable values remain in column '%s' beside",
          "reference '%s'."
        ),
        reference_col, reference_value
      ),
      class = c(
        "pknca_error_be_no_test_levels",
        "pknca_error_be_not_estimable"
      )
    )
  }
  invisible(data)
}

# Stop because the reference has no positive, non-missing values for `what`
# (the requested endpoints, or one endpoint)
.be_abort_reference_unusable <- function(reference_value, what) {
  rlang::abort(
    sprintf(
      paste(
        "Reference value '%s' has no usable (positive, non-missing) values",
        "for %s."
      ),
      reference_value, what
    ),
    class = c(
      "pknca_error_be_reference_unusable",
      "pknca_error_be_not_estimable"
    )
  )
}

# The reference value as a character string, after checking that it is in the
# reference column
.be_check_reference <- function(data, reference_col, reference_value) {
  reference_value <- as.character(reference_value)
  if (!(reference_value %in% as.character(data[[reference_col]]))) {
    rlang::abort(
      sprintf("Reference value, \"%s\", not found in column \"%s\".", reference_value, reference_col),
      class = "pknca_error_be_dataset_ref_not_found"
    )
  }
  reference_value
}

# The requested endpoints that are in the data, warning about the ones that are
# not and about endpoints that are not log-normal exposure metrics
.be_check_endpoints <- function(data, endpoints) {
  present <- intersect(endpoints, unique(as.character(data$PPTESTCD)))
  if (length(present) == 0) {
    rlang::abort(
      "None of the requested endpoints were found in the data.",
      class = "pknca_error_be_no_endpoints"
    )
  }
  missing_eps <- setdiff(endpoints, present)
  if (length(missing_eps) > 0) {
    rlang::warn(
      sprintf("Endpoints not found and skipped: %s", paste(missing_eps, collapse = ", ")),
      class = "pknca_warning_be_missing_endpoints"
    )
  }
  # Bioequivalence assumes log-normal exposure metrics (Cmax, AUC).  Warn for
  # time/rate parameters where the log-normal model is inappropriate (Tmax, for
  # example, uses non-parametric methods).
  flagged <- present[tolower(present) %in% .be_nonlognormal_params]
  if (length(flagged) > 0) {
    rlang::warn(
      sprintf(
        "Endpoint(s) %s are not log-normal exposure metrics; bioequivalence here log-transforms the value and is appropriate for Cmax/AUC. Time or rate parameters (e.g. Tmax, half-life) require different methods (non-parametric or Fieller).",
        paste(flagged, collapse = ", ")
      ),
      class = "pknca_warning_be_nonlognormal_endpoint"
    )
  }
  present
}

# Return the single unit string of one endpoint (`endpoint`) from its row-level
# unit vector `units`, or NA_character_ when no units are provided (empty, NULL,
# or all NA).  Stop when an endpoint mixes distinct non-NA units
# (`pknca_error_be_units_mixed`) or mixes a unit with missing values
# (`pknca_error_be_units_partial_missing`, a subclass of
# `pknca_error_be_units_mixed`).
.be_endpoint_unit <- function(units, endpoint) {
  if (is.null(units) || length(units) == 0L) {
    return(NA_character_)
  }
  units <- as.character(units)
  # A blank unit (as from an empty CSV cell) is a missing unit
  units[!is.na(units) & !nzchar(trimws(units))] <- NA_character_
  missing_mask <- is.na(units)
  present_units <- sort(unique(units[!missing_mask]))
  if (length(present_units) > 1L) {
    rlang::abort(
      sprintf(
        paste(
          "Endpoint '%s' has mixed units (%s); all rows of an endpoint must",
          "share one unit (convert units before bioequivalence assessment)."
        ),
        endpoint,
        paste(encodeString(present_units, quote = "'"), collapse = ", ")
      ),
      class = "pknca_error_be_units_mixed"
    )
  }
  if (length(present_units) == 1L && any(missing_mask)) {
    n_missing <- sum(missing_mask)
    rlang::abort(
      sprintf(
        paste(
          "Endpoint '%s' has unit '%s', but %d row(s) lack a unit; all rows",
          "of an endpoint must have the same unit."
        ),
        endpoint, present_units, n_missing
      ),
      class = c(
        "pknca_error_be_units_partial_missing",
        "pknca_error_be_units_mixed"
      )
    )
  }
  if (length(present_units) == 0L) NA_character_ else present_units
}

# Validate unit consistency across the analyzed rows of each requested endpoint
# in `data` (carrying `PPTESTCD` and `.units`).
.be_check_units <- function(data, endpoints) {
  for (ep in endpoints) {
    rows <- !is.na(data$PPTESTCD) & as.character(data$PPTESTCD) == ep
    .be_endpoint_unit(data$.units[rows], ep)
  }
  invisible(data)
}

#' @export
print.be_dataset <- function(x, ...) {
  cat(sprintf(
    "Bioequivalence dataset: %d row(s), reference \"%s\", %d test level(s)\n",
    nrow(x$data), x$reference_value, length(x$test_levels)
  ))
  cat(sprintf("  Endpoints: %s\n", paste(x$endpoints, collapse = ", ")))
  invisible(x)
}

# Choose the model type from the regulator and the design when the user did not
# request one.  With `heteroscedastic = TRUE` the treatment-specific residual
# variance models are used: "nlme" (lme + varIdent) for repeated measures and
# "gls" (gls + varIdent) for a parallel design.  Otherwise a regulator's own
# `default_model_type` ("anova" for EMA per EMA guideline section 4.1.8; "isc"
# for the FDA reference-scaled family) applies, and the design decides the
# rest: a parallel design (one measurement per subject) uses a fixed-effects
# ANOVA, while a crossover or replicate design uses the mixed model "lmer".
# "nlme" needs a full replicate only when reference scaling is requested,
# because only then are its per-formulation variances used as within-subject
# variances.
.be_resolve_model_type <- function(model_type, reg, design,
                                   heteroscedastic = FALSE,
                                   scaling = reg$scaling != "none") {
  parallel <- identical(design$recommended_model_type, "anova")
  if (!is.null(model_type)) {
    model_type <- match.arg(model_type, c("lmer", "nlme", "anova", "isc", "gls"))
  }
  if (heteroscedastic) {
    if (identical(model_type, "lmer")) {
      rlang::abort(
        paste(
          "heteroscedastic = TRUE cannot be combined with model_type = 'lmer':",
          "lme4::lmer() fits a single residual variance (its weights are fixed prior weights).",
          "Use model_type = 'nlme' (repeated measures) or 'gls' (parallel), or leave model_type = NULL."
        ),
        class = "pknca_error_be_heteroscedastic_lmer"
      )
    }
    if (!is.null(model_type) && !(model_type %in% c("nlme", "gls"))) {
      rlang::abort(
        sprintf(
          "heteroscedastic = TRUE requires model_type 'nlme' or 'gls'; model_type '%s' fits a single residual variance.",
          model_type
        ),
        class = "pknca_error_be_heteroscedastic_model_type"
      )
    }
    if (is.null(model_type)) {
      model_type <- if (parallel) "gls" else "nlme"
    }
  } else if (is.null(model_type)) {
    model_type <-
      if (!is.na(reg$default_model_type)) {
        reg$default_model_type
      } else {
        design$recommended_model_type
      }
  }
  if (identical(model_type, "nlme") && parallel) {
    rlang::abort(
      "model_type = 'nlme' needs repeated measures per subject; use model_type = 'gls' for a parallel design.",
      class = "pknca_error_be_nlme_parallel"
    )
  }
  if (identical(model_type, "gls") && !parallel) {
    rlang::abort(
      "model_type = 'gls' is for parallel designs; use model_type = 'nlme' when subjects have repeated measures.",
      class = "pknca_error_be_gls_repeated"
    )
  }
  full_replicate <- design$replicate_reference && design$replicate_test
  if (identical(model_type, "nlme") && scaling && !full_replicate) {
    rlang::abort(
      "model_type = 'nlme' with reference scaling requires a fully replicated design (both formulations replicated).",
      class = "pknca_error_be_resolve_model_nlme_not_replicated"
    )
  }
  model_type
}

# TRUE when no subject has more than one observation (a parallel design).
.be_is_parallel <- function(ds_ep) {
  max(table(droplevels(ds_ep$.subject))) <= 1
}

# Formula terms for the standardized covariate columns (`.cov_<name>`, from
# be_dataset()), backquoted so that any column name is usable.  A covariate
# with a single value cannot be estimated and is an error.
.be_covariate_terms <- function(ds_ep) {
  covs <- grep("^\\.cov_", names(ds_ep), value = TRUE)
  constant <- covs[lengths(lapply(ds_ep[covs], unique)) < 2]
  if (length(constant) > 0) {
    rlang::abort(
      sprintf(
        "Covariate(s) %s take a single value in the analyzed data and cannot be estimated.",
        paste(sub("^\\.cov_", "", constant), collapse = ", ")
      ),
      class = c(
        "pknca_error_be_covariate_constant",
        "pknca_error_be_not_estimable"
      )
    )
  }
  if (length(covs) == 0) character() else paste0("`", covs, "`")
}

# Error when the fixed effects, including covariates, are aliased (for example a
# covariate that duplicates the treatment).  Without this, lm() and lmer() drop
# a column silently and lme() and gls() fail with a singularity error.
# `context`, when given, names the comparison in the message.
.be_check_covariates_estimable <- function(ds_ep, terms, context = NULL) {
  mm <- stats::model.matrix(stats::reformulate(terms), data = droplevels(ds_ep))
  if (qr(mm)$rank < ncol(mm)) {
    rlang::abort(
      paste0(
        "The covariates are aliased with the treatment, sequence, or period terms or with each other",
        if (is.null(context)) "" else paste0(" when ", context),
        ", so the model is not estimable."
      ),
      class = c(
        "pknca_error_be_covariate_aliased",
        "pknca_error_be_not_estimable"
      )
    )
  }
}

# Build the average-BE fixed-effects model formula from the standardized
# columns, dropping the sequence term when it is absent or single-level, or
# when no subject receives more than one treatment (a parallel design,
# single-period or repeated-measures such as RR/TT), where sequence is
# confounded with treatment.  Covariates are appended as additive fixed
# effects.
.be_model_formula <- function(ds_ep, random) {
  terms <- character()
  if (
    !.be_no_crossover(ds_ep$.trt, ds_ep$.subject) &&
      nlevels(droplevels(ds_ep$.sequence)) > 1
  ) {
    terms <- c(terms, ".sequence")
  }
  if (nlevels(droplevels(ds_ep$.period)) > 1) terms <- c(terms, ".period")
  covariate_terms <- .be_covariate_terms(ds_ep)
  terms <- c(terms, ".trt", covariate_terms)
  if (length(covariate_terms) > 0) {
    .be_check_covariates_estimable(
      ds_ep, terms, context = attr(ds_ep, "be_comparison_context")
    )
  }
  rhs <- paste(terms, collapse = " + ")
  if (random) rhs <- paste(rhs, "+ (1|.subject)")
  stats::as.formula(paste(".logval ~", rhs))
}

#' Fit the bioequivalence model(s) for one endpoint
#'
#' `be_fit_model_single()` fits the primary average-BE model for a single
#' endpoint and dispatches on `model_type` to `be_fit_model_lmer()`,
#' `be_fit_model_nlme()`, `be_fit_model_gls()`, or `be_fit_model_anova()`.  In
#' multi-arm studies (more than two treatment arms), `comparison = "pairwise"`
#' (the default) subsets `ds_ep` to each reference-test pair and fits one model
#' per pair (stored in `$pairs`, keyed by test arm), matching [be_assess()];
#' `comparison = "all_arms"` fits a single model over all arms.  In a crossover
#' design, subjects without usable values for both the reference and a test
#' formulation (the pair's test under `"pairwise"`, or at least one test under
#' `"all_arms"`) are excluded before fitting with a
#' `pknca_message_be_incomplete_subjects` message, except for
#' `model_type = "isc"` on a replicate design (where the FDA guidance methods
#' keep their own data rules); parallel designs are unchanged.  For the
#' `"lmer"`, `"anova"`, and `"isc"` types the within-formulation ANOVA
#' variances are also fit here; for `"nlme"` they come from the single mixed
#' model.  The `"isc"` type, the FDA path, also fits the FDA mixed-effects
#' model for the unscaled ratio (treatment-specific between- and within-subject
#' variances, Satterthwaite degrees of freedom, as in the FDA progesterone and
#' warfarin guidance SAS code).  For repeated-measures `"anova"` and `"isc"`,
#' [be_extract_param()] additionally fits the fixed-subject ANOVA contrast
#' model, the `"lmer"` arm-mean model, and the FDA within-formulation
#' variances.  Covariate columns carried by [be_dataset()] (`.cov_<name>`)
#' enter every model as additive fixed effects.
#'
#' @param ds_ep The standardized single-endpoint data.frame from [be_dataset()]
#'   (`be_dataset(...)$data` filtered to one endpoint).
#' @param model_type One of `"lmer"`, `"nlme"`, `"anova"`, `"isc"` (the FDA
#'   path: for a replicate design, the FDA mixed-effects model for the unscaled
#'   ratio; arm geometric means come from `"lmer"` for repeated subjects via
#'   [be_extract_param()]), or `"gls"` (generalized least squares with
#'   treatment-specific residual variances, for parallel designs).
#' @param scaling Logical; whether reference scaling is needed (controls whether
#'   the within-formulation variances are estimated).
#' @param comparison How multi-arm endpoints (more than two treatment arms) are
#'   fit: `"pairwise"` (the default) fits a separate two-arm model for each
#'   reference-test pair; `"all_arms"` fits one model over all arms.  Two-arm
#'   endpoints give identical fits under both options.
#' @returns An object of class `be_fit`.  For two-arm endpoints or
#'   `comparison = "all_arms"`, it is a list with `model_type`, the fitted
#'   `model`, (for lmer/anova/isc) `ref_var`/`test_var`/`test_vars`
#'   within-formulation ANOVA variances, and (for isc with repeated measures)
#'   `fda`, the FDA mixed-model estimates.  For multi-arm endpoints under
#'   `comparison = "pairwise"`, it is a list with `model_type` and `pairs`, a
#'   named list of two-arm `be_fit` objects keyed by test formulation.  The
#'   endpoint's measurement units and `comparison` choice are attached as
#'   attributes (`units` is `NA_character_` when not provided); an endpoint
#'   whose rows have more than one unit, or a unit on some rows only, stops
#'   with `pknca_error_be_units_mixed`.  Passing data with more than one
#'   endpoint (`PPTESTCD`) stops with `pknca_error_be_fit_multiple_endpoints`,
#'   and passing data with more than one row per subject and period stops with
#'   `pknca_error_be_fit_duplicate_period`.  An endpoint with fewer than two
#'   subjects, or without values for both the reference and a test
#'   formulation, stops with an error of class `pknca_error_be_not_estimable`
#'   before any model is fit, as does a crossover with zero within-subject
#'   residual degrees of freedom for `"lmer"` or `"nlme"`
#'   (`pknca_error_be_contrast_no_df`, or `pknca_error_be_trt_not_estimable`
#'   when the fixed-effects treatment contrast is aliased) or a model fit that
#'   fails (`pknca_error_be_model_failed` and its subclasses
#'   `pknca_error_be_lmer_failed`, `pknca_error_be_lm_failed`,
#'   `pknca_error_be_nlme_failed`, and `pknca_error_be_gls_failed`, with the
#'   underlying error as its parent).
#' @family Bioequivalence
#' @export
be_fit_model_single <- function(ds_ep,
                                model_type = c(
                                  "lmer", "nlme", "anova", "isc", "gls"
                                ),
                                scaling = TRUE,
                                comparison = c("pairwise", "all_arms")) {
  model_type <- match.arg(model_type)
  abort_invalid(
    !is_condition_value(scaling, uses = "not"),
    "scaling",
    "Must be TRUE or FALSE (one logical value or number, not NA)",
    class = "pknca_error_be_scaling_invalid"
  )
  comparison <- .be_check_comparison(comparison)
  .be_check_single_endpoint(ds_ep)
  filter_complete <-
    !isTRUE(attr(ds_ep, "be_skip_complete_filter")) &&
    .be_should_filter_complete(ds_ep, model_type)
  .be_fit_comparison(
    ds_ep,
    model_type = model_type,
    scaling = scaling,
    comparison = comparison,
    filter_complete = filter_complete
  )
}

# Stop when `ds_ep` given to `be_fit_model_single()` holds more than one
# endpoint (`PPTESTCD`) or more than one row per subject and period.
.be_check_single_endpoint <- function(ds_ep) {
  eps <- unique(as.character(ds_ep$PPTESTCD))
  if (length(eps) > 1L) {
    rlang::abort(
      sprintf(
        paste(
          "`be_fit_model_single()` fits one endpoint at a time, but `ds_ep`",
          "contains %d endpoints (%s); filter `ds$data` to one `PPTESTCD`",
          "first."
        ),
        length(eps), paste(eps, collapse = ", ")
      ),
      class = "pknca_error_be_fit_multiple_endpoints"
    )
  }
  .be_check_one_row_per_period(
    as.character(ds_ep$.subject),
    ds_ep$.period,
    "pknca_error_be_fit_duplicate_period",
    .be_one_endpoint_msg
  )
}

# Split single-endpoint data `ds_ep` according to `comparison`.  Under
# `"pairwise"` with more than one test arm, returns one two-arm subset per
# test arm (named by test level) with `pairwise = TRUE`.  Otherwise drops
# unused treatment levels (if any) and returns the single dataset with
# `pairwise = FALSE`.
.be_comparison_subsets <- function(ds_ep, comparison) {
  reference_value <- levels(ds_ep$.trt)[1]
  ep_test_levels <- setdiff(
    levels(droplevels(ds_ep$.trt)), reference_value
  )
  if (identical(comparison, "pairwise") && length(ep_test_levels) > 1L) {
    sets <- stats::setNames(
      lapply(
        ep_test_levels, .be_subset_pair,
        ds_ep = ds_ep, reference_value = reference_value,
        multi_arm = TRUE
      ),
      ep_test_levels
    )
    return(list(sets = sets, pairwise = TRUE))
  }
  if (nlevels(ds_ep$.trt) > length(ep_test_levels) + 1L) {
    ds_ep$.trt <- .be_trt_factor(
      ds_ep$.trt, reference_value, drop = TRUE, contrasts = FALSE
    )
  }
  list(sets = list(ds_ep), pairwise = FALSE)
}

# Drop unused factor levels on `.trt` (keeping `reference_value` first when
# still present), `.subject`, `.sequence`, `.period`, and factor covariates.
.be_drop_unused_levels <- function(data, reference_value) {
  rownames(data) <- NULL
  if (nrow(data) == 0L) {
    return(data)
  }
  if (reference_value %in% as.character(data$.trt)) {
    data$.trt <- .be_trt_factor(
      data$.trt, reference_value, drop = TRUE, contrasts = FALSE
    )
  } else {
    data$.trt <- droplevels(data$.trt)
  }
  for (nm in c(".subject", ".sequence", ".period")) {
    if (nm %in% names(data) && is.factor(data[[nm]])) {
      data[[nm]] <- droplevels(data[[nm]])
    }
  }
  for (nm in grep("^\\.cov_", names(data), value = TRUE)) {
    if (is.factor(data[[nm]]) && any(!(levels(data[[nm]]) %in% data[[nm]]))) {
      data[[nm]] <- droplevels(data[[nm]])
    }
  }
  data
}

# Default complete-subject filter rule for direct `be_fit_model_single()` and
# `be_extract_param()` calls: TRUE unless `model_type == "isc"` on a replicate
# design, where the FDA reference-scaled methods keep all rows their guidances
# specify.
.be_should_filter_complete <- function(ds_ep, model_type) {
  !(identical(model_type, "isc") &&
    any(duplicated(paste(ds_ep$.subject, ds_ep$.trt))))
}

# Exclude crossover subjects lacking a usable value for the reference or for
# any test formulation in `sub_ep`.  Parallel data are returned unchanged.
.be_filter_complete_subjects <- function(sub_ep) {
  empty <- list(data = sub_ep, dropped = character(0), lost = list())
  if (
    nrow(sub_ep) == 0L ||
      !.be_is_crossover(
        sub_ep$.trt, sub_ep$.subject, sub_ep$.sequence, sub_ep$.period
      )
  ) {
    return(empty)
  }
  ref <- levels(sub_ep$.trt)[1L]
  subj <- as.character(sub_ep$.subject)
  trt <- as.character(sub_ep$.trt)
  all_subj <- unique(subj)
  keep <- all_subj %in% subj[trt == ref] & all_subj %in% subj[trt != ref]
  dropped <- all_subj[!keep]
  if (length(dropped) == 0L) return(empty)
  kept <- .be_drop_unused_levels(
    sub_ep[subj %in% all_subj[keep], , drop = FALSE], ref
  )
  attr(kept, "be_comparison_context") <- attr(sub_ep, "be_comparison_context")
  attr(kept, "be_n_dropped") <- length(dropped)
  lost <- list()
  if (nrow(kept) > 0L) {
    for (col in c(".period", ".sequence")) {
      lost[[sub("^\\.", "", col)]] <- setdiff(
        unique(as.character(sub_ep[[col]][!is.na(sub_ep[[col]])])),
        unique(as.character(kept[[col]][!is.na(kept[[col]])]))
      )
    }
  }
  list(data = kept, dropped = dropped, lost = lost)
}

# Split `ds_ep` by `comparison` and, when `filter_complete` is TRUE, exclude
# incomplete crossover subjects per comparison subset.
.be_prepare_comparison_subsets <- function(ds_ep, comparison,
                                           filter_complete = TRUE,
                                           ep_label = NULL) {
  split_ep <- .be_comparison_subsets(ds_ep, comparison)
  records <- list()
  if (isTRUE(filter_complete)) {
    if (is.null(ep_label)) {
      ep_vals <- unique(as.character(ds_ep$PPTESTCD))
      ep_vals <- ep_vals[!is.na(ep_vals) & nzchar(ep_vals)]
      ep_label <- paste(ep_vals, collapse = ", ")
    }
    ref <- levels(ds_ep$.trt)[1L]
    for (i in seq_along(split_ep$sets)) {
      flt <- .be_filter_complete_subjects(split_ep$sets[[i]])
      split_ep$sets[[i]] <- flt$data
      if (length(flt$dropped) > 0L) {
        records[[length(records) + 1L]] <- list(
          endpoint = ep_label,
          test = if (split_ep$pairwise) names(split_ep$sets)[i] else NULL,
          reference = ref, dropped = flt$dropped, lost = flt$lost
        )
      }
    }
  }
  split_ep$records <- records
  split_ep
}

# Emit one classed message per call naming every excluded crossover subject and
# its endpoint (and comparison for multi-arm pairwise calls), plus any lost
# period or sequence levels.
.be_inform_incomplete_subjects <- function(records,
                                           comparison = "pairwise",
                                           multi_arm = FALSE) {
  if (length(records) == 0L) return(invisible(NULL))
  subj_parts <- character(length(records))
  level_parts <- character(0)
  for (i in seq_along(records)) {
    rec <- records[[i]]
    lbl <- paste(
      c(
        if (!is.null(rec$endpoint) && nzchar(rec$endpoint)) rec$endpoint,
        if (!is.null(rec$test)) sprintf("(%s vs %s)", rec$test, rec$reference)
      ),
      collapse = " "
    )
    subj_str <- paste(rec$dropped, collapse = ", ")
    subj_parts[i] <-
      if (nzchar(lbl)) sprintf("%s: %s", lbl, subj_str) else subj_str
    suffix <- if (nzchar(lbl)) sprintf(" for %s", lbl) else ""
    for (kind in names(rec$lost)) {
      lvls <- rec$lost[[kind]]
      if (length(lvls) > 0L) {
        lvl_str <- paste(encodeString(lvls, quote = "'"), collapse = ", ")
        level_parts <- c(
          level_parts, sprintf("%s level(s) %s lost%s", kind, lvl_str, suffix)
        )
      }
    }
  }
  basis <-
    if (isTRUE(multi_arm) && identical(comparison, "all_arms")) {
      "the reference and at least one test"
    } else {
      "both test and reference"
    }
  msg <- sprintf(
    paste(
      "Excluded crossover subject(s) without usable data for %s before",
      "fitting: %s."
    ),
    basis, paste(subj_parts, collapse = "; ")
  )
  if (length(level_parts) > 0L) {
    msg <- sprintf(
      "%s Design levels lost: %s.", msg, paste(level_parts, collapse = "; ")
    )
  }
  rlang::inform(
    msg,
    class = c(
      "pknca_message_be_incomplete_subjects",
      if (length(level_parts) > 0L) "pknca_message_be_design_levels_dropped"
    )
  )
}

# Fit one model (two-arm or all-arm) on `sub_ep`.  When `lmer_cache` is an
# environment and `model_type == "lmer"`, delegates to `.be_lmer_fit_cached()`
# so repeated calls in `be_compare()` share one fit.
.be_fit_one <- function(sub_ep, model_type, scaling, comparison,
                        lmer_cache = NULL, check_repeated = FALSE,
                        ep_label = NULL) {
  if (is.null(ep_label)) {
    ep_label <- paste(unique(as.character(sub_ep$PPTESTCD)), collapse = ", ")
  }
  .be_check_endpoint_estimable(sub_ep, ep_label = ep_label)
  if (isTRUE(check_repeated)) {
    .be_check_endpoint_repeated(sub_ep, model_type, ep_label)
  }
  if (identical(model_type, "lmer") && is.environment(lmer_cache)) {
    return(.be_lmer_fit_cached(
      sub_ep,
      scaling = scaling,
      lmer_cache = lmer_cache
    ))
  }
  sub_ep <- .be_prepare_model_data(sub_ep)
  fit <-
    switch(
      model_type,
      lmer = be_fit_model_lmer(sub_ep, scaling = scaling),
      nlme = be_fit_model_nlme(sub_ep, scaling = scaling),
      gls = be_fit_model_gls(sub_ep),
      anova = be_fit_model_anova(sub_ep, scaling = scaling),
      isc = be_fit_model_isc(sub_ep, scaling = scaling)
    )
  fit$model_type <- model_type
  # Units of the endpoint (from be_dataset); NA_character_ when not provided.
  units <- .be_endpoint_unit(sub_ep$.units, ep_label)
  structure(
    fit,
    class = "be_fit",
    units = units,
    comparison = comparison,
    aliased_period = .be_trt_aliased_period(sub_ep)
  )
}

# Shared fitter for `be_fit_model_single()` and `.be_fit_models()`: subsets
# multi-arm data to each reference-test pair under `"pairwise"` (returning a
# `be_fit` with `$pairs`), or fits one model over all arms.  When `prepared` is
# NULL, prepares comparison subsets (excluding incomplete crossover subjects
# when `filter_complete` is TRUE) and signals one exclusion message.
.be_fit_comparison <- function(ds_ep, model_type, scaling = TRUE,
                               comparison = c("pairwise", "all_arms"),
                               lmer_cache = NULL, check_repeated = FALSE,
                               filter_complete = TRUE, prepared = NULL) {
  comparison <- .be_check_comparison(comparison)
  ep_label <- paste(unique(as.character(ds_ep$PPTESTCD)), collapse = ", ")
  if (is.null(prepared)) {
    .be_check_endpoint_estimable(ds_ep, ep_label = ep_label)
    prepared <- .be_prepare_comparison_subsets(
      ds_ep, comparison,
      filter_complete = filter_complete, ep_label = ep_label
    )
    ep_tests <- setdiff(
      levels(droplevels(ds_ep$.trt)), levels(ds_ep$.trt)[1L]
    )
    .be_inform_incomplete_subjects(
      prepared$records,
      comparison = comparison,
      multi_arm = length(ep_tests) > 1L
    )
  }
  if (!prepared$pairwise) {
    fit <- .be_fit_one(
      prepared$sets[[1L]], model_type,
      scaling = scaling, comparison = comparison,
      lmer_cache = lmer_cache, check_repeated = check_repeated,
      ep_label = ep_label
    )
    attr(fit, "complete_subjects") <- isTRUE(filter_complete)
    return(fit)
  }
  units <- .be_endpoint_unit(ds_ep$.units, ep_label)
  pairs <- stats::setNames(
    lapply(
      prepared$sets, .be_fit_one,
      model_type = model_type, scaling = scaling,
      comparison = comparison, lmer_cache = lmer_cache,
      check_repeated = check_repeated, ep_label = ep_label
    ),
    names(prepared$sets)
  )
  structure(
    list(model_type = model_type, pairs = pairs),
    class = "be_fit",
    units = units,
    comparison = comparison,
    complete_subjects = isTRUE(filter_complete)
  )
}

# Within-formulation variances for the reference and each test arm, computed
# with `arm_var` (`.be_arm_var_level()` by default, or `.be_isc_arm_var()`).
# Each arm's variance is computed from that arm's own data (a per-arm
# descriptive variance, not a pooled model quantity); `test_vars` maps every
# test arm to its variance and `test_var` keeps the single-test-arm variance
# for two-arm fits (and NA otherwise).
.be_fit_within <- function(ds_ep, scaling = TRUE, arm_var = .be_arm_var_level) {
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  if (!scaling) {
    na_var <- .be_arm_var_na()
    test_vars <- stats::setNames(
      rep(list(na_var), length(test_levels)),
      test_levels
    )
    return(list(ref_var = na_var, test_var = na_var, test_vars = test_vars))
  }
  test_vars <- stats::setNames(
    lapply(test_levels, arm_var, work = ds_ep),
    test_levels
  )
  list(
    ref_var = arm_var(ds_ep, reference_value),
    test_var =
      if (length(test_levels) == 1L) test_vars[[1L]] else .be_arm_var_na(),
    test_vars = test_vars
  )
}

# Within-formulation variance for `test_level` from a `within` bundle.
.be_test_var_for <- function(within, test_level) {
  if (!is.null(within$test_vars) && test_level %in% names(within$test_vars)) {
    return(within$test_vars[[test_level]])
  }
  within$test_var
}

# Internal fitter dispatched by be_fit_model_single().
be_fit_model_lmer <- function(ds_ep, scaling = TRUE) {
  if (!pknca_has_package("lme4") || !pknca_has_package("lmerTest")) {
    rlang::abort(
      "The 'lme4' and 'lmerTest' packages are required for model_type = 'lmer'; install them with install.packages(c('lme4', 'lmerTest')).",
      class = "pknca_error_be_missing_lme4"
    )
  }
  fit_formula <- .be_model_formula(ds_ep, random = TRUE)
  .be_check_within_df(ds_ep)
  model <- tryCatch(
    lmerTest::lmer(fit_formula, data = ds_ep),
    error = identity
  )
  if (inherits(model, "error")) {
    .be_abort_model_failed(
      model, ds_ep,
      model = "The mixed model (lme4::lmer())",
      class = "pknca_error_be_lmer_failed"
    )
  }
  c(list(model = model), .be_fit_within(ds_ep, scaling))
}

# Re-raise an error from fitting or summarizing a bioequivalence model as an
# estimability error carrying `pknca_error_be_model_failed` and
# `pknca_error_be_not_estimable`, with the original error as its parent.
# Classed PKNCA errors (such as an aliased covariate) are re-signaled as they
# are.
.be_abort_model_failed <- function(cnd, ds_ep = NULL, model, class,
                                   action = "fit",
                                   extra_classes = character()) {
  if (any(startsWith(class(cnd), "pknca_error_"))) {
    rlang::cnd_signal(cnd)
  }
  ep <- ""
  if (is.data.frame(ds_ep) && "PPTESTCD" %in% names(ds_ep)) {
    ep_vals <- unique(as.character(ds_ep$PPTESTCD))
    ep_vals <- ep_vals[!is.na(ep_vals) & nzchar(ep_vals)]
    ep <- paste(ep_vals, collapse = ", ")
  }
  ep_text <- if (nzchar(ep)) sprintf(" for endpoint %s", ep) else ""
  rlang::abort(
    sprintf(
      "%s%s could not be %s, so the comparison cannot be estimated.",
      model, ep_text, action
    ),
    class = c(
      class,
      extra_classes,
      "pknca_error_be_model_failed",
      "pknca_error_be_not_estimable"
    ),
    parent = cnd
  )
}

# Internal fitter dispatched by be_fit_model_single().
be_fit_model_anova <- function(ds_ep, scaling = TRUE) {
  fit_formula <- .be_model_formula(ds_ep, random = FALSE)
  model <- tryCatch(
    stats::lm(fit_formula, data = ds_ep),
    error = identity
  )
  if (inherits(model, "error")) {
    .be_abort_model_failed(
      model, ds_ep,
      model = "The linear model (stats::lm())",
      class = "pknca_error_be_lm_failed"
    )
  }
  c(list(model = model), .be_fit_within(ds_ep, scaling))
}

# Internal fitter dispatched by be_fit_model_single().  For a replicate design
# the FDA mixed model (see .be_fda_mixed()) gives the unscaled ratio, and a
# design without a replicated formulation keeps the ANOVA ratio.  An error from
# the mixed model is kept as `fda$error` and raised only by a decision that
# needs the unscaled ratio.
be_fit_model_isc <- function(ds_ep, scaling = TRUE) {
  fit <- be_fit_model_anova(ds_ep, scaling = scaling)
  if (anyDuplicated(ds_ep[, c(".subject", ".trt"), drop = FALSE]) > 0L) {
    fit$fda <- tryCatch(.be_fda_mixed(ds_ep), pknca_error_be_fda_model = .be_fda_failed)
  }
  fit
}

# The `fda` element of a fit whose FDA mixed model failed with condition `cnd`.
.be_fda_failed <- function(cnd) {
  list(error = conditionMessage(cnd))
}

# Internal fitter dispatched by be_fit_model_single().  Several test
# formulations are allowed unless reference scaling is requested, because the
# scaling frameworks compare one test formulation's variance to the reference.
# The formula is inlined into the call (bquote) so emmeans can re-evaluate it.
be_fit_model_nlme <- function(ds_ep, scaling = TRUE) {
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  if (scaling && length(test_levels) != 1) {
    rlang::abort(
      "model_type = 'nlme' with reference scaling supports a single test formulation; use 'anova' or 'lmer'.",
      class = "pknca_error_be_nlme_multiple_test"
    )
  }
  fixed <- .be_model_formula(ds_ep, random = FALSE)
  .be_check_within_df(ds_ep)
  fit_call <- bquote(
    nlme::lme(
      .(fixed),
      random = ~ 1 | .subject,
      weights = nlme::varIdent(form = ~ 1 | .trt),
      data = ds_ep,
      control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
    )
  )
  model <- tryCatch(eval(fit_call, envir = environment()), error = identity)
  if (inherits(model, "error")) {
    .be_abort_model_failed(
      model, ds_ep,
      model = "The mixed model (nlme::lme())",
      class = "pknca_error_be_nlme_failed"
    )
  }
  list(model = model, ref_var = NULL, test_var = NULL)
}

# Internal fitter dispatched by be_fit_model_single().  Generalized least
# squares with treatment-specific residual variances, for a parallel design
# (one observation per subject, so there is no within-subject variance).  The
# formula is inlined into the call (bquote) so emmeans can re-evaluate it.
be_fit_model_gls <- function(ds_ep) {
  # A treatment-specific variance needs at least two observations per arm; with
  # one, the variance and the Satterthwaite degrees of freedom of the contrast
  # are not identified (the degrees of freedom then depend on the row order).
  arm_n <- table(droplevels(factor(ds_ep$.trt)))
  if (any(arm_n < 2)) {
    rlang::abort(
      sprintf(
        "The gls model with treatment-specific variances needs at least two observations per treatment; %s has %s.",
        paste0("'", names(arm_n)[arm_n < 2], "'", collapse = ", "),
        paste(arm_n[arm_n < 2], collapse = ", ")
      ),
      class = c("pknca_error_be_contrast_no_df", "pknca_error_be_no_df", "pknca_error_be_not_estimable")
    )
  }
  fixed <- .be_model_formula(ds_ep, random = FALSE)
  fit_call <- bquote(
    nlme::gls(
      .(fixed),
      weights = nlme::varIdent(form = ~ 1 | .trt),
      data = ds_ep
    )
  )
  model <- tryCatch(eval(fit_call, envir = environment()), error = identity)
  if (inherits(model, "error")) {
    .be_abort_model_failed(
      model, ds_ep,
      model = "The generalized least-squares model (nlme::gls())",
      class = "pknca_error_be_gls_failed"
    )
  }
  list(model = model, ref_var = .be_arm_var_na(), test_var = .be_arm_var_na())
}

#' Extract bioequivalence parameters from a fitted model
#'
#' `be_extract_param()` turns a [be_fit_model_single()] fit into the parameters
#' the regulatory decision needs.  It always computes the intra-subject-contrast
#' (ISC) point estimate and the FDA within-formulation standard deviations, then
#' dispatches on the model type to extract the model-based geometric means, the
#' geometric mean ratio and its confidence interval, and the model's
#' within-formulation standard deviations.  For `"anova"` and `"isc"` in
#' designs with repeated subjects, arm geometric means and their confidence
#' intervals are extracted from the `"lmer"` mixed model (requiring `lme4`,
#' `lmerTest`, and `emmeans`), while parallel designs use the subject-free `lm`
#' fit.
#'
#' @param fit A `be_fit` object from [be_fit_model_single()].
#' @param ds_ep The standardized single-endpoint data.frame from [be_dataset()].
#' @param alpha The significance level; the confidence interval has level
#'   `1 - alpha`.
#' @param comparison How multi-arm endpoints (more than two treatment arms) are
#'   extracted: `"pairwise"` (the default) extracts each reference-test pair
#'   from a pairwise `be_fit` (`fit$pairs`); `"all_arms"` extracts all test
#'   arms from a single all-arm `be_fit`.  Must match how `fit` was created on
#'   multi-arm data (`pknca_error_be_comparison_mismatch` otherwise).
#' @returns A data.frame with one row per test formulation, carrying the model
#'   and ISC point estimates/intervals (with `isc_n`, the number of subjects in
#'   the intra-subject contrasts), geometric means, and within-formulation
#'   variances: `swr`, `swt`, `cvwr_percent`, `cvwt_percent`, `df_wr`, `df_wt`,
#'   `sw_ratio`, and `sw_ratio_ci_upper` from the model's estimator, and the same
#'   columns prefixed `isc_` from the FDA estimator (see [be_within_var()]).
#' @family Bioequivalence
#' @export
be_extract_param <- function(fit, ds_ep, alpha = 0.10,
                             comparison = c("pairwise", "all_arms")) {
  comparison <- .be_check_comparison(comparison)
  filter_complete <- attr(fit, "complete_subjects")
  if (is.null(filter_complete)) {
    filter_complete <- .be_should_filter_complete(ds_ep, fit$model_type)
  }
  .be_extract_comparison(
    fit, ds_ep, alpha = alpha, comparison = comparison,
    filter_complete = filter_complete
  )
}

# Shared extractor for `be_extract_param()` and `.be_fit_models()`: extracts
# each reference-test pair from `fit$pairs` under `"pairwise"` on multi-arm
# data, or from a single model fit otherwise.  Accepts an optional per-call
# `lmer_cache` environment created by `be_compare()`.  When `prepared` is NULL,
# applies the same complete-subject filter as `fit` without re-emitting the
# exclusion message.
.be_extract_comparison <- function(fit, ds_ep, alpha = 0.10,
                                   comparison = c("pairwise", "all_arms"),
                                   lmer_cache = NULL,
                                   filter_complete = TRUE,
                                   prepared = NULL) {
  comparison <- .be_check_comparison(comparison)
  if (is.null(prepared)) {
    prepared <- .be_prepare_comparison_subsets(
      ds_ep, comparison, filter_complete = filter_complete
    )
  }
  is_pair_fit <- !is.null(fit$pairs)
  if (prepared$pairwise && !is_pair_fit) {
    rlang::abort(
      paste(
        "`fit` was fit across all arms, which does not match",
        "`comparison = \"pairwise\"`; fit with `comparison = \"pairwise\"`",
        "or extract with `comparison = \"all_arms\"`."
      ),
      class = "pknca_error_be_comparison_mismatch"
    )
  }
  if (!prepared$pairwise && is_pair_fit) {
    if (identical(comparison, "all_arms")) {
      rlang::abort(
        paste(
          "`fit` was fit pairwise, which does not match",
          "`comparison = \"all_arms\"`; fit with `comparison = \"all_arms\"`",
          "or extract with `comparison = \"pairwise\"`."
        ),
        class = "pknca_error_be_comparison_mismatch"
      )
    }
    tl <- setdiff(levels(droplevels(ds_ep$.trt)), levels(ds_ep$.trt)[1])
    if (length(tl) != 1L || !(tl %in% names(fit$pairs))) {
      rlang::abort(
        "`fit` does not contain a pairwise fit for the test arm in `ds_ep`.",
        class = "pknca_error_be_comparison_mismatch"
      )
    }
    sub_fit <- fit$pairs[[tl]]
    attr(sub_fit, "units") <- attr(fit, "units")
    return(.be_extract_param_one(
      sub_fit, prepared$sets[[1L]], alpha = alpha, lmer_cache = lmer_cache
    ))
  }
  if (!prepared$pairwise) {
    return(.be_extract_param_one(
      fit, prepared$sets[[1L]], alpha = alpha, lmer_cache = lmer_cache
    ))
  }
  ep_label <- paste(unique(as.character(ds_ep$PPTESTCD)), collapse = ", ")
  top_units <- .be_endpoint_unit(attr(fit, "units"), ep_label)
  rows <- vector("list", length(prepared$sets))
  aliased_list <- list()
  isc_period_list <- list()
  for (i in seq_along(prepared$sets)) {
    tl <- names(prepared$sets)[i]
    sub_fit <- fit$pairs[[tl]]
    if (is.null(sub_fit)) {
      rlang::abort(
        sprintf(
          "`fit` does not contain a pairwise fit for test arm '%s'.",
          tl
        ),
        class = "pknca_error_be_comparison_mismatch"
      )
    }
    attr(sub_fit, "units") <- top_units
    rows[[i]] <- .be_extract_param_one(
      sub_fit, prepared$sets[[i]], alpha = alpha, lmer_cache = lmer_cache
    )
    ap <- attr(sub_fit, "aliased_period")
    if (!is.null(ap)) {
      aliased_list[[length(aliased_list) + 1L]] <- ap
    }
    ip <- attr(rows[[i]], "isc_period_unbalanced")
    if (!is.null(ip)) {
      isc_period_list <- c(isc_period_list, ip)
    }
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  if (length(aliased_list) > 0L) {
    attr(out, "aliased_period") <- aliased_list
  }
  if (length(isc_period_list) > 0L) {
    attr(out, "isc_period_unbalanced") <- isc_period_list
  }
  out
}

# Extract parameters from one single-model `be_fit` on `ds_ep`.
.be_extract_param_one <- function(fit, ds_ep, alpha = 0.10, lmer_cache = NULL) {
  ds_ep <- .be_prepare_model_data(ds_ep)
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  model_part <-
    switch(
      fit$model_type,
      lmer = .be_lmer_part_cached(fit, ds_ep, alpha, lmer_cache = lmer_cache),
      nlme = be_extract_param_nlme(fit, alpha),
      gls = be_extract_param_gls(fit, ds_ep, alpha),
      anova = be_extract_param_anova(
        fit, ds_ep, alpha, lmer_cache = lmer_cache
      ),
      isc = be_extract_param_isc(fit, ds_ep, alpha, lmer_cache = lmer_cache)
    )
  # Within-formulation variances: from the ANOVA fits (lmer/anova) or the
  # varIdent model (nlme); none for gls (parallel).
  wv <- model_part$within
  isc_ref_var <- .be_isc_arm_var(ds_ep, reference_value)
  units <- .be_endpoint_unit(
    attr(fit, "units"), paste(unique(ds_ep$PPTESTCD), collapse = ", ")
  )
  rows <- list()
  isc_period_list <- list()
  for (tl in test_levels) {
    isc <- .be_isc_or_na(ds_ep, reference_value, tl, alpha)
    unbal <- .be_isc_unbalanced_periods(isc$period_weights)
    if (length(unbal) > 0L) {
      isc_period_list[[length(isc_period_list) + 1L]] <- list(
        arm = tl,
        ref_level = reference_value,
        periods = unbal
      )
    }
    isc_test_var <- .be_isc_arm_var(ds_ep, tl)
    tv <- .be_test_var_for(wv, tl)
    m <- model_part$contrasts[[tl]]
    n_tl <- length(unique(ds_ep$.subject[ds_ep$.trt %in% c(reference_value, tl)]))
    rows[[length(rows) + 1]] <-
      data.frame(
        test = tl, n = n_tl, units = units,
        gm_reference = model_part$gm_reference,
        gm_reference_lower = model_part$gm_reference_lower,
        gm_reference_upper = model_part$gm_reference_upper,
        gm_test = m$gm_test, gm_test_lower = m$gm_test_lower, gm_test_upper = m$gm_test_upper,
        model_gmr_percent = m$gmr_percent, model_ci_lower = m$ci_lower,
        model_ci_upper = m$ci_upper, model_df = m$df,
        model_error = if (is.null(m$error)) NA_character_ else m$error,
        isc_pe_log = isc$pe_log, isc_se = isc$se, isc_df = isc$df,
        isc_gmr_percent = isc$gmr_percent, isc_ci_lower = isc$ci_lower, isc_ci_upper = isc$ci_upper,
        isc_n = isc$n,
        swr = wv$ref_var$sw, swt = tv$sw,
        cvwr_percent = wv$ref_var$cv, cvwt_percent = tv$cv,
        df_wr = wv$ref_var$df, df_wt = tv$df,
        isc_swr = isc_ref_var$sw, isc_swt = isc_test_var$sw,
        isc_cvwr_percent = isc_ref_var$cv, isc_cvwt_percent = isc_test_var$cv,
        isc_df_wr = isc_ref_var$df, isc_df_wt = isc_test_var$df
      )
  }
  out <- do.call(rbind, rows)
  out$sw_ratio <- .be_sw_ratio(out$swt, out$swr)
  out$sw_ratio_ci_upper <- .be_sw_ratio_ci_upper(out$sw_ratio, out$df_wt, out$df_wr, alpha)
  out$isc_sw_ratio <- .be_sw_ratio(out$isc_swt, out$isc_swr)
  out$isc_sw_ratio_ci_upper <- .be_sw_ratio_ci_upper(out$isc_sw_ratio, out$isc_df_wt, out$isc_df_wr, alpha)
  ap <- attr(fit, "aliased_period")
  if (!is.null(ap)) {
    attr(out, "aliased_period") <- list(ap)
  }
  if (length(isc_period_list) > 0L) {
    attr(out, "isc_period_unbalanced") <- isc_period_list
  }
  out
}

# Per-formulation geometric means with their (1 - alpha) confidence intervals on
# the measurement scale, from an emmeans object (least-squares means
# exponentiated).  Returns a list keyed by treatment level.
.be_arm_gm_from_emm <- function(emm, alpha) {
  s <- as.data.frame(summary(emm, infer = c(TRUE, FALSE), level = 1 - alpha))
  out <- list()
  for (i in seq_len(nrow(s))) {
    out[[as.character(s$.trt[i])]] <- list(
      gm = exp(s$emmean[i]), lower = exp(s$lower.CL[i]), upper = exp(s$upper.CL[i])
    )
  }
  out
}

# emmeans contrast coefficients for `test_level` minus `reference_value`, over
# the treatment levels `lev` in emmeans grid order.
.be_contrast_coef <- function(test_level, lev, reference_value) {
  as.numeric(lev == test_level) - as.numeric(lev == reference_value)
}

# Muffle base R's model.frame.default() warning when emmeans passes `xlev` on
# a data frame whose factors carry explicit contrasts (emmeans reapplies the
# model's own contrasts on the next step).
.be_muffle_contrasts_dropped <- function(w) {
  if (startsWith(conditionMessage(w), "contrasts dropped from factor ")) {
    rlang::cnd_muffle(w)
  }
}

# Run an emmeans extraction helper `fn(...)` and re-raise any non-PKNCA error
# as `pknca_error_be_emmeans_failed` (inheriting `pknca_error_be_model_failed`
# and `pknca_error_be_not_estimable`).
.be_run_emmeans <- function(fn, ..., ds_ep = NULL) {
  res <- tryCatch(fn(...), error = identity)
  if (inherits(res, "error")) {
    .be_abort_model_failed(
      res, ds_ep,
      model = "The model summary (emmeans)",
      class = "pknca_error_be_emmeans_failed",
      action = "computed"
    )
  }
  res
}

# Compute arm geometric means and contrast summaries from emmeans for
# .be_emmeans_part().
.be_emmeans_part_impl <- function(emm_args, reference_value, test_levels,
                                  alpha, model_desc, min_df,
                                  check_contrast_df) {
  emm <- withCallingHandlers(
    do.call(emmeans::emmeans, emm_args),
    warning = .be_muffle_contrasts_dropped
  )
  emm_tbl <- as.data.frame(summary(emm, infer = c(FALSE, FALSE)))
  lev <- as.character(emm_tbl$.trt)
  ctr_coef <-
    stats::setNames(
      lapply(
        test_levels, .be_contrast_coef,
        lev = lev, reference_value = reference_value
      ),
      test_levels
    )
  ctr <- emmeans::contrast(emm, method = ctr_coef, adjust = "none")
  if (check_contrast_df) {
    cs_df <- as.data.frame(summary(ctr, infer = c(FALSE, FALSE)))
    for (tl in test_levels) {
      crow <- cs_df[as.character(cs_df$contrast) == tl, , drop = FALSE]
      .be_check_contrast_df(
        crow$df, tl, reference_value, model_desc, min_df = min_df
      )
    }
  }
  list(
    arm = .be_arm_gm_from_emm(emm, alpha),
    cs = as.data.frame(summary(ctr, infer = c(TRUE, TRUE), level = 1 - alpha))
  )
}

# Compute parallel-design arm geometric means from an lm fit via emmeans.
.be_anova_emmeans_arms <- function(model, alpha) {
  emm <- withCallingHandlers(
    emmeans::emmeans(model, specs = ".trt"),
    warning = .be_muffle_contrasts_dropped
  )
  .be_arm_gm_from_emm(emm, alpha)
}

# Shared emmeans extraction for the lmer, nlme, and gls model types.  Returns
# the reference geometric mean (with confidence interval) and, per test level,
# the test geometric mean (with confidence interval) and the geometric mean
# ratio with its confidence interval.  `data` is passed to emmeans for models
# that do not keep their data (gls), and `emm_mode` is the emmeans
# degrees-of-freedom `mode` for models that take one (gls).  Contrasts are named
# by test level, so each test level's row is found by exact name.  When
# `check_contrast_df` is FALSE (arm-mean extraction for fixed-effects ANOVA and
# ISC), the contrast degrees-of-freedom check is skipped.
.be_emmeans_part <- function(model, reference_value, test_levels, alpha,
                             lmer_df = NULL, ref_var, test_var,
                             test_vars = NULL, data = NULL, emm_mode = NULL,
                             model_desc = sprintf(
                               "'%s' model", class(model)[1]
                             ),
                             min_df = 0, check_contrast_df = TRUE,
                             ds_ep = data) {
  checkmate::assert_flag(check_contrast_df)
  emm_args <- list(object = model, specs = ".trt")
  if (!is.null(lmer_df)) {
    n_obs <- nrow(stats::model.frame(model))
    emm_args$lmer.df <- lmer_df
    emm_args$lmerTest.limit <- n_obs
    emm_args$pbkrtest.limit <- n_obs
  }
  if (!is.null(data)) emm_args$data <- data
  if (!is.null(emm_mode)) emm_args$mode <- emm_mode
  emm_res <- .be_run_emmeans(
    .be_emmeans_part_impl,
    emm_args = emm_args,
    reference_value = reference_value,
    test_levels = test_levels,
    alpha = alpha,
    model_desc = model_desc,
    min_df = min_df,
    check_contrast_df = check_contrast_df,
    ds_ep = ds_ep
  )
  arm <- emm_res$arm
  cs <- emm_res$cs
  ref <- arm[[reference_value]]
  contrasts <- list()
  for (tl in test_levels) {
    t_arm <- arm[[tl]]
    crow <- cs[as.character(cs$contrast) == tl, , drop = FALSE]
    contrasts[[tl]] <- list(
      gm_test = t_arm$gm,
      gm_test_lower = t_arm$lower,
      gm_test_upper = t_arm$upper,
      gmr_percent = exp(crow$estimate) * 100,
      ci_lower = exp(crow$lower.CL) * 100,
      ci_upper = exp(crow$upper.CL) * 100,
      df = crow$df
    )
  }
  list(
    gm_reference = ref$gm,
    gm_reference_lower = ref$lower,
    gm_reference_upper = ref$upper,
    contrasts = contrasts,
    within = list(
      ref_var = ref_var, test_var = test_var, test_vars = test_vars
    )
  )
}

# Error unless emmeans (Suggests) is installed; the class names the model type.
.be_require_emmeans <- function(model_type) {
  if (!pknca_has_package("emmeans")) {
    rlang::abort(
      "The 'emmeans' package is required to extract bioequivalence parameters; install it with install.packages('emmeans').",
      class = paste0("pknca_error_be_", model_type, "_missing_emmeans")
    )
  }
}

# Internal extractor dispatched by be_extract_param().  `check_contrast_df`
# enforces the within-subject and mixed-model contrast degrees-of-freedom rules
# (`min_df = 1`) by default; arm-mean extraction for `"anova"` and `"isc"`
# disables it.
be_extract_param_lmer <- function(fit, alpha = 0.10,
                                  check_contrast_df = TRUE,
                                  ds_ep = NULL) {
  checkmate::assert_flag(check_contrast_df)
  .be_require_emmeans("lmer")
  if (check_contrast_df) {
    .be_check_within_df(if (is.null(ds_ep)) fit$model@frame else ds_ep)
  }
  reference_value <- levels(fit$model@frame$.trt)[1]
  test_levels <- setdiff(levels(fit$model@frame$.trt), reference_value)
  .be_emmeans_part(
    fit$model, reference_value, test_levels, alpha,
    lmer_df = "satterthwaite",
    ref_var = fit$ref_var, test_var = fit$test_var, test_vars = fit$test_vars,
    model_desc = "mixed model",
    min_df = 1,
    check_contrast_df = check_contrast_df,
    ds_ep = ds_ep
  )
}

# Treatment-specific within-subject variance of one formulation from the
# varIdent structure of an nlme fit.  It is a within-subject variance only when
# the formulation is replicated within subjects; otherwise the residual also
# carries the subject-by-formulation interaction and the variance is reported
# as missing.  Degrees of freedom are the design-based ANOVA ones, as in
# be_within_var().
.be_nlme_arm_var <- function(dat, level, sigma, mult) {
  anova_var <- .be_arm_var(dat[dat$.trt == level, , drop = FALSE])
  if (is.na(anova_var$sw)) {
    return(anova_var)
  }
  s2 <- (sigma * mult[[level]])^2
  .be_arm_var_from_s2w(s2, anova_var$df)
}

# Internal extractor dispatched by be_extract_param().
be_extract_param_nlme <- function(fit, alpha = 0.10) {
  .be_require_emmeans("nlme")
  dat <- fit$model$data
  .be_check_within_df(dat)
  reference_value <- levels(dat$.trt)[1]
  test_levels <- setdiff(levels(dat$.trt), reference_value)
  sigma <- fit$model$sigma
  mult <- stats::coef(fit$model$modelStruct$varStruct, unconstrained = FALSE, allCoef = TRUE)
  ref_var <- .be_nlme_arm_var(dat, reference_value, sigma, mult)
  test_vars <- stats::setNames(
    lapply(
      test_levels, .be_nlme_arm_var,
      dat = dat, sigma = sigma, mult = mult
    ),
    test_levels
  )
  test_var <-
    if (length(test_levels) == 1L) test_vars[[1L]] else .be_arm_var_na()
  .be_emmeans_part(
    fit$model, reference_value, test_levels, alpha,
    ref_var = ref_var, test_var = test_var, test_vars = test_vars, data = dat
  )
}

# Internal extractor dispatched by be_extract_param().  gls does not keep its
# data, so the endpoint data are passed to emmeans.  Satterthwaite degrees of
# freedom are requested explicitly: the emmeans default for gls ("auto") falls
# back to residual degrees of freedom when the variance-parameter covariance is
# unavailable, while an explicit "satterthwaite" errors instead.  With
# treatment as the only fixed effect they match the Welch degrees of freedom.
be_extract_param_gls <- function(fit, ds_ep, alpha = 0.10) {
  .be_require_emmeans("gls")
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  .be_emmeans_part(
    fit$model, reference_value, test_levels, alpha,
    ref_var = fit$ref_var, test_var = fit$test_var, test_vars = fit$test_vars,
    data = ds_ep, emm_mode = "satterthwaite"
  )
}

# Stable non-empty key for one endpoint, treatment set, and subject set in
# be_compare().  Including subjects keeps complete-subject non-FDA fits
# separate from unfiltered FDA replicate fits when dropouts are present.
.be_lmer_cache_key <- function(ds_ep) {
  eps <- unique(as.character(ds_ep$PPTESTCD))
  trts <- levels(droplevels(ds_ep$.trt))
  subjects <- sort(unique(as.character(ds_ep$.subject)))
  paste(
    c(
      length(eps), pknca_grpid_key_text(eps),
      length(trts), pknca_grpid_key_text(trts),
      pknca_grpid_key_text(subjects)
    ),
    collapse = "\r"
  )
}

# Fit the lmer model for one endpoint, reusing a cached fit inside be_compare()
# when `lmer_cache` is an environment.  Within-formulation variances are
# computed lazily when a scaling framework needs them.  Callers pass already
# filtered (or intentionally unfiltered) `ds_ep`, so the complete-subject
# filter is skipped here while keeping the `be_fit_model_single()` call path.
.be_lmer_fit_cached <- function(ds_ep, scaling = TRUE, lmer_cache = NULL) {
  attr(ds_ep, "be_skip_complete_filter") <- TRUE
  if (!is.environment(lmer_cache)) {
    return(be_fit_model_single(
      ds_ep, "lmer", scaling = scaling, comparison = "all_arms"
    ))
  }
  key <- .be_lmer_cache_key(ds_ep)
  if (!exists(key, envir = lmer_cache, inherits = FALSE)) {
    fit <- be_fit_model_single(
      ds_ep, "lmer", scaling = scaling, comparison = "all_arms"
    )
    entry <- list(fit = fit, has_scaling = isTRUE(scaling), lmer_part = NULL)
    assign(key, entry, envir = lmer_cache)
    return(fit)
  }
  entry <- get(key, envir = lmer_cache, inherits = FALSE)
  fit <- entry$fit
  if (isTRUE(scaling) && !entry$has_scaling) {
    within <- .be_fit_within(.be_prepare_model_data(ds_ep), scaling = TRUE)
    fit$ref_var <- within$ref_var
    fit$test_var <- within$test_var
    fit$test_vars <- within$test_vars
    entry$fit <- fit
    entry$has_scaling <- TRUE
    assign(key, entry, envir = lmer_cache)
  } else if (!isTRUE(scaling) && entry$has_scaling) {
    within <- .be_fit_within(ds_ep, scaling = FALSE)
    fit$ref_var <- within$ref_var
    fit$test_var <- within$test_var
    fit$test_vars <- within$test_vars
  }
  fit
}

# Extract emmeans parameters from an lmer fit, reusing the cached extraction
# inside be_compare() when `lmer_cache` is an environment while keeping the
# call's own within-formulation variances.  `check_contrast_df` is enforced on
# both fresh and cached extractions so an arm-means call cannot bypass the
# contrast-df rule for a later `"lmer"` model.
.be_lmer_part_cached <- function(fit, ds_ep, alpha = 0.10, lmer_cache = NULL,
                                 check_contrast_df = TRUE) {
  checkmate::assert_flag(check_contrast_df)
  if (!is.environment(lmer_cache)) {
    return(be_extract_param_lmer(
      fit, alpha, check_contrast_df = check_contrast_df, ds_ep = ds_ep
    ))
  }
  key <- .be_lmer_cache_key(ds_ep)
  entry <-
    if (exists(key, envir = lmer_cache, inherits = FALSE)) {
      get(key, envir = lmer_cache, inherits = FALSE)
    } else {
      NULL
    }
  if (!is.null(entry) && !is.null(entry$lmer_part)) {
    part <- entry$lmer_part
    if (check_contrast_df) {
      reference_value <- levels(fit$model@frame$.trt)[1]
      test_levels <- setdiff(levels(fit$model@frame$.trt), reference_value)
      for (tl in test_levels) {
        .be_check_contrast_df(
          part$contrasts[[tl]]$df, tl, reference_value,
          "mixed model", min_df = 1
        )
      }
    }
    part$within <- list(
      ref_var = fit$ref_var, test_var = fit$test_var,
      test_vars = fit$test_vars
    )
    return(part)
  }
  part <- be_extract_param_lmer(
    fit, alpha, check_contrast_df = check_contrast_df, ds_ep = ds_ep
  )
  if (!is.null(entry)) {
    entry$lmer_part <- part
    assign(key, entry, envir = lmer_cache)
  }
  part
}

# Arm geometric means and their (1 - alpha) confidence intervals for the
# fixed-effects ANOVA and ISC paths: lmer for repeated subjects (reusing
# `lmer_cache` when provided, without applying the mixed-model contrast-df
# rule), or the subject-free lm fit for parallel designs.
.be_anova_arm_means <- function(fit, ds_ep, reference_value, test_levels,
                                alpha = 0.10, lmer_cache = NULL) {
  if (!.be_is_parallel(ds_ep)) {
    lmer_fit <- .be_lmer_fit_cached(
      ds_ep, scaling = FALSE, lmer_cache = lmer_cache
    )
    lmer_part <- .be_lmer_part_cached(
      lmer_fit, ds_ep, alpha,
      lmer_cache = lmer_cache, check_contrast_df = FALSE
    )
    test_arms <- stats::setNames(
      vector("list", length(test_levels)),
      test_levels
    )
    for (tl in test_levels) {
      lm_c <- lmer_part$contrasts[[tl]]
      test_arms[[tl]] <- list(
        gm_test = lm_c$gm_test,
        gm_test_lower = lm_c$gm_test_lower,
        gm_test_upper = lm_c$gm_test_upper
      )
    }
    return(list(
      gm_reference = lmer_part$gm_reference,
      gm_reference_lower = lmer_part$gm_reference_lower,
      gm_reference_upper = lmer_part$gm_reference_upper,
      test_arms = test_arms
    ))
  }
  arm <-
    if (pknca_has_package("emmeans")) {
      .be_run_emmeans(
        .be_anova_emmeans_arms,
        model = fit$model,
        alpha = alpha,
        ds_ep = ds_ep
      )
    } else {
      list()
    }
  na_arm <- list(gm = NA_real_, lower = NA_real_, upper = NA_real_)
  ref <- if (is.null(arm[[reference_value]])) na_arm else arm[[reference_value]]
  test_arms <- stats::setNames(vector("list", length(test_levels)), test_levels)
  for (tl in test_levels) {
    t_arm <- if (is.null(arm[[tl]])) na_arm else arm[[tl]]
    test_arms[[tl]] <- list(
      gm_test = t_arm$gm,
      gm_test_lower = t_arm$lower,
      gm_test_upper = t_arm$upper
    )
  }
  list(
    gm_reference = ref$gm,
    gm_reference_lower = ref$lower,
    gm_reference_upper = ref$upper,
    test_arms = test_arms
  )
}

# Internal extractor dispatched by be_extract_param().  For repeated-measures
# designs, arm geometric means and their CIs come from the lmer mixed model
# (subject as random effect), fit once per endpoint (or pair under pairwise)
# per be_assess() call and reused across regulators in be_compare() via
# `lmer_cache`; parallel designs keep the subject-free lm fit.  The GMR and CI
# come from the single fixed-effects ANOVA over all arms in `ds_ep` and are
# estimated first so a contrast without degrees of freedom stops before the
# geometric means.
be_extract_param_anova <- function(fit, ds_ep, alpha = 0.10,
                                   lmer_cache = NULL) {
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  anova_model <-
    if (.be_anova_model_matches(fit$model, ds_ep)) {
      fit$model
    } else {
      .be_anova_fit(
        ds_ep,
        reference_value = reference_value
      )
    }
  ests <- stats::setNames(vector("list", length(test_levels)), test_levels)
  for (tl in test_levels) {
    ests[[tl]] <- .be_anova_contrast_est(
      anova_model, reference_value, tl, alpha
    )
  }
  arms <- .be_anova_arm_means(
    fit, ds_ep, reference_value, test_levels,
    alpha = alpha, lmer_cache = lmer_cache
  )
  contrasts <- list()
  for (tl in test_levels) {
    est <- ests[[tl]]
    ta <- arms$test_arms[[tl]]
    contrasts[[tl]] <- list(
      gm_test = ta$gm_test,
      gm_test_lower = ta$gm_test_lower,
      gm_test_upper = ta$gm_test_upper,
      gmr_percent = est$gmr_percent,
      ci_lower = est$ci_lower,
      ci_upper = est$ci_upper,
      df = est$df
    )
  }
  list(
    gm_reference = arms$gm_reference,
    gm_reference_lower = arms$gm_reference_lower,
    gm_reference_upper = arms$gm_reference_upper,
    contrasts = contrasts,
    within = list(
      ref_var = fit$ref_var, test_var = fit$test_var,
      test_vars = fit$test_vars
    )
  )
}

# Internal extractor dispatched by be_extract_param().  When the FDA mixed model
# was fit (replicate designs), arm geometric means come from .be_anova_arm_means
# (lmer for repeated subjects) and the ratio, CI, and df come from `fit$fda`
# (or NA with its error message if the fit failed).  Without `fit$fda`,
# non-replicate designs use be_extract_param_anova().
be_extract_param_isc <- function(fit, ds_ep, alpha = 0.10, lmer_cache = NULL) {
  if (is.null(fit$fda)) {
    return(be_extract_param_anova(
      fit, ds_ep, alpha, lmer_cache = lmer_cache
    ))
  }
  reference_value <- levels(ds_ep$.trt)[1]
  test_levels <- setdiff(levels(ds_ep$.trt), reference_value)
  arms <- .be_anova_arm_means(
    fit, ds_ep, reference_value, test_levels,
    alpha = alpha, lmer_cache = lmer_cache
  )
  contrasts <- list()
  for (tl in test_levels) {
    ta <- arms$test_arms[[tl]]
    if (!is.null(fit$fda$error)) {
      contrasts[[tl]] <- list(
        gm_test = ta$gm_test,
        gm_test_lower = ta$gm_test_lower,
        gm_test_upper = ta$gm_test_upper,
        gmr_percent = NA_real_,
        ci_lower = NA_real_,
        ci_upper = NA_real_,
        df = NA_real_,
        error = fit$fda$error
      )
      next
    }
    fc <- fit$fda$contrasts[[tl]]
    ci <- exp(
      fc$pe_log + c(-1, 1) * stats::qt(1 - alpha / 2, fc$df) * fc$se
    ) * 100
    contrasts[[tl]] <- list(
      gm_test = ta$gm_test,
      gm_test_lower = ta$gm_test_lower,
      gm_test_upper = ta$gm_test_upper,
      gmr_percent = exp(fc$pe_log) * 100,
      ci_lower = ci[1],
      ci_upper = ci[2],
      df = fc$df
    )
  }
  list(
    gm_reference = arms$gm_reference,
    gm_reference_lower = arms$gm_reference_lower,
    gm_reference_upper = arms$gm_reference_upper,
    contrasts = contrasts,
    within = list(
      ref_var = fit$ref_var, test_var = fit$test_var,
      test_vars = fit$test_vars
    )
  )
}

#' Build the regulatory bioequivalence table
#'
#' `be_table()` takes the parameters from [be_extract_param()] and a regulatory
#' framework and produces the final per-endpoint pass/fail table.  It selects the
#' regulator-appropriate statistic (the model contrast for the expanding-limits
#' frameworks; for the FDA family, intra-subject contrasts for the
#' reference-scaled criterion and the model contrast for the unscaled
#' 80.00-125.00% criterion) and calls the per-framework decision functions; it
#' is the only place regulator decisions are made.  Each row shows the ratio and
#' confidence interval that its decision used, at full precision; for `"EMA"`,
#' the pass/fail comparison rounds the confidence limits, point estimate, and
#' acceptance limits (conventional or widened) to two decimal places (half away
#' from zero) per EMA guideline section 4.1.8, while all other frameworks
#' compare full-precision values.  The expanding-limits frameworks
#' decide each endpoint by its own rule (see [be_regulator()]); an endpoint that
#' is neither a PKNCA parameter nor a CDISC code cannot be classified, so it
#' keeps 80.00-125.00% with a warning unless it is named in `widen_endpoints`.
#'
#' @inheritParams be_assess
#' @param params A data.frame of parameters from [be_extract_param()] (with an
#'   `endpoint` column added per endpoint).
#' @param regulator A regulator name or a `be_regulator` object.
#' @param alpha The significance level.
#' @param design The design label (character of length 1 or `nrow(params)`) for
#'   the `design` column.
#' @param model_type The model type label for the `model_type` column.
#' @param comparison The multi-arm comparison label for the `comparison` column
#'   (`"pairwise"`, `"all_arms"`, or `NA_character_`).
#' @returns A data.frame with one row per endpoint and test formulation and the
#'   pass/fail decision columns, including `rule`, the criterion each row's
#'   decision used.  For the `"descriptive"` framework the decision columns
#'   (`rule`, `limit_lower`, `limit_upper`, `criterion`, and `pass`) are
#'   omitted.
#' @family Bioequivalence
#' @export
be_table <- function(params, regulator, alpha = 0.10, design = NA_character_,
                     model_type = NA_character_, widen_endpoints = NULL,
                     widen_default = TRUE, comparison = NA_character_) {
  if (length(comparison) == 1L && is.na(comparison)) {
    comparison <- NA_character_
  } else {
    comparison <- .be_check_comparison(comparison)
  }
  if (length(design) != 1L && length(design) != nrow(params)) {
    rlang::abort(
      "`design` must have length 1 or match `nrow(params)`.",
      class = "pknca_error_be_design_length"
    )
  }
  reg <- if (inherits(regulator, "be_regulator")) regulator else be_regulator(regulator)
  .be_check_widening(widen_endpoints, widen_default, unique(as.character(params$endpoint)), reg)
  rules <- .be_endpoint_rules(params$endpoint, reg, widen_endpoints, widen_default)
  for (ep in attr(rules, "unclassified")) {
    rlang::warn(
      sprintf(
        paste(
          "Endpoint '%s' is neither a PKNCA parameter nor a CDISC PPTESTCD code, so the %s framework cannot tell which of its rules applies;",
          "its confidence interval must lie within 80.00-125.00%%.  Name it in `widen_endpoints` to widen its limits."
        ),
        ep, reg$name
      ),
      class = "pknca_warning_be_endpoint_unclassified"
    )
  }
  rows <- list()
  uses_isc <- logical(nrow(params))
  for (i in seq_len(nrow(params))) {
    p <- params[i, , drop = FALSE]
    wv <- .be_wv_from_params(p, if (identical(reg$est_method, "isc")) "isc_" else "")
    model_est <- list(
      pe_log = log(p$model_gmr_percent / 100), se = NA_real_, df = p$model_df, n = p$n,
      gmr_percent = p$model_gmr_percent, ci_lower = p$model_ci_lower, ci_upper = p$model_ci_upper,
      error = p$model_error
    )
    est <-
      if (identical(reg$est_method, "isc")) {
        list(
          pe_log = p$isc_pe_log, se = p$isc_se, df = p$isc_df, n = p$isc_n,
          gmr_percent = p$isc_gmr_percent, ci_lower = p$isc_ci_lower, ci_upper = p$isc_ci_upper
        )
      } else {
        model_est
      }
    if (identical(reg$est_method, "isc") && is.na(est$pe_log)) {
      rlang::abort(
        "The intra-subject contrast estimate needs one known sequence for every subject and complete test and reference data from more subjects than there are sequences.",
        class = c(
          "pknca_error_be_isc_insufficient",
          "pknca_error_be_not_estimable"
        )
      )
    }
    dec <- .be_decide(est, wv, reg, alpha, unscaled = model_est, endpoint_rule = rules[[as.character(p$endpoint)]])
    uses_isc[i] <- identical(reg$est_method, "isc") && isTRUE(dec$uses_isc)
    row_units <-
      if ("units" %in% names(p)) as.character(p$units) else NA_character_
    row_design <- if (length(design) == 1L) design else design[i]
    rows[[length(rows) + 1]] <-
      data.frame(
        endpoint = p$endpoint, test = p$test, n = dec$report$n,
        design = row_design, units = row_units,
        gm_reference = p$gm_reference, gm_reference_lower = p$gm_reference_lower,
        gm_reference_upper = p$gm_reference_upper,
        gm_test = p$gm_test, gm_test_lower = p$gm_test_lower, gm_test_upper = p$gm_test_upper,
        gmr_percent = dec$report$gmr_percent, ci_lower = dec$report$ci_lower, ci_upper = dec$report$ci_upper,
        cvwr_percent = wv$cvwr_percent, cvwt_percent = wv$cvwt_percent, swr = wv$swR,
        rule = dec$rule, limit_lower = dec$limit_lower, limit_upper = dec$limit_upper, criterion = dec$criterion,
        regulator = reg$name, model_type = model_type,
        comparison = comparison, pass = dec$pass
      )
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  if (!reg$decision) {
    out <- out[, setdiff(names(out), c("rule", "limit_lower", "limit_upper", "criterion", "pass")), drop = FALSE]
  }
  .be_signal_aliased_period(out, attr(params, "aliased_period"))
  isc_quantity <- if (identical(reg$scaling, "ntid")) {
    "the scaled criterion"
  } else {
    "the ratio"
  }
  .be_signal_isc_period_unbalanced(
    out, attr(params, "isc_period_unbalanced"),
    uses_isc = uses_isc, quantity = isc_quantity
  )
  out
}

# Within-subject variability for the decision functions from one row `p` of
# be_extract_param() output: the model's estimator with `prefix = ""`, or the
# FDA estimator with `prefix = "isc_"`.
.be_wv_from_params <- function(p, prefix) {
  cols <- c("swr", "swt", "cvwr_percent", "cvwt_percent", "df_wr", "df_wt", "sw_ratio", "sw_ratio_ci_upper")
  v <- stats::setNames(as.list(p[paste0(prefix, cols)]), cols)
  list(
    swR = v$swr, swT = v$swt, s2wR = v$swr^2, s2wT = v$swt^2,
    cvwr_percent = v$cvwr_percent, cvwt_percent = v$cvwt_percent,
    df_wR = v$df_wr, df_wT = v$df_wt,
    sw_ratio = v$sw_ratio, sw_ratio_ci_upper = v$sw_ratio_ci_upper
  )
}

# Confirm the design supports the chosen framework.  When `need_scaling` is
# FALSE (for an ABEL framework where no requested endpoint widens, whether by
# endpoint rule or because `widen_default = FALSE` with no `widen_endpoints`),
# only both a test and reference formulation are needed.  When an ABEL
# framework needs a replicated reference and the design lacks one, the error
# names the endpoints that widen and how to assess without widening.
.be_check_feasible <- function(reg, design, need_scaling = TRUE,
                               widening_endpoints = character(),
                               widen_endpoints = NULL,
                               widen_default = TRUE) {
  key <-
    if (!need_scaling) {
      "abe"
    } else {
      switch(
        reg$scaling,
        none = "abe", abel = "abel", rsabe = "rsabe",
        ntid = "ntid", hvntid = "hvntid"
      )
    }
  if (!isTRUE(design$feasible[[key]])) {
    if (identical(key, "abel")) {
      hint <- .be_infeasible_abel_hint(
        reg, widening_endpoints, widen_endpoints, widen_default
      )
      rlang::abort(
        sprintf(
          paste(
            "The %s framework requires a replicated reference to widen %s,",
            "which the %s design does not provide. %s"
          ),
          reg$name,
          paste(widening_endpoints, collapse = ", "),
          design$design,
          hint
        ),
        class = "pknca_error_be_infeasible_design"
      )
    }
    need <-
      if (key %in% c("ntid", "hvntid")) {
        "a fully replicated design (both formulations replicated)"
      } else if (identical(key, "rsabe")) {
        "a replicated reference"
      } else {
        "both a test and reference formulation"
      }
    rlang::abort(
      sprintf(
        "The %s framework requires %s, which the %s design does not provide.",
        reg$name, need, design$design
      ),
      class = "pknca_error_be_infeasible_design"
    )
  }
}

# Actionable guidance for an infeasible ABEL design, depending on whether
# widening comes from `widen_default = TRUE`, `widen_endpoints`, or both.
.be_infeasible_abel_hint <- function(reg, widening_endpoints,
                                     widen_endpoints = NULL,
                                     widen_default = TRUE) {
  default_rules <-
    if (isTRUE(widen_default)) {
      .be_endpoint_rules(
        widening_endpoints, reg,
        widen_endpoints = NULL, widen_default = TRUE
      )
    } else {
      character()
    }
  from_default <- any(default_rules == "abel")
  from_explicit <- any(widening_endpoints %in% widen_endpoints)
  if (from_default && from_explicit) {
    paste(
      "Pass `widen_default = FALSE` and omit `widen_endpoints`",
      "to assess without widening."
    )
  } else if (from_explicit) {
    "Omit `widen_endpoints` to assess without widening."
  } else {
    "Pass `widen_default = FALSE` to assess without widening."
  }
}

# Classed warning emitted when the data carry no units (so the `units` column
# is NA).  The class lets be_compare() collapse the per-regulator repeats.
.be_warn_units_missing <- function() {
  rlang::warn(
    paste(
      "Units were not found in the data; `units` is `NA`.",
      "Supply units via a PKNCAresults object or",
      "`PPSTRESU`/`PPORRESU` columns."
    ),
    class = "pknca_warning_be_units_missing"
  )
}

# Validate the multi-arm `comparison` argument; the default formal vector
# resolves to `"pairwise"`.
.be_check_comparison <- function(comparison, call = rlang::caller_env()) {
  choices <- c("pairwise", "all_arms")
  if (identical(comparison, choices)) {
    return(choices[1L])
  }
  abort_check(
    checkmate::check_choice(comparison, choices = choices),
    .var.name = "comparison",
    class = "pknca_error_be_comparison_invalid",
    call = call
  )
  comparison
}

# Subset single-endpoint data `ds_ep` to `reference_value` and `test_level`,
# dropping unused factor levels on design and covariate columns.
.be_subset_pair <- function(ds_ep, reference_value, test_level,
                            multi_arm = FALSE) {
  keep <- as.character(ds_ep$.trt) %in% c(reference_value, test_level)
  out <- .be_drop_unused_levels(ds_ep[keep, , drop = FALSE], reference_value)
  if (multi_arm) {
    attr(out, "be_comparison_context") <- sprintf(
      "comparing test '%s' with reference '%s'",
      test_level, reference_value
    )
  }
  out
}

# Sparse bootstraps have no joint all-arms model, so only `"pairwise"` applies.
.be_check_bootstrap_comparison <- function(comparison,
                                           call = rlang::caller_env()) {
  if (!identical(comparison, "pairwise")) {
    rlang::abort(
      paste(
        "A sparse bootstrap has no subject-level model, so",
        "`comparison = \"all_arms\"` is not supported;",
        "each comparison is always pairwise."
      ),
      class = "pknca_error_be_bootstrap_argument",
      call = call
    )
  }
  invisible(comparison)
}

#' Coordinate the bioequivalence calculation path
#'
#' `be_fit_models()` runs the single bioequivalence calculation path and returns
#' the regulatory pass/fail table.  It coordinates the stages in order:
#' [be_dataset()] to prepare the data, [be_design()] to classify the design
#' (from the subjects, periods, and treatments of the requested endpoints) and
#' choose the model, [be_fit_model_single()] to fit, [be_extract_param()] to
#' extract the parameters, and [be_table()] to apply the regulatory decision.
#' [be_assess()] and [be_compare()] are thin verbs over it.
#'
#' @inheritParams be_assess
#' @returns A data.frame with one row per endpoint and test formulation (the
#'   columns described in [be_assess()]).
#' @family Bioequivalence
#' @export
be_fit_models <- function(object, reference_col, reference_value,
                          endpoints = c(
                            "cmax", "aucinf.obs", "aucinf.pred", "auclast"
                          ),
                          regulator = "ABE", model_type = NULL, alpha = 0.10,
                          subject = NULL, sequence = NULL, period = NULL,
                          design = NULL, covariates = NULL,
                          heteroscedastic = FALSE, widen_endpoints = NULL,
                          widen_default = TRUE,
                          comparison = c("pairwise", "all_arms")) {
  comparison <- .be_check_comparison(comparison)
  .be_fit_models(
    object = object, reference_col = reference_col,
    reference_value = reference_value, endpoints = endpoints,
    regulator = regulator, model_type = model_type, alpha = alpha,
    subject = subject, sequence = sequence, period = period, design = design,
    covariates = covariates, heteroscedastic = heteroscedastic,
    widen_endpoints = widen_endpoints, widen_default = widen_default,
    comparison = comparison
  )
}

# Internal implementation of be_fit_models(); accepts an optional per-call
# `lmer_cache` environment created by be_compare().
.be_fit_models <- function(object, reference_col, reference_value,
                           endpoints = c(
                             "cmax", "aucinf.obs", "aucinf.pred", "auclast"
                           ),
                           regulator = "ABE", model_type = NULL, alpha = 0.10,
                           subject = NULL, sequence = NULL, period = NULL,
                           design = NULL, covariates = NULL,
                           heteroscedastic = FALSE, widen_endpoints = NULL,
                           widen_default = TRUE,
                           comparison = c("pairwise", "all_arms"),
                           lmer_cache = NULL) {
  comparison <- .be_check_comparison(comparison)
  assert_numeric_between(alpha, lower = 0, upper = 1)
  checkmate::assert_flag(heteroscedastic)
  reg <- be_regulator(regulator)
  ds <- be_dataset(
    object, reference_col, reference_value, endpoints, subject, sequence, period,
    covariates = covariates
  )
  user_design <- !is.null(design)
  if (is.null(design)) {
    design <- .be_design_dataset(ds)
  } else if (!inherits(design, "be_design")) {
    rlang::abort(
      "`design` must be a `be_design` object from `be_design()`.",
      class = "pknca_error_be_invalid_design"
    )
  }
  .be_check_widening(widen_endpoints, widen_default, ds$endpoints, reg)
  rules <- .be_endpoint_rules(
    ds$endpoints, reg, widen_endpoints, widen_default
  )
  widening_endpoints <- names(rules)[!is.na(rules) & rules == "abel"]
  need_scaling <-
    if (identical(reg$scaling, "abel")) {
      length(widening_endpoints) > 0L
    } else {
      reg$scaling != "none"
    }
  .be_check_feasible(
    reg, design,
    need_scaling = need_scaling,
    widening_endpoints = widening_endpoints,
    widen_endpoints = widen_endpoints,
    widen_default = widen_default
  )
  model_type <- .be_resolve_model_type(
    model_type, reg, design, heteroscedastic, scaling = need_scaling
  )
  if (length(ds$columns$covariates) > 0 && identical(reg$est_method, "isc")) {
    rlang::warn(
      sprintf(
        if (identical(model_type, "isc")) {
          "The %s framework decides with intra-subject contrasts and the FDA mixed model, which do not use covariates; covariates affect only the geometric means."
        } else {
          "The %s framework decides its reference-scaled criterion with intra-subject contrasts, which do not use covariates; covariates enter the geometric means and the unscaled criterion."
        },
        reg$name
      ),
      class = "pknca_warning_be_covariates_isc"
    )
  }

  # Exclude incomplete crossover subjects before fitting for every non-FDA
  # framework (ICH M13A section 2.2.3.2; EMA section 4.1.8).  The FDA scaled
  # frameworks on a replicate design keep all rows their guidances specify.
  filter_complete <- !(
    identical(reg$est_method, "isc") && isTRUE(design$replicate_reference)
  )
  ep_prepared <- stats::setNames(
    vector("list", length(ds$endpoints)), ds$endpoints
  )
  dropped_records <- list()
  for (ep in ds$endpoints) {
    ds_ep <- ds$data[
      !is.na(ds$data$PPTESTCD) & ds$data$PPTESTCD == ep, ,
      drop = FALSE
    ]
    .be_check_endpoint_estimable(ds_ep, ep_label = ep)
    prep <- .be_prepare_comparison_subsets(
      ds_ep, comparison,
      filter_complete = filter_complete, ep_label = ep
    )
    prep$ds_ep <- ds_ep
    ep_prepared[[ep]] <- prep
    dropped_records <- c(dropped_records, prep$records)
  }
  .be_inform_incomplete_subjects(
    dropped_records,
    comparison = comparison,
    multi_arm = length(ds$test_levels) > 1L
  )

  params <- list()
  aliased_period <- list()
  isc_period_unbalanced <- list()
  ep_repeated <- stats::setNames(logical(length(ds$endpoints)), ds$endpoints)
  ep_fda <- stats::setNames(logical(length(ds$endpoints)), ds$endpoints)
  for (ep in ds$endpoints) {
    prep <- ep_prepared[[ep]]
    ds_ep <- prep$ds_ep
    fit <- .be_fit_comparison(
      ds_ep,
      model_type = model_type,
      scaling =
        if (identical(model_type, "nlme")) {
          need_scaling
        } else {
          reg$scaling != "none"
        },
      comparison = comparison,
      lmer_cache = lmer_cache,
      check_repeated = TRUE,
      filter_complete = filter_complete,
      prepared = prep
    )
    ep_repeated[[ep]] <- any(
      vapply(prep$sets, .be_is_repeated_data, logical(1))
    )
    ep_fda[[ep]] <- .be_fit_has_fda(fit)
    # Check intra-subject-contrast estimability before extracting lmer arm
    # means so FDA frameworks report `pknca_error_be_isc_insufficient` when
    # the design lacks enough complete subjects per sequence.
    if (identical(reg$est_method, "isc")) {
      for (sub_ep in prep$sets) {
        ref_lvl <- levels(sub_ep$.trt)[1L]
        for (tl in setdiff(levels(droplevels(sub_ep$.trt)), ref_lvl)) {
          .be_isc(sub_ep, ref_lvl, tl, alpha)
        }
      }
    }
    p <- .be_extract_comparison(
      fit, ds_ep, alpha = alpha,
      comparison = comparison, lmer_cache = lmer_cache,
      filter_complete = filter_complete,
      prepared = prep
    )
    p$endpoint <- ep
    aliased_period <- .be_append_endpoint_records(
      aliased_period, attr(p, "aliased_period"), ep
    )
    isc_period_unbalanced <- .be_append_endpoint_records(
      isc_period_unbalanced, attr(p, "isc_period_unbalanced"), ep
    )
    params[[length(params) + 1]] <- p
  }
  all_params <- do.call(rbind, params)
  if (length(aliased_period) > 0L) {
    attr(all_params, "aliased_period") <- aliased_period
  }
  if (length(isc_period_unbalanced) > 0L) {
    attr(all_params, "isc_period_unbalanced") <- isc_period_unbalanced
  }
  row_design <-
    if (
      !user_design &&
        identical(comparison, "pairwise") &&
        length(ds$test_levels) > 1L
    ) {
      pair_designs <- stats::setNames(
        vapply(ds$test_levels, .be_pair_design_label, character(1), ds = ds),
        ds$test_levels
      )
      unname(pair_designs[as.character(all_params$test)])
    } else {
      design$design
    }
  tbl <- be_table(
    all_params, reg, alpha,
    design = row_design, model_type = model_type,
    widen_endpoints = widen_endpoints, widen_default = widen_default,
    comparison = comparison
  )
  caption <- .be_caption(
    reg, model_type, alpha, ds$columns$covariates,
    endpoint_rules = rules,
    repeated = ep_repeated,
    has_fda = ep_fda,
    has_swr = any(is.finite(tbl$swr)),
    comparison = comparison,
    multi_arm = length(ds$test_levels) > 1L,
    has_excluded = length(dropped_records) > 0L
  )
  .be_table_finish(tbl, ds, caption = caption)
}

# TRUE when `ds_ep` has repeated measures (more than one observation for at
# least one subject).
.be_is_repeated_data <- function(ds_ep) {
  !.be_is_parallel(ds_ep)
}

# TRUE when a single-model `be_fit` carries an FDA mixed-model result.
.be_has_fda <- function(fit) {
  !is.null(fit$fda)
}

# TRUE when a `be_fit` (single-model or pairwise) carries an FDA mixed-model
# result.
.be_fit_has_fda <- function(fit) {
  if (!is.null(fit$pairs)) {
    any(vapply(fit$pairs, .be_has_fda, logical(1)))
  } else {
    .be_has_fda(fit)
  }
}

# Two-arm design label for the `(reference, test_level)` pair from
# `ds$design_rows`.  Muffles `pknca_warning_be_few_replicated_subjects` after
# the whole-study design check.
.be_pair_design_label <- function(test_level, ds) {
  trt_col <- ds$columns$treatment
  keep <- as.character(ds$design_rows[[trt_col]]) %in%
    c(ds$reference_value, test_level)
  pair_rows <- ds$design_rows[keep, , drop = FALSE]
  withCallingHandlers(
    be_design(
      pair_rows, ds$columns$subject, ds$columns$sequence,
      ds$columns$period, trt_col, ds$reference_value
    )$design,
    pknca_warning_be_few_replicated_subjects = rlang::cnd_muffle
  )
}

# The design of a be_dataset(), classified from its design rows (see
# .be_design_rows()): one row per subject and period, whichever endpoints
# have a value there.
.be_design_dataset <- function(ds) {
  be_design(
    ds$design_rows, ds$columns$subject, ds$columns$sequence, ds$columns$period,
    ds$columns$treatment, ds$reference_value
  )
}

# Stop when the data of one endpoint (`ds_ep`, from be_dataset()) cannot give a
# comparison, before any model is fit: fewer than two subjects (no model
# separates the subject from the residual variability), or no value for the
# reference or for any test formulation.  The fitters would otherwise fail with
# their own unclassed errors.
.be_check_endpoint_estimable <- function(ds_ep, ep_label = NULL) {
  endpoint <-
    if (!is.null(ep_label) && nzchar(ep_label)) {
      ep_label
    } else {
      paste(unique(as.character(ds_ep$PPTESTCD)), collapse = ", ")
    }
  n_subjects <- nlevels(droplevels(ds_ep$.subject))
  if (n_subjects < 2) {
    n_dropped <- attr(ds_ep, "be_n_dropped")
    detail <-
      if (!is.null(n_dropped) && n_dropped > 0L) {
        sprintf(
          " remaining after excluding %d incomplete crossover subject(s)",
          n_dropped
        )
      } else {
        ""
      }
    rlang::abort(
      sprintf(
        paste(
          "Endpoint %s has %d subject(s)%s; the bioequivalence comparison",
          "needs at least 2."
        ),
        endpoint, n_subjects, detail
      ),
      class = c("pknca_error_be_too_few_subjects", "pknca_error_be_not_estimable")
    )
  }
  reference_value <- levels(ds_ep$.trt)[1]
  present <- unique(as.character(ds_ep$.trt))
  if (!(reference_value %in% present) || length(setdiff(present, reference_value)) == 0) {
    rlang::abort(
      sprintf(
        "Endpoint %s has values only for %s; the bioequivalence comparison needs the reference (%s) and a test formulation.",
        endpoint, paste(sort(present), collapse = ", "), reference_value
      ),
      class = c("pknca_error_be_single_treatment", "pknca_error_be_not_estimable")
    )
  }
}

# Stop when an endpoint has one measurement per subject but `model_type` needs
# repeated measures (the endpoint is missing in the other periods)
.be_check_endpoint_repeated <- function(ds_ep, model_type, endpoint) {
  if (model_type %in% c("lmer", "nlme") && .be_is_parallel(ds_ep)) {
    rlang::abort(
      sprintf(
        "Endpoint %s has one value per subject, so model_type = '%s', which needs repeated measures, cannot be fit; assess it separately.",
        endpoint, model_type
      ),
      class = c("pknca_error_be_endpoint_not_repeated", "pknca_error_be_not_estimable")
    )
  }
}

# Order the table from be_table() by endpoint (in the requested order) then by
# test formulation (in the reference-first treatment factor order), warn when
# units are unavailable (keeping the NA `units` column), and add the caption.
.be_table_finish <- function(tbl, ds, caption) {
  ord <- order(
    match(tbl$endpoint, ds$endpoints),
    match(tbl$test, levels(ds$data$.trt))
  )
  tbl <- tbl[ord, , drop = FALSE]
  rownames(tbl) <- NULL
  tbl$units <- as.character(tbl$units)
  if (all(is.na(tbl$units))) {
    .be_warn_units_missing()
  }
  attr(tbl, "caption") <- caption
  tbl
}

# The be_assess object from the table of be_fit_models() (or its equivalent)
.be_assess_object <- function(tbl, alpha) {
  comp <-
    if ("comparison" %in% names(tbl)) tbl$comparison[1] else NA_character_
  des_vals <- unique(as.character(tbl$design))
  des_attr <-
    if (length(des_vals) <= 1L) {
      tbl$design[1]
    } else {
      paste(des_vals, collapse = ", ")
    }
  structure(
    tbl,
    class = c("be_assess", class(tbl)),
    regulator = tbl$regulator[1], model_type = tbl$model_type[1],
    design = des_attr, alpha = alpha, comparison = comp
  )
}

# Describe a model choice that may vary across endpoints.  `flag` is a logical
# vector (named by endpoint when several endpoints are assessed).  When every
# endpoint agrees, return `true_desc` or `false_desc`; when endpoints differ,
# name which endpoints use each model (or qualify with `qualifier` if unnamed).
.be_endpoint_model_desc <- function(flag, true_desc, false_desc, qualifier) {
  if (length(flag) > 0 && all(flag)) {
    return(true_desc)
  }
  if (!any(flag)) {
    return(false_desc)
  }
  nms <- names(flag)
  if (!is.null(nms) && length(nms) == length(flag) &&
      !anyNA(nms) && all(nzchar(nms))) {
    return(sprintf(
      "%s for %s and %s for %s",
      true_desc, paste(nms[flag], collapse = ", "),
      false_desc, paste(nms[!flag], collapse = ", ")
    ))
  }
  sprintf("%s %s and %s otherwise", true_desc, qualifier, false_desc)
}

# Describe the bootstrap replicate count(s) for .be_caption().
.be_bootstrap_caption_desc <- function(n_boot, n_surviving = NULL) {
  if (is.null(n_surviving) || length(n_surviving) == 0L) {
    return(sprintf(
      paste(
        "%d replicates of a stratified nonparametric bootstrap",
        "(Shen and Machado 2017)"
      ),
      n_boot
    ))
  }
  unique_n <- unique(as.integer(n_surviving))
  if (length(unique_n) == 1L) {
    return(sprintf(
      ngettext(
        n_boot,
        paste(
          "%d of %d replicate of a stratified nonparametric bootstrap",
          "(Shen and Machado 2017)"
        ),
        paste(
          "%d of %d replicates of a stratified nonparametric bootstrap",
          "(Shen and Machado 2017)"
        )
      ),
      unique_n, n_boot
    ))
  }
  parts <- sprintf(
    ngettext(
      n_boot,
      "%d of %d replicate for %s",
      "%d of %d replicates for %s"
    ),
    as.integer(n_surviving), n_boot, names(n_surviving)
  )
  sprintf(
    paste(
      "the surviving replicates of a stratified nonparametric bootstrap",
      "(Shen and Machado 2017): %s"
    ),
    paste(parts, collapse = ", ")
  )
}

# A methods caption documenting the model, any covariates, the regulatory
# decision rule (or that no decision was applied), and its source guidance.
# `endpoint_rules` (from .be_endpoint_rules()) names the endpoints under each
# rule of an expanding-limits framework.  `repeated` and `has_fda` are logical
# scalars or endpoint-named logical vectors indicating which endpoints have
# repeated subjects and which use the FDA mixed-effects model.  `n_surviving`
# is an optional integer vector (named by endpoint or comparison) of surviving
# bootstrap replicates.  `has_swr` is TRUE when the results include a finite
# `swR` estimate; when FALSE for an expanding-limits framework, the
# within-formulation variance sentence is omitted.
.be_caption <- function(reg, model_type, alpha, covariates = character(),
                        n_boot = NA_integer_, endpoint_rules = NULL,
                        repeated = FALSE, has_fda = FALSE,
                        n_surviving = NULL, comparison = NULL,
                        multi_arm = FALSE, has_swr = TRUE,
                        has_excluded = FALSE) {
  ci <- sprintf("%g%% CI", 100 * (1 - alpha))
  lmer_desc <- paste(
    "a mixed-effects model",
    "(lmerTest::lmer, Satterthwaite degrees of freedom)"
  )
  fda_desc <- paste(
    "the FDA mixed-effects model",
    "(treatment-specific between- and within-subject variances,",
    "REML, Satterthwaite degrees of freedom)"
  )
  model_desc <-
    switch(
      model_type,
      lmer = lmer_desc,
      nlme = "a mixed-effects model with treatment-specific residual variances (nlme::lme)",
      gls = "a generalized least-squares model with treatment-specific residual variances (nlme::gls, Satterthwaite degrees of freedom from emmeans)",
      anova = ,
      isc = "a fixed-effects ANOVA",
      bootstrap = .be_bootstrap_caption_desc(n_boot, n_surviving)
    )
  point <-
    if (identical(model_type, "bootstrap")) {
      sprintf(
        paste(
          "The estimates and their ratio come from the sparse data of each treatment;",
          "each %s is the percentile interval of %s."
        ),
        ci, model_desc
      )
    } else if (identical(reg$est_method, "isc")) {
      arm_desc <-
        if (model_type %in% c("anova", "isc")) {
          .be_endpoint_model_desc(
            repeated, lmer_desc, model_desc,
            "for endpoints with repeated subjects"
          )
        } else {
          model_desc
        }
      unscaled_desc <-
        if (identical(model_type, "isc")) {
          .be_endpoint_model_desc(
            has_fda, fda_desc, model_desc,
            "for endpoints with replicated treatments"
          )
        } else {
          model_desc
        }
      sprintf(
        paste(
          "Geometric means (with %s) are least-squares means from %s.",
          "The reference-scaled criterion uses intra-subject contrasts,",
          "and the unscaled 80.00-125.00%% criterion uses %s;",
          "the ratio and %s shown are the ones the decision used",
          "(so gm_test / gm_reference equals gmr_percent / 100 only",
          "for complete balanced data).",
          "n counts the subjects behind the ratio shown: for the",
          "intra-subject contrasts, those with every test and reference",
          "administration their sequence calls for; for the model,",
          "every subject with the test or the reference formulation."
        ),
        ci, arm_desc, unscaled_desc, ci
      )
    } else if (model_type %in% c("anova", "isc") && any(repeated)) {
      arm_desc <- .be_endpoint_model_desc(
        repeated, lmer_desc, model_desc,
        "for endpoints with repeated subjects"
      )
      ratio_desc <-
        if (identical(model_type, "isc")) {
          .be_endpoint_model_desc(
            has_fda, fda_desc, model_desc,
            "for endpoints with replicated treatments"
          )
        } else {
          model_desc
        }
      ratio_note <-
        if (all(repeated)) {
          paste(
            "(so gm_test / gm_reference equals gmr_percent / 100 only",
            "for complete balanced data)."
          )
        } else {
          paste(
            "(for endpoints whose arm means and ratio come from different",
            "models, gm_test / gm_reference equals gmr_percent / 100 only",
            "for complete balanced data)."
          )
        }
      sprintf(
        paste(
          "Geometric means (with %s) are least-squares means from %s;",
          "the geometric mean ratio and its %s come from %s %s"
        ),
        ci, arm_desc, ci, ratio_desc, ratio_note
      )
    } else {
      sprintf(
        paste(
          "Geometric means and the geometric mean ratio are least-squares means from %s;",
          "the %s comes from exponentiated least-squares-mean differences (emmeans)."
        ),
        model_desc, ci
      )
    }
  decision <-
    switch(
      reg$scaling,
      none = "Bioequivalence requires the confidence interval within 80.00-125.00%.",
      abel = .be_abel_caption(endpoint_rules, reg),
      rsabe = "Reference scaling uses the linearized (Howe/Hyslop) criterion with a one-sided 95% upper bound.",
      ntid = "Narrow therapeutic index scaling requires the scaled bound, the conventional 90% CI within 80.00-125.00%, and the swT/swR ratio bound.",
      hvntid = "Highly variable NTID assessment requires the conventional 90% CI within 80.00-125.00% and the swT/swR ratio bound; reference scaling does not apply."
    )
  if (!reg$decision) {
    decision <- "No regulatory decision was applied: there are no acceptance limits and no pass/fail."
  } else {
    decision <- sprintf("%s Source: %s.", decision, reg$reference)
  }
  within <-
    if (
      identical(reg$scaling, "none") ||
        (identical(reg$scaling, "abel") && !isTRUE(has_swr))
    ) {
      ""
    } else if (identical(reg$est_method, "isc")) {
      " Within-formulation variances (swR, swT) are estimated from within-sequence differences between each subject's replicate administrations (FDA)."
    } else if (identical(model_type, "nlme")) {
      " Within-formulation variances are the treatment-specific residual variances from the mixed model."
    } else {
      " Within-formulation variances (swR, swT) are estimated by ANOVA on each formulation's replicates."
    }
  covariate_text <-
    if (length(covariates) == 0) {
      ""
    } else {
      paste0(
        sprintf(
          paste(
            " The model includes %s as additive covariate(s); least-squares means are at",
            "the mean of numeric covariates and averaged over the levels of factor covariates."
          ),
          paste(covariates, collapse = ", ")
        ),
        if (!identical(reg$est_method, "isc")) {
          ""
        } else if (identical(model_type, "isc")) {
          " Covariates enter neither the intra-subject contrasts nor the FDA mixed model."
        } else {
          " Covariates do not enter the intra-subject contrasts."
        }
      )
    }
  comparison_text <-
    if (!isTRUE(multi_arm) || is.null(comparison) || is.na(comparison)) {
      ""
    } else if (identical(comparison, "pairwise")) {
      paste(
        " Each test-versus-reference comparison was fit on the data of",
        "those two arms only, excluding other treatment arms",
        "(ICH M13A section 2.2.3)."
      )
    } else {
      " All treatment arms were fit together in a single model."
    }
  excluded_text <-
    if (!isTRUE(has_excluded)) {
      ""
    } else if (isTRUE(multi_arm) && identical(comparison, "all_arms")) {
      paste(
        " Crossover subjects without usable data for the reference and at",
        "least one test formulation were excluded before fitting."
      )
    } else {
      paste(
        " Crossover subjects without usable data for both test and reference",
        "were excluded before fitting",
        "(ICH M13A section 2.2.3.2; EMA section 4.1.8)."
      )
    }
  title <-
    if (reg$decision) {
      sprintf("%s bioequivalence assessment (%s).", reg$name, ci)
    } else {
      sprintf("Descriptive treatment comparison (%s).", ci)
    }
  sprintf(
    "%s %s %s%s%s%s%s",
    title, point, decision, within, covariate_text, comparison_text,
    excluded_text
  )
}

# The decision sentences of an expanding-limits framework, naming the endpoints
# under each rule of `endpoint_rules` (see .be_endpoint_rules()).
.be_abel_caption <- function(endpoint_rules, reg = NULL) {
  by_rule <- split(
    names(endpoint_rules),
    factor(endpoint_rules, levels = c("abel", "pe", "abe"))
  )
  switch_text <-
    if (!is.null(reg) && identical(reg$switch_basis, "swr")) {
      sprintf("when swR exceeds %.4g", reg$switch_swr)
    } else {
      "when CVwR exceeds 30%"
    }
  paste(
    c(
      if (length(by_rule$abel) > 0) {
        sprintf(
          paste(
            "The confidence-interval limits of %s widen with the",
            "within-reference variability (ABEL) %s, capped per the regulator."
          ),
          paste(by_rule$abel, collapse = ", "), switch_text
        )
      },
      if (length(by_rule$pe) > 0) {
        sprintf(
          paste(
            "%s: the point estimate alone must be at least 80.0%%",
            "(no upper limit)."
          ),
          paste(by_rule$pe, collapse = ", ")
        )
      },
      if (length(by_rule$abe) > 0) {
        sprintf(
          "%s: the confidence interval must lie within 80.00-125.00%%.",
          paste(by_rule$abe, collapse = ", ")
        )
      }
    ),
    collapse = " "
  )
}

#' Assess bioequivalence against a regulatory framework
#'
#' `be_assess()` performs a complete bioequivalence (BE) assessment of one or
#' more noncompartmental endpoints against a regulatory framework, including
#' reference scaling and the pass/fail decision.  It accepts the results of
#' [pk.nca()] directly (a `PKNCAresults` object) or a tidy long data.frame, so
#' the same workflow that produces NCA parameters flows into the regulatory
#' decision.  It is a thin wrapper over [be_fit_models()] that adds the
#' `be_assess` class and its print/summary methods.
#'
#' The model type is selected automatically from the design and the regulator.
#' By design, a parallel study (one measurement per subject) uses a fixed-effects
#' ANOVA (`"anova"`), while a crossover or replicate study (repeated measures per
#' subject) uses the mixed model (`"lmer"`) for the geometric mean ratio and its
#' confidence interval, except for `"EMA"`, which defaults to fixed-effects
#' ANOVA (`"anova"`, EMA guideline section 4.1.8: fixed effects for all terms),
#' and the FDA reference-scaled frameworks (FDA RSABE, NTID, HVNTID), which
#' default to intra-subject contrasts (`"isc"`), as the guidances specify,
#' regardless of design.  An explicit `model_type` overrides the default.  Each
#' subject's contrast is its mean log test
#' minus its mean log reference, from the subjects with every test and
#' reference administration their sequence calls for; the ratio is the
#' unweighted mean of the sequence means of the contrasts, with `n - m` degrees
#' of freedom for `n` subjects in `m` sequences (FDA draft guidances on
#' progesterone and warfarin sodium).  Without a sequence column, a subject's
#' sequence is its treatment-by-period pattern.  The unscaled 80.00-125.00%
#' criterion of these frameworks (FDA RSABE when `swR < 0.294`, NTID, and
#' HVNTID) uses the model of `model_type`; the default `"isc"` is the guidance
#' mixed-effects model for replicate designs: fixed sequence, period, and
#' treatment effects, correlated treatment random effects for each subject, a
#' residual variance per treatment, REML, and Satterthwaite degrees of freedom
#' (SAS `RANDOM TRT/TYPE=FA0(2)`, `REPEATED/GRP=TRT`).  A formulation that no
#' subject receives twice has its residual variance folded into its
#' between-subject variance, where the guidance model is over-specified, and a
#' subject missing a period forms its own sequence when the sequence is derived
#' from the treatment pattern.  When the mixed model cannot be fit (for
#' example, a formulation whose replicates agree exactly), only a decision that
#' needs the unscaled criterion stops with an error.  Each row shows the ratio
#' and interval its decision used: the intra-subject contrasts for the
#' reference-scaled criterion and the model for the unscaled one, and `n` counts
#' the subjects behind that ratio: for the intra-subject contrasts, the subjects
#' with every test and reference administration their sequence calls for; for
#' the model, every subject with the test or the reference formulation.  Pass
#' `model_type` to override (`"lmer"`, `"anova"`, `"isc"`, `"nlme"`, or
#' `"gls"`); with `"isc"` the FDA mixed model also gives the ratio for the
#' other frameworks, and a design without a replicated formulation keeps the
#' fixed-effects ANOVA ratio.  Within-subject
#' variability for the FDA frameworks uses the FDA estimator from within-sequence
#' differences between replicate administrations (`model_type = "isc"` in
#' [be_within_var()]); for the other frameworks it uses the EMA ANOVA estimator
#' for the `"lmer"`/`"anova"`/`"isc"` paths and the treatment-specific
#' mixed-model estimator for `"nlme"`.
#'
#' With `heteroscedastic = TRUE` the residual variance is estimated separately
#' for each treatment: a crossover or replicate study uses `nlme::lme()` with
#' `varIdent(~ 1 | treatment)` (`"nlme"`), and a parallel study uses
#' `nlme::gls()` with the same variance structure (`"gls"`).  `lme4::lmer()`
#' cannot estimate treatment-specific residual variances (its `weights` are
#' fixed prior weights), so `heteroscedastic = TRUE` with `model_type = "lmer"`
#' is an error.  Without reference scaling, `"nlme"` accepts non-replicated
#' designs and several test formulations; with reference scaling it needs a
#' fully replicated design and one test formulation, because the
#' per-formulation variances are then used as the within-subject variances.
#'
#' `regulator = "descriptive"` estimates the geometric means, their ratio, and
#' its confidence interval exactly as for `"ABE"` but applies no acceptance
#' limits and reports no pass/fail, for comparisons such as food effect and
#' drug-drug interaction studies.
#'
#' The expanding-limits frameworks widen only some endpoints, as their
#' guidances specify (see [be_regulator()] for the sources and for which
#' parameters, by PKNCA name or CDISC code, are judged like Cmax and like AUC):
#' the EMA and the GCC widen Cmax and the parameters judged like it (such as
#' Ctau,ss and Rmax) -- for `"EMA"` only, the confidence limits, point-estimate
#' constraint, and conventional or widened limits are compared after rounding
#' to two decimal places (half away from zero, per EMA guideline section 4.1.8)
#' while reported values keep their full precision -- while Health Canada
#' (following its 27 December 2025
#' notice implementing ICH M13A; the earlier 2018 rule judging Cmax by its
#' ratio alone and widening only AUC applied to submissions before that date)
#' widens both Cmax and AUC and the parameters judged like them, except
#' `cmin*` and `ctrough*` (the notice names Cmin only; Ctrough is judged like
#' it by PKNCA's choice), which are judged by their point estimate alone (at
#' least 80.0%, with no confidence interval requirement and `limit_upper =
#' Inf`).  At steady state, Health Canada requires the 90% confidence interval
#' of AUCtau and Cmax within 80.00-125.00%, but PKNCA cannot tell that data are
#' from steady state and widens Cmax and AUC by default for replicated data;
#' give `widen_default = FALSE` for steady-state data.  Every other endpoint
#' needs its confidence interval within 80.00-125.00%.  The `rule` column names
#' the criterion each row used.  `widen_endpoints` adds endpoints to those that
#' widen, for example `"aucint.last"` for a partial AUC of a modified-release
#' product under the EMA modified-release guideline.  `widen_default = FALSE`
#' drops the framework's own choice, for example when the protocol did not
#' specify widening in advance (as the EMA and the GCC require) or for Health
#' Canada steady-state data; the endpoints in `widen_endpoints` still widen.
#' Health Canada still judges `cmin*` and `ctrough*` by their point estimate
#' unless an endpoint is named in `widen_endpoints`.  A replicated reference is
#' required only when at least one requested endpoint can widen: when no
#' requested endpoint widens (such as AUC alone under `"EMA"` or `"GCC"`,
#' `cmin*` or `ctrough*` alone under `"HC"`, or any endpoints when
#' `widen_default = FALSE` and `widen_endpoints` is empty), a non-replicated
#' design (such as a 2x2x2 crossover or a parallel study) is accepted and
#' judged under the framework's non-widening rules (including `"EMA"`'s
#' fixed-effects ANOVA default and two-decimal rounding, and `"HC"`'s one-sided
#' point-estimate rule for `cmin*` and `ctrough*`).  When at least one
#' requested endpoint can widen on a non-replicated design, `be_assess()` stops
#' with `pknca_error_be_infeasible_design`, naming the endpoints that require a
#' replicated reference and how to assess without widening (such as
#' `widen_default = FALSE`).
#'
#' In crossover and replicate designs, subjects without usable (positive,
#' non-missing) values for both the test and the reference formulation are
#' excluded per endpoint and per comparison before the model is fit, for every
#' model type (`"lmer"`, `"anova"`, `"nlme"`, `"isc"`), following ICH M13A
#' (2024, section 2.2.3.2) and the EMA bioequivalence guideline (section
#' 4.1.8).  This applies to every regulator for a non-replicate crossover and
#' to `"ABE"`, `"EMA"`, `"GCC"`, `"HC"`, and `"descriptive"` for replicate
#' designs; a subject missing only a replicate period stays.  Under
#' `comparison = "all_arms"`, a crossover subject is kept when it has usable
#' data for the reference and at least one test formulation.  For `"FDA"`,
#' `"NTID"`, and `"HVNTID"` on a replicate design, the FDA guidance data rules
#' stay unchanged.  Parallel designs are unchanged; when sequence or period
#' columns show a crossover yet no subject has both treatments, every subject
#' is incomplete and `be_assess()` stops with `pknca_error_be_too_few_subjects`
#' (inheriting `pknca_error_be_not_estimable`).  When incomplete crossover
#' subjects are excluded, one `pknca_message_be_incomplete_subjects` message
#' per call names them and their endpoints (and comparison pair when multi-arm
#' pairwise), also inheriting `pknca_message_be_design_levels_dropped` if
#' period or sequence levels are lost; `n` counts the subjects analyzed.
#'
#' In multi-arm studies (more than two treatment arms), `comparison =
#' "pairwise"` (the default) analyzes each test-versus-reference comparison on
#' the data of those two arms only, excluding other treatment arms, as
#' recommended by ICH M13A (2024, section 2.2.3) and the EMA bioequivalence
#' guideline (CPMP/EWP/QWP/1401/98 Rev. 1).  Every reported quantity for a
#' comparison (`gm_*` for both arms, `gmr_percent`, confidence interval,
#' degrees of freedom, and any residual or within-subject variance used by the
#' decision) comes from that two-arm fit.  `comparison = "all_arms"` fits a
#' single model across all arms for every model type (including fixed-effects
#' ANOVA).  Two-arm studies give identical estimates under both options.
#' Sparse bootstraps have no joint multi-arm model, so only `"pairwise"` is
#' supported for `PKNCAresults_sparse_bootstrap`.
#'
#' When a crossover or replicate design does not allow the treatment effect to
#' be separated from the period (and sequence) effects -- for example, when
#' every subject receives the same sequence -- the default `"lmer"` model (and
#' `"isc"` when an FDA `"RSABE"` decision uses the intra-subject contrasts
#' rather than the unscaled FDA mixed model) keeps returning its ratio and
#' confidence interval and signals a warning of class
#' `pknca_warning_be_trt_aliased_period` naming the affected endpoint and
#' comparison, noting that the reported ratio includes any period effect.  When
#' the fixed-effects contrast (`"anova"`, or `"isc"` on a non-replicate design)
#' cannot estimate a treatment contrast -- for example, because treatment is
#' aliased with subject or period -- `be_assess()` stops with
#' `pknca_error_be_trt_not_estimable` (on a replicate design, `"isc"` instead
#' attempts the FDA mixed model, which fails for an aliased treatment, so FDA
#' decisions needing the unscaled criterion stop with
#' `pknca_error_be_fda_model_unavailable` and other decision frameworks, such
#' as `"ABE"`, stop with `pknca_error_be_estimate_not_finite`).
#'
#' The unweighted mean of sequence means used by the FDA intra-subject
#' contrasts cancels additive period effects only when every period has zero
#' net weight across the sequences entering the estimate (which holds for
#' standard balanced-sequence designs such as `TR`/`RT`, `TRTR`/`RTRT`,
#' `TRT`/`RTR`, and complete `TRR`/`RTR`/`RRT`, even with unequal subject
#' counts per sequence).  When any period has a non-zero net weight -- for
#' example a two-sequence `TRR`/`RTR` study, or a `TRR`/`RTR`/`RRT` study in
#' which no `RRT` subject has complete data -- `be_assess()` keeps the
#' intra-subject contrast estimate unchanged and signals a warning of class
#' `pknca_warning_be_isc_period_unbalanced` naming the affected endpoint,
#' comparison, non-canceling periods, and affected quantity (the ratio for
#' `"RSABE"`, the scaled criterion for `"NTID"`) wherever that estimate is
#' reported or decides (never for decisions that use a model with a period
#' term, such as the unscaled `"ABE"` fallback or `"HVNTID"`).
#'
#' When a crossover comparison leaves zero within-subject residual degrees of
#' freedom in the fixed-effects design with a subject effect (for example, two
#' complete subjects in a 2x2 crossover, with or without excluded incomplete
#' subjects), `"lmer"` and `"nlme"` stop with the same error and message as
#' `"anova"`: `pknca_error_be_trt_not_estimable` when the fixed-effects
#' treatment contrast is aliased (such as two subjects across three arms in
#' sequences `RTS` and `TSR` under pairwise comparison) and
#' `pknca_error_be_contrast_no_df` (inheriting `pknca_error_be_no_df` and
#' `pknca_error_be_not_estimable`) otherwise.  When a comparison otherwise has
#' no usable contrast degrees of freedom -- Satterthwaite contrast degrees of
#' freedom below 1 (with a `1e-3` tolerance for iterative REML precision) or not
#' finite for `"lmer"`, or non-finite or non-positive contrast degrees of
#' freedom for `"anova"`, `"isc"`, `"nlme"`, or `"gls"` -- `be_assess()` also
#' stops with `pknca_error_be_contrast_no_df`.  When a replicated formulation
#' needed by a reference-scaled decision has zero residual within-subject
#' degrees of freedom, it stops with `pknca_error_be_within_var_no_df` (also
#' inheriting `pknca_error_be_no_df` and `pknca_error_be_not_estimable`).
#'
#' Errors indicating that the data cannot support the requested estimate all
#' inherit from `pknca_error_be_not_estimable`:
#' `pknca_error_be_reference_unusable`, `pknca_error_be_no_test_levels`,
#' `pknca_error_be_too_few_subjects`, `pknca_error_be_single_treatment`,
#' `pknca_error_be_endpoint_not_repeated`, `pknca_error_be_covariate_constant`,
#' `pknca_error_be_covariate_aliased`, `pknca_error_be_model_failed`
#' (`pknca_error_be_lmer_failed`, `pknca_error_be_lm_failed`,
#' `pknca_error_be_nlme_failed`, `pknca_error_be_gls_failed`,
#' `pknca_error_be_emmeans_failed`, and `pknca_error_be_fda_model_failed`),
#' `pknca_error_be_trt_not_estimable`, `pknca_error_be_no_df`
#' (`pknca_error_be_contrast_no_df` and `pknca_error_be_within_var_no_df`),
#' `pknca_error_be_estimate_not_finite`, `pknca_error_be_isc_insufficient`
#' (including `pknca_error_be_isc_sequence_missing` and
#' `pknca_error_be_isc_sequence_inconsistent`), `pknca_error_be_fda_model`
#' (including `pknca_error_be_fda_model_unavailable` and the FDA mixed-model
#' fit failures), and `pknca_error_be_bootstrap_too_few_replicates`.
#'
#' For the results of a sparse bootstrap (Shen and Machado 2017; see
#' [sparse_bootstrap()]), there is one estimate per treatment, from the sparse
#' data, rather than one per subject.  The ratio of the test and reference
#' estimates is the point estimate, and its confidence interval is the
#' percentile interval of the ratios of the bootstrap replicates (`model_type =
#' "bootstrap"`).  The `gm_*` columns hold the estimates of each treatment with
#' their percentile intervals.  A parallel design resamples the treatments
#' independently; for a crossover, give the treatment column as `paired` to
#' [sparse_bootstrap()].  There is no within-subject variance, so only the
#' `"ABE"` and `"descriptive"` frameworks apply, and the results may have no
#' groups other than `reference_col` (filter them first).  Each endpoint and
#' test comparison requires at least `min_replicates` surviving (finite)
#' bootstrap replicate ratios, otherwise `be_assess()` stops with
#' `pknca_error_be_bootstrap_too_few_replicates`; the caption reports the
#' surviving replicate count out of `n_boot`.
#'
#' @references
#' International Council for Harmonisation.  ICH M13A: Bioequivalence for
#' immediate-release solid oral dosage forms.  Step 4, 23 July 2024, section
#' 2.2.3.
#'
#' European Medicines Agency.  Guideline on the investigation of
#' bioequivalence.  CPMP/EWP/QWP/1401/98 Rev. 1/Corr**, 2010.
#'
#' Shen M, Machado SG.  Bioequivalence evaluation of sparse sampling
#' pharmacokinetics data using bootstrap resampling method.  Journal of
#' Biopharmaceutical Statistics.  2017;27(2):257-264.
#' doi:10.1080/10543406.2016.1265543
#'
#' @param object A `PKNCAresults` object or a tidy long data.frame with a
#'   `PPTESTCD` column of parameter names, a `PPORRES`/`PPSTRES` column of
#'   values, and subject/sequence/period/treatment columns.  The results of a
#'   sparse bootstrap (from a `PKNCAconc` object made by [sparse_bootstrap()])
#'   are compared with the percentile intervals of the bootstrap replicates
#'   (Shen and Machado 2017); see Details.
#' @param ... Arguments passed to the methods.  Any unused argument (named or
#'   unnamed) stops with `pknca_error_unknown_argument`.
#' @param reference_col The column identifying the formulation/treatment.
#' @param reference_value The value of `reference_col` that is the reference
#'   formulation.
#' @param endpoints Character vector of NCA parameters (matched against
#'   `PPTESTCD`) to assess.
#' @param regulator The regulatory framework (see [be_regulator()]); one of
#'   `"ABE"`, `"EMA"`, `"HC"`, `"GCC"`, `"FDA"`, `"NTID"`, `"HVNTID"`, or
#'   `"descriptive"` (no acceptance limits or pass/fail).
#' @param model_type The model for the average-BE point estimate, one of
#'   `"lmer"` (mixed model, default for non-EMA/non-FDA crossover/replicate
#'   designs), `"anova"` (fixed-effects, default for `"EMA"` and for parallel
#'   designs), `"isc"` (intra-subject contrasts, default for the FDA
#'   reference-scaled frameworks), `"nlme"` (mixed model with treatment-specific
#'   residual variances, for crossover/replicate designs), or `"gls"`
#'   (generalized least squares with treatment-specific residual variances, for
#'   parallel designs).  When `NULL` (default) it is chosen from the design,
#'   the regulator, and `heteroscedastic`; an explicit value overrides the
#'   default.
#' @param alpha The significance level; the confidence interval has level
#'   `1 - alpha` (default `0.10` gives the 90% interval).
#' @param subject,sequence,period Column names for the subject, randomization
#'   sequence, and period.  When `NULL` they are taken from the `PKNCAresults`
#'   object or detected from common column names.  `sequence` may be absent.
#'   `period` may be absent when each subject has one row per requested
#'   endpoint (a parallel design), and the data are then a single period.
#'   Period values keep their value order, including numeric order for numeric
#'   text and text with a shared non-digit prefix followed by a whole number
#'   (such as `"P1"` to `"P10"`).
#' @param design An optional [be_design()] object.  When `NULL`, the design is
#'   classified from the subjects, periods, and treatments of the requested
#'   endpoints that have at least one usable value, including administrations
#'   of those treatments where an endpoint's value is missing or non-positive.
#' @param covariates An optional character vector of column names added to
#'   every model as additive fixed effects (numeric columns as linear terms,
#'   character or factor columns as factors).  They must not be missing in any
#'   analyzed row.  For a `PKNCAresults` object they must be columns of
#'   `as.data.frame(object)`, which means grouping columns.  The within-subject
#'   variances used for reference scaling and the intra-subject contrasts do not
#'   use covariates.
#' @param heteroscedastic Logical.  When `TRUE`, estimate a separate residual
#'   variance for each treatment (see Details).
#' @param widen_endpoints For the expanding-limits frameworks (`"EMA"`, `"HC"`,
#'   and `"GCC"`), endpoints whose acceptance limits widen in addition to the
#'   framework's own choice (the endpoints judged like Cmax for the EMA and GCC,
#'   and like Cmax and AUC -- except `cmin*` and `ctrough*` -- for Health
#'   Canada; see [be_regulator()]).  Use it for an endpoint
#'   that the guidance widens but PKNCA cannot recognize from its name, such as
#'   a partial AUC of a modified-release product (EMA), or an endpoint that is
#'   neither a PKNCA parameter nor a CDISC code.  Naming an endpoint for another framework is an error;
#'   [be_compare()] passes it to the expanding-limits frameworks only, and each
#'   adds it to its own choice.
#' @param widen_default For the expanding-limits frameworks, whether the
#'   framework's own choice of endpoints widens (the default, `TRUE`).  With
#'   `FALSE` only the endpoints in `widen_endpoints` widen, for example none
#'   when the protocol did not specify widening in advance or for Health Canada
#'   steady-state data (where AUCtau and Cmax keep 80.00-125.00%, since PKNCA
#'   cannot tell steady-state from single-dose data and widens them by default
#'   on replicated data); Health Canada still judges `cmin*` and `ctrough*` by
#'   their point estimate (`>= 80.0%`, no upper limit).  A replicated reference
#'   is required only when at least one requested endpoint can widen, so a
#'   non-replicated design is accepted both when no requested endpoint widens
#'   by rule and when `widen_default = FALSE` with empty `widen_endpoints`.
#'   `FALSE` for another framework is an error; [be_compare()] applies it to
#'   the expanding-limits frameworks only.
#' @param min_replicates For sparse-bootstrap results
#'   (`PKNCAresults_sparse_bootstrap`), the minimum number of finite bootstrap
#'   replicate ratios required per endpoint and test formulation; `NULL` (the
#'   default) is `0.9`.  A value in `(0, 1]` is a fraction of `n_boot` (the
#'   required count is `ceiling(min_replicates * n_boot)`, so `1` requires every
#'   replicate); a value greater than `1` must be a whole count; anything else
#'   stops with `pknca_error_be_min_replicates_invalid`.  Fewer surviving
#'   replicates stop with `pknca_error_be_bootstrap_too_few_replicates`.  For
#'   inputs that are not a sparse bootstrap, any value stops with
#'   `pknca_error_be_min_replicates_not_bootstrap`.
#' @param comparison How multi-arm studies (more than two treatment arms) are
#'   analyzed: `"pairwise"` (the default) subsets each endpoint to the
#'   reference and one test arm per comparison, excluding other arms per ICH
#'   M13A section 2.2.3 and the EMA bioequivalence guideline
#'   (CPMP/EWP/QWP/1401/98 Rev. 1); `"all_arms"` fits a single model over all
#'   arms for every model type (in a crossover, keeping subjects with usable
#'   data for the reference and at least one test formulation).  Any other
#'   value stops with `pknca_error_be_comparison_invalid`.  For sparse
#'   bootstraps, `"all_arms"` stops with `pknca_error_be_bootstrap_argument`.
#' @returns An object of class `be_assess` (a data.frame), ordered by endpoint
#'   (in the order requested) then by test formulation (reference-first), with
#'   one row per endpoint and test formulation and the columns `endpoint`,
#'   `test`, `n` (the number of subjects analyzed behind the ratio shown; see
#'   Details),
#'   `design` (the design label from [be_design()]: under
#'   `comparison = "pairwise"` when `design` is not supplied explicitly, each
#'   row reports the two-arm design of that reference-test pair, matching a
#'   two-arm-only call; under `comparison = "all_arms"` or when `design` is
#'   supplied explicitly, it reports the whole-study design), `units` (the
#'   endpoint's measurement units, which may differ
#'   between endpoints but must be consistent within each endpoint:  mixed
#'   units stop with `pknca_error_be_units_mixed` and partially missing units
#'   stop with `pknca_error_be_units_partial_missing`; when units are not
#'   provided or all `NA`, the column is `NA` and a
#'   `pknca_warning_be_units_missing` warning is signaled), the reference and
#'   test geometric means with their 90% confidence intervals on the measurement
#'   scale (`gm_reference`, `gm_reference_lower`, `gm_reference_upper`,
#'   `gm_test`, `gm_test_lower`, `gm_test_upper`; for `model_type = "anova"`
#'   and `"isc"` in designs with repeated subjects these come from the `"lmer"`
#'   mixed model with subject as a random effect, requiring `lme4`, `lmerTest`,
#'   and `emmeans`, so `gm_test / gm_reference` equals `gmr_percent / 100` only
#'   for complete balanced data, while parallel designs keep the subject-free
#'   `lm` fit), `gmr_percent`, `ci_lower`, `ci_upper`,
#'   `cvwr_percent`, `cvwt_percent`, `swr`, `rule`, `limit_lower`,
#'   `limit_upper`, `criterion`, `regulator`, `model_type`, `comparison`, and
#'   `pass`.  `rule`
#'   names the criterion the row's decision used: `"ABE"` (the confidence
#'   interval within 80.00-125.00%), `"ABEL"` (the confidence interval within
#'   widened limits), `"PE"` (the point estimate alone, at least 80.0% with no
#'   upper limit for Health Canada `cmin*` and `ctrough*`), `"RSABE"` (the
#'   reference-scaled bound), `"NTID"`, or `"HVNTID"`.  `limit_*` are `NA` for
#'   the RSABE criterion, `limit_upper` is `Inf` for a one-sided lower limit
#'   (`"PE"`), and `criterion` is `NA` for the limit-based frameworks.  For
#'   `regulator = "descriptive"` the `rule`, `limit_lower`, `limit_upper`,
#'   `criterion`, and `pass` columns are omitted.
#'   A `caption` attribute documents the model, the decision rule for each
#'   endpoint, and its source guidance, or states that no regulatory decision
#'   was applied.
#' @family Bioequivalence
#' @seealso [be_compare()] to assess one dataset under several frameworks,
#'   [be_within_var()], and [be_regulator()].
#' @examplesIf requireNamespace("lme4", quietly = TRUE) && requireNamespace("lmerTest", quietly = TRUE) && requireNamespace("emmeans", quietly = TRUE)
#' # A replicate-design crossover in long (PPTESTCD/PPORRES) format
#' set.seed(1)
#' nsub <- 24
#' seqs <- rep(c("TRTR", "RTRT"), length.out = nsub)
#' b <- stats::rnorm(nsub, sd = 0.4)
#' d <- do.call(rbind, lapply(seq_len(nsub), function(i) {
#'   trt <- strsplit(seqs[i], "")[[1]]
#'   data.frame(
#'     subject = i, sequence = seqs[i], period = seq_along(trt), treatment = trt,
#'     PPTESTCD = "cmax",
#'     PPORRES = exp(log(100) + ifelse(trt == "T", 0.04, 0) + b[i] +
#'                     stats::rnorm(length(trt), sd = 0.45))
#'   )
#' }))
#' # The EMA widens the limits of Cmax
#' be_assess(d, reference_col = "treatment", reference_value = "R",
#'           endpoints = "cmax", regulator = "EMA")
#' @export
be_assess <- function(object, ...) {
  UseMethod("be_assess")
}

#' @rdname be_assess
#' @export
be_assess.default <- function(object, reference_col, reference_value,
                              endpoints = c(
                                "cmax", "aucinf.obs", "aucinf.pred", "auclast"
                              ),
                              regulator = "ABE", model_type = NULL,
                              alpha = 0.10, subject = NULL, sequence = NULL,
                              period = NULL, design = NULL, covariates = NULL,
                              heteroscedastic = FALSE, widen_endpoints = NULL,
                              widen_default = TRUE, min_replicates = NULL,
                              comparison = c("pairwise", "all_arms"), ...) {
  assert_unknown_dots("be_assess", ..., allowed = ".lmer_cache")
  .be_assert_no_min_replicates(min_replicates)
  comparison <- .be_check_comparison(comparison)
  dots <- list(...)
  out <- .be_fit_models(
    object, reference_col = reference_col, reference_value = reference_value,
    endpoints = endpoints, regulator = regulator, model_type = model_type,
    alpha = alpha, subject = subject, sequence = sequence, period = period,
    design = design, covariates = covariates,
    heteroscedastic = heteroscedastic, widen_endpoints = widen_endpoints,
    widen_default = widen_default, comparison = comparison,
    lmer_cache = dots[[".lmer_cache"]]
  )
  .be_assess_object(out, alpha)
}

#' @export
as.data.frame.be_assess <- function(x, ...) {
  for (a in c("regulator", "model_type", "design", "alpha", "comparison")) {
    attr(x, a) <- NULL
  }
  class(x) <- "data.frame"
  x
}

# Round the numeric estimate/limit columns and format the RSABE criterion for
# display in bioequivalence tables.
.be_format_table <- function(d, digits = 2) {
  round_cols <- c(
    "gm_reference", "gm_reference_lower", "gm_reference_upper",
    "gm_test", "gm_test_lower", "gm_test_upper",
    "gmr_percent", "ci_lower", "ci_upper", "cvwr_percent", "cvwt_percent",
    "swr", "limit_lower", "limit_upper"
  )
  for (cc in intersect(round_cols, names(d))) {
    d[[cc]] <- round(d[[cc]], digits)
  }
  if ("criterion" %in% names(d)) {
    d$criterion <- signif(d$criterion, 4)
  }
  d
}

#' @export
format.be_assess <- function(x, digits = 2, ...) {
  .be_format_table(as.data.frame(x), digits = digits)
}

# Format the confidence level from an object's `alpha` attribute, or NULL.
.be_attr_ci <- function(x) {
  alpha <- attr(x, "alpha")
  if (is.numeric(alpha) && length(alpha) == 1L && !is.na(alpha)) {
    sprintf("%g%% CI", (1 - alpha) * 100)
  }
}

# Return non-empty regulator names from an object's `regulators` attribute.
.be_attr_regulators <- function(x) {
  regs <- attr(x, "regulators")
  if (is.character(regs)) {
    regs[!is.na(regs) & nzchar(regs)]
  } else {
    character()
  }
}

# Print an object's `caption` attribute when it is a non-empty string.
.be_print_caption <- function(x, fill = FALSE) {
  cap <- attr(x, "caption")
  if (checkmate::test_string(cap, min.chars = 1)) {
    cat(paste0("\nCaption: ", cap, "\n"), fill = fill)
  }
}

#' @export
print.be_assess <- function(x, ...) {
  reg <- attr(x, "regulator")
  mt <- attr(x, "model_type")
  des <- attr(x, "design")
  comp <- attr(x, "comparison")
  ci <- .be_attr_ci(x)
  lines <- character()
  if (checkmate::test_string(reg, min.chars = 1)) {
    lead <- if (identical(reg, "descriptive")) {
      "Treatment comparison: descriptive, no regulatory decision"
    } else {
      paste0("Bioequivalence assessment: ", reg)
    }
    details <- c(
      if (checkmate::test_string(mt, min.chars = 1)) {
        paste0("model_type ", mt)
      },
      ci
    )
    if (length(details) > 0L) {
      lead <- paste0(lead, " (", paste(details, collapse = ", "), ")")
    }
    lines <- c(lines, lead)
  }
  meta <- c(
    if (checkmate::test_string(des, min.chars = 1)) {
      paste0("Design: ", des)
    },
    if (checkmate::test_string(comp, min.chars = 1)) {
      paste0("comparison: ", comp)
    }
  )
  if (length(meta) > 0L) {
    lines <- c(lines, paste(meta, collapse = ", "))
  }
  if (length(lines) > 0L) {
    cat(paste0(paste(lines, collapse = "\n"), "\n\n"))
  }
  print.data.frame(format(x), row.names = FALSE, ...)
  .be_print_caption(x, fill = TRUE)
  invisible(x)
}

#' @export
summary.be_assess <- function(object, ...) {
  d <- as.data.frame(object)
  keep <- c(
    "endpoint", "test", "gmr_percent", "ci_lower", "ci_upper", "rule", "pass"
  )
  out <- .be_format_table(d[, intersect(keep, names(d)), drop = FALSE], 2)
  reg <- attr(object, "regulator")
  mt <- attr(object, "model_type")
  comp <- attr(object, "comparison")
  ci <- .be_attr_ci(object)
  has_pass <- "pass" %in% names(out)
  details <- c(
    if (checkmate::test_string(mt, min.chars = 1)) {
      paste0("model_type ", mt)
    },
    if (checkmate::test_string(comp, min.chars = 1)) {
      paste0("comparison ", comp)
    },
    ci
  )
  lead <- if (checkmate::test_string(reg, min.chars = 1)) {
    paste0(reg, " assessment")
  } else if (length(details) > 0L) {
    "Assessment"
  }
  if (!is.null(lead) && length(details) > 0L) {
    lead <- paste0(lead, " (", paste(details, collapse = ", "), ")")
  }
  note <- if (has_pass) {
    "pass = bioequivalent."
  } else {
    "no regulatory decision was applied."
  }
  caption <- if (!is.null(lead)) {
    paste0(lead, "; ", note)
  } else if (has_pass) {
    "Pass = bioequivalent."
  } else {
    "No regulatory decision was applied."
  }
  structure(
    out,
    class = c("summary_be_assess", "data.frame"),
    caption = caption,
    comparison = comp
  )
}

#' @export
print.summary_be_assess <- function(x, ...) {
  print.data.frame(as.data.frame(x), row.names = FALSE, ...)
  .be_print_caption(x)
  invisible(x)
}

# Warning and message classes that be_compare() collapses across its
# per-regulator calls to be_assess(), re-signaling each distinct condition once
# after the loop.
.be_compare_collapsed_warnings <- c(
  "pknca_warning_be_units_missing",
  "pknca_warning_be_few_replicated_subjects",
  "pknca_warning_be_nonpositive_dropped",
  "pknca_warning_be_unusable_arms_dropped",
  "pknca_warning_be_trt_aliased_period",
  "pknca_warning_be_isc_period_unbalanced",
  "pknca_message_be_incomplete_subjects"
)

# Keep a warning or message whose class matches `classes` in `collector` and
# muffle it.
.be_collect_collapsed_warning <- function(cnd, collector, classes) {
  if (inherits(cnd, classes)) {
    pknca_keep_regimen_warning(cnd, collector)
  }
}

#' Compare a bioequivalence dataset across regulatory frameworks
#'
#' `be_compare()` runs [be_assess()] under several regulatory frameworks and
#' stacks the results, so the same study can be judged side by side under the
#' different reference-scaling rules.  Frameworks that the design does not
#' support (for example NTID on a partial replicate, or an expanding-limits
#' framework on a non-replicated design when at least one requested endpoint
#' can widen) are skipped with a warning; expanding-limits frameworks are
#' included on non-replicated designs whenever no requested endpoint can widen
#' under that framework (for example `"EMA"` and `"GCC"` for AUC alone, or
#' `"HC"` for `cmin*`/`ctrough*` alone).
#' When every framework fails because the data give no usable estimate (for
#' example no degrees of freedom; an error of class
#' `pknca_error_be_not_estimable`), that error is raised.  Rows for the
#' `"descriptive"` framework have `NA` in the decision columns.
#'
#' @inheritParams be_assess
#' @param regulators A character vector of regulatory frameworks to compare (see
#'   [be_regulator()]).
#' @returns An object of class `be_compare` (a data.frame) with the
#'   [be_assess()] columns for every endpoint, test formulation, and regulator.
#' @family Bioequivalence
#' @seealso [be_assess()]
#' @examplesIf requireNamespace("lme4", quietly = TRUE) && requireNamespace("lmerTest", quietly = TRUE) && requireNamespace("emmeans", quietly = TRUE)
#' set.seed(1)
#' nsub <- 24
#' seqs <- rep(c("TRTR", "RTRT"), length.out = nsub)
#' b <- stats::rnorm(nsub, sd = 0.4)
#' d <- do.call(rbind, lapply(seq_len(nsub), function(i) {
#'   trt <- strsplit(seqs[i], "")[[1]]
#'   data.frame(
#'     subject = i, sequence = seqs[i], period = seq_along(trt), treatment = trt,
#'     PPTESTCD = "auclast",
#'     PPORRES = exp(log(100) + ifelse(trt == "T", 0.04, 0) + b[i] +
#'                     stats::rnorm(length(trt), sd = 0.45))
#'   )
#' }))
#' be_compare(d, reference_col = "treatment", reference_value = "R",
#'            endpoints = "auclast", regulators = c("EMA", "HC", "GCC", "FDA"))
#' @export
be_compare <- function(object, reference_col, reference_value,
                       endpoints = c(
                         "cmax", "aucinf.obs", "aucinf.pred", "auclast"
                       ),
                       regulators = c("ABE", "EMA", "HC", "GCC", "FDA"),
                       model_type = NULL, alpha = 0.10,
                       subject = NULL, sequence = NULL, period = NULL,
                       design = NULL, covariates = NULL,
                       heteroscedastic = FALSE, widen_endpoints = NULL,
                       widen_default = TRUE, min_replicates = NULL,
                       comparison = c("pairwise", "all_arms")) {
  # Input errors are raised here, once; inside the per-framework loop below they
  # would be reported as every framework being skipped.  The choices come from
  # be_regulator() and be_fit_model_single() so there is one list of each.
  checkmate::assert_character(regulators, min.len = 1, any.missing = FALSE)
  checkmate::assert_subset(regulators, choices = eval(formals(be_regulator)$name))
  checkmate::assert_choice(model_type, choices = eval(formals(be_fit_model_single)$model_type), null.ok = TRUE)
  assert_numeric_between(alpha, lower = 0, upper = 1)
  checkmate::assert_flag(heteroscedastic)
  comparison <- .be_check_comparison(comparison)
  is_boot <- inherits(object, "PKNCAresults_sparse_bootstrap")
  if (is_boot) {
    .be_check_bootstrap_comparison(comparison)
    sparse_bootstrap_min_replicates(
      min_replicates,
      as_PKNCAconc(object)$bootstrap$n_boot
    )
  } else {
    .be_assert_no_min_replicates(min_replicates)
  }
  # be_dataset() validates the data, columns, and covariates; be_assess()
  # repeats its warnings for each framework, so they are not shown twice.
  ds <- suppressWarnings(
    be_dataset(object, reference_col, reference_value, endpoints, subject, sequence, period,
               covariates = covariates)
  )
  .be_check_widening(widen_endpoints, widen_default, ds$endpoints)
  results <- list()
  failures <- list()
  lmer_cache <- new.env(parent = emptyenv())
  held_warnings <- pknca_regimen_warning_collector()
  keep_warning <- purrr::partial(
    .be_collect_collapsed_warning,
    collector = held_warnings,
    classes = .be_compare_collapsed_warnings
  )
  withCallingHandlers(
    for (rg in regulators) {
      # Only the expanding-limits frameworks widen; each adds `widen_endpoints`
      # to its own choice of endpoints.
      abel <- identical(be_regulator(rg)$scaling, "abel")
      assess_args <- list(
        object = object, reference_col = reference_col,
        reference_value = reference_value, endpoints = endpoints,
        regulator = rg, model_type = model_type, alpha = alpha,
        subject = subject, sequence = sequence, period = period,
        design = design, covariates = covariates,
        heteroscedastic = heteroscedastic,
        widen_endpoints = if (abel) widen_endpoints,
        widen_default = if (abel) widen_default else TRUE,
        min_replicates = min_replicates,
        comparison = comparison
      )
      if (!is_boot) {
        assess_args[[".lmer_cache"]] <- lmer_cache
      }
      res <- try(do.call(be_assess, assess_args, quote = TRUE), silent = TRUE)
      if (inherits(res, "try-error")) {
        failures[[rg]] <- attr(res, "condition")
        rlang::warn(
          sprintf("Skipping %s: %s", rg, conditionMessage(failures[[rg]])),
          class = "pknca_warning_be_skipped_framework"
        )
      } else {
        results[[rg]] <- as.data.frame(res)
      }
    },
    warning = keep_warning,
    message = keep_warning
  )
  for (cnd in held_warnings$conditions) {
    rlang::cnd_signal(cnd)
  }
  if (length(results) == 0) {
    if (all(vapply(failures, inherits, logical(1), what = "pknca_error_be_not_estimable"))) {
      # The data, not the frameworks, prevent every assessment.
      rlang::cnd_signal(failures[[1]])
    }
    rlang::abort(
      "No regulatory framework could be assessed for this design.",
      class = "pknca_error_be_no_frameworks"
    )
  }
  # bind_rows() fills the decision columns with NA for "descriptive" rows.
  out <- as.data.frame(dplyr::bind_rows(results))
  rownames(out) <- NULL
  structure(
    out,
    class = c("be_compare", "data.frame"),
    regulators = names(results), alpha = alpha, comparison = comparison
  )
}

#' @export
as.data.frame.be_compare <- function(x, ...) {
  for (a in c("regulators", "alpha", "comparison")) {
    attr(x, a) <- NULL
  }
  class(x) <- "data.frame"
  x
}

#' @export
print.be_compare <- function(x, ...) {
  regs <- .be_attr_regulators(x)
  comp <- attr(x, "comparison")
  details <- c(
    .be_attr_ci(x),
    if (checkmate::test_string(comp, min.chars = 1)) {
      paste0("comparison: ", comp)
    }
  )
  if (length(regs) > 0L || length(details) > 0L) {
    header <- if (length(regs) > 0L) {
      paste0("Bioequivalence comparison across ", paste(regs, collapse = ", "))
    } else {
      "Bioequivalence comparison"
    }
    if (length(details) > 0L) {
      header <- paste0(header, " (", paste(details, collapse = ", "), ")")
    }
    cat(paste0(header, "\n\n"))
  }
  d <- as.data.frame(x)
  show <- c(
    "regulator", "endpoint", "test", "gmr_percent", "ci_lower", "ci_upper",
    "cvwr_percent", "rule", "limit_lower", "limit_upper", "criterion", "pass"
  )
  d <- .be_format_table(d[, intersect(show, names(d)), drop = FALSE])
  print.data.frame(d, row.names = FALSE, ...)
  invisible(x)
}

#' @export
summary.be_compare <- function(object, ...) {
  d <- as.data.frame(object)
  comp <- attr(object, "comparison")
  can_pivot <- all(c("endpoint", "test", "regulator") %in% names(d))
  if (can_pivot) {
    if (!("pass" %in% names(d))) {
      # Only the descriptive framework was compared; it has no decision.
      d$pass <- NA
    }
    # Pivot to an endpoint x regulator grid of pass/fail.
    grid <- tapply(
      d$pass,
      list(paste(d$endpoint, d$test, sep = ":"), d$regulator),
      FUN = `[`, 1
    )
    grid <- as.data.frame.matrix(grid)
    grid <- cbind(endpoint = rownames(grid), grid)
    rownames(grid) <- NULL
    # Order regulators as supplied when the attribute is present.
    regs <- .be_attr_regulators(object)
    reg_order <- if (length(regs) > 0L) {
      intersect(regs, names(grid))
    } else {
      intersect(unique(d$regulator), names(grid))
    }
    out <- grid[, c("endpoint", reg_order), drop = FALSE]
    lead <- "Pass/fail by endpoint and regulator"
  } else {
    keep <- c(
      "regulator", "endpoint", "test", "gmr_percent",
      "ci_lower", "ci_upper", "rule", "pass"
    )
    out <- .be_format_table(d[, intersect(keep, names(d)), drop = FALSE], 2)
    lead <- "Bioequivalence comparison"
  }
  caption <- if (checkmate::test_string(comp, min.chars = 1)) {
    sprintf("%s (comparison: %s).", lead, comp)
  } else {
    paste0(lead, ".")
  }
  structure(
    out,
    class = c("summary_be_compare", "data.frame"),
    caption = caption,
    comparison = comp
  )
}

#' @export
print.summary_be_compare <- function(x, ...) {
  print.data.frame(as.data.frame(x), row.names = FALSE, ...)
  .be_print_caption(x)
  invisible(x)
}
