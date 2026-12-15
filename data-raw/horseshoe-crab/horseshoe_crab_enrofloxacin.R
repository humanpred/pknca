# Build the `horseshoe_crab_enrofloxacin` dataset from the Phoenix WinNonlin
# exports contributed by Mark Papich (Kirby et al. 2018, PMID 29067728).
#
# Run from the package root:
#   Rscript data-raw/horseshoe-crab/horseshoe_crab_enrofloxacin.R

library(readxl)

# Convert text to numbers, stopping on any value that is neither missing nor a
# number (`as.numeric()` alone would make it NA with only a warning).
as_numeric_strict <- function(x, what) {
  ret <- suppressWarnings(as.numeric(x))
  bad <- !is.na(x) & is.na(ret)
  if (any(bad)) {
    stop("Unparseable ", what, ": ", paste(unique(x[bad]), collapse = ", "))
  }
  ret
}

read_crab <- function(path) {
  # Row 1 holds the column names and row 2 the Phoenix units; "-" marks a
  # missing sample.
  ret <- readxl::read_excel(
    path, sheet = "Sheet1", skip = 2, col_names = FALSE, col_types = "text",
    .name_repair = "minimal"
  )
  names(ret) <- c("time", "analyte", "subject", "conc")
  ret <- as.data.frame(ret)
  stopifnot(!anyNA(ret$time), !anyNA(ret$subject), !anyNA(ret$conc))
  ret$conc[ret$conc %in% "-"] <- NA_character_
  ret$time <- as_numeric_strict(ret$time, what = paste("time in", path))
  ret$conc <- as_numeric_strict(ret$conc, what = paste("concentration in", path))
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
stopifnot(grepl("^Crab_[0-9]+$", horseshoe_crab_enrofloxacin$subject))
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

stopifnot(
  !anyDuplicated(horseshoe_crab_enrofloxacin[, c("subject", "analyte", "time")]),
  all(is.finite(horseshoe_crab_enrofloxacin$time)),
  all(horseshoe_crab_enrofloxacin$time > 0),
  all(is.finite(horseshoe_crab_enrofloxacin$conc[!is.na(horseshoe_crab_enrofloxacin$conc)])),
  all(horseshoe_crab_enrofloxacin$conc >= 0, na.rm = TRUE)
)

usethis::use_data(horseshoe_crab_enrofloxacin, overwrite = TRUE, compress = "xz")
