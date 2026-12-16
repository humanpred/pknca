#' Enrofloxacin and ciprofloxacin concentrations in Atlantic horseshoe crabs
#'
#' Hemolymph concentrations of enrofloxacin and of its metabolite
#' ciprofloxacin after a single 5 mg/kg injection of enrofloxacin into the
#' dorsal cardiac sinus of twelve Atlantic horseshoe crabs (*Limulus
#' polyphemus*), from Kirby et al. (2018).  The parent and the metabolite are in
#' one data frame, told apart by `analyte`, so it is ready for a metabolite to
#' parent ratio (see `vignette("v09-secondary-parameters", package = "PKNCA")`).
#'
#' Samples were taken at 0.5, 1.5, 4, 10, 24, 48, 72, 96, and 120 hours after
#' the dose and measured by high-pressure liquid chromatography.  There is no
#' sample at the time of the dose.  Crab 3 has no samples from 10 hours on, and
#' crab 14 none at 4 hours; those rows are kept with a missing `conc`.  Both
#' analytes were measured in each sample, so the two analytes have the same
#' subjects and times.
#'
#' @format A data frame with 216 rows (12 crabs, 2 analytes, 9 times) and 9
#'   columns:
#' \describe{
#'   \item{subject}{Crab number (integer)}
#'   \item{analyte}{`"enrofloxacin"` (the parent, which was dosed) or
#'     `"ciprofloxacin"` (its metabolite)}
#'   \item{time}{Time after the dose}
#'   \item{conc}{Hemolymph concentration of `analyte`; `NA` where no sample was
#'     measured}
#'   \item{concu}{Unit of `conc`, `"ug/mL"`}
#'   \item{timeu}{Unit of `time`, `"hr"`}
#'   \item{dose}{Enrofloxacin dose, given once at time 0}
#'   \item{doseu}{Unit of `dose`, `"mg/kg"`}
#'   \item{route}{Route of the dose, `"intravascular"` (injection into the
#'     dorsal cardiac sinus)}
#' }
#' @source Contributed by Mark Papich, with many thanks for his generous
#'   contribution of these data.  The data are those of Kirby A, Lewbart GA,
#'   Hancock-Ronemus A, Papich MG. Pharmacokinetics of enrofloxacin and
#'   ciprofloxacin in Atlantic horseshoe crabs (*Limulus polyphemus*) after
#'   single injection. *J Vet Pharmacol Ther*. 2018;41(2):349-353.
#'   \doi{10.1111/jvp.12462}. PMID: 29067728.  The script that builds the data
#'   set from the contributed Phoenix WinNonlin exports is
#'   `data-raw/horseshoe-crab/horseshoe_crab_enrofloxacin.R` in the PKNCA source
#'   repository.
#' @examples
#' head(horseshoe_crab_enrofloxacin)
"horseshoe_crab_enrofloxacin"
