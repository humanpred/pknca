recycle_test_wrapper <- function(x, y, .scalar = c("x", "y")) {
  pknca_recycle(
    x = x,
    y = y,
    .scalar = .scalar,
    .message = "x and y must have compatible lengths.",
    .class = "pknca_error_test_recycle"
  )
}

test_that("pknca_recycle handles all-scalar, scalar-vector, and equal-vector inputs", {
  # All scalars
  expect_identical(
    pknca_recycle(
      a = 1,
      b = 2,
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = 1, b = 2)
  )
  expect_identical(
    pknca_recycle(
      a = 1,
      b = 2,
      .scalar = character(),
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = 1, b = 2)
  )

  # Scalar + vector recycled in either position
  expect_identical(
    pknca_recycle(
      a = 10,
      b = c(1, 2, 3),
      .scalar = "a",
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = c(10, 10, 10), b = c(1, 2, 3))
  )
  expect_identical(
    pknca_recycle(
      a = c(1, 2, 3),
      b = 10,
      .scalar = "b",
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = c(1, 2, 3), b = c(10, 10, 10))
  )

  # Default .scalar recycles any scalar argument
  expect_identical(
    pknca_recycle(
      a = 5,
      b = c(1, 2),
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = c(5, 5), b = c(1, 2))
  )

  # Vector + vector of equal length
  expect_identical(
    pknca_recycle(
      a = c(1, 2, 3),
      b = c(4, 5, 6),
      .scalar = character(),
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = c(1, 2, 3), b = c(4, 5, 6))
  )

  # NA values are preserved during recycling
  expect_identical(
    pknca_recycle(
      a = NA_real_,
      b = c(1, NA_real_),
      .scalar = "a",
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = c(NA_real_, NA_real_), b = c(1, NA_real_))
  )
})

test_that("pknca_recycle errors on mismatched lengths with class, lengths, and caller", {
  err <- expect_error(
    recycle_test_wrapper(1:2, 1:3),
    class = "pknca_error_test_recycle",
    regexp = "x and y must have compatible lengths \\(x: 2, y: 3\\)\\."
  )
  expect_equal(conditionMessage(err), "x and y must have compatible lengths (x: 2, y: 3).")
  expect_equal(deparse(err$call[[1]]), "recycle_test_wrapper")

  # Message without trailing period formats identically
  err_no_dot <- expect_error(
    pknca_recycle(
      a = 1:2,
      b = 1:4,
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    class = "pknca_error_test"
  )
  expect_equal(conditionMessage(err_no_dot), "a and b must match (a: 2, b: 4).")
})

test_that("pknca_recycle rejects a length-1 input not listed in .scalar when n != 1", {
  err1 <- expect_error(
    recycle_test_wrapper(1, 1:3, .scalar = character()),
    class = "pknca_error_test_recycle"
  )
  expect_equal(conditionMessage(err1), "x and y must have compatible lengths (x: 1, y: 3).")
  expect_equal(deparse(err1$call[[1]]), "recycle_test_wrapper")

  err2 <- expect_error(
    recycle_test_wrapper(1:3, 1, .scalar = "x"),
    class = "pknca_error_test_recycle"
  )
  expect_equal(conditionMessage(err2), "x and y must have compatible lengths (x: 3, y: 1).")
})

test_that("pknca_recycle follows empty-input rules", {
  # Empty + empty gives empties (even when .scalar is empty)
  expect_identical(
    pknca_recycle(
      a = numeric(0),
      b = character(0),
      .scalar = character(),
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = numeric(0), b = character(0))
  )

  # Empty + scalar in .scalar gives all empties
  expect_identical(
    pknca_recycle(
      a = numeric(0),
      b = 4,
      .scalar = "b",
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = numeric(0), b = numeric(0))
  )
  expect_identical(
    pknca_recycle(
      a = 4L,
      b = numeric(0),
      .scalar = "a",
      .message = "a and b must match",
      .class = "pknca_error_test"
    ),
    list(a = integer(0), b = numeric(0))
  )

  # Empty + scalar NOT in .scalar errors
  err_empty_scalar <- expect_error(
    pknca_recycle(
      a = numeric(0),
      b = 4,
      .scalar = character(),
      .message = "a and b must match.",
      .class = "pknca_error_test"
    ),
    class = "pknca_error_test"
  )
  expect_equal(conditionMessage(err_empty_scalar), "a and b must match (a: 0, b: 1).")

  # Empty + longer (> 1) errors even when all inputs are in .scalar
  err_empty_long <- expect_error(
    pknca_recycle(
      a = numeric(0),
      b = c(1, 2),
      .message = "a and b must match.",
      .class = "pknca_error_test"
    ),
    class = "pknca_error_test"
  )
  expect_equal(conditionMessage(err_empty_long), "a and b must match (a: 0, b: 2).")

  # Empty + scalar + longer errors
  expect_error(
    pknca_recycle(
      a = numeric(0),
      b = 1,
      c = c(1, 2),
      .message = "inputs must match.",
      .class = "pknca_error_test"
    ),
    class = "pknca_error_test",
    regexp = "\\(a: 0, b: 1, c: 2\\)\\.$"
  )
})

test_that("pknca_recycle handles three or more inputs and degenerate counts", {
  expect_identical(
    pknca_recycle(
      a = c(1, 2, 3),
      b = 10,
      c = c(4, 5, 6),
      d = "mg",
      .scalar = c("b", "d"),
      .message = "inputs must match",
      .class = "pknca_error_test"
    ),
    list(
      a = c(1, 2, 3),
      b = c(10, 10, 10),
      c = c(4, 5, 6),
      d = c("mg", "mg", "mg")
    )
  )

  expect_error(
    pknca_recycle(
      a = c(1, 2, 3),
      b = 10,
      c = 20,
      .scalar = "b",
      .message = "inputs must match",
      .class = "pknca_error_test"
    ),
    class = "pknca_error_test",
    regexp = "inputs must match \\(a: 3, b: 1, c: 1\\)\\.$"
  )

  # Single input and zero inputs
  expect_identical(
    pknca_recycle(a = 1:3, .message = "msg", .class = "pknca_error_test"),
    list(a = 1:3)
  )
  expect_identical(
    pknca_recycle(.message = "msg", .class = "pknca_error_test"),
    list()
  )
})

test_that("pknca_recycle rejects unnamed inputs with pknca_error_recycle_unnamed", {
  expect_error(
    pknca_recycle(1, 2, .message = "msg", .class = "pknca_error_test"),
    class = "pknca_error_recycle_unnamed"
  )
  expect_error(
    pknca_recycle(a = 1, 2, .message = "msg", .class = "pknca_error_test"),
    class = "pknca_error_recycle_unnamed"
  )
})

test_that("pknca_recycle rejects duplicated names and unknown .scalar names", {
  expect_error(
    pknca_recycle(a = 1:2, a = 1, .message = "msg", .class = "pknca_error_test"),
    regexp = "unique"
  )
  # A misspelt .scalar name is a programming error, not a length error
  expect_error(
    pknca_recycle(
      a = 1, b = 2:3, .scalar = "zz",
      .message = "msg", .class = "pknca_error_test"
    ),
    regexp = "zz"
  )
})

test_that("pknca_recycle preserves S3 vector classes when recycling", {
  fac <- factor("a", levels = c("a", "b"))
  res_fac <- pknca_recycle(
    a = fac,
    b = 1:3,
    .scalar = "a",
    .message = "msg",
    .class = "pknca_error_test"
  )
  expect_identical(res_fac$a, factor(c("a", "a", "a"), levels = c("a", "b")))

  res_fac0 <- pknca_recycle(
    a = fac,
    b = integer(0),
    .scalar = "a",
    .message = "msg",
    .class = "pknca_error_test"
  )
  expect_identical(res_fac0$a, factor(character(0), levels = c("a", "b")))

  dt <- as.Date("2020-01-01")
  res_dt <- pknca_recycle(
    a = dt,
    b = 1:2,
    .scalar = "a",
    .message = "msg",
    .class = "pknca_error_test"
  )
  expect_identical(res_dt$a, as.Date(c("2020-01-01", "2020-01-01")))
})
