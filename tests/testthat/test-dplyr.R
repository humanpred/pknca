msg_grabber_acc <- new.env(parent = emptyenv())

msg_grabber_handler <- function(m) {
  msg_grabber_acc$messages <- c(msg_grabber_acc$messages, m$message)
  invokeRestart("muffleMessage")
}

# based on purrr:::capture_output
msg_grabber <- function(code) {
  msg_grabber_acc$messages <- character()
  withCallingHandlers(code, message = msg_grabber_handler)
  msg_grabber_acc$messages
}

test_that("dplyr filter", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  filtered <- filter(myresult, PPTESTCD == "auclast")
  filtered_manual <- myresult
  filtered_manual$result <- filtered_manual$result[filtered_manual$result$PPTESTCD == "auclast", ]
  expect_equal(filtered, filtered_manual)

  filtered <- filter(myconc, ID == 1)
  filtered_manual <- myconc
  filtered_manual$data <- myconc$data[myconc$data$ID == 1, ]
  expect_equal(filtered, filtered_manual)

  # .by is passed on to dplyr
  filtered <- filter(myconc, conc == max(conc), .by = ID)
  expect_equal(nrow(filtered$data), 2)
  expect_equal(sort(filtered$data$ID), 1:2)
})

test_that("dplyr left_join", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  joindf <- data.frame(ID=1, foo="bar")
  msg_join_id <- msg_grabber(left_join(data.frame(ID = 1), data.frame(ID = 1)))
  expect_message(
    joined <- left_join(myresult, joindf),
    msg_join_id,
    fixed = TRUE
  )
  joined_manual <- myresult
  expect_message(
    joined_manual$result <- dplyr::left_join(joined_manual$result, joindf),
    msg_join_id,
    fixed = TRUE
  )
  expect_equal(joined, joined_manual)

  expect_message(
    joined <- left_join(myconc, joindf),
    msg_join_id,
    fixed = TRUE
  )
  joined_manual <- myconc
  expect_message(
    joined_manual$data <- left_join(joined_manual$data, joindf),
    msg_join_id,
    fixed = TRUE
  )
  expect_equal(joined, joined_manual)
})

test_that("dplyr mutate", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  mutated <- mutate(myresult, foo="bar")
  mutated_manual <- myresult
  mutated_manual$result <- mutate(mutated_manual$result, foo="bar")
  expect_equal(mutated, mutated_manual)

  mutated <- mutate(myconc, foo="bar")
  mutated_manual <- myconc
  mutated_manual$data <- mutate(mutated_manual$data, foo="bar")
  expect_equal(mutated, mutated_manual)
})

test_that("dplyr group_by and ungroup", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  grouped <- group_by(myconc, treatment)
  expect_s3_class(grouped$data, "grouped_df")
  expect_equal(dplyr::group_vars(grouped$data), "treatment")
  ungrouped <- ungroup(grouped)
  expect_false("grouped_df" %in% class(ungrouped$data))
  expect_s3_class(ungrouped$data, "data.frame")

  grouped_res <- group_by(myresult, treatment)
  expect_s3_class(grouped_res$result, "grouped_df")
  expect_equal(dplyr::group_vars(grouped_res$result), "treatment")
  ungrouped_res <- ungroup(grouped_res)
  expect_false("grouped_df" %in% class(ungrouped_res$result))
  expect_s3_class(ungrouped_res$result, "data.frame")
})

test_that("dplyr filter on a group column filters the data slots of PKNCAresults", {
  myresult <- make_part_results()
  expect_equal(nrow(myresult$data$conc$data), 100)
  expect_equal(nrow(myresult$data$dose$data), 4)
  expect_equal(nrow(myresult$data$intervals), 4)

  filtered <- filter(myresult, part == "SAD")
  expect_s3_class(filtered, "PKNCAresults")
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(unique(filtered$result$ID), 1:2)
  expect_equal(nrow(filtered$result), 2*2)
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
  expect_equal(nrow(filtered$data$conc$data), 50)
  expect_equal(unique(filtered$data$dose$data$part), "SAD")
  expect_equal(nrow(filtered$data$dose$data), 2)
  expect_equal(unique(filtered$data$intervals$part), "SAD")
  expect_equal(nrow(filtered$data$intervals), 2)
  expect_s3_class(filtered$data$conc, "PKNCAconc")
  expect_s3_class(filtered$data$dose, "PKNCAdose")

  # Several group columns, and a variable from the calling environment
  wanted <- 3L
  filtered <- filter(myresult, part == "MAD", ID == wanted)
  expect_equal(unique(filtered$result$ID), 3L)
  expect_equal(unique(filtered$data$conc$data$ID), 3L)
  expect_equal(nrow(filtered$data$conc$data), 25)
  expect_equal(unique(filtered$data$dose$data$ID), 3L)
  expect_equal(unique(filtered$data$intervals$ID), 3L)
  expect_equal(nrow(filtered$data$intervals), 1)
})

test_that("dplyr filter on a result-only column leaves the data slots whole", {
  myresult <- make_part_results()
  filtered <- filter(myresult, PPTESTCD == "cmax")
  expect_equal(unique(filtered$result$PPTESTCD), "cmax")
  expect_equal(nrow(filtered$result), 4)
  expect_equal(filtered$data, myresult$data)

  # A mix of a group column and a result-only column is a result-only filter
  filtered <- filter(myresult, part == "SAD", PPTESTCD == "cmax")
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(nrow(filtered$result), 2)
  expect_equal(filtered$data, myresult$data)
})

test_that("dplyr filter on start or end filters the result table only", {
  myresult <- make_part_results()
  myresult$result$end[myresult$result$ID > 2] <- 12
  filtered <- filter(myresult, end == 12)
  expect_equal(unique(filtered$result$ID), 3:4)
  expect_equal(filtered$data, myresult$data)
  filtered <- filter(myresult, part == "MAD", start == 0)
  expect_equal(unique(filtered$result$ID), 3:4)
  expect_equal(filtered$data, myresult$data)
})

test_that("dplyr filter that references no column changes nothing", {
  myresult <- make_part_results()
  expect_identical(filter(myresult, TRUE), myresult)
  # Position-based filters do not name a column and are not applied to the data
  filtered <- filter(myresult, dplyr::row_number() <= 2)
  expect_equal(nrow(filtered$result), 2)
  expect_equal(filtered$data, myresult$data)
  expect_identical(
    attr(filtered, "provenance", exact = TRUE),
    attr(myresult, "provenance", exact = TRUE)
  )
})

test_that("dplyr filter keeps the surviving groups in slots that share only some group columns", {
  # Dose data not grouped by part and without a part column: matched on ID
  myresult <- make_part_results(dose_groups = "ID")
  expect_false("part" %in% names(myresult$data$dose$data))
  filtered <- filter(myresult, part == "SAD")
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
  expect_equal(nrow(filtered$data$conc$data), 50)
  expect_equal(filtered$data$dose$data$ID, 1:2)
  expect_equal(unique(filtered$data$intervals$part), "SAD")

  # Intervals without the part column: matched on ID
  myresult <- make_part_results(intervals_part = FALSE)
  filtered <- filter(myresult, part == "SAD")
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
  expect_equal(unique(filtered$data$dose$data$part), "SAD")
  expect_equal(filtered$data$intervals$ID, 1:2)
  expect_false("part" %in% names(filtered$data$intervals))

  # Dose data and intervals that share only the ID group
  myresult <- make_part_results(dose_groups = "ID")
  filtered <- filter(myresult, part == "MAD", ID == 3)
  expect_equal(filtered$data$dose$data$ID, 3L)
  expect_equal(unique(filtered$data$conc$data$ID), 3L)
  expect_equal(filtered$data$intervals$ID, 3L)

  # Intervals with no group columns apply to every group and stay whole
  myresult <- make_part_results()
  myresult$data$intervals <- data.frame(start = 0, end = 24, cmax = TRUE)
  filtered <- filter(myresult, part == "SAD")
  expect_equal(filtered$data$intervals, myresult$data$intervals)
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
})

test_that("dplyr filter evaluates an aggregating filter once, on the results", {
  myresult <- make_part_results()
  filtered <- filter(myresult, ID == max(ID))
  expect_equal(unique(filtered$result$ID), 4L)
  expect_equal(unique(filtered$data$conc$data$ID), 4L)
  expect_equal(nrow(filtered$data$conc$data), 25)
  expect_equal(filtered$data$dose$data$ID, 4L)
  expect_equal(filtered$data$intervals$ID, 4L)

  # The maximum is of the results, not of each table: with results already
  # limited to subjects 1 and 2 by an earlier filter the maximum is subject 2
  filtered <- filter(filter(myresult, part == "SAD"), ID == max(ID))
  expect_equal(unique(filtered$data$conc$data$ID), 2L)
  expect_equal(filtered$data$dose$data$ID, 2L)
  expect_equal(filtered$data$intervals$ID, 2L)
})

test_that("dplyr filter recognizes .data$col and the columns of .by", {
  myresult <- make_part_results()
  filtered <- filter(myresult, .data$part == "SAD")
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
  expect_equal(filtered$data$dose$data$ID, 1:2)

  # .by columns count as referenced; the filter itself is evaluated per group
  filtered <- filter(myresult, ID == max(ID), .by = part)
  expect_equal(unique(filtered$result$ID), c(2L, 4L))
  expect_equal(sort(unique(filtered$data$conc$data$ID)), c(2L, 4L))
  expect_equal(sort(filtered$data$dose$data$ID), c(2L, 4L))
  expect_equal(sort(filtered$data$intervals$ID), c(2L, 4L))

  # A result-only column in .by makes the filter a result-only filter
  filtered <- filter(myresult, PPORRES == max(PPORRES), .by = PPTESTCD)
  expect_equal(filtered$data, myresult$data)
})

test_that("dplyr filter that chooses columns indirectly filters the results only, with a message", {
  myresult <- make_part_results()
  var <- "part"
  expect_message(
    filtered <- filter(myresult, .data[["part"]] == "SAD"),
    class = "pknca_message_filter_indirect_columns"
  )
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(filtered$data, myresult$data)
  expect_message(
    filtered <- filter(myresult, .data[[var]] == "SAD"),
    class = "pknca_message_filter_indirect_columns"
  )
  expect_equal(filtered$data, myresult$data)
  expect_message(
    filtered <- filter(myresult, dplyr::if_any(dplyr::all_of(var), ~ .x == "SAD")),
    class = "pknca_message_filter_indirect_columns"
  )
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(filtered$data, myresult$data)
  expect_message(
    filtered <- filter(myresult, dplyr::if_all(dplyr::starts_with("par"), ~ .x == "SAD")),
    class = "pknca_message_filter_indirect_columns"
  )
  expect_equal(filtered$data, myresult$data)
  expect_message(
    filtered <- filter(myresult, part == "SAD", .by = dplyr::all_of(var)),
    class = "pknca_message_filter_indirect_columns"
  )
  expect_equal(filtered$data, myresult$data)
  # Named columns give no message
  expect_no_message(filter(myresult, part == "SAD"))
})

test_that("dplyr filter that removes every row leaves consistent empty data", {
  myresult <- make_part_results()
  filtered <- filter(myresult, part == "none")
  expect_equal(nrow(filtered$result), 0)
  expect_equal(nrow(filtered$data$conc$data), 0)
  expect_equal(nrow(filtered$data$dose$data), 0)
  expect_equal(nrow(filtered$data$intervals), 0)
  expect_equal(names(filtered$data$conc$data), names(myresult$data$conc$data))
  expect_equal(nrow(as.data.frame(filtered)), 0)
  expect_equal(nrow(summary(filtered)), 0)
})

test_that("dplyr filter works with a factor group column", {
  d_conc <- generate.conc(4, 1, 0:24)
  d_conc$part <- factor(ifelse(d_conc$ID <= 2, "SAD", "MAD"), levels = c("SAD", "MAD"))
  d_dose <- generate.dose(d_conc)
  d_dose$part <- factor(ifelse(d_dose$ID <= 2, "SAD", "MAD"), levels = c("MAD", "SAD"))
  # The intervals use character values and the dose data other factor levels
  intervals <- data.frame(
    part = rep(c("SAD", "MAD"), each = 2), ID = 1:4, start = 0, end = 24, cmax = TRUE
  )
  myresult <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|part+ID),
      PKNCAdose(d_dose, dose~time|part+ID),
      intervals = intervals
    )
  )
  filtered <- filter(myresult, part == "SAD")
  expect_equal(unique(as.character(filtered$data$conc$data$part)), "SAD")
  expect_equal(nrow(filtered$data$conc$data), 50)
  expect_s3_class(filtered$data$conc$data$part, "factor")
  expect_equal(levels(filtered$data$dose$data$part), c("MAD", "SAD"))
  expect_equal(filtered$data$dose$data$ID, 1:2)
  expect_equal(filtered$data$intervals$ID, 1:2)
})

test_that("dplyr filter on sparse PKNCAresults filters data_sparse", {
  d_conc <- data.frame(
    part = rep(c("SAD", "MAD"), each = 18),
    id = rep(1:6, each = 6),
    time = rep(c(0, 1, 2, 4, 8, 24), 6),
    conc = rep(c(0, 5, 4, 3, 2, 1), 6) + rep(1:6, each = 6) / 10
  )
  d_intervals <- data.frame(
    part = c("SAD", "MAD"), start = 0, end = 24, auclast = TRUE
  )
  suppressMessages(suppressWarnings(
    myresult <- pk.nca(
      PKNCAdata(PKNCAconc(d_conc, conc~time|part+id, sparse = TRUE), intervals = d_intervals)
    )
  ))
  expect_false("id" %in% names(myresult$result))
  filtered <- filter(myresult, part == "SAD")
  expect_equal(unique(filtered$result$part), "SAD")
  expect_equal(unique(filtered$data$conc$data_sparse$part), "SAD")
  expect_equal(nrow(filtered$data$conc$data_sparse), 18)
  expect_equal(filtered$data$intervals$part, "SAD")
})

test_that("dplyr filter on PKNCAresults without dose data filters conc and intervals", {
  d_conc <- generate.conc(4, 1, 0:24)
  d_conc$part <- ifelse(d_conc$ID <= 2, "SAD", "MAD")
  intervals <- data.frame(
    part = rep(c("SAD", "MAD"), each = 2), ID = 1:4, start = 0, end = 24, cmax = TRUE
  )
  myresult <- pk.nca(PKNCAdata(PKNCAconc(d_conc, conc~time|part+ID), intervals = intervals))
  expect_identical(myresult$data$dose, NA)
  filtered <- filter(myresult, part == "SAD")
  expect_identical(filtered$data$dose, NA)
  expect_equal(unique(filtered$data$conc$data$part), "SAD")
  expect_equal(nrow(filtered$data$conc$data), 50)
  expect_equal(nrow(filtered$data$intervals), 2)
})

test_that("dplyr filter on PKNCAresults keeps user_options", {
  old_max_missing <- PKNCA.options("max.missing")
  withr::defer(PKNCA.options(max.missing = old_max_missing))
  PKNCA.options(max.missing = 0.5)

  d_conc <- data.frame(
    part = rep(c("SAD", "MAD"), each = 10),
    Subject = 1:20,
    time = 0,
    conc = c(NA, NA, NA, 4:10, NA, NA, NA, 14:20)
  )
  iv <- data.frame(start = 0, end = 1, cmax = TRUE, tmax = TRUE)
  res <- suppressWarnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | part + Subject),
        intervals = iv,
        options = list(max.missing = 0.2)
      )
    )
  )
  expect_identical(res$user_options, list(max.missing = 0.2))

  # Group-column filter keeps user_options and summary() honors it
  filtered_group <- filter(res, part == "SAD")
  expect_identical(filtered_group$user_options, list(max.missing = 0.2))
  expect_equal(summary(filtered_group)$cmax, "NC")

  # Result-only filter keeps user_options and summary() honors it
  filtered_param <- filter(res, PPTESTCD == "cmax")
  expect_identical(filtered_param$user_options, list(max.missing = 0.2))
  expect_equal(summary(filtered_param)$cmax, c("NC", "NC"))
})

test_that("dplyr group_by passes .add and .drop on for PKNCAconc, PKNCAdose, and PKNCAresults", {
  d_conc <- data.frame(
    study = factor(rep("A", 4), levels = c("A", "B")),
    ID = rep(1:2, each = 2),
    time = rep(0:1, 2),
    conc = c(0, 10, 0, 8)
  )
  d_dose <- data.frame(
    study = factor(rep("A", 2), levels = c("A", "B")),
    ID = 1:2,
    time = 0,
    dose = 100
  )
  myconc <- PKNCAconc(d_conc, conc ~ time | study + ID)
  mydose <- PKNCAdose(d_dose, dose ~ time | study + ID)
  myres <- pk.nca(
    PKNCAdata(myconc, mydose, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  )

  # .add = TRUE keeps earlier groups; .add = FALSE (and default) replaces them
  g_conc_1 <- group_by(myconc, study)
  expect_identical(dplyr::group_vars(g_conc_1$data), "study")
  g_conc_add <- group_by(g_conc_1, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_conc_add$data), c("study", "ID"))
  g_conc_rep <- group_by(g_conc_add, ID, .add = FALSE)
  expect_identical(dplyr::group_vars(g_conc_rep$data), "ID")
  g_conc_def <- group_by(g_conc_add, study)
  expect_identical(dplyr::group_vars(g_conc_def$data), "study")

  g_dose_1 <- group_by(mydose, study)
  g_dose_add <- group_by(g_dose_1, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_dose_add$data), c("study", "ID"))
  g_dose_rep <- group_by(g_dose_add, ID, .add = FALSE)
  expect_identical(dplyr::group_vars(g_dose_rep$data), "ID")

  g_res_1 <- group_by(myres, study)
  g_res_add <- group_by(g_res_1, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_res_add$result), c("study", "ID"))
  g_res_rep <- group_by(g_res_add, ID, .add = FALSE)
  expect_identical(dplyr::group_vars(g_res_rep$result), "ID")

  # .drop = FALSE keeps empty factor levels and is preserved by group_by_drop_default()
  expect_true(dplyr::group_by_drop_default(myconc))
  expect_true(dplyr::group_by_drop_default(mydose))
  expect_true(dplyr::group_by_drop_default(myres))

  g_conc_nodrop <- group_by(myconc, study, .drop = FALSE)
  expect_false(dplyr::group_by_drop_default(g_conc_nodrop))
  expect_identical(nrow(dplyr::group_data(g_conc_nodrop$data)), 2L)

  g_conc_nodrop_add <- group_by(g_conc_nodrop, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_conc_nodrop_add$data), c("study", "ID"))
  expect_false(dplyr::group_by_drop_default(g_conc_nodrop_add))
  expect_identical(nrow(dplyr::group_data(g_conc_nodrop_add$data)), 3L)

  g_conc_drop_override <- group_by(g_conc_nodrop, ID, .add = TRUE, .drop = TRUE)
  expect_true(dplyr::group_by_drop_default(g_conc_drop_override))
  expect_identical(nrow(dplyr::group_data(g_conc_drop_override$data)), 2L)

  g_dose_nodrop <- group_by(mydose, study, .drop = FALSE)
  expect_false(dplyr::group_by_drop_default(g_dose_nodrop))
  g_dose_nodrop_add <- group_by(g_dose_nodrop, ID, .add = TRUE)
  expect_false(dplyr::group_by_drop_default(g_dose_nodrop_add))
  expect_identical(dplyr::group_vars(g_dose_nodrop_add$data), c("study", "ID"))

  g_res_nodrop <- group_by(myres, study, .drop = FALSE)
  expect_false(dplyr::group_by_drop_default(g_res_nodrop))
  g_res_nodrop_add <- group_by(g_res_nodrop, ID, .add = TRUE)
  expect_false(dplyr::group_by_drop_default(g_res_nodrop_add))
  expect_identical(dplyr::group_vars(g_res_nodrop_add$result), c("study", "ID"))

  # Ungroup resets group_by_drop_default() back to TRUE
  expect_true(dplyr::group_by_drop_default(ungroup(g_conc_nodrop)))

  # Sparse PKNCAconc uses data_sparse for group_by and group_by_drop_default
  sp_conc <- PKNCAconc(d_conc, conc ~ time | study + ID, sparse = TRUE)
  g_sp <- group_by(sp_conc, study, .drop = FALSE)
  expect_false(dplyr::group_by_drop_default(g_sp))
  g_sp_add <- group_by(g_sp, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_sp_add$data_sparse), c("study", "ID"))
  expect_false(dplyr::group_by_drop_default(g_sp_add))

  # Zero-row grouped object preserves groups and .drop = FALSE
  g_zero <- filter(g_conc_nodrop, ID == 999)
  expect_identical(nrow(g_zero$data), 0L)
  expect_false(dplyr::group_by_drop_default(g_zero))
  g_zero_add <- group_by(g_zero, ID, .add = TRUE)
  expect_identical(dplyr::group_vars(g_zero_add$data), c("study", "ID"))
  expect_false(dplyr::group_by_drop_default(g_zero_add))
})
