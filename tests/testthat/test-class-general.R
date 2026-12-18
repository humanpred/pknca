getDataName.list <- function(object) "data"

test_that("getColumnValueorNot", {
  tmpdata <- data.frame(a=1:2, b=3:4)
  expect_equal(getColumnValueOrNot(tmpdata, "a", "d"),
               list(data=tmpdata, name="a"))
  expect_equal(getColumnValueOrNot(tmpdata, "d", "d"),
               list(data=cbind(tmpdata,
                               data.frame(d="d")),
                    name="d"))
  expect_error(getColumnValueOrNot(tmpdata, 1:3, "d"),
               regexp="value was not a column name nor was it a scalar or a vector matching the length of the data")
})

test_that("setAttributeColumn", {
  #skip("Issue #226 in testthat prevents these tests from succeeding")
  obj1 <- structure(list(data=data.frame(A=1:3)),
                    class="PKNCAconc")
  # Validation of inputs
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name=c("A", "B")),
               regexp="attr_name must be a character scalar",
               info="attr_name must be a scalar")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name=1),
               regexp="attr_name must be a character scalar",
               info="attr_name must be a character")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="A",
                                  col_name=c("foo", "A"),
                                  default_value=4),
               regexp="col_name must be a character scalar")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="A",
                                  col_name=1,
                                  default_value=4),
               regexp="col_name must be a character scalar")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="B",
                                  default_value=1:2),
               regexp="default_value must be a scalar or the same length as the rows in the data")
  # Settings
  expect_message(
    val1 <- setAttributeColumn(
      object = obj1,
      attr_name = "A",
      default_value = 4
    ),
    regexp = "Found column named A, using it for the attribute of the same name",
    class = "pknca_message_foundcolumn_A"
  )
  expect_equal(
    val1,
    structure(
      list(
        data = data.frame(A = 1:3),
        columns = list(A = "A")
      ),
      class = "PKNCAconc"
    ),
    info = "col_name defaults to attr_name and keeps existing column values"
  )
  
  # Info provided back with *_if_default
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  stop_if_default="bar"),
               regexp="bar",
               info="Error is triggered if default value is used and stop_if_default")
  expect_warning(setAttributeColumn(object=obj1,
                                    attr_name="foo",
                                    warn_if_default="bar"),
                 regexp="bar",
                 info="Error is triggered if default value is used and stop_if_default")
  expect_message(setAttributeColumn(object=obj1,
                                    attr_name="foo",
                                    message_if_default="bar"),
                 regexp="bar",
                 info="Message is triggered if default value is used and stop_if_default")

  expect_equal(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  default_value=4),
               structure(list(data=data.frame(A=1:3,
                                              foo=4),
                              columns=list(foo="foo")),
                         class="PKNCAconc"),
               info="col_name defaults to attr_name, column values are added if the column doesn't exist")
  expect_equal(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_name="bar",
                                  default_value=4),
               structure(list(data=data.frame(A=1:3,
                                              bar=4),
                              columns=list(foo="bar")),
                         class="PKNCAconc"),
               info="attr_name is set to col_name, column values are added if the column exists")
  expect_equal(
    setAttributeColumn(
      object = obj1,
      attr_name = "foo",
      col_name = "A",
      default_value = 4
    ),
    structure(
      list(
        data = data.frame(A = 1:3),
        columns = list(foo = "A")
      ),
      class = "PKNCAconc"
    ),
    info = "attr_name is set to col_name, existing column values are kept"
  )
  obj2 <- setAttributeColumn(object=obj1,
                             attr_name="foo",
                             col_name="A",
                             default_value=4)
  expect_equal(setAttributeColumn(object=obj2,
                                  attr_name="bar",
                                  col_name="B",
                                  default_value=5),
               structure(list(data=data.frame(A=1:3,
                                              B=5),
                              columns=list(foo="A",
                                           bar="B")),
                         class="PKNCAconc"),
               info="Adding a second attribute works")
  expect_equal(setAttributeColumn(object=obj2,
                                  attr_name="foo",
                                  col_name="B",
                                  default_value=5),
               structure(list(data=data.frame(A=1:3,
                                              B=5),
                              columns=list(foo="B")),
                         class="PKNCAconc"),
               info="Overwriting an attribute works and is non-destructive to the existing data")

  # col_or_value testing
  expect_equal(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_name="A"),
               setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_or_value="A"),
               info="col_or_value assigns to col_name when present")
  expect_equal(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  default_value=5),
               setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_or_value=5),
               info="col_or_value assigns to default_value when not present as a col_name")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_or_value=5,
                                  default_value=1),
               regexp="Cannot provide col_or_value and col_name or default_value")
  expect_error(setAttributeColumn(object=obj1,
                                  attr_name="foo",
                                  col_or_value=5,
                                  col_name="B"),
               regexp="Cannot provide col_or_value and col_name or default_value")
})

test_that("setAttributeColumn handles explicit values, default notifications, and edge cases", {
  obj1 <- structure(list(data = data.frame(A = 1:3)), class = "PKNCAconc")

  # An explicit value via col_or_value replaces an existing column of the same
  # name without claiming to use the existing column.
  expect_no_message(
    replaced <- setAttributeColumn(
      object = obj1,
      attr_name = "A",
      col_or_value = 9
    )
  )
  expect_equal(replaced$data$A, c(9, 9, 9))
  expect_equal(replaced$columns$A, "A")

  # A numeric col_or_value is treated as a value even if a column has that name
  obj_numname <- structure(
    list(data = stats::setNames(data.frame(10:12), "1")),
    class = "PKNCAconc"
  )
  num_res <- setAttributeColumn(
    object = obj_numname,
    attr_name = "foo",
    col_or_value = 1
  )
  expect_equal(num_res$data$foo, c(1, 1, 1))
  expect_equal(num_res$columns$foo, "foo")

  # *_if_default fire when default_value is supplied and the column is absent,
  # and do not fire when the column already exists.
  expect_error(
    setAttributeColumn(
      object = obj1,
      attr_name = "foo",
      default_value = 0,
      stop_if_default = "missing foo"
    ),
    regexp = "missing foo",
    class = "pknca_error_used_default_value"
  )
  expect_warning(
    warn_res <- setAttributeColumn(
      object = obj1,
      attr_name = "foo",
      default_value = 0,
      warn_if_default = "defaulted foo"
    ),
    regexp = "defaulted foo",
    class = "pknca_warning_used_default_value"
  )
  expect_equal(warn_res$data$foo, c(0, 0, 0))
  expect_message(
    msg_res <- setAttributeColumn(
      object = obj1,
      attr_name = "foo",
      default_value = 0,
      message_if_default = "assumed foo"
    ),
    regexp = "assumed foo",
    class = "pknca_message_used_default_value"
  )
  expect_equal(msg_res$data$foo, c(0, 0, 0))

  # Existing column does not trigger stop_if_default
  expect_message(
    kept <- setAttributeColumn(
      object = obj1,
      attr_name = "A",
      default_value = 0,
      stop_if_default = "should not stop"
    ),
    class = "pknca_message_foundcolumn_A"
  )
  expect_equal(kept$data$A, 1:3)

  # Single-row data, NA column values, and zero-row data
  obj_single <- structure(list(data = data.frame(A = 7)), class = "PKNCAconc")
  expect_message(
    single_kept <- setAttributeColumn(
      object = obj_single,
      attr_name = "A",
      default_value = 0
    ),
    class = "pknca_message_foundcolumn_A"
  )
  expect_equal(single_kept$data$A, 7)
  single_added <- setAttributeColumn(
    object = obj_single,
    attr_name = "B",
    default_value = 2
  )
  expect_equal(single_added$data$B, 2)

  obj_na <- structure(
    list(data = data.frame(A = c(NA_real_, 2))),
    class = "PKNCAconc"
  )
  expect_message(
    na_kept <- setAttributeColumn(
      object = obj_na,
      attr_name = "A",
      default_value = 0
    ),
    class = "pknca_message_foundcolumn_A"
  )
  expect_equal(na_kept$data$A, c(NA_real_, 2))

  obj_empty <- structure(
    list(data = data.frame(A = numeric(0))),
    class = "PKNCAconc"
  )
  expect_message(
    empty_kept <- setAttributeColumn(
      object = obj_empty,
      attr_name = "A",
      default_value = 0
    ),
    class = "pknca_message_foundcolumn_A"
  )
  expect_equal(empty_kept$data$A, numeric(0))
  expect_equal(empty_kept$columns$A, "A")
  empty_added <- setAttributeColumn(
    object = obj_empty,
    attr_name = "B",
    default_value = numeric(0)
  )
  expect_equal(empty_added$data$B, numeric(0))
})

test_that("getAttributeColumn", {
  #skip("Issue #226 in testthat prevents these tests from succeeding")
  obj1 <- structure(list(data=data.frame(A=1:3,
                                         B=4:6),
                         columns=list(foo="A")),
                    class="PKNCAconc")
  obj2 <- structure(list(data=data.frame(A=1:3,
                                         B=4:6),
                         columns=list(foo="A",
                                      bar=c("A", "B"))),
                    class="PKNCAconc")
  obj3 <- structure(list(data=data.frame(A=1:3),
                         columns=list(foo="C")),
                    class="PKNCAconc")
  expect_equal(getAttributeColumn(object=obj1, attr_name="foo"),
               data.frame(A=1:3),
               info="A data frame (not a vector) is returned")
  expect_equal(getAttributeColumn(object=obj2, attr_name="bar"),
               data.frame(A=1:3,
                          B=4:6),
               info="A data frame (not a vector) is returned, and that data frame may have multiple columns")
  expect_warning(val1 <- getAttributeColumn(object=obj1, attr_name="bar"),
                 regexp="bar is not set",
                 info="The user is warned for missing attribute")
  expect_true(is.null(val1),
              info="missing attributes return NULL")
  expect_warning(val1 <- getAttributeColumn(object=obj3, attr_name="foo"),
                 regexp="Columns C are not present",
                 info="The user is warned for missing column")
  # when warnings aren't requested, they should not be given
  expect_silent(getAttributeColumn(object=obj1, attr_name="bar", warn_missing="column"))
  expect_silent(getAttributeColumn(object=obj3, attr_name="foo", warn_missing="attr"))
  expect_silent(getAttributeColumn(object=obj3, attr_name="foo", warn_missing=character()))
  expect_silent(getAttributeColumn(object=obj3, attr_name="bar", warn_missing=character()))
  expect_error(getAttributeColumn(object=obj3, attr_name="foo", warn_missing="foo"),
               info="warn_missing must have a valid value")
})

test_that("getDataName.default returns NULL", {
  expect_null(getDataName(1:5),
              info="getDataName.default returns NULL (numeric)")
  expect_null(getDataName("a"),
              info="getDataName.default returns NULL (character)")
  expect_null(getDataName(factor("A")),
              info="getDataName.default returns NULL (factor)")
  expect_null(getDataName(TRUE),
              info="getDataName.default returns NULL (logical)")
})

test_that("setAttributeColumn() takes a factor naming a column as the column name", {
  object <- structure(list(data = data.frame(A = 1:3, B = 4:6)), class = "PKNCAconc")
  ret <- setAttributeColumn(object = object, attr_name = "A", col_or_value = factor("B"))
  expect_equal(ret$columns$A, "B")
  expect_equal(ret$data, data.frame(A = 1:3, B = 4:6))
})
