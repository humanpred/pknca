# The summaries of the families of parameters, set from the registry so that a
# parameter PKNCA registers in a family is summarized as the rest of it is.  It
# runs once every parameter is registered (from R/zzz-pk.calc.dn.R), because
# PKNCA.set.summary() accepts only registered names; a parameter another package
# registers later sets its own summary.  The parameters outside these families,
# and the standard errors and degrees of freedom of any family (summarized with
# their estimates), are summarized where they are registered.
set_summary_families <- function() {
  all_intervals <- get.interval.cols()
  current <-
    setdiff(names(all_intervals), names(parameter_renames(all_intervals)))
  geometric <-
    c(
      # The areas of the profile and of an interval
      pknca_auc_roots(),
      # The average concentrations
      grep(x = current, pattern = "^cav\\.", value = TRUE),
      # The clearances, renal clearances, elimination rate constants, mean
      # residence times, volumes, and effective half-lives
      grep(
        x = current,
        pattern = "^(cl|clr|kel|mrt|vss|vz|thalf\\.eff)\\.",
        value = TRUE
      ),
      # The peak-trough ratio and the bioavailabilities
      grep(x = current, pattern = "^(ptr|f\\.[a-z.]+)$", value = TRUE)
    )
  geometric <-
    grep(x = geometric, pattern = "_(se|df)$", value = TRUE, invert = TRUE)
  arithmetic <-
    c(
      # The degrees of freedom of the sparse areas
      grep(
        x = current,
        pattern = "^aum?c(iv)?(last|all|inf\\.obs)_df$",
        value = TRUE
      ),
      # The percent of the IV AUC back-extrapolated
      grep(x = current, pattern = "^aucivpbext\\.", value = TRUE)
    )
  PKNCA.set.summary(
    name = geometric,
    description = "geometric mean and geometric coefficient of variation",
    point = business.geomean,
    spread = business.geocv
  )
  PKNCA.set.summary(
    name = arithmetic,
    description = "arithmetic mean and standard deviation",
    point = business.mean,
    spread = business.sd
  )
}
