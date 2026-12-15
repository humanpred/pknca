# Compute noncompartmental pharmacokinetics

Compute pharmacokinetic (PK) noncompartmental analysis (NCA) parameters.

## Details

PKNCA has been cross-validated with both Phoenix WinNonlin(R) and Pumas
(click here for the [cross-validation
article](http://www.humanpredictions.com/wp-content/uploads/2020/01/ACOP_2019_T102_NCA_performance_evaluation_Yingbo_revised.pdf))

A common workflow would load data from a file or database into a
data.frame then run the following code.

## See also

Useful links:

- <https://pknca.humanpredictions.com/>

- <https://github.com/humanpred/pknca>

- Report bugs at <https://github.com/humanpred/pknca/issues>

## Author

**Maintainer**: Bill Denney <wdenney@humanpredictions.com>
([ORCID](https://orcid.org/0000-0002-5759-428X))

Authors:

- Bill Denney <wdenney@humanpredictions.com>
  ([ORCID](https://orcid.org/0000-0002-5759-428X))

- Clare Buckeridge <clare.buckeridge@pfizer.com>

- Gerardo Jose Rodriguez <gerardo.jrac@gmail.com>
  ([ORCID](https://orcid.org/0000-0003-1413-0060))

Other contributors:

- Sridhar Duvvuri \[contributor\]

- Natalie Sang <nataliesang143@gmail.com> \[contributor\]

- Saumya Singh \[contributor\]

- Mark Papich ([ORCID](https://orcid.org/0000-0002-7591-7898))
  (contributed the horseshoe_crab_enrofloxacin data) \[data
  contributor\]

## Examples

``` r
if (FALSE) { # \dontrun{
# Load concentration-time data into a data.frame called d.conc
# with columns named "conc", "time", and "subject".
my.conc <- PKNCAconc(d.conc, conc~time|subject)
# Load dose-time data into a data.frame called d.dose
# with columns named "dose", "time", and "subject".
my.dose <- PKNCAdose(d.dose, dose~time|subject)
# Combine the concentration-time and dose-time data into an object
# ready for calculations.
my.data <- PKNCAdata(my.conc, my.dose)
# Perform the calculations
my.results <- pk.nca(my.data)
# Look at summary results
summary(my.results)
# Look at a listing of results
as.data.frame(my.results)
} # }
```
