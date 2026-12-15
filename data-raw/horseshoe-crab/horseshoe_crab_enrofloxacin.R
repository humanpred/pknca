# Build the `horseshoe_crab_enrofloxacin` dataset from the Phoenix WinNonlin
# exports contributed by Mark Papich (Kirby et al. 2018, PMID 29067728).
#
# Run from the package root:
#   Rscript data-raw/horseshoe-crab/horseshoe_crab_enrofloxacin.R

library(readxl)

read_crab <- function(path) {
  # Row 1 holds the column names and row 2 the Phoenix units; "-" marks a
  # missing sample.
  ret <- readxl::read_excel(
    path, sheet = "Sheet1", skip = 2, col_names = FALSE, col_types = "text",
    .name_repair = "minimal"
  )
  names(ret) <- c("time", "analyte", "subject", "conc")
  ret <- as.data.frame(ret)
  ret$conc[ret$conc %in% "-"] <- NA_character_
  ret$time <- as.numeric(ret$time)
  ret$conc <- as.numeric(ret$conc)
  stopifnot(!anyNA(ret$time))
  ret
}

d_enro <- read_crab("data-raw/horseshoe-crab/Crab Enrofloxacin.xlsx")
d_cipro <- read_crab("data-raw/horseshoe-crab/Crab Ciprofloxacin.xlsx")
stopifnot(
  all(d_enro$analyte == "Enrofloxacin"),
  all(d_cipro$analyte == "Ciprofloxacin")
)

# The ciprofloxacin sheet names each crab with a "C" suffix ("Crab_2C"); it is
# the same animal as "Crab_2" in the enrofloxacin sheet (both drugs come from
# one hemolymph sample, and the missing samples coincide).
d_cipro$subject <- sub("C$", "", d_cipro$subject)
stopifnot(
  identical(d_enro[, c("time", "subject")], d_cipro[, c("time", "subject")]),
  identical(is.na(d_enro$conc), is.na(d_cipro$conc))
)

horseshoe_crab_enrofloxacin <- rbind(d_enro, d_cipro)
horseshoe_crab_enrofloxacin$subject <-
  as.integer(sub("^Crab_", "", horseshoe_crab_enrofloxacin$subject))
horseshoe_crab_enrofloxacin$analyte <- tolower(horseshoe_crab_enrofloxacin$analyte)
# Every crab received one 5 mg/kg dose of enrofloxacin into the dorsal cardiac
# sinus at time 0.
horseshoe_crab_enrofloxacin$dose <- 5
horseshoe_crab_enrofloxacin$route <- "intravascular"
horseshoe_crab_enrofloxacin$concu <- "ug/mL"
horseshoe_crab_enrofloxacin$timeu <- "hr"
horseshoe_crab_enrofloxacin$doseu <- "mg/kg"

horseshoe_crab_enrofloxacin <-
  horseshoe_crab_enrofloxacin[
    order(
      horseshoe_crab_enrofloxacin$subject,
      -xtfrm(horseshoe_crab_enrofloxacin$analyte == "enrofloxacin"),
      horseshoe_crab_enrofloxacin$time
    ),
    c("subject", "analyte", "time", "conc", "concu", "timeu", "dose", "doseu", "route")
  ]
rownames(horseshoe_crab_enrofloxacin) <- NULL

usethis::use_data(horseshoe_crab_enrofloxacin, overwrite = TRUE, compress = "xz")
