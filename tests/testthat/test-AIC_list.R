mock_aic_na <- function(object, ..., k = 2) {
  NA_real_
}

mock_aic_nan <- function(object, ..., k = 2) {
  NaN
}

mock_aic_logical_na <- function(object, ..., k = 2) {
  NA
}

mock_aic_vector <- function(object, ..., k = 2) {
  c(10, 20)
}

mock_aic_const <- function(object, ..., k = 2) {
  42
}

mock_loglik_error <- function(object, ...) {
  rlang::abort("no logLik", class = "pknca_test_error_no_loglik")
}

mock_loglik_no_df <- function(object, ...) {
  structure(-10, class = "logLik")
}

test_that("AIC.list", {
  tmpdat <- data.frame(x=c(1, 2, 3), y=c(1, 2.02, 3), z=c(0, 0.01, 0))
  mod1 <- glm(y~x, data=tmpdat)
  mod2 <- glm(y~x+z, data=tmpdat)
  d1 <- list(list(mod1), mod2)
  result1 <- data.frame(AIC=c(as.numeric(AIC(mod1)), as.numeric(AIC(mod2))),
                        df=c(3, 4),
                        indentation=c(1, 0),
                        isBest=c("", "Best Model"))
  expect_equal(AIC.list(d1), result1)

  # Check that simple names apply correctly
  d2 <- list(list("A"=mod1), "B"=mod2)
  result2 <- data.frame(AIC=c(as.numeric(AIC(mod1)), as.numeric(AIC(mod2))),
                        df=c(3, 4),
                        indentation=c(1, 0),
                        isBest=c("", "Best Model"),
                        row.names=c("A", "B"))
  expect_equal(AIC.list(d2), result2)

  d3 <- list("A"=mod1, "B"=mod2)
  result3 <- data.frame(AIC=c(as.numeric(AIC(mod1)), as.numeric(AIC(mod2))),
                        df=c(3, 4),
                        indentation=c(0, 0),
                        isBest=c("", "Best Model"),
                        row.names=c("A", "B"))
  expect_equal(AIC.list(d3), result3)

  d4 <- list("C"=list("A"=mod1), "B"=mod2)
  result4 <- data.frame(AIC=c(as.numeric(AIC(mod1)), as.numeric(AIC(mod2))),
                        df=c(3, 4),
                        indentation=c(1, 0),
                        isBest=c("", "Best Model"),
                        row.names=c("C A", "B"))
  expect_equal(AIC.list(d4), result4)

  d5 <- list("C"=list("A"=mod1), "B"=mod2, C=NA)
  result5 <- data.frame(AIC=c(as.numeric(AIC(mod1)), as.numeric(AIC(mod2)), NA),
                        df=c(3, 4, NA),
                        indentation=c(1, 0, 0),
                        isBest=c("", "Best Model", ""),
                        row.names=c("C A", "B", "C"))
  expect_equal(AIC.list(d5), result5)
})

test_that("AIC.list handles empty, all-NA, nested, and k-forwarded inputs", {
  d <- datasets::Theoph
  m_bad <- stats::lm(conc ~ 1, data = d)
  m_mid <- stats::lm(conc ~ Time, data = d)
  m_best <- stats::lm(conc ~ poly(Time, 3), data = d)

  empty_with_best <- data.frame(
    AIC = numeric(0),
    df = numeric(0),
    indentation = numeric(0),
    isBest = character(0)
  )
  empty_no_best <- data.frame(
    AIC = numeric(0),
    df = numeric(0),
    indentation = numeric(0)
  )
  expect_identical(AIC.list(list()), empty_with_best)
  expect_identical(AIC.list(list(), assess.best = FALSE), empty_no_best)
  expect_identical(AIC.list(list(list(), list(list()))), empty_with_best)

  # Empty named sublists are skipped without corrupting names of siblings
  res_empty_sub <- AIC.list(list(A = list(), B = m_mid))
  expect_equal(
    res_empty_sub,
    data.frame(
      AIC = as.numeric(stats::AIC(m_mid)),
      df = 3,
      indentation = 0,
      isBest = "Best Model",
      row.names = "B"
    ),
    tolerance = 1e-12
  )

  # All-NA flat and nested lists return NA_real_ AIC and df with no best model
  expect_identical(
    AIC.list(list(NA, NA_real_)),
    data.frame(
      AIC = c(NA_real_, NA_real_),
      df = c(NA_real_, NA_real_),
      indentation = c(0, 0),
      isBest = c("", "")
    )
  )
  expect_identical(
    AIC.list(list(list(NA), NA)),
    data.frame(
      AIC = c(NA_real_, NA_real_),
      df = c(NA_real_, NA_real_),
      indentation = c(1, 0),
      isBest = c("", "")
    )
  )
  expect_identical(
    AIC.list(list(NA), assess.best = FALSE),
    data.frame(AIC = NA_real_, df = NA_real_, indentation = 0)
  )

  # Extra arguments such as k (BIC) are forwarded across nesting depths
  k_bic <- log(nrow(d))
  res_bic <- AIC.list(list(list(m_bad, m_best), m_mid), k = k_bic)
  expect_equal(
    res_bic,
    data.frame(
      AIC = c(
        as.numeric(stats::AIC(m_bad, k = k_bic)),
        as.numeric(stats::AIC(m_best, k = k_bic)),
        as.numeric(stats::AIC(m_mid, k = k_bic))
      ),
      df = c(2, 5, 3),
      indentation = c(1, 1, 0),
      isBest = c("", "Best Model", "")
    ),
    tolerance = 1e-12
  )
})

test_that("AIC.list handles missing logLik df and invalid AIC values", {
  d <- datasets::Theoph
  m1 <- stats::lm(conc ~ 1, data = d)

  local({
    local_mocked_bindings(AIC = mock_aic_vector, .package = "stats")
    expect_error(
      AIC.list(list(m1)),
      class = "pknca_error_aic_invalid_value"
    )
  })

  local({
    local_mocked_bindings(
      AIC = mock_aic_const,
      logLik = mock_loglik_error,
      .package = "stats"
    )
    expect_identical(
      AIC.list(list(m1)),
      data.frame(AIC = 42, df = NA_real_, indentation = 0, isBest = "Best Model")
    )
  })

  local({
    local_mocked_bindings(
      AIC = mock_aic_const,
      logLik = mock_loglik_no_df,
      .package = "stats"
    )
    expect_identical(
      AIC.list(list(m1)),
      data.frame(AIC = 42, df = NA_real_, indentation = 0, isBest = "Best Model")
    )
  })

  local({
    local_mocked_bindings(AIC = mock_aic_logical_na, .package = "stats")
    expect_identical(
      AIC.list(list(m1)),
      data.frame(AIC = NA_real_, df = 2, indentation = 0, isBest = "")
    )
  })
})

test_that("get.best.model", {
  tmpdat <- data.frame(x=c(1, 2, 3), y=c(1, 2.02, 3), z=c(0, 0.01, 0))
  mod1 <- glm(y~x, data=tmpdat)
  mod2 <- glm(y~x+z, data=tmpdat)
  d1 <- list(list(mod1), mod2)
  expect_equal(get.best.model(d1), mod2)
})

test_that("get.best.model finds the best model at any nesting depth", {
  d <- datasets::Theoph
  m_bad <- stats::lm(conc ~ 1, data = d)
  m_mid <- stats::lm(conc ~ Time, data = d)
  m_best <- stats::lm(conc ~ poly(Time, 3), data = d)

  # Flat list and single-element lists
  expect_identical(get.best.model(list(m_bad, m_best, m_mid)), m_best)
  expect_identical(get.best.model(list(m_mid)), m_mid)
  expect_identical(get.best.model(list(list(m_mid))), m_mid)

  # Best model is second in a sublist
  expect_identical(get.best.model(list(list(m_bad, m_best), m_mid)), m_best)

  # Best model is first in a sublist
  expect_identical(get.best.model(list(list(m_best, m_bad), m_mid)), m_best)

  # Best model index exceeds top-level list length
  expect_identical(get.best.model(list(list(m_bad, m_mid, m_best))), m_best)

  # Deeply nested with names, NAs, and empty sublists
  deep <- list(
    empty = list(),
    outer = list(
      NA,
      mid = list(m_bad, inner = list(NA_real_, list(m_best)))
    ),
    other = list(m_mid, list())
  )
  expect_identical(get.best.model(deep), m_best)

  # Ties across depths pick the first model in depth-first order
  m_tie_a <- stats::lm(conc ~ poly(Time, 3), data = d)
  m_tie_b <- stats::lm(conc ~ poly(Time, 3), data = d)
  attr(m_tie_a, "tag") <- "a"
  attr(m_tie_b, "tag") <- "b"
  res_tie_ab <- get.best.model(list(list(m_bad, m_tie_a), m_tie_b))
  expect_identical(res_tie_ab, m_tie_a)
  res_tie_ba <- get.best.model(list(list(m_bad, m_tie_b), m_tie_a))
  expect_identical(res_tie_ba, m_tie_b)

  # Forwarding ... (k) can change the selected model across nested lists
  expect_identical(
    get.best.model(list(list(m_bad), m_mid), k = 2),
    m_mid
  )
  expect_identical(
    get.best.model(list(list(m_bad), m_mid), k = 20),
    m_bad
  )
})

test_that("get.best.model errors when input is not a list or no model has an AIC", {
  d <- datasets::Theoph
  m1 <- stats::lm(conc ~ 1, data = d)
  m2 <- stats::lm(conc ~ Time, data = d)

  # Non-list inputs
  expect_error(get.best.model(m1), class = "pknca_error_best_model_not_list")
  expect_error(get.best.model(NULL), class = "pknca_error_best_model_not_list")
  expect_error(get.best.model(NA), class = "pknca_error_best_model_not_list")
  expect_error(get.best.model(1), class = "pknca_error_best_model_not_list")
  expect_error(
    get.best.model(data.frame(x = 1)),
    class = "pknca_error_best_model_not_list"
  )

  # Empty and all-NA lists (flat and nested)
  expect_error(
    get.best.model(list()),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(list(), list(list()))),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(NA)),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(NA, NA_real_)),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(list(NA, NA), NA)),
    class = "pknca_error_best_model_no_aic"
  )

  # Models whose AIC() returns NA or NaN
  local({
    local_mocked_bindings(AIC = mock_aic_na, .package = "stats")
    expect_error(
      get.best.model(list(m1, m2)),
      class = "pknca_error_best_model_no_aic"
    )
    expect_error(
      get.best.model(list(list(m1), NA, m2)),
      class = "pknca_error_best_model_no_aic"
    )
  })
  local({
    local_mocked_bindings(AIC = mock_aic_nan, .package = "stats")
    expect_error(
      get.best.model(list(list(m1), m2)),
      class = "pknca_error_best_model_no_aic"
    )
  })
})

test_that("get.best.model and AIC.list accept classed lists and distinguish fitted models", {
  d <- datasets::Theoph
  m_bad <- stats::lm(conc ~ 1, data = d)
  m_best <- stats::lm(conc ~ Time, data = d)
  m_nls <- stats::nls(
    conc ~ a * Time + b,
    data = d,
    start = list(a = 0, b = 5)
  )
  m_gls <- nlme::gls(conc ~ Time, data = d)
  m_lme <- nlme::lme(conc ~ Time, random = ~ 1 | Subject, data = d)

  # S3 list subclass (flat, nested, and empty)
  classed_models <- structure(
    list(A = m_bad, B = m_best),
    class = c("mymodels", "list")
  )
  expect_identical(get.best.model(classed_models), m_best)
  expect_identical(
    get.best.model(list(classed_models, m_bad)),
    m_best
  )
  expect_equal(
    AIC.list(classed_models),
    data.frame(
      AIC = c(as.numeric(stats::AIC(m_bad)), as.numeric(stats::AIC(m_best))),
      df = c(2, 3),
      indentation = c(0, 0),
      isBest = c("", "Best Model"),
      row.names = c("A", "B")
    ),
    tolerance = 1e-12
  )
  expect_error(
    get.best.model(structure(list(), class = c("mymodels", "list"))),
    class = "pknca_error_best_model_no_aic"
  )

  # vctrs_list_of structure (same class and attributes as vctrs::new_list_of)
  list_of_models <- structure(
    list(m_bad, m_best),
    ptype = list(),
    class = c("vctrs_list_of", "vctrs_vctr", "list")
  )
  expect_identical(get.best.model(list_of_models), m_best)
  expect_identical(
    get.best.model(list(m_bad, list_of_models)),
    m_best
  )
  expect_identical(
    get.best.model(
      structure(
        list(NULL, m_bad),
        ptype = list(),
        class = c("vctrs_list_of", "vctrs_vctr", "list")
      )
    ),
    m_bad
  )
  expect_error(
    get.best.model(
      structure(
        list(),
        ptype = list(),
        class = c("vctrs_list_of", "vctrs_vctr", "list")
      )
    ),
    class = "pknca_error_best_model_no_aic"
  )

  # Fitted models (lm, nls, gls, lme) are lists with a class and are single
  # models, not lists of models
  expect_error(get.best.model(m_nls), class = "pknca_error_best_model_not_list")
  expect_error(get.best.model(m_gls), class = "pknca_error_best_model_not_list")
  expect_error(get.best.model(m_lme), class = "pknca_error_best_model_not_list")
  expect_identical(get.best.model(list(m_bad, m_nls)), m_nls)
  expect_identical(get.best.model(list(m_bad, m_gls)), m_gls)
  expect_identical(get.best.model(list(m_bad, m_lme)), m_lme)
  expect_identical(get.best.model(list(m_gls, m_lme)), m_gls)

  # A fitted model inheriting from "list" with a logLik method is still one
  # model, not a list of models
  m_list_class <- structure(m_best, class = c("lm", "list"))
  expect_error(
    get.best.model(m_list_class),
    class = "pknca_error_best_model_not_list"
  )
  expect_identical(
    get.best.model(list(m_bad, m_list_class)),
    m_list_class
  )

  # A non-list vector carrying class "list" is rejected
  expect_error(
    get.best.model(structure(1:3, class = "list")),
    class = "pknca_error_best_model_not_list"
  )
})

test_that("get.best.model and AIC.list treat NULL and try-error as failed fits", {
  d <- datasets::Theoph
  m_bad <- stats::lm(conc ~ 1, data = d)
  m_best <- stats::lm(conc ~ Time, data = d)
  err_fit <- try(stop("fit failed"), silent = TRUE)

  expect_identical(get.best.model(list(m_bad, NULL)), m_bad)
  expect_identical(get.best.model(list(NULL, m_best)), m_best)
  expect_identical(get.best.model(list(m_bad, err_fit)), m_bad)
  expect_identical(get.best.model(list(err_fit, m_best)), m_best)
  expect_identical(
    get.best.model(list(list(NULL, err_fit), list(m_bad, list(NULL, m_best)))),
    m_best
  )

  expect_equal(
    AIC.list(list(A = m_bad, B = NULL, C = err_fit)),
    data.frame(
      AIC = c(as.numeric(stats::AIC(m_bad)), NA_real_, NA_real_),
      df = c(2, NA_real_, NA_real_),
      indentation = c(0, 0, 0),
      isBest = c("Best Model", "", ""),
      row.names = c("A", "B", "C")
    ),
    tolerance = 1e-12
  )

  expect_error(
    get.best.model(list(NULL)),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(err_fit)),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(NULL, err_fit, NA)),
    class = "pknca_error_best_model_no_aic"
  )
  expect_error(
    get.best.model(list(list(NULL), err_fit)),
    class = "pknca_error_best_model_no_aic"
  )
})
