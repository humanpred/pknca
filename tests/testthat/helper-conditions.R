# Shared condition-collection and condition-chain inspection helpers for tests

pknca_test_first_class <- function(cnd) {
  class(cnd)[1L]
}

pknca_test_collect_handler <- function(cnd, acc, classes) {
  if (inherits(cnd, classes)) {
    acc$conditions[[length(acc$conditions) + 1L]] <- cnd
    if (inherits(cnd, "warning")) {
      invokeRestart("muffleWarning")
    } else if (inherits(cnd, "message")) {
      invokeRestart("muffleMessage")
    }
  }
}

# Evaluate `expr`, collecting and muffling every condition that inherits from
# any class in `class`.  Returns the expression value, the collected condition
# objects, and the first class of each collected condition.
collect_conditions <- function(expr, class = c("warning", "message")) {
  checkmate::assert_character(class, min.len = 1L, any.missing = FALSE)
  acc <- new.env(parent = emptyenv())
  acc$conditions <- list()
  value <- withCallingHandlers(
    expr,
    condition = purrr::partial(
      pknca_test_collect_handler,
      acc = acc,
      classes = class
    )
  )
  list(
    value = value,
    conditions = acc$conditions,
    classes = vapply(acc$conditions, pknca_test_first_class, character(1))
  )
}

# Return every unique class along a condition's `parent` chain.  An error raised
# while one interval is calculated is re-raised by pk.nca.intervals() and
# wrapped by purrr, so its identifying class may sit on a parent condition.
condition_classes <- function(cnd) {
  ret <- character(0)
  while (!is.null(cnd)) {
    ret <- c(ret, class(cnd))
    cnd <- cnd$parent
  }
  unique(ret)
}

condition_has_class <- function(cnd, expected_class) {
  any(expected_class %in% condition_classes(cnd))
}

# Evaluate `expr`, collecting and muffling every warning.  Returns `value` and
# `warnings` (the collected warning condition objects).
collect_warnings <- function(expr) {
  collected <- collect_conditions(expr, class = "warning")
  list(value = collected$value, warnings = collected$conditions)
}

# Calling handler that muffles any message condition.
muffle_message <- function(m) {
  invokeRestart("muffleMessage")
}
