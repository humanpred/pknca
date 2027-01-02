expect_formula_structure_error <- function(form, offending_part) {
  err <- expect_error(
    parse_formula_to_cols(form = form),
    class = "pknca_error_formula_structure"
  )
  msg <- conditionMessage(err)
  expect_true(
    grepl(paste0("'", offending_part, "'"), msg, fixed = TRUE),
    info = paste("Expected quoted part:", offending_part, "in:", msg)
  )
  expect_true(
    grepl("Expected a formula of the form", msg, fixed = TRUE),
    info = paste("Expected structure hint in:", msg)
  )
  invisible(err)
}

test_that("parse_formula_to_cols parses every accepted form with exact results", {
  # Character string coercible to formula
  expect_equal(
    parse_formula_to_cols(form = "~foo"),
    parse_formula_to_cols(form = ~foo)
  )

  # One-sided without groups
  expect_equal(
    parse_formula_to_cols(form = ~foo),
    list(
      lhs = character(),
      rhs = "foo",
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = ~.),
    list(
      lhs = character(),
      rhs = character(),
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )

  # One-sided with groups
  expect_equal(
    parse_formula_to_cols(form = ~ foo | bar),
    list(
      lhs = character(),
      rhs = "foo",
      groups = "bar",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = ~ foo | bar + quk),
    list(
      lhs = character(),
      rhs = "foo",
      groups = c("bar", "quk"),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = ~ . | bar),
    list(
      lhs = character(),
      rhs = character(),
      groups = "bar",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )

  # Dot on LHS or RHS (with and without groups)
  expect_equal(
    parse_formula_to_cols(form = . ~ foo),
    list(
      lhs = character(),
      rhs = "foo",
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = . ~ foo | bar + quk),
    list(
      lhs = character(),
      rhs = "foo",
      groups = c("bar", "quk"),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ .),
    list(
      lhs = "foo",
      rhs = character(),
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ . | bar),
    list(
      lhs = "foo",
      rhs = character(),
      groups = "bar",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = . ~ .),
    list(
      lhs = character(),
      rhs = character(),
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = . ~ . | bar),
    list(
      lhs = character(),
      rhs = character(),
      groups = "bar",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )

  # Two-sided without groups and with additive groups
  expect_equal(
    parse_formula_to_cols(form = foo ~ bar),
    list(
      lhs = "foo",
      rhs = "bar",
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | bar),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = "bar",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | bar + quk),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = c("bar", "quk"),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(form = conc ~ time | a + b + c + d),
    list(
      lhs = "conc",
      rhs = "time",
      groups = c("a", "b", "c", "d"),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )

  # Single slash separating groups left and right of slash
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | quk / zot),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = character(),
      groups_left_of_slash = "quk",
      groups_right_of_slash = "zot"
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | bar + quk / zot),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = character(),
      groups_left_of_slash = c("bar", "quk"),
      groups_right_of_slash = "zot"
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | quk / zot + yap),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = character(),
      groups_left_of_slash = "quk",
      groups_right_of_slash = c("zot", "yap")
    )
  )
  expect_equal(
    parse_formula_to_cols(form = foo ~ baz | bar + quk / zot + yap),
    list(
      lhs = "foo",
      rhs = "baz",
      groups = character(),
      groups_left_of_slash = c("bar", "quk"),
      groups_right_of_slash = c("zot", "yap")
    )
  )
  expect_equal(
    parse_formula_to_cols(form = conc ~ time | a + b + c / d + e + f),
    list(
      lhs = "conc",
      rhs = "time",
      groups = character(),
      groups_left_of_slash = c("a", "b", "c"),
      groups_right_of_slash = c("d", "e", "f")
    )
  )

  # Backticked names (spaces, operator characters, digits) are column names
  expect_equal(
    parse_formula_to_cols(form = `my conc` ~ `my time` | `my group`),
    list(
      lhs = "my conc",
      rhs = "my time",
      groups = "my group",
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  )
  expect_equal(
    parse_formula_to_cols(
      form = conc ~ time | `study/arm` + `subj id` / `a + b` + `1`
    ),
    list(
      lhs = "conc",
      rhs = "time",
      groups = character(),
      groups_left_of_slash = c("study/arm", "subj id"),
      groups_right_of_slash = c("a + b", "1")
    )
  )
})

# One test per rejected structural form with pknca_error_formula_structure

test_that("parse_formula_to_cols rejects parentheses left of slash", {
  expect_formula_structure_error(
    conc ~ time | (Study + Subject) / Analyte,
    "(Study + Subject)"
  )
})

test_that("parse_formula_to_cols rejects parentheses right of slash", {
  expect_formula_structure_error(
    conc ~ time | Study / (Subject + Analyte),
    "(Subject + Analyte)"
  )
})

test_that("parse_formula_to_cols rejects parentheses around a group", {
  expect_formula_structure_error(
    conc ~ time | (Subject),
    "(Subject)"
  )
})

test_that("parse_formula_to_cols rejects parentheses in additive groups", {
  expect_formula_structure_error(
    conc ~ time | Study + (Subject + Analyte),
    "(Subject + Analyte)"
  )
})

test_that("parse_formula_to_cols rejects parentheses on LHS", {
  expect_formula_structure_error(
    (conc) ~ time,
    "(conc)"
  )
})

test_that("parse_formula_to_cols rejects parentheses on RHS", {
  expect_formula_structure_error(
    conc ~ (time),
    "(time)"
  )
})

test_that("parse_formula_to_cols rejects function call on LHS", {
  expect_formula_structure_error(
    log(conc) ~ time,
    "log(conc)"
  )
})

test_that("parse_formula_to_cols rejects function call on RHS", {
  expect_formula_structure_error(
    conc ~ I(time / 24),
    "I(time/24)"
  )
})

test_that("parse_formula_to_cols rejects function call in groups", {
  expect_formula_structure_error(
    conc ~ time | factor(Subject),
    "factor(Subject)"
  )
})

test_that("parse_formula_to_cols rejects number on LHS", {
  expect_formula_structure_error(
    1 ~ time,
    "1"
  )
})

test_that("parse_formula_to_cols rejects number on RHS", {
  expect_formula_structure_error(
    conc ~ 1,
    "1"
  )
})

test_that("parse_formula_to_cols rejects number in groups", {
  expect_formula_structure_error(
    conc ~ time | Study + 1,
    "1"
  )
})

test_that("parse_formula_to_cols rejects non-symbol literal in groups", {
  expect_formula_structure_error(
    conc ~ time | NA,
    "NA"
  )
})

test_that("parse_formula_to_cols rejects * operator in groups", {
  expect_formula_structure_error(
    conc ~ time | Study * Subject,
    "Study * Subject"
  )
})

test_that("parse_formula_to_cols rejects : operator in groups", {
  expect_formula_structure_error(
    conc ~ time | Study:Subject,
    "Study:Subject"
  )
})

test_that("parse_formula_to_cols rejects - operator in groups", {
  expect_formula_structure_error(
    conc ~ time | Study + Subject - Analyte,
    "Study + Subject - Analyte"
  )
})

test_that("parse_formula_to_cols rejects unary - in groups", {
  expect_formula_structure_error(
    conc ~ time | -Subject,
    "-Subject"
  )
})

test_that("parse_formula_to_cols rejects unary + in groups", {
  expect_formula_structure_error(
    conc ~ time | +Subject,
    "+Subject"
  )
})

test_that("parse_formula_to_cols rejects ^ operator in groups", {
  expect_formula_structure_error(
    conc ~ time | Study^2,
    "Study^2"
  )
})

test_that("parse_formula_to_cols rejects chained second / in groups", {
  expect_formula_structure_error(
    conc ~ time | Study / Subject / Analyte,
    "Study/Subject/Analyte"
  )
})

test_that("parse_formula_to_cols rejects separated second / in groups", {
  expect_formula_structure_error(
    conc ~ time | a / b + c / d,
    "a/b + c/d"
  )
})

test_that("parse_formula_to_cols rejects second | in formula", {
  expect_formula_structure_error(
    conc ~ time | Study | Subject,
    "time | Study | Subject"
  )
})

test_that("parse_formula_to_cols rejects second | after additive groups", {
  expect_formula_structure_error(
    conc ~ time | Study + Subject | Analyte,
    "time | Study + Subject | Analyte"
  )
})

test_that("parse_formula_to_cols rejects multiple names on LHS", {
  expect_formula_structure_error(
    conc + ID ~ time | Subject,
    "conc + ID"
  )
})

test_that("parse_formula_to_cols rejects multiple names on RHS before |", {
  expect_formula_structure_error(
    conc ~ time + ID | Subject,
    "time + ID"
  )
})

test_that("parse_formula_to_cols rejects multiple names on one-sided RHS", {
  expect_formula_structure_error(
    ~ time + ID | Subject,
    "time + ID"
  )
})

test_that("parse_formula_to_cols rejects / on RHS outside groups", {
  expect_formula_structure_error(
    conc ~ time / 24,
    "time/24"
  )
})

test_that("parse_formula_to_cols rejects dot in groups", {
  expect_formula_structure_error(
    conc ~ time | .,
    "."
  )
})

test_that("parse_formula_to_cols rejects dot next to slash in groups", {
  expect_formula_structure_error(
    conc ~ time | Subject / .,
    "."
  )
})

test_that("parse_formula_to_cols rejects second ~ in formula", {
  expect_formula_structure_error(
    a ~ b ~ c,
    "a ~ b"
  )
})

test_that("parse_formula_to_cols rejects malformed | call", {
  bad_bar <- call("~", quote(conc), call("|", quote(time), quote(a), quote(b)))
  class(bad_bar) <- "formula"
  expect_formula_structure_error(bad_bar, "`|`(time, a, b)")
})

test_that("parse_formula_to_cols rejects repeated column names in groups", {
  expect_formula_structure_error(
    conc ~ time | trt + subject + subject,
    "subject"
  )
  expect_formula_structure_error(
    conc ~ time | trt + trt / analyte,
    "trt"
  )
  expect_formula_structure_error(
    conc ~ time | trt / analyte + analyte,
    "analyte"
  )
  expect_formula_structure_error(
    conc ~ time | trt + subject / trt,
    "trt"
  )
  expect_formula_structure_error(
    conc ~ time | subject / subject,
    "subject"
  )
  expect_formula_structure_error(
    . ~ . | id + id,
    "id"
  )
  err_triple <- expect_formula_structure_error(
    conc ~ time | id + id + id,
    "id"
  )
  expect_true(
    grepl("repeated column name: 'id'", conditionMessage(err_triple), fixed = TRUE)
  )
  err_multi <- expect_formula_structure_error(
    conc ~ time | trt + subject + trt + subject,
    "trt"
  )
  expect_true(
    grepl(
      "repeated column names: 'trt', 'subject'",
      conditionMessage(err_multi),
      fixed = TRUE
    )
  )
})

test_that("parse_formula_to_cols rejects repeated column names across slots", {
  expect_formula_structure_error(
    conc ~ time | time,
    "time"
  )
  expect_formula_structure_error(
    ~ time | trt + time,
    "time"
  )
  expect_formula_structure_error(
    . ~ time | time,
    "time"
  )
  expect_formula_structure_error(
    conc ~ time | conc,
    "conc"
  )
  expect_formula_structure_error(
    conc ~ time | trt / conc,
    "conc"
  )
  expect_formula_structure_error(
    dose ~ . | dose,
    "dose"
  )
  expect_formula_structure_error(
    conc ~ conc | id,
    "conc"
  )
  expect_formula_structure_error(
    conc ~ conc,
    "conc"
  )
})

test_that("parse_formula_to_cols rejects repeated backticked column names", {
  expect_formula_structure_error(
    `my conc` ~ `my time` | `my group` + `my group`,
    "my group"
  )
  expect_formula_structure_error(
    `my conc` ~ `my time` | `my group` + `my subject` / `my group`,
    "my group"
  )
  expect_formula_structure_error(
    `my conc` ~ `my conc` | `my id`,
    "my conc"
  )
  expect_formula_structure_error(
    conc ~ time | `trt` + trt,
    "trt"
  )
})

test_that("parse_formula_to_cols rejects non-formula and degenerate inputs", {
  for (bad in list(
    "foo",
    "",
    character(),
    c("a ~ b", "c ~ d"),
    NULL,
    NA,
    NA_character_,
    1,
    list(),
    structure(quote(a + b), class = "formula")
  )) {
    expect_error(
      parse_formula_to_cols(form = bad),
      regexp = "form must be a formula or coercible into one",
      class = "pknca_error_form_not_formula"
    )
  }

  # An empty-name (missing-argument) symbol in a formula slot is rejected
  f_empty_lhs <- structure(
    call("~", quote(expr = ), quote(time)),
    class = "formula"
  )
  expect_error(
    PKNCAconc(data.frame(conc = 1, time = 0), f_empty_lhs),
    class = "pknca_error_formula_structure"
  )
})
