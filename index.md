# The PKNCA R Package ![](reference/figures/pknca-hex.png)

The PKNCA R package is designed to perform all noncompartmental analysis
(NCA) calculations for pharmacokinetic (PK) data. The package is broadly
separated into two parts (calculation and summary) with some additional
housekeeping functions.

Along with dense-sampling NCA and its summaries, PKNCA supports:

- sparse sampling designs
  ([`vignette("v04-sparse")`](https://humanpred.github.io/pknca/articles/v04-sparse.md))
- units, including automatic conversion to preferred reporting units
- imputation of missing or unmeasured data
  ([`vignette("v08-data-imputation")`](https://humanpred.github.io/pknca/articles/v08-data-imputation.md))
- CDISC-formatted output (`as.data.frame(out_format = "cdisc")`)
- bioequivalence assessment
  ([`vignette("v50-bioequivalence")`](https://humanpred.github.io/pknca/articles/v50-bioequivalence.md))

The primary and secondary goals of the PKNCA package are to 1) only give
correct answers to the specific questions being asked and 2) automate as
much as possible to simplify the task of the analyst. When automation
would leave ambiguity or make a choice that the analyst may have an
alternate preference for, it is either not used, is possible to override
or raises an error message.

PKNCA allows for inputs in any format and for ease of typical use, it
aligns with CDISC SDTM and ADaM standards so that
[`PKNCAconc()`](https://humanpred.github.io/pknca/reference/PKNCAconc.md)
can easily take `SDTM.PC` domain data,
[`PKNCAdose()`](https://humanpred.github.io/pknca/reference/PKNCAdose.md)
can easily take either `SDTM.EX` or `SDTM.EC` domains, and
[`pk.nca()`](https://humanpred.github.io/pknca/reference/pk.nca.md)
along with `as.data.frame(o_nca, out_format = "cdisc")` is very close to
`SDTM.PP` domain data.

Note that backward compatibility will not be guaranteed until version
1.0. Argument and function changes will continue until then. These will
be especially noticeable around the inclusion of IV NCA parameters and
additional specifications of the drug, which include dose amount and
route of administration.

# Citation

Citation information for the PKNCA package is available with a call to
`citation(package="PKNCA")`. The preferred citation until publication of
version 1.0 is below:

Denney W, Duvvuri S and Buckeridge C (2015). “Simple, Automatic
Noncompartmental Analysis: The PKNCA R Package.” *Journal of
Pharmacokinetics and Pharmacodynamics*, *42*(1), pp. 11-107,S65. ISSN
1573-8744, doi: 10.1007/s10928-015-9432-2, \<URL:
<https://pknca.humanpredictions.com/> \>.

# Installation

## From CRAN

The current stable version of PKNCA is available on CRAN. You can
install it and its dependencies using the following command:

``` R
install.packages("PKNCA")
```

## From GitHub

To install the development version from GitHub, type the following
commands:

``` R
install.packages("pak")
pak::pak("humanpred/pknca")
```

# Documentation

- Function reference and articles: <https://humanpred.github.io/pknca/>
- User Guide (book): <https://humanpred.github.io/pknca-book/>
- Vignettes: `vignette(package = "PKNCA")`, starting with
  [`vignette("v01-introduction-and-usage", package = "PKNCA")`](https://humanpred.github.io/pknca/articles/v01-introduction-and-usage.md)

# Calculating parameters

``` R
# Load the package
library(PKNCA)
# Set the business rule options with the PKNCA.options() function
# Load your concentration-time data
conc_raw <- read.csv("myconc.csv")
# Load your dose data
dose_raw <- read.csv("mydose.csv")
# Put your concentration data into a PKNCAconc object
o_conc <- PKNCAconc(data=conc_raw,
                    formula=conc~time|treatment+subject/analyte)
# Put your dose data into a PKNCAdose object
o_dose <- PKNCAdose(data=dose_raw,
                    formula=dose~time|treatment+subject)
# Combine the two (and automatically determine the intervals of
# interest
o_data <- PKNCAdata(o_conc, o_dose)
# Compute the NCA parameters
o_results <- pk.nca(o_data)
# Summarize the results
summary(o_results)
```

More help is available in the function help files. Be sure to look at
the PKNCA.options function for options to make PKNCA conform to your
company’s business rules on calculation and summarization.

# Feature requests

Please use the github issues page
(<https://github.com/humanpred/pknca/issues>) to make feature requests
and bug reports.
