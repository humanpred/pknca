# PKNCA Design Documents

This directory contains internal design review documents for the PKNCA package. These files are excluded from the R package build via `.Rbuildignore` and are intended for maintainers.

## Documents

| File | Contents |
|------|----------|
| [01-architecture.md](01-architecture.md) | Package structure, S3 OOP design, class hierarchy, parameter registration system |
| [02-best-practices.md](02-best-practices.md) | Roxygen2 docs, NAMESPACE hygiene, error handling, input validation, dependency review, test coverage |
| [03-performance.md](03-performance.md) | Identified performance bottlenecks, memory concerns, vectorization opportunities |
| [04-code-clarity.md](04-code-clarity.md) | Confusing sections, naming inconsistencies, underdocumented internals |
| [05-future-work.md](05-future-work.md) | Design decisions worth reconsidering, deprecation candidates, breaking changes for v1.0 |
| [registry-rules-plan.md](registry-rules-plan.md) | Ratios and metabolite ratios by rule, molar ratios through units, historical parameter names, and SE/DF companions (decisions of 2026-11-13) |
| [ctrough-predose-plan.md](ctrough-predose-plan.md) | Ctrough falls back to the start of a multiple-dose interval when the end is not estimable (decided):  the decisions verbatim, which end cases fall back, the start value (sample at the dose time, half-life extrapolation, the `predose_window` option), the half-life dependency, `PPANMETH`, everything that moves from `NA`, and what the code waits for |
| [uloq-plan.md](uloq-plan.md) | Concentrations above the upper limit of quantification:  the `uloq` argument, `Inf` as the marker, `PPULOQ`, AUCs not calculated, half-life, and compatibility (for decision) |
| [half-life-plan.md](half-life-plan.md) | Half-life calculation decisions and the behaviour that follows from them |
| [iv-auc-basis.md](iv-auc-basis.md) | IV bolus AUC basis and `c0` imputation decisions and the behaviour that follows from them |
| [auto-intervals.md](auto-intervals.md) | Automatic interval selection, user-set `single.dose.aucs`, and `auto.interval.method = "legacy"` argument checks |
| [bioequivalence-extension-plan.md](bioequivalence-extension-plan.md) | Design plan: comprehensive bioequivalence calculator in PKNCA. Starting point for extending the bioequivalence work on the `bioequivalence-functions` branch (PR [#547](https://github.com/humanpred/pknca/pull/547), which formalizes the prototype in PR [#490](https://github.com/humanpred/pknca/pull/490)) |
| [performance-optimization-plan.md](performance-optimization-plan.md) | Design plan: `pk.nca()` engine performance. Status: planned; findings from `Rprof` line-level profiling of commit `93bc3032` (2026-08-30), to be implemented after the secondary-parameters pull request merges |
| [secondary-parameters-plan.md](secondary-parameters-plan.md) | Implementation plan: secondary PK parameters (cross-interval linkage). Implementation-grade specification resolving issue 76 (secondary parameters such as renal clearance, bioavailability, accumulation ratio, and metabolite ratio, which need results from two different profiles) |
| [sparse-dense-unification-plan.md](sparse-dense-unification-plan.md) | Unifying sparse and dense NCA parameters: feasibility and plan. Status: feasibility analysis, no implementation (written against the code as of 2026-08-31, post PR 629) |

## Audit Date

This audit was conducted against PKNCA version 0.12.2 (branch: `main`, approximately March 2026).
