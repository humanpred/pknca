has_loglik_method <- function(x) {
  ns <- asNamespace("stats")
  for (cl in class(x)) {
    m <- utils::getS3method("logLik", cl, optional = TRUE, envir = ns)
    if (!is.null(m)) {
      return(TRUE)
    }
  }
  FALSE
}

# Lists (plain or subclassed) hold candidate models unless a stats::logLik()
# method marks the object itself as a fitted model.
is_model_list <- function(x) {
  is.list(x) && inherits(x, "list") && (!is.object(x) || !has_loglik_method(x))
}

# NULL, try-error, and scalar atomic NA represent failed or absent fits.
is_failed_model <- function(x) {
  is.null(x) ||
    inherits(x, "try-error") ||
    (is.atomic(x) && length(x) == 1L && is.na(x))
}

# Depth-first flattening matching the row order of AIC.list().
flatten_model_list <- function(object) {
  out <- list()
  for (i in seq_along(object)) {
    el <- object[[i]]
    out <- c(out, if (is_model_list(el)) flatten_model_list(el) else list(el))
  }
  out
}

aic_list_item <- function(subobject, ...) {
  if (is_failed_model(subobject)) {
    return(data.frame(AIC = NA_real_, df = NA_real_, indentation = 0))
  }
  if (is_model_list(subobject)) {
    ret <- AIC.list(subobject, ..., assess.best = FALSE)
    ret$indentation <- ret$indentation + 1
    return(ret)
  }
  aic_val <- if (inherits(subobject, "list")) {
    stats::AIC(stats::logLik(subobject), ...)
  } else {
    stats::AIC(subobject, ...)
  }
  valid_aic <- length(aic_val) == 1L &&
    (is.numeric(aic_val) || identical(aic_val, NA))
  if (!valid_aic) {
    rlang::abort(
      "AIC() for a model must return a single numeric value.",
      class = "pknca_error_aic_invalid_value"
    )
  }
  ll <- tryCatch(stats::logLik(subobject), error = identity)
  ll_df <- if (inherits(ll, "error")) NULL else attr(ll, "df")
  ll_df <- if (length(ll_df) == 1L) as.numeric(ll_df) else NA_real_
  data.frame(AIC = as.numeric(aic_val), df = ll_df, indentation = 0)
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
  allAICs <- lapply(object, FUN = aic_list_item, ...)
  retnames <- names(allAICs)
  if (is.null(retnames)) {
    retnames <- rep("", length(allAICs))
  }
  ret <- data.frame(AIC = numeric(0), df = numeric(0), indentation = numeric(0))
  for (i in seq_along(allAICs)) {
    tmpAICs <- allAICs[[i]]
    if (nrow(tmpAICs) > 0L && !(retnames[i] %in% "")) {
      rownames(tmpAICs) <- if (identical(rownames(tmpAICs), "1")) {
        retnames[i]
      } else {
        paste(retnames[i], rownames(tmpAICs))
      }
    }
    ret <- rbind(ret, tmpAICs)
  }
  if (assess.best) {
    ret$isBest <- rep("", nrow(ret))
    if (any(!is.na(ret$AIC))) {
      ret$isBest[ret$AIC %in% min(ret$AIC, na.rm = TRUE)] <- "Best Model"
    }
  }
  ret
}

#' Extract the best model from a list of models using the AIC.
#'
#' Models may be nested in lists to any depth; the single model with the lowest
#' AIC across all nesting levels is returned. `NA`, `NULL`, and `"try-error"`
#' elements are treated as failed fits.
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
