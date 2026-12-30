# Plain lists hold candidate models or nested sublists; S3/S4 model objects
# such as lm or nlme have is.object(x) == TRUE even when stored as lists.
is_model_list <- function(x) {
  is.list(x) && !is.object(x)
}

# Scalar atomic NA (logical, numeric, etc.) represents a failed or absent fit.
is_na_model <- function(x) {
  is.atomic(x) && length(x) == 1L && is.na(x)
}

aic_return_na_real <- function(e) {
  NA_real_
}

aic_list_empty <- function(assess.best) {
  ret <- data.frame(
    AIC = numeric(0),
    df = numeric(0),
    indentation = numeric(0)
  )
  if (assess.best) {
    ret$isBest <- character(0)
  }
  ret
}

flatten_model_list_item <- function(el) {
  if (is_model_list(el)) {
    flatten_model_list(el)
  } else {
    list(el)
  }
}

# Depth-first flattening matching the row order of AIC.list().
flatten_model_list <- function(object) {
  if (length(object) == 0L) {
    return(list())
  }
  res <- unlist(
    lapply(object, FUN = flatten_model_list_item),
    recursive = FALSE,
    use.names = FALSE
  )
  if (is.null(res)) {
    return(list())
  }
  res
}

aic_list_item <- function(subobject, ...) {
  if (is_na_model(subobject)) {
    return(data.frame(AIC = NA_real_, df = NA_real_, indentation = 0))
  }
  if (is_model_list(subobject)) {
    ret <- AIC.list(subobject, ..., assess.best = FALSE)
    ret$indentation <- ret$indentation + 1
    return(ret)
  }
  aic_val <- stats::AIC(subobject, ...)
  if (
    (is.numeric(aic_val) || is_na_model(aic_val)) &&
      length(aic_val) == 1L
  ) {
    ll_df <- tryCatch(
      attr(stats::logLik(subobject), "df"),
      error = aic_return_na_real
    )
    if (is.null(ll_df) || length(ll_df) != 1L) {
      ll_df <- NA_real_
    }
    return(
      data.frame(
        AIC = as.numeric(aic_val),
        df = as.numeric(ll_df),
        indentation = 0
      )
    )
  }
  rlang::abort(
    "AIC() for a model must return a single numeric value.",
    class = "pknca_error_aic_invalid_value"
  )
}

#' Assess the AIC for all models in a list of models
#'
#' @param object the list of models
#' @param \dots parameters passed to the underlying AIC function (typically the
#'   parameter k)
#' @param assess.best determine which model is the best (by lowest AIC)
#' @seealso [get.best.model()]
#' @returns a data frame with row names matching the names of the list `object`
#'   and columns for degrees of freedom (`df`) and `AIC`.  If `assess.best` is
#'   true, then there will be another column `isBest`.
#' @noRd
AIC.list <- function(object, ..., assess.best = TRUE) {
  if (!is_model_list(object)) {
    rlang::abort(
      "`object` must be a list of models.",
      class = "pknca_error_aic_list_not_list"
    )
  }
  if (!checkmate::test_flag(assess.best)) {
    rlang::abort(
      "`assess.best` must be a single logical value (TRUE or FALSE).",
      class = "pknca_error_aic_list_assess_best"
    )
  }
  allAICs <- lapply(object, FUN = aic_list_item, ...)
  retnames <- names(allAICs)
  if (is.null(retnames)) {
    retnames <- rep("", length(allAICs))
  }
  ret <- aic_list_empty(assess.best = FALSE)
  for (i in seq_along(allAICs)) {
    tmpAICs <- allAICs[[i]]
    tmpAICs$isBest <- NULL
    if (nrow(tmpAICs) > 0L && !(retnames[i] %in% "")) {
      if (
        nrow(tmpAICs) > 1L ||
          !identical(
            rownames(tmpAICs),
            as.character(seq_len(nrow(tmpAICs)))
          )
      ) {
        rownames(tmpAICs) <- paste(retnames[i], rownames(tmpAICs))
      } else {
        rownames(tmpAICs) <- retnames[i]
      }
    }
    ret <- rbind(ret, tmpAICs)
  }
  if (assess.best) {
    ret$isBest <- rep("", nrow(ret))
    # Guard min() against empty or all-NA AIC vectors
    if (any(!is.na(ret$AIC))) {
      ret$isBest[ret$AIC %in% min(ret$AIC, na.rm = TRUE)] <- "Best Model"
    }
  }
  ret
}

#' Extract the best model from a list of models using the AIC.
#'
#' Models may be nested in lists to any depth; the single model with the lowest
#' AIC across all nesting levels is returned.
#'
#' @param object A list of models (which may contain nested lists of models).
#' @param \dots Passed to `stats::AIC()` (for example, `k`).
#' @returns The model which is assessed as best. If more than one are equal,
#'   the first in depth-first order is chosen. Signals a classed error if
#'   `object` is not a list (`pknca_error_best_model_not_list`) or if no model
#'   has an AIC (`pknca_error_best_model_no_aic`).
#' @export
get.best.model <- function(object, ...) {
  if (!is_model_list(object)) {
    rlang::abort(
      "`object` must be a list of models.",
      class = "pknca_error_best_model_not_list"
    )
  }
  models <- flatten_model_list(object)
  aics <- AIC.list(models, ..., assess.best = TRUE)
  best_idx <- which(aics$isBest %in% "Best Model")
  if (length(best_idx) == 0L) {
    rlang::abort(
      "No model in `object` has an AIC.",
      class = "pknca_error_best_model_no_aic"
    )
  }
  models[[best_idx[1L]]]
}
