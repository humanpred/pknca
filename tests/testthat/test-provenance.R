# Helpers for operations that modify a PKNCAresults object
op_filter_sad <- function(x) {
  filter(x, part == "SAD")
}

op_mutate_foo <- function(x) {
  mutate(x, foo = "bar")
}

op_group_by_part <- function(x) {
  group_by(x, part)
}

op_ungroup_part <- function(x) {
  ungroup(group_by(x, part))
}

op_inner_join_sad <- function(x) {
  suppressMessages(inner_join(x, data.frame(part = "SAD", foo = "bar")))
}

op_left_join_sad <- function(x) {
  suppressMessages(left_join(x, data.frame(part = "SAD", foo = "bar")))
}

op_right_join_sad <- function(x) {
  suppressMessages(right_join(x, data.frame(part = "SAD", foo = "bar")))
}

op_full_join_sad <- function(x) {
  suppressMessages(full_join(x, data.frame(part = "SAD", foo = "bar")))
}

op_exclude_sad <- function(x) {
  exclude(x, reason = "test", mask = x$result$part == "SAD")
}

op_normalize_cmax <- function(x) {
  norm_table <- data.frame(
    part = c("SAD", "MAD"),
    normalization = 2,
    unit = "kg"
  )
  normalize(x, norm_table, parameters = "cmax", suffix = ".wn")
}

op_unit_convert_ng <- function(x) {
  units_ng <- data.frame(
    PPTESTCD = c("cmax", "auclast"),
    PPORRESU = c("ng/mL", "hr*ng/mL")
  )
  pknca_unit_conversion(x, units = units_ng)
}

test_that("addProvenance records sessionInfo, datetime, and sysInfo without a hash", {
  a <- addProvenance("a")
  # Capture sessionInfo() before any expectation so testthat does not load
  # waldo between addProvenance() and this call.
  session_now <- utils::sessionInfo()
  prov <- attr(a, "provenance", exact = TRUE)

  expect_s3_class(prov, "provenance")
  expect_named(prov, c("sessionInfo", "datetime", "sysInfo"))
  expect_false("hash" %in% names(prov))
  expect_s3_class(prov$datetime, "POSIXct")
  expect_true(
    as.numeric(difftime(Sys.time(), prov$datetime, units = "secs")) < 5
  )
  expect_equal(prov$sysInfo, Sys.info())
  expect_equal(prov$sessionInfo, session_now)
})

test_that("addProvenance handles replace = FALSE, replace = TRUE, and invalid inputs", {
  a <- addProvenance("a")
  expect_error(
    addProvenance(a),
    class = "pknca_error_provenance_already_exists",
    regexp = "object already has provenance and the option to replace it was not selected."
  )

  # Backdate the stored datetime so replacement gives a strictly newer time
  old_dt <- attr(a, "provenance", exact = TRUE)$datetime - 60
  attr(a, "provenance")$datetime <- old_dt
  a_replaced <- addProvenance(a, replace = TRUE)
  new_prov <- attr(a_replaced, "provenance", exact = TRUE)
  expect_s3_class(new_prov, "provenance")
  expect_named(new_prov, c("sessionInfo", "datetime", "sysInfo"))
  expect_gt(new_prov$datetime, old_dt)
  expect_true(
    as.numeric(difftime(Sys.time(), new_prov$datetime, units = "secs")) < 5
  )

  # Invalid replace argument
  expect_error(addProvenance("a", replace = NA))
  expect_error(addProvenance("a", replace = "yes"))
  expect_error(addProvenance("a", replace = c(TRUE, FALSE)))
})

test_that("addProvenance works on degenerate inputs", {
  for (obj in list(numeric(0), NA, list())) {
    with_prov <- addProvenance(obj)
    prov <- attr(with_prov, "provenance", exact = TRUE)
    expect_s3_class(prov, "provenance")
    expect_named(prov, c("sessionInfo", "datetime", "sysInfo"))
  }
})

test_that("checkProvenance is defunct", {
  a <- addProvenance("a")
  expect_error(
    checkProvenance(a),
    regexp = "deprecated in PKNCA 1\\.0\\.0 and is now defunct",
    class = "defunctError"
  )
  expect_error(
    checkProvenance(a),
    class = "lifecycle_error_deprecated"
  )
  expect_error(
    checkProvenance(),
    class = "defunctError"
  )
  expect_error(
    checkProvenance(NULL),
    class = "defunctError"
  )
})

test_that("print.provenance prints without a hash, ignores legacy hash fields, and returns x invisibly", {
  fakeprov <- structure(
    list(
      datetime = "b",
      sessionInfo = list(R.version = c(version.string = "c"))
    ),
    class = c("provenance", "list")
  )
  expect_output(
    res_fake <- withVisible(print(fakeprov)),
    regexp = "^Provenance generated on b with c\\.$"
  )
  expect_false(res_fake$visible)
  expect_identical(res_fake$value, fakeprov)

  # Objects saved by earlier versions carry a hash field, which is ignored
  oldprov <- structure(
    list(
      hash = "deadbeef",
      datetime = "b",
      sessionInfo = list(R.version = c(version.string = "c"))
    ),
    class = c("provenance", "list")
  )
  expect_output(
    res_old <- withVisible(print(oldprov)),
    regexp = "^Provenance generated on b with c\\.$"
  )
  expect_false(res_old$visible)
  expect_identical(res_old$value, oldprov)

  # Degenerate provenance objects still return x invisibly
  na_prov <- structure(
    list(
      datetime = NA,
      sessionInfo = list(R.version = c(version.string = NA_character_))
    ),
    class = c("provenance", "list")
  )
  expect_output(
    res_na <- withVisible(print(na_prov)),
    regexp = "^Provenance generated on NA with NA\\.$"
  )
  expect_false(res_na$visible)
  expect_identical(res_na$value, na_prov)

  empty_prov <- structure(list(), class = c("provenance", "list"))
  invisible(utils::capture.output(res_empty <- withVisible(print(empty_prov))))
  expect_false(res_empty$visible)
  expect_identical(res_empty$value, empty_prov)
})

test_that("modifying operations on PKNCAresults keep the original provenance", {
  myresult <- make_part_results()
  orig_prov <- attr(myresult, "provenance", exact = TRUE)
  expect_s3_class(orig_prov, "provenance")
  expect_named(orig_prov, c("sessionInfo", "datetime", "sysInfo"))

  operations <- list(
    filter = op_filter_sad,
    mutate = op_mutate_foo,
    group_by = op_group_by_part,
    ungroup = op_ungroup_part,
    inner_join = op_inner_join_sad,
    left_join = op_left_join_sad,
    right_join = op_right_join_sad,
    full_join = op_full_join_sad,
    exclude = op_exclude_sad,
    normalize = op_normalize_cmax,
    pknca_unit_conversion = op_unit_convert_ng
  )
  for (nm in names(operations)) {
    modified <- operations[[nm]](myresult)
    expect_s3_class(modified, "PKNCAresults")
    expect_identical(
      attr(modified, "provenance", exact = TRUE),
      orig_prov,
      info = nm
    )
  }

  # An object without provenance stays without after unit conversion or dplyr
  no_prov <- myresult
  attr(no_prov, "provenance") <- NULL
  expect_null(attr(op_unit_convert_ng(no_prov), "provenance", exact = TRUE))
  conc <- myresult$data$conc
  expect_null(attr(conc, "provenance", exact = TRUE))
  expect_null(attr(filter(conc, part == "SAD"), "provenance", exact = TRUE))
  expect_null(attr(mutate(conc, foo = "bar"), "provenance", exact = TRUE))
  expect_null(attr(group_by(conc, part), "provenance", exact = TRUE))
})

test_that("update.PKNCAresults replaces provenance on recalculation", {
  myresult <- make_part_results()
  old_dt <- attr(myresult, "provenance", exact = TRUE)$datetime - 60
  attr(myresult, "provenance")$datetime <- old_dt

  new_data <- myresult$data
  new_data$conc$data$conc[2] <- new_data$conc$data$conc[2] + 1
  expect_no_warning(updated <- update(myresult, new_data))
  new_prov <- attr(updated, "provenance", exact = TRUE)
  expect_s3_class(new_prov, "provenance")
  expect_named(new_prov, c("sessionInfo", "datetime", "sysInfo"))
  expect_gt(new_prov$datetime, old_dt)
})
