test_that("pknca_join_keyed many-to-one preserves row count and key order", {
  x <- data.frame(
    subject = c("S2", "S1", "S2", "S3"),
    time = c(0, 0, 24, 0),
    conc = c(10, 5, 2, 8)
  )
  y <- data.frame(
    subject = c("S1", "S2"),
    route = c("extravascular", "intravascular")
  )

  res_left <- pknca_join_keyed(x, y, by = "subject")
  expect_identical(nrow(res_left), nrow(x))
  expect_identical(
    res_left,
    data.frame(
      subject = c("S2", "S1", "S2", "S3"),
      time = c(0, 0, 24, 0),
      conc = c(10, 5, 2, 8),
      route = c("intravascular", "extravascular", "intravascular", NA_character_)
    )
  )

  res_inner <- pknca_join_keyed(x, y, by = "subject", type = "inner")
  expect_identical(
    res_inner,
    data.frame(
      subject = c("S2", "S1", "S2"),
      time = c(0, 0, 24),
      conc = c(10, 5, 2),
      route = c("intravascular", "extravascular", "intravascular")
    )
  )
})

test_that("pknca_join_keyed matches factor, ordered, and character keys", {
  # factor x vs character y
  x_fac <- data.frame(
    subject = factor(c("S2", "S1", "S2"), levels = c("S3", "S2", "S1")),
    val = c(1, 2, 3)
  )
  y_chr <- data.frame(
    subject = c("S1", "S2"),
    route = c("ev", "iv")
  )
  res_fac_chr <- pknca_join_keyed(x_fac, y_chr, by = "subject")
  expect_identical(nrow(res_fac_chr), 3L)
  expect_identical(res_fac_chr$subject, c("S2", "S1", "S2"))
  expect_identical(res_fac_chr$route, c("iv", "ev", "iv"))

  # character x vs factor y
  x_chr <- data.frame(subject = c("S2", "S1"), val = c(10, 20))
  y_fac <- data.frame(
    subject = factor(c("S1", "S2"), levels = c("S1", "S2")),
    route = c("ev", "iv")
  )
  res_chr_fac <- pknca_join_keyed(x_chr, y_fac, by = "subject")
  expect_identical(res_chr_fac$subject, c("S2", "S1"))
  expect_identical(res_chr_fac$route, c("iv", "ev"))

  # ordered factor x vs ordered factor y with differing levels
  x_ord <- data.frame(
    subject = factor(c("S2", "S1"), levels = c("S2", "S1"), ordered = TRUE),
    val = c(1, 2)
  )
  y_ord <- data.frame(
    subject = factor(c("S1", "S2", "S3"), levels = c("S1", "S2", "S3"), ordered = TRUE),
    route = c("ev", "iv", "ev")
  )
  res_ord <- pknca_join_keyed(x_ord, y_ord, by = "subject")
  expect_identical(
    res_ord$subject,
    factor(c("S2", "S1"), levels = c("S1", "S2", "S3"), ordered = TRUE)
  )
  expect_identical(res_ord$route, c("iv", "ev"))

  # unordered factor x vs ordered factor y
  x_unord <- data.frame(
    subject = factor(c("S2", "S1"), levels = c("S2", "S1")),
    val = c(1, 2)
  )
  res_mix <- pknca_join_keyed(x_unord, y_ord, by = "subject")
  expect_identical(
    res_mix$subject,
    factor(c("S2", "S1"), levels = c("S1", "S2", "S3"))
  )
  expect_identical(res_mix$route, c("iv", "ev"))
})

test_that("pknca_join_keyed errors when a key column is missing", {
  x <- data.frame(subject = c(1L, 2L), val = c(10, 20))
  y <- data.frame(subject = c(1L, 2L), route = c("iv", "ev"))

  expect_error(
    pknca_join_keyed(x, y, by = "missing_col"),
    regexp = "must be present"
  )
  expect_error(
    pknca_join_keyed(x, y, by = "route"),
    regexp = "must be present"
  )
  expect_error(
    pknca_join_keyed(x, y, by = "val"),
    regexp = "must be present"
  )
})

test_that("pknca_join_keyed errors when matched keys violate relationship", {
  x <- data.frame(subject = c(1L, 1L, 2L), time = c(0, 24, 0))
  y_dup <- data.frame(
    subject = c(1L, 1L, 2L),
    route = c("intravascular", "extravascular", "extravascular")
  )

  expect_error(
    pknca_join_keyed(x, y_dup, by = "subject"),
    class = "dplyr_error_join_relationship_many_to_one"
  )
  expect_error(
    pknca_join_keyed(x, y_dup, by = "subject", type = "inner"),
    class = "dplyr_error_join_relationship_many_to_one"
  )

  # Composite key violation
  x_comp <- data.frame(study = c("A", "A"), subject = c(1L, 2L), val = 1:2)
  y_comp_dup <- data.frame(
    study = c("A", "A", "A"),
    subject = c(1L, 2L, 2L),
    route = c("iv", "ev", "iv")
  )
  expect_error(
    pknca_join_keyed(x_comp, y_comp_dup, by = c("study", "subject")),
    class = "dplyr_error_join_relationship_many_to_one"
  )

  # one-to-one errors when matched keys duplicate in x or y
  y_uniq <- data.frame(subject = c(1L, 2L), route = c("iv", "ev"))
  expect_error(
    pknca_join_keyed(x, y_uniq, by = "subject", relationship = "one-to-one"),
    class = "dplyr_error_join_relationship_one_to_one"
  )
  expect_error(
    pknca_join_keyed(
      data.frame(subject = c(1L, 2L), val = c(10, 20)),
      y_dup,
      by = "subject",
      relationship = "one-to-one"
    ),
    class = "dplyr_error_join_relationship_one_to_one"
  )
  expect_identical(
    pknca_join_keyed(
      data.frame(subject = c(2L, 1L), val = c(20, 10)),
      y_uniq,
      by = "subject",
      relationship = "one-to-one"
    ),
    data.frame(subject = c(2L, 1L), val = c(20, 10), route = c("ev", "iv"))
  )
})

test_that("pknca_join_keyed allows unmatched duplicated keys", {
  y_dup <- data.frame(
    subject = c(1L, 1L, 2L),
    route = c("intravascular", "extravascular", "extravascular")
  )
  x_sub <- data.frame(subject = c(2L, 3L), val = c(10, 20))

  # Duplicated key in y that no row of x matches (left and inner)
  expect_equal(
    pknca_join_keyed(x_sub, y_dup, by = "subject", type = "left"),
    data.frame(
      subject = c(2L, 3L),
      val = c(10, 20),
      route = c("extravascular", NA_character_)
    )
  )
  expect_equal(
    pknca_join_keyed(x_sub, y_dup, by = "subject", type = "inner"),
    data.frame(
      subject = 2L,
      val = 10,
      route = "extravascular"
    )
  )

  # Under one-to-one, duplicated key in x with no match in y
  x_dup_unmatched <- data.frame(
    subject = c(3L, 2L, 3L),
    val = c(30, 20, 31)
  )
  y_uniq <- data.frame(subject = c(1L, 2L), route = c("iv", "ev"))

  expect_equal(
    pknca_join_keyed(
      x_dup_unmatched,
      y_uniq,
      by = "subject",
      relationship = "one-to-one",
      type = "left"
    ),
    data.frame(
      subject = c(3L, 2L, 3L),
      val = c(30, 20, 31),
      route = c(NA_character_, "ev", NA_character_)
    )
  )
  expect_equal(
    pknca_join_keyed(
      x_dup_unmatched,
      y_uniq,
      by = "subject",
      relationship = "one-to-one",
      type = "inner"
    ),
    data.frame(
      subject = 2L,
      val = 20,
      route = "ev"
    )
  )
})

test_that("pknca_join_keyed never matches on columns outside by", {
  # Non-key column UNIT has different values in x and y; it must not be used
  # as a join key and both columns are preserved with suffixes.
  x <- data.frame(subject = c(1L, 2L), UNIT = c("ng/mL", "ug/L"), conc = c(10, 5))
  y <- data.frame(subject = c(1L, 2L), UNIT = c("mg", "g"), dose = c(100, 1))

  res <- pknca_join_keyed(x, y, by = "subject")
  expect_identical(
    res,
    data.frame(
      subject = c(1L, 2L),
      UNIT.x = c("ng/mL", "ug/L"),
      conc = c(10, 5),
      UNIT.y = c("mg", "g"),
      dose = c(100, 1)
    )
  )

  res_custom <- pknca_join_keyed(
    x,
    y,
    by = "subject",
    suffix = c("_conc", "_dose")
  )
  expect_identical(
    names(res_custom),
    c("subject", "UNIT_conc", "conc", "UNIT_dose", "dose")
  )
  expect_identical(res_custom$UNIT_conc, c("ng/mL", "ug/L"))
  expect_identical(res_custom$UNIT_dose, c("mg", "g"))
})

test_that("pknca_join_keyed handles 0-row, single-row, and NA-key inputs", {
  x0 <- data.frame(subject = character(0), conc = numeric(0))
  y0 <- data.frame(subject = character(0), route = character(0))
  x1 <- data.frame(subject = "S1", conc = 5)
  y1 <- data.frame(subject = "S1", route = "iv")
  y1_other <- data.frame(subject = "S2", route = "ev")

  # 0-row x with non-empty y
  expect_identical(
    pknca_join_keyed(x0, y1, by = "subject", type = "left"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )
  expect_identical(
    pknca_join_keyed(x0, y1, by = "subject", type = "inner"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )

  # Non-empty x with 0-row y
  expect_identical(
    pknca_join_keyed(x1, y0, by = "subject", type = "left"),
    data.frame(subject = "S1", conc = 5, route = NA_character_)
  )
  expect_identical(
    pknca_join_keyed(x1, y0, by = "subject", type = "inner"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )

  # Both 0-row
  expect_identical(
    pknca_join_keyed(x0, y0, by = "subject", type = "left"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )
  expect_identical(
    pknca_join_keyed(x0, y0, by = "subject", type = "inner"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )

  # Single-row match and non-match
  expect_identical(
    pknca_join_keyed(x1, y1, by = "subject", relationship = "one-to-one"),
    data.frame(subject = "S1", conc = 5, route = "iv")
  )
  expect_identical(
    pknca_join_keyed(x1, y1_other, by = "subject", type = "left"),
    data.frame(subject = "S1", conc = 5, route = NA_character_)
  )
  expect_identical(
    pknca_join_keyed(x1, y1_other, by = "subject", type = "inner"),
    data.frame(subject = character(0), conc = numeric(0), route = character(0))
  )

  # NA keys: single NA in y matches NA in x; duplicate NA in y errors
  x_na <- data.frame(subject = c("S1", NA_character_), conc = c(5, 1))
  y_na <- data.frame(subject = c("S1", NA_character_), route = c("iv", "ev"))
  expect_identical(
    pknca_join_keyed(x_na, y_na, by = "subject"),
    data.frame(subject = c("S1", NA_character_), conc = c(5, 1), route = c("iv", "ev"))
  )
  y_dup_na <- data.frame(subject = c(NA_character_, NA_character_), route = c("iv", "ev"))
  expect_error(
    pknca_join_keyed(x_na, y_dup_na, by = "subject"),
    class = "dplyr_error_join_relationship_many_to_one"
  )
})

test_that("pknca_join_keyed(match_as_character = TRUE) matches mixed key types", {
  # integer x vs character y (left and inner), preserving integer x
  x_int <- data.frame(subject = c(2L, 1L, 2L, 3L), val = c(10, 20, 30, 40))
  y_chr <- data.frame(subject = c("1", "2"), unit = c("ng/mL", "ug/mL"))
  res_int_left <- pknca_join_keyed(
    x_int,
    y_chr,
    by = "subject",
    match_as_character = TRUE
  )
  expect_identical(
    res_int_left,
    data.frame(
      subject = c(2L, 1L, 2L, 3L),
      val = c(10, 20, 30, 40),
      unit = c("ug/mL", "ng/mL", "ug/mL", NA_character_)
    )
  )
  res_int_inner <- pknca_join_keyed(
    x_int,
    y_chr,
    by = "subject",
    type = "inner",
    match_as_character = TRUE
  )
  expect_identical(
    res_int_inner,
    data.frame(
      subject = c(2L, 1L, 2L),
      val = c(10, 20, 30),
      unit = c("ug/mL", "ng/mL", "ug/mL")
    )
  )

  # character x vs integer y, preserving character x
  x_chr <- data.frame(subject = c("2", "1"), val = c(10, 20))
  y_int <- data.frame(subject = c(1L, 2L), unit = c("ng/mL", "ug/mL"))
  expect_identical(
    pknca_join_keyed(
      x_chr,
      y_int,
      by = "subject",
      relationship = "one-to-one",
      match_as_character = TRUE
    ),
    data.frame(subject = c("2", "1"), val = c(10, 20), unit = c("ug/mL", "ng/mL"))
  )

  # factor x vs character y preserves factor class and original level order
  x_fac <- data.frame(
    subject = factor(c("b", "a", "b"), levels = c("c", "b", "a")),
    val = c(1, 2, 3)
  )
  y_fac_chr <- data.frame(subject = c("a", "b"), unit = c("mg", "ug"))
  res_fac <- pknca_join_keyed(
    x_fac,
    y_fac_chr,
    by = "subject",
    match_as_character = TRUE
  )
  expect_identical(
    res_fac,
    data.frame(
      subject = factor(c("b", "a", "b"), levels = c("c", "b", "a")),
      val = c(1, 2, 3),
      unit = c("ug", "mg", "ug")
    )
  )

  # numeric x vs character y preserves numeric type on x
  x_num <- data.frame(dose = c(2.5, 1, 2.5, 4), val = c(10, 20, 30, 40))
  y_num_chr <- data.frame(dose = c("1", "2.5"), label = c("low", "mid"))
  expect_identical(
    pknca_join_keyed(
      x_num,
      y_num_chr,
      by = "dose",
      match_as_character = TRUE
    ),
    data.frame(
      dose = c(2.5, 1, 2.5, 4),
      val = c(10, 20, 30, 40),
      label = c("mid", "low", "mid", NA_character_)
    )
  )

  # Overlapping non-key columns receive suffix without matching on them
  x_ov <- data.frame(subject = c(1L, 2L), UNIT = c("ng/mL", "ug/L"))
  y_ov <- data.frame(subject = c("1", "2"), UNIT = c("mg", "g"))
  expect_identical(
    pknca_join_keyed(
      x_ov,
      y_ov,
      by = "subject",
      suffix = c("_conc", "_dose"),
      match_as_character = TRUE
    ),
    data.frame(
      subject = c(1L, 2L),
      UNIT_conc = c("ng/mL", "ug/L"),
      UNIT_dose = c("mg", "g")
    )
  )
})

test_that("pknca_join_keyed(match_as_character = TRUE) enforces relationship and edge cases", {
  x_int <- data.frame(subject = c(1L, 1L, 2L), val = c(10, 20, 30))
  y_dup <- data.frame(subject = c("1", "1", "2"), unit = c("mg", "ug", "mg"))
  expect_error(
    pknca_join_keyed(x_int, y_dup, by = "subject", match_as_character = TRUE),
    class = "dplyr_error_join_relationship_many_to_one",
    regexp = "Row 1 of `x` matches multiple rows in `y`"
  )

  # one-to-one errors when matched keys duplicate in x or y
  y_uniq <- data.frame(subject = c("1", "2"), unit = c("mg", "ug"))
  expect_error(
    pknca_join_keyed(
      x_int,
      y_uniq,
      by = "subject",
      relationship = "one-to-one",
      match_as_character = TRUE
    ),
    class = "dplyr_error_join_relationship_one_to_one",
    regexp = "Row 1 of `y` matches multiple rows in `x`"
  )
  expect_error(
    pknca_join_keyed(
      data.frame(subject = c(1L, 2L), val = c(10, 20)),
      y_dup,
      by = "subject",
      relationship = "one-to-one",
      match_as_character = TRUE
    ),
    class = "dplyr_error_join_relationship_one_to_one",
    regexp = "Row 1 of `x` matches multiple rows in `y`"
  )

  # Unmatched duplicated keys in y are allowed and preserve x key types
  expect_identical(
    pknca_join_keyed(
      data.frame(subject = c(2L, 3L), val = c(20, 30)),
      y_dup,
      by = "subject",
      match_as_character = TRUE
    ),
    data.frame(subject = c(2L, 3L), val = c(20, 30), unit = c("mg", NA_character_))
  )

  # Numeric keys in y that format to the same text violate relationship
  y_text_dup <- data.frame(
    dose = c(1, 1 + 1e-16),
    label = c("a", "b")
  )
  expect_error(
    pknca_join_keyed(
      data.frame(dose = "1", val = 1),
      y_text_dup,
      by = "dose",
      match_as_character = TRUE
    ),
    class = "dplyr_error_join_relationship_many_to_one",
    regexp = "Row 1 of `x` matches multiple rows in `y`"
  )

  # Missing key column and invalid match_as_character flag
  expect_error(
    pknca_join_keyed(x_int, y_uniq, by = "missing", match_as_character = TRUE),
    regexp = "must be present"
  )
  expect_error(
    pknca_join_keyed(x_int, y_uniq, by = "unit", match_as_character = TRUE),
    regexp = "must be present"
  )
  expect_error(
    pknca_join_keyed(x_int, y_uniq, by = "val", match_as_character = TRUE),
    regexp = "must be present"
  )
  expect_error(
    pknca_join_keyed(x_int, y_uniq, by = "subject", match_as_character = NA)
  )
  expect_error(
    pknca_join_keyed(x_int, y_uniq, by = "subject", match_as_character = "yes")
  )

  # 0-row, single-row, and NA-key inputs preserve x key types
  x0 <- data.frame(
    subject = factor(character(0), levels = c("b", "a")),
    val = numeric(0)
  )
  y0 <- data.frame(subject = character(0), unit = character(0))
  expect_error(
    pknca_join_keyed(x0, y_uniq, by = "missing", match_as_character = TRUE),
    regexp = "must be present"
  )
  expect_identical(
    pknca_join_keyed(x0, y_uniq, by = "subject", match_as_character = TRUE),
    data.frame(
      subject = factor(character(0), levels = c("b", "a")),
      val = numeric(0),
      unit = character(0)
    )
  )
  expect_identical(
    pknca_join_keyed(
      data.frame(subject = 1L, val = 5),
      y0,
      by = "subject",
      type = "inner",
      match_as_character = TRUE
    ),
    data.frame(subject = integer(0), val = numeric(0), unit = character(0))
  )
  x_na <- data.frame(subject = c(1L, NA_integer_), val = c(5, 1))
  y_na <- data.frame(subject = c("1", NA_character_), unit = c("mg", "ug"))
  expect_identical(
    pknca_join_keyed(x_na, y_na, by = "subject", match_as_character = TRUE),
    data.frame(subject = c(1L, NA_integer_), val = c(5, 1), unit = c("mg", "ug"))
  )
})

test_that("coerce_keys_as_character coerces all keys or only factors", {
  d <- data.frame(
    f = factor(c("b", "a"), levels = c("c", "b", "a")),
    ord = factor(c("hi", "lo"), levels = c("lo", "hi"), ordered = TRUE),
    num = c(1.5, 2.5),
    int = c(1L, 2L),
    chr = c("x", "y"),
    untouched = factor(c("u", "v"))
  )

  all_chr <- coerce_keys_as_character(d, cols = c("f", "ord", "num", "int", "chr"))
  expect_identical(all_chr$f, c("b", "a"))
  expect_identical(all_chr$ord, c("hi", "lo"))
  expect_identical(all_chr$num, c("1.5", "2.5"))
  expect_identical(all_chr$int, c("1", "2"))
  expect_identical(all_chr$chr, c("x", "y"))
  expect_identical(all_chr$untouched, d$untouched)

  fac_only <- coerce_keys_as_character(
    d,
    cols = c("f", "ord", "num", "int", "chr"),
    factors_only = TRUE
  )
  expect_identical(fac_only$f, c("b", "a"))
  expect_identical(fac_only$ord, c("hi", "lo"))
  expect_identical(fac_only$num, c(1.5, 2.5))
  expect_identical(fac_only$int, c(1L, 2L))
  expect_identical(fac_only$chr, c("x", "y"))
  expect_identical(fac_only$untouched, d$untouched)

  # Degenerate inputs: empty cols, 0-row, single-row, NA
  expect_identical(coerce_keys_as_character(d, cols = character(0)), d)
  expect_identical(
    coerce_keys_as_character(d[0, , drop = FALSE], cols = c("f", "num"), factors_only = TRUE),
    data.frame(
      f = character(0),
      ord = factor(character(0), levels = c("lo", "hi"), ordered = TRUE),
      num = numeric(0),
      int = integer(0),
      chr = character(0),
      untouched = factor(character(0), levels = c("u", "v"))
    )
  )
  expect_identical(
    coerce_keys_as_character(d[1, , drop = FALSE], cols = c("f", "num"), factors_only = TRUE),
    data.frame(
      f = "b",
      ord = factor("hi", levels = c("lo", "hi"), ordered = TRUE),
      num = 1.5,
      int = 1L,
      chr = "x",
      untouched = factor("u", levels = c("u", "v"))
    )
  )
  d_na <- data.frame(f = factor(c(NA, "a")), num = c(NA_real_, 1))
  expect_identical(
    coerce_keys_as_character(d_na, cols = c("f", "num"), factors_only = TRUE),
    data.frame(f = c(NA_character_, "a"), num = c(NA_real_, 1))
  )
})

test_that("join_row_index matches factor keys by value and preserves double matching", {
  x <- data.frame(
    f = factor(c("b", "a", "c", "b"), levels = c("c", "b", "a"), ordered = TRUE),
    k = c(1, 1 + .Machine$double.eps, 2, 1),
    .pknca_rowid = c("u", "v", "w", "z")
  )
  y <- data.frame(
    f = factor(c("a", "b"), levels = c("a", "b")),
    k = c(1, 1)
  )

  # Ordered factor matches unordered factor with different levels, while
  # 1 + .Machine$double.eps does not match 1 (doubles stay numeric)
  expect_identical(
    join_row_index(x, y, by = c("f", "k"), join_fun = dplyr::semi_join),
    c(1L, 4L)
  )
  expect_identical(
    join_row_index(x, y, by = c("f", "k"), join_fun = dplyr::anti_join),
    c(2L, 3L)
  )

  # semi_join_by_value / anti_join_by_value preserve x types and factor levels
  kept <- semi_join_by_value(x, y, by = c("f", "k"))
  expect_identical(kept, x[c(1L, 4L), , drop = FALSE])
  dropped <- anti_join_by_value(x, y, by = c("f", "k"))
  expect_identical(dropped, x[c(2L, 3L), , drop = FALSE])

  # Collision when .pknca_rowid is itself a join key
  y_rid <- data.frame(.pknca_rowid = c("u", "z"))
  expect_identical(
    join_row_index(x, y_rid, by = ".pknca_rowid", join_fun = dplyr::semi_join),
    c(1L, 4L)
  )

  # Degenerate inputs: 0-row x, 0-row y, single-row, NA keys
  expect_identical(
    join_row_index(x[0, , drop = FALSE], y, by = c("f", "k"), join_fun = dplyr::semi_join),
    integer(0)
  )
  expect_identical(
    join_row_index(x, y[0, , drop = FALSE], by = c("f", "k"), join_fun = dplyr::semi_join),
    integer(0)
  )
  expect_identical(
    join_row_index(x, y[0, , drop = FALSE], by = c("f", "k"), join_fun = dplyr::anti_join),
    1:4
  )
  expect_identical(
    join_row_index(x[1, , drop = FALSE], y, by = c("f", "k"), join_fun = dplyr::semi_join),
    1L
  )
  x_na <- data.frame(f = factor(c("a", NA)))
  y_na <- data.frame(f = c(NA_character_))
  expect_identical(
    join_row_index(x_na, y_na, by = "f", join_fun = dplyr::semi_join),
    2L
  )
  expect_identical(
    join_row_index(x_na, y_na, by = "f", join_fun = dplyr::anti_join),
    1L
  )
})
