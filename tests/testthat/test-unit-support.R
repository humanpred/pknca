test_that("all units have been defined", {
  all_units <- pknca_units_table(concu="conc", doseu="dose", amountu="amount", timeu="time")
  expect_equal(
    setdiff(names(get.interval.cols()), c(all_units$PPTESTCD, "start", "end")),
    character()
  )
})

test_that("pknca_find_units_param expected errors", {
  expect_error(
    pknca_find_units_param(unit_type=1:2)
  )
  expect_error(
    pknca_find_units_param(unit_type=1)
  )
  expect_error(
    pknca_find_units_param(unit_type="foo"),
    regexp="No parameters found for unit_type"
  )
})

test_that("pknca_find_units_param", {
  expect_true(
    "cmax" %in% pknca_find_units_param(unit_type="conc")
  )
})

test_that("unit conversion tables are created correctly", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_true(
    all(
      pknca_units_table(
        concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr", auto_convert = FALSE
      )$conversion_factor == 1
    )
  )
  automatic_conversion <-
    pknca_units_table(
      concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr",
      conversions=data.frame(
        PPORRESU=c("(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)"),
        PPSTRESU=c("mL/kg/hr", "mL/kg")
      ),
      auto_convert = FALSE
    )
  expect_equal(
    unique(automatic_conversion$conversion_factor[automatic_conversion$PPSTRESU %in% "mL/kg/hr"]),
    1e6,
    tolerance=.Machine$double.eps
  )
  expect_equal(
    unique(automatic_conversion$conversion_factor[automatic_conversion$PPSTRESU %in% "mL/kg"]),
    1e6,
    tolerance=.Machine$double.eps
  )
  expect_equal(
    unique(automatic_conversion$conversion_factor[!(automatic_conversion$PPSTRESU %in% c("mL/kg/hr", "mL/kg"))]),
    1
  )

  mixed_conversion <-
    pknca_units_table(
      concu="mg/L", doseu="mg/kg", amountu="mg", timeu="hr",
      # Convert clearance and volume units to molar units (assuming
      conversions=data.frame(
        PPORRESU=c("mg/L", "(mg/kg)/(hr*mg/L)", "(mg/kg)/(mg/L)"),
        PPSTRESU=c("mmol/L", "mL/kg/hr", "mL/kg"),
        # Manual conversion of concentration units from ng/mL to mmol/L (assuming
        # a molecular weight of 138.121 g/mol)
        conversion_factor=c(1/138.121, NA, NA)
      )
    )
  expect_equal(
    unique(mixed_conversion$conversion_factor[mixed_conversion$PPSTRESU %in% "mL/kg/hr"]),
    1000,
    tolerance=1e-10
  )
  expect_equal(
    unique(mixed_conversion$conversion_factor[mixed_conversion$PPSTRESU %in% "mL/kg"]),
    1000,
    tolerance=1e-10
  )
  expect_equal(
    unique(mixed_conversion$conversion_factor[mixed_conversion$PPSTRESU %in% "mmol/L"]),
    1/138.121,
    tolerance=1e-10
  )
  expect_equal(
    unique(mixed_conversion$conversion_factor[!(mixed_conversion$PPSTRESU %in% c("mL/kg/hr", "mL/kg", "mmol/L"))]),
    1
  )
})

test_that("pknca_units_table", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_warning(
      pknca_units_table(
        concu="ng/mL", doseu="mg/kg", amountu="mg", timeu="hr",
        conversions=data.frame(PPORRESU="foo", PPSTRESU="bar", conversion_factor=1)
      ),
      regexp="The following unit conversions were supplied but do not match any units to convert"
  )
  # Inconvertible units abort with a classed conversion error
  err_inconv <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "ng/mL", PPSTRESU = "mol/L")
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_s3_class(err_inconv, "pknca_error_units_conversion")
  expect_s3_class(err_inconv$parent, "error")
  conc_params <- pknca_find_units_param("conc")
  expected_inconv_msg <- paste(
    c(
      strwrap(
        paste0(
          "The units package could not convert the following unit(s). Give ",
          "`PPORRESU`, `PPSTRESU`, and `conversion_factor` in `conversions` ",
          "(and optionally `PPTESTCD` to target one parameter):"
        ),
        width = 80L
      ),
      "  ng/mL -> mol/L (units measure different quantities):",
      strwrap(
        paste(conc_params, collapse = ", "),
        width = 80L,
        indent = 4L,
        exdent = 4L
      )
    ),
    collapse = "\n"
  )
  expect_identical(err_inconv$message, expected_inconv_msg)
  expect_true(all(nchar(strsplit(err_inconv$message, "\n", fixed = TRUE)[[1L]]) <= 80L))
  expect_error(
    pknca_units_table(
      concu=c("ng/mL", "umol/L"), doseu="mg/kg", amountu="mg", timeu="hr",
      conversions=data.frame(PPORRESU="ng/mL", PPSTRESU="mol/L")
    ),
    regexp = "Only one unit may be provided at a time: ng/mL, umol/L"
  )
  # fraction excreted now has units of amount/dose
  unit_fe_kg <-
    pknca_units_table(
      doseu="mg/kg", amountu="ng",
      conversions=data.frame(PPORRESU="ng/(mg/kg)", PPSTRESU="kg")
    )
  expect_equal(
    unit_fe_kg$conversion_factor[unit_fe_kg$PPTESTCD == "fe"],
    1e-6
  )
  unit_fe_fraction <-
    pknca_units_table(
      doseu="mg", amountu="ng",
      conversions=data.frame(PPORRESU="ng/mg", PPSTRESU="fraction")
    )
  expect_equal(
    unit_fe_fraction$conversion_factor[unit_fe_fraction$PPTESTCD == "fe"],
    1e-6
  )
})

test_that("pknca_units_add_paren", {
  # Single bare tokens are left unwrapped
  expect_identical(pknca_units_add_paren("mg"), "mg")
  expect_identical(pknca_units_add_paren("ng"), "ng")
  expect_identical(pknca_units_add_paren("hr"), "hr")
  expect_identical(pknca_units_add_paren("%"), "%")
  expect_identical(pknca_units_add_paren("fraction"), "fraction")
  expect_identical(pknca_units_add_paren("unitless"), "unitless")
  expect_identical(pknca_units_add_paren("1"), "1")
  expect_identical(pknca_units_add_paren("\u00b5g"), "\u00b5g")

  # Compound and exponentiated unit strings are wrapped
  expect_identical(pknca_units_add_paren("mg/kg"), "(mg/kg)")
  expect_identical(pknca_units_add_paren("mg*kg"), "(mg*kg)")
  expect_identical(pknca_units_add_paren("ng/mL"), "(ng/mL)")
  expect_identical(pknca_units_add_paren("ng mL-1"), "(ng mL-1)")
  expect_identical(pknca_units_add_paren("mg kg-1"), "(mg kg-1)")
  expect_identical(pknca_units_add_paren("hr*ng/mL"), "(hr*ng/mL)")
  expect_identical(pknca_units_add_paren("mL-1"), "(mL-1)")
  expect_identical(pknca_units_add_paren("ng.mL"), "(ng.mL)")
  expect_identical(pknca_units_add_paren("mg\u00b7h"), "(mg\u00b7h)")
  expect_identical(pknca_units_add_paren("s+1"), "(s+1)")
  expect_identical(pknca_units_add_paren("hr^2"), "(hr^2)")
  expect_identical(pknca_units_add_paren("60 s"), "(60 s)")
  # A bare positive digit exponent binds more tightly than "/", so it is not
  # wrapped
  expect_identical(pknca_units_add_paren("m2"), "m2")
  expect_identical(pknca_units_add_paren("cm3"), "cm3")
  expect_identical(pknca_units_add_paren("\u00b5m2"), "\u00b5m2")

  # Already fully parenthesised strings are not wrapped twice
  expect_identical(pknca_units_add_paren("(ng/mL)"), "(ng/mL)")
  expect_identical(pknca_units_add_paren("(ng mL-1)"), "(ng mL-1)")
  expect_identical(pknca_units_add_paren("((ng/mL))"), "((ng/mL))")

  # Strings whose outer parentheses do not match each other are wrapped
  expect_identical(
    pknca_units_add_paren("(ng/mL)/(mg/kg)"),
    "((ng/mL)/(mg/kg))"
  )
  expect_identical(pknca_units_add_paren("(a)(b)"), "((a)(b))")

  # Vectorized and degenerate inputs
  expect_identical(
    pknca_units_add_paren(c("mg", "ng mL-1", NA_character_, "(ng/mL)")),
    c("mg", "(ng mL-1)", NA_character_, "(ng/mL)")
  )
  expect_identical(pknca_units_add_paren(character(0)), character(0))
  expect_identical(pknca_units_add_paren(NA_character_), NA_character_)
  expect_identical(pknca_units_add_paren(""), "")
  expect_error(pknca_units_add_paren(1))
})

test_that("pknca_units_is_parenthesized handles empty, single-char, and compound strings", {
  expect_false(pknca_units_is_parenthesized(""))
  expect_false(pknca_units_is_parenthesized("("))
  expect_false(pknca_units_is_parenthesized(")"))
  expect_false(pknca_units_is_parenthesized("a"))
  expect_true(pknca_units_is_parenthesized("()"))
  expect_true(pknca_units_is_parenthesized("(ng/mL)"))
  expect_false(pknca_units_is_parenthesized("(ng/mL)/(mg/kg)"))
  expect_false(pknca_units_is_parenthesized("(a)(b)"))
})

test_that("pknca_units_quotient divides one unit by another", {
  expect_equal(pknca_units_quotient("mg", "hr*ng/mL"), "mg/(hr*ng/mL)")
  expect_equal(pknca_units_quotient("ng/mL", "mg/L"), "(ng/mL)/(mg/L)")
  # Units that are not known compose into units that are not known
  expect_equal(pknca_units_quotient(NA_character_, "mg"), NA_character_)
  expect_equal(pknca_units_quotient("mg", NA_character_), NA_character_)
  expect_equal(
    pknca_units_quotient(
      c("ng/mL", NA_character_, "mg"),
      c("kg", "kg", NA_character_)
    ),
    c("(ng/mL)/kg", NA_character_, NA_character_)
  )
  expect_equal(pknca_units_quotient(character(0), character(0)), character(0))
})

test_that("pknca_units_auc builds AUC and AUMC unit strings", {
  expect_identical(pknca_units_auc("ng/mL", "hr"), "hr*ng/mL")
  expect_identical(pknca_units_auc("ng/mL", "hr", moment = TRUE), "hr^2*ng/mL")
  expect_identical(pknca_units_auc("ng mL-1", "60 s"), "(60 s)*ng mL-1")
  expect_identical(
    pknca_units_auc("ng mL-1", "60 s", moment = TRUE),
    "(60 s)^2*ng mL-1"
  )
  expect_identical(pknca_units_auc(NA_character_, "hr"), NA_character_)
  expect_identical(pknca_units_auc("ng/mL", NA_character_), NA_character_)
  expect_identical(
    pknca_units_auc(NA_character_, "hr", moment = TRUE),
    NA_character_
  )
  expect_identical(
    pknca_units_auc(
      c("ng/mL", NA_character_, "ug/L"),
      c("hr", "min", NA_character_)
    ),
    c("hr*ng/mL", NA_character_, NA_character_)
  )
  expect_identical(pknca_units_auc(character(0), character(0)), character(0))
  expect_identical(pknca_units_auc(character(0), "hr"), character(0))
  expect_identical(pknca_units_auc("ng/mL", character(0)), character(0))
  expect_identical(pknca_units_auc(numeric(0), "hr"), character(0))
  expect_identical(pknca_units_auc(factor(), "hr"), character(0))
  expect_identical(pknca_units_auc(NA, "hr"), NA_character_)
  expect_identical(pknca_units_auc(factor(NA), "hr"), NA_character_)
  expect_identical(pknca_units_auc(1, "hr"), "hr*1")
  expect_identical(pknca_units_auc(1, "hr", moment = TRUE), "hr^2*1")
  expect_identical(pknca_units_auc(factor("ng/mL"), "hr"), "hr*ng/mL")
  expect_identical(
    pknca_units_auc(factor("ng/mL"), "hr", moment = TRUE),
    "hr^2*ng/mL"
  )
  # timeu is passed through pknca_units_add_paren(), which requires character
  expect_error(pknca_units_auc("ng/mL", 1), regexp = "Assertion on 'unit'")
  expect_error(
    pknca_units_auc("ng/mL", factor("hr")),
    regexp = "Assertion on 'unit'"
  )
  expect_error(pknca_units_auc("ng/mL", "hr", moment = NA))
})

test_that("pknca_units_table accepts factor and numeric concu with character timeu", {
  u_char <- pknca_units_table(concu = "ng/mL", timeu = "hr")
  u_factor <- pknca_units_table(concu = factor("ng/mL"), timeu = "hr")
  expect_identical(u_factor, u_char)
  expect_identical(u_factor$PPORRESU[u_factor$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(
    u_factor$PPORRESU[u_factor$PPTESTCD == "auclast"],
    "hr*ng/mL"
  )
  expect_identical(
    u_factor$PPORRESU[u_factor$PPTESTCD == "aumclast"],
    "hr^2*ng/mL"
  )
  expect_identical(u_factor$PPORRESU[u_factor$PPTESTCD == "mr.cmax"], "g/g")
  expect_identical(
    u_factor$PPORRESU[u_factor$PPTESTCD == "mr.auclast"],
    "g/g"
  )

  u_num <- pknca_units_table(concu = 1, timeu = "hr")
  u_one <- pknca_units_table(concu = "1", timeu = "hr")
  expect_identical(u_num, u_one)
  expect_identical(u_num$PPORRESU[u_num$PPTESTCD == "cmax"], "1")
  expect_identical(u_num$PPORRESU[u_num$PPTESTCD == "auclast"], "hr*1")
  expect_identical(u_num$PPORRESU[u_num$PPTESTCD == "aumclast"], "hr^2*1")
})

test_that("pknca_units_table_single and pknca_units_table_quotient build rows", {
  conc_params <- pknca_find_units_param("conc")
  expect_identical(
    pknca_units_table_single("ng/mL", "conc"),
    data.frame(PPORRESU = "ng/mL", PPTESTCD = conc_params)
  )
  expected_conc_na <- data.frame(PPORRESU = NA_character_, PPTESTCD = conc_params)
  expect_identical(pknca_units_table_single(unit_type = "conc"), expected_conc_na)
  expect_identical(pknca_units_table_single(NULL, "conc"), expected_conc_na)
  expect_identical(pknca_units_table_single(NA, "conc"), expected_conc_na)
  expect_identical(
    pknca_units_table_single(NA_character_, "conc"),
    expected_conc_na
  )
  expect_error(
    pknca_units_table_single(character(0), "conc"),
    class = "pknca_error_units_zero_length"
  )
  expect_error(
    pknca_units_table_single(c("ng/mL", "mg/L"), "conc"),
    class = "pknca_error_units_multiple_provided"
  )
  expect_error(
    pknca_units_table_single("ng/mL", "not_a_unit_type"),
    class = "pknca_error_units_no_params_for_type"
  )

  rate_params <- pknca_find_units_param("amount_time")
  expect_identical(
    pknca_units_table_quotient("mg", "hr", "amount_time"),
    data.frame(PPORRESU = "mg/hr", PPTESTCD = rate_params)
  )
  dn_params <- pknca_find_units_param("conc_dosenorm")
  expect_identical(
    pknca_units_table_quotient("ng/mL", "mg/kg", "conc_dosenorm"),
    data.frame(PPORRESU = "(ng/mL)/(mg/kg)", PPTESTCD = dn_params)
  )
  expected_rate_na <- data.frame(PPORRESU = NA_character_, PPTESTCD = rate_params)
  expect_identical(
    pknca_units_table_quotient(denominator = "hr", unit_type = "amount_time"),
    expected_rate_na
  )
  expect_identical(
    pknca_units_table_quotient(numerator = "mg", unit_type = "amount_time"),
    expected_rate_na
  )
  expect_identical(
    pknca_units_table_quotient(NULL, "hr", "amount_time"),
    expected_rate_na
  )
  expect_identical(
    pknca_units_table_quotient("mg", NA, "amount_time"),
    expected_rate_na
  )
  expect_error(
    pknca_units_table_quotient(character(0), "hr", "amount_time"),
    class = "pknca_error_units_zero_length"
  )
  expect_error(
    pknca_units_table_quotient("mg", c("hr", "min"), "amount_time"),
    class = "pknca_error_units_multiple_provided"
  )
  expect_error(
    pknca_units_table_quotient("mg", "hr", "not_a_unit_type"),
    class = "pknca_error_units_no_params_for_type"
  )
})

test_that("pknca_units_table treats missing, NULL, and NA the same", {
  expect_equal(
    pknca_units_table(),
    pknca_units_table(concu = NULL, doseu = NULL, amountu = NULL, timeu = NULL)
  )
  expect_equal(
    pknca_units_table(),
    pknca_units_table(concu = NA, doseu = NULL, amountu = NULL, timeu = NULL)
  )
  expect_equal(
    pknca_units_table(),
    pknca_units_table(concu = NA, doseu = NA, amountu = NULL, timeu = NULL)
  )
  expect_equal(
    pknca_units_table(),
    pknca_units_table(concu = NA, doseu = NA, amountu = NA, timeu = NULL)
  )
  expect_equal(
    pknca_units_table(),
    pknca_units_table(concu = NA, doseu = NULL, amountu = NULL, timeu = NA)
  )
  expect_true(all(is.na(
    pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "umol", timeu = NULL) %>%
      dplyr::filter(PPTESTCD %in% c("start", "lambda.z", "auclast", "aumclast", "auclast.dn", "aumclast.dn", "cl.last", "clr.last")) %>%
      dplyr::pull("PPORRESU")
  )))
  expect_true(all(is.na(
    pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = NULL, timeu = "hr") %>%
      dplyr::filter(PPTESTCD %in% c("ae", "clr.last")) %>%
      dplyr::pull("PPORRESU")
  )))
  expect_true(all(is.na(
    pknca_units_table(concu = "ng/mL", doseu = NULL, amountu = "umol", timeu = "hr") %>%
      dplyr::filter(PPTESTCD %in% c("cmax.dn", "vss.last", "cl.last", "auclast.dn", "aumclast.dn")) %>%
      dplyr::pull("PPORRESU")
  )))
  expect_true(all(is.na(
    pknca_units_table(concu = NULL, doseu = "mg", amountu = "umol", timeu = "hr") %>%
      dplyr::filter(PPTESTCD %in% c("cmax", "cmax.dn", "vss.last", "auclast", "aumclast", "auclast.dn", "aumclast.dn", "cl.last", "clr.last")) %>%
      dplyr::pull("PPORRESU")
  )))
})

test_that("allow duplicate PPSTRESU units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conversion <-
    data.frame(
      PPORRESU = c("ng/mL", "(ng/mL)/(mg/kg)", "(mg/kg)/(hr*ng/mL)", "(mg/kg)/(ng/mL)", "fraction", "%"),
      PPSTRESU = c("mg/mL", "kg/mL", "mL/(h*kg)", "mL/kg", "%", "%")
    )
  # No error for consistent conversion of fraction and %
  expect_silent(
    prep <- pknca_units_table(concu = "ng/mL", doseu = "mg/kg", timeu = "hr", conversions = d_conversion)
  )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "f.obs"], 100)
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "deg.fluc"], 1)
})

test_that("Use preferred units (#197)", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  prep <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      concu_pref = "ug/mL"
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "cmax"], 0.001)
  prep <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      doseu_pref = "ug/kg"
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "cmax.dn"], 0.001)
  prep <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      timeu_pref = "day"
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "tmax"], 1/24)
  prep <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      amountu_pref = "kg", auto_convert = FALSE
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "clr.inf.obs"], 1e-6)

  # conversions can override the preferred units parameter
  prep <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      timeu_pref = "day",
      conversions = data.frame(PPORRESU = "hr^2*ng/mL", PPSTRESU = "min^2*ng/mL")
    )
  prep_no_conversions <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      timeu_pref = "day"
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "tmax"], 1/24)
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "aumcall"], 3600)
  expect_equal(prep_no_conversions$conversion_factor[prep_no_conversions$PPTESTCD == "aumcall"], 24^-2)

  expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", timeu = "hr", amountu = "mg",
      timeu_pref = "day",
      conversions = data.frame(PPORRESU = "A", PPSTRESU = "B")
    ),
    class = "pknca_error_units_pporresu_no_match",
    regexp = "Cannot find PPORRESU match between conversions and preferred unit conversions for: 'A'.  Check PPORRESU values in 'conversions' argument.",
    fixed = TRUE
  )

  # Not all arguments are required
  expect_silent(
    pknca_units_table(
      concu = "ng/mL",
      doseu = "mg",
      timeu = "hr",
      timeu_pref = "day"
    )
  )
})

test_that("mcg is accepted as an alias of ug", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_equal(pknca_units_conversion_factor("mcg/mL", "ng/mL"), 1000)
  expect_equal(pknca_units_conversion_factor("mcg", "ug"), 1)
  expect_equal(pknca_units_conversion_factor("min*mcg/mL", "hr*ng/mL"), 1000/60)

  prep <-
    pknca_units_table(
      concu = "mcg/mL", doseu = "mg", timeu = "min", amountu = "mcg",
      concu_pref = "ng/mL", timeu_pref = "hr"
    )
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "cmax"], 1000)
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "tmax"], 1/60)
  expect_equal(prep$conversion_factor[prep$PPTESTCD == "auclast"], 1000/60)

  # Installing the units again (a second load of the package) is not an error
  expect_no_error(pknca_install_units())
  expect_equal(pknca_units_conversion_factor("mcg", "ug"), 1)
  expect_equal(pknca_units_conversion_factor("fraction", "1"), 1)
  expect_equal(pknca_units_conversion_factor("unitless", "1"), 1)
  expect_equal(pknca_units_conversion_factor("unitless", "%"), 100)
  expect_equal(pknca_units_conversion_factor("%", "unitless"), 0.01)
})

test_that("pknca_units_table expected errors", {
  expect_error(
    pknca_units_table(conversions = "A")
  )
  expect_error(
    pknca_units_table(conversions = data.frame(A = 1)),
    # Generate the error to match (in case its text changes)
    regexp =
      attr(
        try(
          checkmate::assert_names("A", subset.of = c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor"), .var.name = "names(conversions)"),
          silent = TRUE
        ),
        "condition"
      )$message,
    fixed = TRUE
  )
  expect_error(
    pknca_units_table(
      concu = "ng/mL",
      conversions = data.frame(
        PPORRESU = c("ng/mL", "ng/mL"),
        PPSTRESU = c("ug/mL", "mg/mL")
      )
    ),
    class = "pknca_error_units_pporresu_duplicated",
    regexp = "conversions\\$PPORRESU must not have duplicated values"
  )
})

test_that("pknca_unit_conversion", {
  results <- data.frame(PPORRES = 1, PPTESTCD = "cmax")

  # No change when no unit conversion occurs
  expect_equal(pknca_unit_conversion(results, units = NULL), results)

  # Adding units with no conversion
  d_u <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")
  results_u <- data.frame(PPORRES = 1, PPTESTCD = "cmax", PPORRESU = "ng/mL")
  expect_equal(pknca_unit_conversion(results, units = d_u), results_u)

  # Adding units with conversion
  d_u_conv <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL", conversion_factor = 0.001, PPSTRESU = "ug/mL")
  results_u_conv <- data.frame(PPORRES = 1, PPTESTCD = "cmax", PPORRESU = "ng/mL", PPSTRESU = "ug/mL", PPSTRES = 0.001)
  expect_equal(pknca_unit_conversion(results, units = d_u_conv), results_u_conv)

  # Adding units with some units missing gives an error
  d_u_missing <- data.frame(PPTESTCD = "cmax", PPORRESU = NA_character_)
  expect_error(
    pknca_unit_conversion(results, units = d_u_missing),
    regexp = "Units are provided for some but not all parameters; missing for: cmax\nThis error can be converted to a warning using `PKNCA.options(allow_partial_missing_units = TRUE)`",
    fixed = TRUE
  )

  # Adding units with some units missing gives an error; that error can be converted to a warning
  results_u_missing <- data.frame(PPORRES = 1, PPTESTCD = "cmax", PPORRESU = NA_character_)
  expect_warning(
    res_u_missing <- pknca_unit_conversion(
      results,
      units = d_u_missing,
      allow_partial_missing_units = TRUE
    ),
    class = "pknca_warning_units_partial_missing",
    regexp = "Units are provided for some but not all parameters; missing for: cmax",
    fixed = TRUE
  )
  expect_equal(res_u_missing, results_u_missing)

  # Fully-integrated test
  d_conc <- as.data.frame(Theoph[Theoph$Subject %in% Theoph$Subject[1], ])
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_conc[d_conc$Time == 0, ], Dose~Time|Subject)
  # Do not give dose units
  d_units <- pknca_units_table(concu = "mg/L", timeu = "hr")
  d_interval <- data.frame(start = 0, end = Inf, cmax = TRUE, cl.inf.obs = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval, units = d_units)
  expect_error(
    pk.nca(o_data),
    regexp = "Units are provided for some but not all parameters; missing for: cl.inf.obs\nThis error can be converted to a warning using `PKNCA.options(allow_partial_missing_units = TRUE)`",
    fixed = TRUE
  )
  o_data_warn <- PKNCAdata(o_conc, o_dose, intervals = d_interval, units = d_units, options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    pk.nca(o_data_warn),
    regexp = "Units are provided for some but not all parameters; missing for: cl.inf.obs",
    fixed = TRUE
  )
  expect_error(
    pknca_units_table(
      concu = "ng/mL",
      conversions = data.frame(
        PPORRESU = c("ng/mL", "ng/mL"),
        PPSTRESU = c("ug/mL", "mg/mL")
      )
    ),
    class = "pknca_error_units_pporresu_duplicated",
    regexp = "conversions\\$PPORRESU must not have duplicated values"
  )
})

test_that("pknca_unit_conversion replaces the units of an earlier conversion of a data.frame", {
  results <- data.frame(PPORRES = 2, PPTESTCD = "cmax")
  d_u_ug <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL", conversion_factor = 0.001, PPSTRESU = "ug/mL")
  d_u_pg <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL", conversion_factor = 1000, PPSTRESU = "pg/mL")
  results_ug <- pknca_unit_conversion(results, units = d_u_ug)
  # The second conversion is from PPORRES, not from the PPSTRES of the first
  expect_equal(
    pknca_unit_conversion(results_ug, units = d_u_pg),
    data.frame(PPORRES = 2, PPTESTCD = "cmax", PPORRESU = "ng/mL", PPSTRESU = "pg/mL", PPSTRES = 2000)
  )
  # A table without conversions removes the converted results
  expect_equal(
    pknca_unit_conversion(results_ug, units = data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")),
    data.frame(PPORRES = 2, PPTESTCD = "cmax", PPORRESU = "ng/mL")
  )
  # No units table leaves the results as they are
  expect_identical(pknca_unit_conversion(results_ug, units = NULL), results_ug)
})

test_that("pknca_unit_conversion reruns on a PKNCAresults object", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- as.data.frame(Theoph[Theoph$Subject %in% Theoph$Subject[1], ])
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject, concu = "mg/L", timeu = "hr")
  o_dose <- PKNCAdose(d_conc[d_conc$Time == 0, ], Dose~Time|Subject, doseu = "mg/kg")
  d_interval <- data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE, auclast = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval)
  o_nca <- pk.nca(o_data)
  expect_s3_class(attr(o_nca, "provenance", exact = TRUE), "provenance")

  # Rerunning with the object's own units table leaves the object unchanged
  o_nca_same <- pknca_unit_conversion(o_nca)
  expect_identical(
    attr(o_nca_same, "provenance", exact = TRUE),
    attr(o_nca, "provenance", exact = TRUE)
  )
  expect_identical(o_nca_same$result, o_nca$result)
  expect_identical(o_nca_same$data, o_nca$data)

  # Converting to other units
  units_ng <-
    pknca_units_table(
      o_data,
      conversions = data.frame(PPORRESU = c("mg/L", "hr*mg/L"), PPSTRESU = c("ng/mL", "hr*ng/mL"))
    )
  o_nca_ng <- pknca_unit_conversion(o_nca, units = units_ng)
  expect_s3_class(o_nca_ng, "PKNCAresults")
  expect_identical(
    attr(o_nca_ng, "provenance", exact = TRUE),
    attr(o_nca, "provenance", exact = TRUE)
  )
  expect_identical(o_nca_ng$data$units, units_ng)
  expect_identical(names(o_nca_ng$result), names(o_nca$result))
  d_ng <- o_nca_ng$result
  d_ng <- d_ng[match(c("cmax", "tmax", "auclast"), d_ng$PPTESTCD), ]
  expect_equal(o_nca_ng$result$PPORRES, o_nca$result$PPORRES)
  expect_equal(d_ng$PPORRESU, c("mg/L", "hr", "hr*mg/L"))
  expect_equal(d_ng$PPSTRESU, c("ng/mL", "hr", "hr*ng/mL"))
  expect_equal(d_ng$PPSTRES, d_ng$PPORRES * c(1000, 1, 1000))
  # The same as calculating with the new units table from the start
  o_nca_ng_direct <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = d_interval, units = units_ng))
  expect_identical(o_nca_ng$result, o_nca_ng_direct$result)

  # Converting back gives the original results
  o_nca_back <- pknca_unit_conversion(o_nca_ng, units = o_data$units)
  expect_identical(o_nca_back$result, o_nca$result)
  expect_identical(o_nca_back$data, o_nca$data)

  # No units table leaves the object as it is
  expect_identical(pknca_unit_conversion(o_nca, units = NULL), o_nca)

  # Normalized parameters on PKNCAresults convert alongside other parameters
  o_nca_norm <- normalize_by_col(
    o_nca,
    col = "Wt",
    unit = "kg",
    parameters = "cmax",
    suffix = ".wt"
  )
  o_nca_norm_ng <- pknca_unit_conversion(o_nca_norm, units = units_ng)
  d_norm_ng <- o_nca_norm_ng$result
  d_norm_ng <- d_norm_ng[
    match(c("cmax", "tmax", "auclast", "cmax.wt"), d_norm_ng$PPTESTCD),
  ]
  expect_equal(
    d_norm_ng$PPORRESU,
    c("mg/L", "hr", "hr*mg/L", "(mg/L)/kg")
  )
  expect_equal(
    d_norm_ng$PPSTRESU,
    c("ng/mL", "hr", "hr*ng/mL", "(ng/mL)/kg")
  )
  expect_equal(
    d_norm_ng$PPSTRES,
    d_norm_ng$PPORRES * c(1000, 1, 1000, 1000),
    tolerance = 1e-12
  )
})

test_that("pknca_unit_conversion on a PKNCAresults object uses its allow_partial_missing_units option", {
  d_conc <- as.data.frame(Theoph[Theoph$Subject %in% Theoph$Subject[1], ])
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_conc[d_conc$Time == 0, ], Dose~Time|Subject)
  d_interval <- data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE)
  units_cmax_only <- data.frame(PPTESTCD = "cmax", PPORRESU = "mg/L")

  o_nca <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = d_interval))
  expect_error(
    pknca_unit_conversion(o_nca, units = units_cmax_only),
    class = "pknca_error_units_partial_missing"
  )
  expect_warning(
    o_nca_tmax_missing <-
      pknca_unit_conversion(o_nca, units = units_cmax_only, allow_partial_missing_units = TRUE),
    class = "pknca_warning_units_partial_missing"
  )
  expect_equal(
    o_nca_tmax_missing$result$PPORRESU[match(c("cmax", "tmax"), o_nca_tmax_missing$result$PPTESTCD)],
    c("mg/L", NA)
  )

  o_nca_allow <-
    pk.nca(PKNCAdata(
      o_conc, o_dose, intervals = d_interval,
      options = list(allow_partial_missing_units = TRUE)
    ))
  expect_warning(
    pknca_unit_conversion(o_nca_allow, units = units_cmax_only),
    class = "pknca_warning_units_partial_missing"
  )
})

# Tests for pknca_units_table for PKNCAdata
test_that("pknca_units_table for PKNCAdata", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Subset the data to only include USUBJID 8 (2 analytes, A & B)
  d_conc <- data.frame(
    subject = 1,
    time = rep(1:10, times = 4),
    conc = rep(c(0:5, 4:1), times = 4),
    analyte = rep(c("A", "B"), each = 20),
    specimen = rep(c("blood", "urine"), each = 10, times = 4),
    dose = 100,
    treatment = rep(c("drug1", "drug2"), each = 10 * 4)
  )
  d_dose <- unique(d_conc[d_conc$time %in% c(0, 5), c("dose", "time", "subject", "treatment")])

  # Creates a stratified units table when PKNCAconc has a unit-stratifying group column
  for (strat_var in c("specimen", "analyte")) {
    d_conc$concu_col <- ifelse(d_conc[[strat_var]] == d_conc[[strat_var]][1], "ng/mL", "ug/mL")

    o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + specimen + subject / analyte, concu = "concu_col")
    o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject)
    o_data <- PKNCAdata(o_conc, o_dose)
    units_table <- expect_no_error(pknca_units_table(o_data))

    expect_equal(
      units_table[units_table$PPTESTCD == "cmax", c(strat_var, "PPORRESU")],
      data.frame(
        specimen = c(unique(d_conc[[strat_var]])[1], unique(d_conc[[strat_var]])[2]),
        PPORRESU = c("ng/mL", "ug/mL")
      ), ignore_attr = TRUE
    )
  }

  # Creates a stratified units table when PKNCAconc has two unit-stratifying group columns
  d_conc$concu_col <- ifelse(d_conc$analyte == "A", "ng/mL", "ug/mL")
  d_conc$concu_col <- ifelse(d_conc$specimen == "blood", d_conc$concu_col, "pg/mL")
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + specimen + subject / analyte, concu = "concu_col")
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  units_table <- expect_no_error(pknca_units_table(o_data))

  # A primary parameter is described by one row per stratum without `_ref`
  # columns; secondary pairs are composed on demand when results are assigned
  expect_equal(
    units_table[units_table$PPTESTCD == "cmax",],
    data.frame(
      specimen = c("blood", "urine", "blood", "urine"),
      analyte = rep(c("A", "B"), each = 2),
      PPORRESU = c("ng/mL", "pg/mL", "ug/mL", "pg/mL"),
      PPTESTCD = "cmax"
    ), ignore_attr = TRUE
  )

  # Creates a stratified units table when PKNCAdose has a unit-stratifying group column
  d_dose$doseu_col <- ifelse(d_dose$treatment == d_dose$treatment[1], "mg", "ug")
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + specimen + subject / analyte)
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject, doseu = "doseu_col")
  o_data <- PKNCAdata(o_conc, o_dose)
  units_table <- expect_no_error(pknca_units_table(o_data))

  expect_equal(
      units_table[units_table$PPTESTCD == "totdose",],
      data.frame(
        treatment = c("drug1", "drug2"),
        PPORRESU = c("mg", "ug"),
        PPTESTCD = "totdose"
      ), ignore_attr = TRUE
    )

  # Creates an uniform units table when units are not defined as columns
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | treatment + specimen + subject / analyte,
    concu = "ng/mL", timeu = "h"
  )
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | treatment + subject,
    doseu = "mg"
  )
  o_data <- PKNCAdata(o_conc, o_dose)
  units_table <- expect_no_error(pknca_units_table(o_data, auto_convert = FALSE))
  expect_equal(
    units_table[units_table$PPTESTCD == "cmax.dn",],
    data.frame(
      PPORRESU = c("(ng/mL)/mg"),
      PPTESTCD = c("cmax.dn")
    ), ignore_attr = TRUE
  )

  # Returns NULL when no units are defined anywhere
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + specimen + subject / analyte)
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  units_table <- expect_no_error(pknca_units_table(o_data))

  expect_true(is.null(units_table))

  # Errors when units are not uniform within a concentration group
  d_conc$concu_col <- "ng/mL"
  d_conc$concu_col[1] <- "pg/L"  # Introduce inconsistency
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + specimen + subject / analyte, concu = "concu_col")
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject)
  expect_error(
    PKNCAdata(o_conc, o_dose),
    regexp = "Units should be uniform at least across concentration groups.*"
  )

  # The conversions argument is passed through to the per-group unit tables
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | treatment + specimen + subject / analyte,
    concu = "ng/mL", timeu = "h"
  )
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | treatment + subject,
    doseu = "mg"
  )
  o_data <- PKNCAdata(o_conc, o_dose)
  my_conversions <- data.frame(
    PPORRESU = "(ng/mL)/mg",
    PPSTRESU = "nmol/L/mg",
    conversion_factor = 1 / 138.121  # hypothetical molecular weight
  )
  units_table_converted <- expect_no_error(
    pknca_units_table(o_data, conversions = my_conversions)
  )
  # PPSTRESU and conversion_factor columns appear when conversions are supplied
  expect_true(all(c("PPSTRESU", "conversion_factor") %in% names(units_table_converted)))
  # The specified conversion is applied to the matching PPORRESU row
  expect_equal(
    units_table_converted$PPSTRESU[units_table_converted$PPTESTCD == "cmax.dn"],
    "nmol/L/mg"
  )
  expect_equal(
    units_table_converted$conversion_factor[units_table_converted$PPTESTCD == "cmax.dn"],
    1 / 138.121
  )

  # When no dose is provided, dose-related parameters are excluded from the unit
  # table (they do not appear with NA units)
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | treatment + specimen + subject / analyte,
    concu = "ng/mL", timeu = "h"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE, totdose = FALSE)
  )
  units_table <- expect_no_error(pknca_units_table(o_data))
  # Non-dose-related parameters have units
  expect_true("cmax" %in% units_table$PPTESTCD)
  expect_false(anyNA(units_table$PPORRESU[units_table$PPTESTCD == "cmax"]))
  # Dose-related parameters are absent entirely
  expect_false("totdose" %in% units_table$PPTESTCD)
  expect_false("cmax.dn" %in% units_table$PPTESTCD)
})

test_that("select_minimal_grouping_cols returns df unchanged when strata_cols is empty", {
  df <- data.frame(a = 1:3, b = letters[1:3])
  expect_identical(select_minimal_grouping_cols(df, character(0)), df)
  expect_identical(select_minimal_grouping_cols(df, c()), df)
})

test_that("select_minimal_grouping_cols", {
  # Make a dataset where a variable `d` depends on `a` & `b`
  data <- data.frame(
    a = rep(letters[c(1, 2, 3)], each = 4),
    b = rep(letters[c(1, 2)], each = 3),
    c = letters[1]
  )
  data$d <- paste0(data$a, data$b)

  # Returns the minimal grouping_columns (a, b) for one target columns
  result <- select_minimal_grouping_cols(data, "d")
  expect_equal(result, data[c("a", "b", "d")])

  # Returns the original data if all grouping columns are needed
  result <- select_minimal_grouping_cols(data, c("c", "d"))
  expect_equal(result, data)

  # Returns just the strata columns if no stratification groups are found
  data[, "a"] <- 10
  result <- select_minimal_grouping_cols(data, "d")
  expect_equal(result, data["d"])
})

test_that("select_minimal_grouping_cols distinguishes colliding underscore tuples and degenerate inputs", {
  # Colliding unit tuples in strata_cols stay distinct groups
  df_strata <- data.frame(
    group = c("G1", "G2"),
    concu = c("a", "a_b"),
    amountu = c("b_c", "c")
  )
  expect_equal(
    select_minimal_grouping_cols(df_strata, c("concu", "amountu")),
    df_strata
  )

  # Colliding group tuples in candidate grouping columns stay distinct
  df_comb <- data.frame(
    g1 = c("a", "a", "a_b", "a_b"),
    g2 = c("b_c", "x", "c", "x"),
    concu = c("ng/mL", "mg/L", "ug/mL", "pg/mL")
  )
  expect_equal(
    select_minimal_grouping_cols(df_comb, "concu"),
    df_comb
  )

  # Missing values do not collide with literal "NA"
  df_na_literal <- data.frame(
    group = c("G1", "G2"),
    concu = c(NA_character_, "NA")
  )
  expect_equal(
    select_minimal_grouping_cols(df_na_literal, "concu"),
    df_na_literal
  )

  # Degenerate inputs: empty, single-row, and all-NA strata
  df_empty <- df_strata[0, , drop = FALSE]
  expect_equal(
    select_minimal_grouping_cols(df_empty, c("concu", "amountu")),
    df_empty[c("concu", "amountu")]
  )
  df_single <- df_strata[1, , drop = FALSE]
  expect_equal(
    select_minimal_grouping_cols(df_single, c("concu", "amountu")),
    df_single[c("concu", "amountu")]
  )
  df_all_na <- data.frame(
    group = c("G1", "G2"),
    concu = c(NA_character_, NA_character_)
  )
  expect_equal(
    select_minimal_grouping_cols(df_all_na, "concu"),
    df_all_na["concu"]
  )

  # End-to-end units table and pk.nca() with colliding unit tuples
  d_conc <- data.frame(
    group = rep(c("G1", "G2"), each = 3),
    subject = rep(1:2, each = 3),
    time = rep(c(0, 1, 2), 2),
    conc = c(0, 2, 1, 0, 4, 2),
    concu = rep(c("a", "a_b"), each = 3),
    amountu = rep(c("b_c", "c"), each = 3)
  )
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | group + subject,
    concu = "concu", amountu = "amountu", timeu = "hr"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE, auclast = TRUE)
  )
  u_tbl <- pknca_units_table(o_data)
  expect_true("group" %in% names(u_tbl))
  expect_false("group_ref" %in% names(u_tbl))
  u_cmax <- u_tbl[u_tbl$PPTESTCD == "cmax", ]
  expect_equal(nrow(u_cmax), 2L)
  expect_equal(u_cmax$PPORRESU[u_cmax$group == "G1"], "a")
  expect_equal(u_cmax$PPORRESU[u_cmax$group == "G2"], "a_b")
  u_ae <- u_tbl[u_tbl$PPTESTCD == "ae", ]
  expect_equal(u_ae$PPORRESU[u_ae$group == "G1"], "b_c")
  expect_equal(u_ae$PPORRESU[u_ae$group == "G2"], "c")

  res_df <- as.data.frame(pk.nca(o_data))
  expect_equal(nrow(res_df), 4L)
  expect_equal(
    res_df$PPORRESU[res_df$group == "G1" & res_df$PPTESTCD == "cmax"],
    "a"
  )
  expect_equal(
    res_df$PPORRESU[res_df$group == "G2" & res_df$PPTESTCD == "cmax"],
    "a_b"
  )
  expect_equal(
    res_df$PPORRESU[res_df$group == "G1" & res_df$PPTESTCD == "auclast"],
    "hr*a"
  )
  expect_equal(
    res_df$PPORRESU[res_df$group == "G2" & res_df$PPTESTCD == "auclast"],
    "hr*a_b"
  )
})

test_that("A preferred unit equal to the original unit needs no conversion (and no units package)", {
  # Only preferred units that differ from the original ones become conversions,
  # so when none differ there is no conversion at all.
  units_same <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr", timeu_pref = "hr")
  units_none <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  expect_equal(units_same, units_none)
})

test_that("pknca_units_table for PKNCAdata joins ordered factor groups whose levels differ", {
  d_conc <-
    data.frame(
      subject = ordered(rep(c("a", "b"), each = 3), levels = c("b", "a")),
      time = rep(0:2, 2),
      conc = c(0, 2, 1, 0, 3, 1)
    )
  d_dose <-
    data.frame(
      subject = ordered(c("a", "b"), levels = c("c", "b", "a")),
      time = 0, dose = 10, doseu = c("mg", "ug")
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, concu = "ng/mL", timeu = "hr", amountu = "mg"),
      PKNCAdose(d_dose, dose~time|subject, doseu = "doseu"),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE, cmax.dn = TRUE)
    )
  units_table <- o_data$units
  expect_equal(
    units_table$PPORRESU[units_table$PPTESTCD == "cmax.dn"],
    c("(ng/mL)/mg", "(ng/mL)/ug")
  )
  expect_equal(
    units_table$subject[units_table$PPTESTCD == "cmax.dn"],
    c("a", "b")
  )
})

test_that("unit conversion joins results to the units table by group value, keeping the group column types", {
  # Subject 2 has no dose, so the units differ by subject and the units table
  # keeps the subject column (as character, while the data have integers)
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 3), time = rep(0:2, 2),
      conc = c(0, 2, 1, 0, 3, 1)
    )
  o_data <-
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, concu = "ng/mL", timeu = "hr", amountu = "mg"),
      PKNCAdose(data.frame(subject = 1L, time = 0, dose = 10), dose~time|subject, doseu = "mg"),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    ))
  expect_type(o_data$units$subject, "character")
  expect_equal(
    o_data$units$PPORRESU[o_data$units$PPTESTCD == "cmax.dn"],
    c("(ng/mL)/mg", NA)
  )
  df_nca <- as.data.frame(pk.nca(o_data))
  expect_identical(df_nca$subject, 1:2)
  expect_equal(df_nca$PPORRES, c(2, 3))
  expect_equal(df_nca$PPORRESU, c("ng/mL", "ng/mL"))

  # A factor group column stays a factor with its levels
  d_conc_fct <- d_conc
  d_conc_fct$subject <- factor(d_conc_fct$subject, levels = 2:1)
  d_conc_fct$concu <- rep(c("ng/mL", "ug/mL"), each = 3)
  o_data_fct <-
    PKNCAdata(
      PKNCAconc(d_conc_fct, conc~time|subject, concu = "concu", timeu = "hr"),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    )
  df_nca_fct <- as.data.frame(pk.nca(o_data_fct))
  # Results are in the order of the factor levels
  expect_identical(df_nca_fct$subject, factor(c(2, 1), levels = 2:1))
  expect_equal(df_nca_fct$PPORRES, c(3, 2))
  expect_equal(df_nca_fct$PPORRESU, c("ug/mL", "ng/mL"))
})

test_that("unit conversion matches integer reference group columns of secondary parameters", {
  d_conc <-
    data.frame(
      subject = 1L, spec = rep(1:2, times = c(3, 2)),
      time = c(0, 12, 24, 0, 12), conc = c(10, 6, 2, 2, 1), vol = c(NA, NA, NA, 100, 150),
      cu = rep(c("mg/L", "mg/mL"), times = c(3, 2))
    )
  o_conc <- PKNCAconc(d_conc, conc~time|spec + subject, volume = "vol", concu = "cu", timeu = "hr", amountu = "mg")
  o_dose <- PKNCAdose(data.frame(subject = 1L, time = 0, dose = 50), dose~time|subject, doseu = "mg")
  intervals <-
    data.frame(
      spec = 1:2, start = 0, end = 24, interval_id = c("p", NA),
      auclast = c(TRUE, FALSE), clr.last = c(FALSE, TRUE), clr.last_ref = c(NA, "p")
    )
  df_nca <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))
  expect_equal(df_nca$PPTESTCD, c("auclast", "ae", "clr.last"))
  expect_identical(df_nca$spec_ref, c(NA, NA, 1L))
  expect_equal(df_nca$PPORRESU, c("hr*mg/L", "mg", "mg/(hr*mg/L)"))
})

test_that("Preferred units with unit columns convert the groups that need it and keep the others", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <-
    data.frame(
      analyte = rep(c("parent", "metabolite"), each = 3), subject = 1,
      time = rep(c(0, 12, 24), 2), conc = c(4, 10, 2, 8000, 20000, 4000),
      cu = rep(c("mg/L", "ng/mL"), each = 3), tu = "hr"
    )
  o_conc <- PKNCAconc(d_conc, conc~time|analyte + subject, concu = "cu", timeu = "tu", concu_pref = "mg/L")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 24, cmax = TRUE))
  units_cmax <- o_data$units[o_data$units$PPTESTCD == "cmax", ]
  expect_equal(units_cmax$analyte, c("parent", "metabolite"))
  expect_equal(units_cmax$PPORRESU, c("mg/L", "ng/mL"))
  # The parent is already in the preferred units
  expect_equal(units_cmax$PPSTRESU, c("mg/L", "mg/L"))
  expect_equal(units_cmax$conversion_factor, c(1, 0.001))
  df_nca <- as.data.frame(pk.nca(o_data))
  expect_equal(df_nca$analyte, c("metabolite", "parent"))
  expect_equal(df_nca$PPORRES, c(20000, 10))
  expect_equal(df_nca$PPSTRES, c(20, 10))
  expect_equal(df_nca$PPSTRESU, c("mg/L", "mg/L"))

  # The same with a dose unit column and preferred dose units
  d_conc_dose <- data.frame(treatment = rep(c("A", "B"), each = 3), time = rep(c(0, 12, 24), 2), conc = c(4, 10, 2, 4, 10, 2))
  d_dose <- data.frame(treatment = c("A", "B"), time = 0, dose = c(1, 1000), du = c("mg", "ug"))
  o_data_dose <-
    PKNCAdata(
      PKNCAconc(d_conc_dose, conc~time|treatment, concu = "mg/L", timeu = "hr"),
      PKNCAdose(d_dose, dose~time|treatment, doseu = "du", doseu_pref = "mg"),
      intervals = data.frame(start = 0, end = 24, cmax.dn = TRUE)
    )
  units_cmax_dn <- o_data_dose$units[o_data_dose$units$PPTESTCD == "cmax.dn", ]
  expect_equal(units_cmax_dn$PPORRESU, c("(mg/L)/mg", "(mg/L)/ug"))
  expect_equal(units_cmax_dn$PPSTRESU, c("(mg/L)/mg", "(mg/L)/mg"))
  expect_equal(units_cmax_dn$conversion_factor, c(1, 1000))
  df_nca_dose <- as.data.frame(pk.nca(o_data_dose))
  expect_equal(df_nca_dose$PPSTRES[df_nca_dose$PPTESTCD == "cmax.dn"], c(10, 10))
})

# Metabolite ratios:  masses, amounts of substance, and each side's conversion

test_that("pknca_units_amount_basis() reads the kind of amount from the unit's numerator", {
  known <-
    rbind(
      # What a mass or an amount of substance measures
      data.frame(unit = "ng/mL", basis = "g"),
      data.frame(unit = "ng/ml", basis = "g"),
      data.frame(unit = "hr*ng/mL", basis = "g"),
      data.frame(unit = "(hr^2)*ug/L", basis = "g"),
      data.frame(unit = "ug/g", basis = "g"),
      data.frame(unit = "mg/kg", basis = "g"),
      data.frame(unit = "mg", basis = "g"),
      data.frame(unit = "mcg/mL", basis = "g"),
      data.frame(unit = "\u00b5g/mL", basis = "g"),
      data.frame(unit = "\u03bcmol/L", basis = "mol"),
      data.frame(unit = "nmol/L", basis = "mol"),
      data.frame(unit = "hr*mmol/L", basis = "mol"),
      data.frame(unit = "mmol/g", basis = "mol"),
      data.frame(unit = "nM", basis = "mol"),
      data.frame(unit = "M", basis = "mol"),
      # A mass in the numerator is a mass, whatever it is per
      data.frame(unit = "kg/L", basis = "g"),
      data.frame(unit = "ng/min", basis = "g"),
      data.frame(unit = "ng/nmol", basis = "g"),
      # Activities, counts, equivalents, volumes, and units PKNCA does not know
      data.frame(unit = "IU/g", basis = NA_character_),
      data.frame(unit = "U/g", basis = NA_character_),
      data.frame(unit = "Bq/g", basis = NA_character_),
      data.frame(unit = "cpm/g", basis = NA_character_),
      data.frame(unit = "copies/g", basis = NA_character_),
      data.frame(unit = "mEq/g", basis = NA_character_),
      data.frame(unit = "mL/g", basis = NA_character_),
      data.frame(unit = "IU/mL", basis = NA_character_),
      data.frame(unit = "ng eq/mL", basis = NA_character_),
      data.frame(unit = "NG/ML", basis = NA_character_),
      data.frame(unit = "fraction", basis = NA_character_),
      data.frame(unit = NA_character_, basis = NA_character_)
    )
  for (i in seq_len(nrow(known))) {
    expect_equal(pknca_units_amount_basis(known$unit[i]), known$basis[i], info = known$unit[i])
  }
  expect_identical(
    pknca_units_split("(hr^2)*ug/L"),
    list(numerator = c("hr^2", "ug"), denominator = "L")
  )
  expect_identical(
    pknca_units_split("ng"),
    list(numerator = "ng", denominator = character(0))
  )
  # Whitespace, ".", and negative exponents are read like "/"
  for (unit in c("ng/mL", "ng mL-1", "ng.mL-1", "ng mL^-1", "(ng/mL)")) {
    expect_identical(
      pknca_units_split(unit),
      list(numerator = "ng", denominator = "mL"),
      info = unit
    )
  }
  expect_identical(
    pknca_units_split("mg/kg/day"),
    list(numerator = "mg", denominator = c("kg", "day"))
  )
  expect_identical(
    pknca_units_split("mg kg-1 day-1"),
    list(numerator = "mg", denominator = c("kg", "day"))
  )
  expect_equal(pknca_units_amount_basis("ng mL-1"), "g")
  expect_equal(pknca_units_amount_basis("nmol L-1"), "mol")
  expect_equal(pknca_units_amount_basis("ng.mL-1"), "g")
  expect_equal(pknca_units_amount_basis("ng eq mL-1"), NA_character_)
  # Every base-R difftime unit spelling (and extended time symbols) is stripped
  # as a time symbol when identifying mass or molar basis
  for (tu in c(names(pknca_difftime_unit_map), "second", "seconds", "d", "yr", "year", "years")) {
    expect_identical(
      pknca_units_amount_basis(paste0(tu, "*ng/mL")),
      "g",
      info = tu
    )
    expect_identical(
      pknca_units_amount_basis(paste0(tu, "^2*nmol/L")),
      "mol",
      info = tu
    )
    expect_identical(pknca_units_amount_basis(tu), NA_character_, info = tu)
  }
  expect_equal(pknca_units_amount_ratio("ng mL-1", "ug/L"), "g/g")
  expect_equal(pknca_units_amount_ratio("nmol L-1", "nM"), "mol/mol")
  expect_equal(pknca_units_amount_ratio("ng/mL", "ug/L"), "g/g")
  expect_equal(pknca_units_amount_ratio("nmol/L", "nM"), "mol/mol")
  expect_equal(pknca_units_amount_ratio("ng/mL", "nmol/L"), NA_character_)
  expect_equal(pknca_units_amount_ratio("IU/mL", "IU/mL"), NA_character_)
  expect_true(pknca_units_amount_mixed("ng/mL", "nmol/L"))
  # A unit that is neither is never mixed
  expect_false(pknca_units_amount_mixed("cpm/g", "nmol/L"))
})

test_that("every metabolite ratio is a ratio of masses or of amounts of substance", {
  mr_params <- grep("^mr[.]", names(get.interval.cols()), value = TRUE)
  mr_params <- mr_params[is_metabolite_ratio(mr_params)]
  expect_equal(length(mr_params), 38)
  mass <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  molar <- pknca_units_table(concu = "nmol/L", doseu = "mg", amountu = "mmol", timeu = "hr")
  for (param in mr_params) {
    expect_equal(mass$PPORRESU[mass$PPTESTCD == param], "g/g", info = param)
    expect_equal(molar$PPORRESU[molar$PPTESTCD == param], "mol/mol", info = param)
  }
  # Every other parameter keeps its units
  other <- !(mass$PPTESTCD %in% mr_params)
  before <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  expect_equal(mass$PPORRESU[other], before$PPORRESU[other])
  expect_equal(mass$PPORRESU[mass$PPTESTCD == "ratio.cmax"], "unitless")
  # Units that are neither keep the ratio unitless
  activity <- pknca_units_table(concu = "IU/mL", timeu = "hr")
  expect_equal(activity$PPORRESU[activity$PPTESTCD == "mr.cmax"], "unitless")
})

test_that("a metabolite ratio's standardized units follow its base's", {
  pref <- pknca_units_table(concu = "nmol/L", timeu = "hr", concu_pref = "umol/L")
  mask <- pref$PPTESTCD == "mr.cmax"
  expect_equal(pref$PPORRESU[mask], "mol/mol")
  expect_equal(pref$PPSTRESU[mask], "mol/mol")
  expect_equal(pref$conversion_factor[mask], 1)
  # A conversion of "fraction" leaves mr.* in g/g
  frac_percent <-
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(PPORRESU = "fraction", PPSTRESU = "%")
    )
  mask_frac <- frac_percent$PPTESTCD == "mr.cmax"
  expect_equal(frac_percent$PPORRESU[mask_frac], "g/g")
  expect_equal(frac_percent$PPSTRESU[mask_frac], "g/g")
  expect_equal(frac_percent$conversion_factor[mask_frac], 1)
  # An explicit conversion of "unitless" itself is kept
  percent <-
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(
        PPORRESU = "unitless",
        PPSTRESU = "%",
        conversion_factor = 100
      )
    )
  mask <- percent$PPTESTCD == "mr.cmax"
  expect_equal(percent$PPORRESU[mask], "g/g")
  expect_equal(percent$PPSTRESU[mask], "%")
  expect_equal(percent$conversion_factor[mask], 100)
})

# Parent MW 325.8 g/mol and metabolite MW 341.8 g/mol, in ng/mL:  1 ng/mL is
# 1000/MW nmol/L
units_mr_molar <- function(analyte, mw) {
  cbind(
    analyte = analyte,
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions =
        data.frame(
          PPORRESU = c("ng/mL", "hr*ng/mL"),
          PPSTRESU = c("nmol/L", "hr*nmol/L"),
          conversion_factor = 1000 / mw
        )
    )
  )
}

d_conc_mr_units <-
  rbind(
    data.frame(subject = 1, analyte = "parent", time = c(0, 1, 2, 4, 8), conc = c(0, 100, 80, 40, 10)),
    data.frame(subject = 1, analyte = "M1", time = c(0, 1, 2, 4, 8), conc = c(0, 30, 40, 20, 5))
  )
# The secondary parameters are requested for the metabolite only
intervals_mr_units <-
  rbind(
    data.frame(analyte = "parent", start = 0, end = 8, cmax = TRUE, auclast = TRUE, mr.auclast = FALSE, ratio.cmax = FALSE),
    data.frame(analyte = "M1", start = 0, end = 8, cmax = TRUE, auclast = TRUE, mr.auclast = TRUE, ratio.cmax = TRUE)
  )

# The result of `param` for `analyte`
mr_units_row <- function(d_res, analyte, param) {
  d_res[d_res$analyte == analyte & d_res$PPTESTCD == param, ]
}

test_that("a molar metabolite ratio comes from a units table per analyte (MW 325.8 and 341.8)", {
  units_molar <- rbind(units_mr_molar("parent", 325.8), units_mr_molar("M1", 341.8))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc_mr_units, conc ~ time | subject / analyte),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent"),
      units = units_molar
    )
  # The table given is stored as it was given
  expect_identical(o_data$units, units_molar)
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  mass_ratio <- mr_units_row(d_res, "M1", "auclast")$PPORRES / mr_units_row(d_res, "parent", "auclast")$PPORRES
  d_mr <- mr_units_row(d_res, "M1", "mr.auclast")
  expect_equal(d_mr$PPORRES, mass_ratio)
  expect_equal(d_mr$PPORRESU, "g/g")
  expect_equal(d_mr$PPSTRES, mass_ratio * 325.8 / 341.8, tolerance = 1e-12)
  expect_equal(d_mr$PPSTRESU, "mol/mol")
  # The molar ratio is the ratio of the two molar AUCs
  expect_equal(
    d_mr$PPSTRES,
    mr_units_row(d_res, "M1", "auclast")$PPSTRES / mr_units_row(d_res, "parent", "auclast")$PPSTRES,
    tolerance = 1e-12
  )
  # A ratio is standardized from each side's conversion as well, and stays
  # unitless
  d_ratio <- mr_units_row(d_res, "M1", "ratio.cmax")
  expect_equal(d_ratio$PPORRES, 40 / 100)
  expect_equal(d_ratio$PPSTRES, 40 / 100 * 325.8 / 341.8, tolerance = 1e-12)
  expect_equal(d_ratio$PPSTRESU, "unitless")
})

test_that("a metabolite ratio of a mass and an amount of substance is an error", {
  units_m1 <- cbind(analyte = "M1", pknca_units_table(concu = "ng/mL", timeu = "hr"))
  units_m1$PPSTRESU <- units_m1$PPORRESU
  units_m1$conversion_factor <- 1
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc_mr_units, conc ~ time | subject / analyte),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent"),
      units = rbind(units_mr_molar("parent", 325.8), units_m1)
    )
  expect_error(
    suppressMessages(pk.nca(o_data)),
    regexp = "Metabolite ratio 'mr.auclast' would divide a mass by an amount of substance:  'auclast' of analyte=M1 is in 'hr*ng/mL' and of analyte=parent in 'hr*ng/mL' (standardized 'hr*nmol/L')",
    fixed = TRUE,
    class = "pknca_error_mr_units_mixed"
  )
  # The same in the table PKNCAdata() builds from unit columns
  d_conc <- d_conc_mr_units
  d_conc$concu <- ifelse(d_conc$analyte == "parent", "ng/mL", "nmol/L")
  o_data_built <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / analyte, concu = "concu", timeu = "hr"),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent")
    )
  expect_error(
    suppressMessages(pk.nca(o_data_built)),
    regexp = "'auclast' of analyte=M1 is in 'hr*nmol/L' and of analyte=parent in 'hr*ng/mL'",
    fixed = TRUE,
    class = "pknca_error_mr_units_mixed"
  )
})

test_that("a units table per analyte without one of the pair is an error for a metabolite ratio", {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc_mr_units, conc ~ time | subject / analyte),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent"),
      units = units_mr_molar("parent", 325.8)
    )
  expect_error(
    suppressMessages(pk.nca(o_data)),
    regexp = "The units table has no units for metabolite ratio 'mr.auclast' of analyte=M1 to analyte=parent:  it needs the units of 'auclast' for both.",
    fixed = TRUE,
    class = "pknca_error_units_secondary_missing"
  )
})

test_that("a metabolite ratio between analytes in different mass units standardizes to g/g", {
  d_conc <- d_conc_mr_units
  d_conc$concu <- ifelse(d_conc$analyte == "parent", "ng/mL", "ug/mL")
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / analyte, concu = "concu", timeu = "hr"),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent")
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  d_mr <- d_res[d_res$analyte == "M1" & d_res$PPTESTCD == "mr.auclast", ]
  # The raw quotient is in the quotient of the two units
  expect_equal(d_mr$PPORRESU, "(hr*ug/mL)/(hr*ng/mL)")
  expect_equal(d_mr$PPSTRESU, "g/g")
  expect_equal(d_mr$PPSTRES, d_mr$PPORRES * 1000)
  d_ratio <- d_res[d_res$analyte == "M1" & d_res$PPTESTCD == "ratio.cmax", ]
  expect_equal(d_ratio$PPORRESU, "(ug/mL)/(ng/mL)")
  expect_equal(d_ratio$PPSTRESU, "unitless")
  expect_equal(d_ratio$PPSTRES, 400)
})

test_that("a given units table gains rows only for the pairs of groups the results name", {
  units_given <- rbind(units_mr_molar("parent", 325.8), units_mr_molar("M1", 341.8), units_mr_molar("M2", 300))
  result <-
    data.frame(
      analyte = c("M1", "parent", "M1"), analyte_ref = c("parent", NA, NA),
      PPTESTCD = c("mr.auclast", "auclast", "auclast"), PPORRES = 1
    )
  joined <- pknca_units_table_join_pairs(units_given, result)
  pair_rows <- joined[!is.na(joined$analyte_ref), ]
  expect_equal(unique(pair_rows$analyte), "M1")
  expect_equal(unique(pair_rows$analyte_ref), "parent")
  expect_equal(nrow(joined) - nrow(units_given), nrow(pair_rows))
  # The rows of the given table are kept, with no reference group
  expect_equal(joined[is.na(joined$analyte_ref), names(units_given)], units_given, ignore_attr = TRUE)
  # Results with no reference columns leave the table as given
  expect_identical(pknca_units_table_join_pairs(units_given, result[, c("analyte", "PPTESTCD", "PPORRES")]), units_given)
})

# secondary_pair_units() with a fresh cache of conversion factors
pair_units_fresh <- function(...) {
  secondary_pair_units(factor_cache = new.env(parent = emptyenv()), ...)
}

test_that("secondary_pair_units() composes each kind of pair", {
  base <- data.frame(PPORRESU = "unitless", PPTESTCD = "ratio.cmax", PPSTRESU = "%", conversion_factor = 100)
  base_f <- data.frame(PPORRESU = "fraction", PPTESTCD = "f.last", PPSTRESU = "%", conversion_factor = 100)
  base_mr <- data.frame(PPORRESU = "g/g", PPTESTCD = "mr.cmax", PPSTRESU = "g/g", conversion_factor = 1)
  # Units a side does not know keep the base row
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("ng/mL", NA), s = c("ng/mL", NA), side_factor = 1, is_mr = FALSE, has_std = TRUE),
    base
  )
  # The same units on both sides, with no standardized units
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("ng/mL", "ng/mL"), s = c("ng/mL", "ng/mL"), side_factor = 1, is_mr = FALSE, has_std = FALSE),
    data.frame(PPORRESU = "unitless", PPTESTCD = "ratio.cmax", PPSTRESU = NA_character_, conversion_factor = NA_real_)
  )
  # ... standardized into units that are not convertible:  their quotient
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("ng/mL", "ng/mL"), s = c("IU/mL", "ng/mL"), side_factor = 2, is_mr = FALSE, has_std = TRUE),
    data.frame(PPORRESU = "unitless", PPTESTCD = "ratio.cmax", PPSTRESU = "(IU/mL)/(ng/mL)", conversion_factor = 2)
  )
  # ... a ratio keeps its base's standardized units, with each side's conversion
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("ng/mL", "ng/mL"), s = c("nmol/L", "nmol/L"), side_factor = 0.5, is_mr = FALSE, has_std = TRUE),
    data.frame(PPORRESU = "unitless", PPTESTCD = "ratio.cmax", PPSTRESU = "%", conversion_factor = 50)
  )
  # ... a metabolite ratio is labelled from the sides
  expect_equal(
    pair_units_fresh(param = "mr.cmax", base = base_mr, u = c("ng/mL", "ng/mL"), s = c("nmol/L", "nmol/L"), side_factor = 0.5, is_mr = TRUE, has_std = TRUE),
    data.frame(PPORRESU = "g/g", PPTESTCD = "mr.cmax", PPSTRESU = "mol/mol", conversion_factor = 0.5)
  )
  # Different, convertible units
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("ug/mL", "ng/mL"), s = c("ug/mL", "ng/mL"), side_factor = 1, is_mr = FALSE, has_std = FALSE),
    data.frame(PPORRESU = "(ug/mL)/(ng/mL)", PPTESTCD = "ratio.cmax", PPSTRESU = "unitless", conversion_factor = 1000)
  )
  expect_equal(
    pair_units_fresh(param = "f.last", base = base_f, u = c("(hr*ng/mL)/ug", "(hr*ng/mL)/mg"), s = c("(hr*ng/mL)/ug", "(hr*ng/mL)/mg"), side_factor = 1, is_mr = FALSE, has_std = FALSE),
    data.frame(PPORRESU = "((hr*ng/mL)/ug)/((hr*ng/mL)/mg)", PPTESTCD = "f.last", PPSTRESU = "fraction", conversion_factor = 1000)
  )
  expect_equal(
    pair_units_fresh(param = "mr.cmax", base = base_mr, u = c("ug/mL", "ng/mL"), s = c("ug/mL", "ng/mL"), side_factor = 1, is_mr = TRUE, has_std = FALSE),
    data.frame(PPORRESU = "(ug/mL)/(ng/mL)", PPTESTCD = "mr.cmax", PPSTRESU = "g/g", conversion_factor = 1000)
  )
  # Different units that are not convertible
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("mg", "mg/kg"), s = c("g", "mg/kg"), side_factor = 0.001, is_mr = FALSE, has_std = TRUE),
    data.frame(PPORRESU = "mg/(mg/kg)", PPTESTCD = "ratio.cmax", PPSTRESU = "g/(mg/kg)", conversion_factor = 0.001)
  )
  expect_equal(
    pair_units_fresh(param = "ratio.cmax", base = base, u = c("mg", "mg/kg"), s = c("mg", "mg/kg"), side_factor = 1, is_mr = FALSE, has_std = FALSE),
    data.frame(PPORRESU = "mg/(mg/kg)", PPTESTCD = "ratio.cmax", PPSTRESU = NA_character_, conversion_factor = NA_real_)
  )
})

test_that("a zero-length unit is refused, while NA means no unit", {
  expect_error(pknca_units_table(concu = character(0)), class = "pknca_error_units_zero_length")
  expect_error(pknca_units_table(timeu = character(0)), class = "pknca_error_units_zero_length")
  expect_equal(
    pknca_units_table(concu = NA_character_, timeu = "hr"),
    pknca_units_table(timeu = "hr")
  )
})

# Results of `params` for the metabolite, with the units table `units`, for the
# two-analyte fixture of these tests grouped by `formula`
mr_units_results <- function(units, params = "mr.auclast", d_conc = d_conc_mr_units,
                             formula = conc ~ time | subject / analyte, options = list()) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, formula),
      intervals = intervals_mr_units,
      group_ref = data.frame(analyte = "parent"),
      units = units, options = options
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  d_res[d_res$analyte == "M1" & d_res$PPTESTCD %in% params, ]
}

# Renal clearance profiles:  urine 350 mg over 0 to 24 hours, and plasma 10, 6,
# and 2 at 0, 12, and 24 hours (linear AUC 144)
clr_units_profile <- function(subject, sample_type) {
  if (sample_type == "urine") {
    data.frame(subject = subject, PCSPEC = "urine", time = c(0, 24), conc = c(0, 350), vol = 1)
  } else {
    data.frame(subject = subject, PCSPEC = "plasma", time = c(0, 12, 24), conc = c(10, 6, 2), vol = NA_real_)
  }
}

# clr.last of the urine rows of `d_conc` with the units table `units`
clr_units_results <- function(d_conc, units) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | PCSPEC + subject, volume = "vol"),
      intervals = data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      units = units, options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  d_res <- d_res[d_res$PPTESTCD == "clr.last", ]
  d_res[order(d_res$subject), ]
}

test_that("a given units table matches group columns of any type", {
  for (type in c("integer", "double", "factor", "character")) {
    d_conc <- d_conc_mr_units
    d_conc$period <- switch(type, integer = 1L, double = 1, factor = factor("1"), character = "1")
    units_period <- rbind(units_mr_molar("parent", 325.8), units_mr_molar("M1", 341.8))
    units_period$period <- d_conc$period[1]
    d_mr <- mr_units_results(units_period, "mr.auclast", d_conc = d_conc, formula = conc ~ time | period + subject / analyte)
    expect_equal(d_mr$PPSTRESU, "mol/mol", info = type)
    expect_equal(d_mr$PPSTRES, d_mr$PPORRES * 325.8 / 341.8, tolerance = 1e-12, info = type)
  }
  # Renal clearance with a table per subject (urine 350 mg over 0 to 24 hours,
  # plasma AUC 144 hr*ng/mL)
  for (type in c("integer", "double", "factor", "character")) {
    d_conc <- rbind(clr_units_profile(1, "plasma"), clr_units_profile(1, "urine"), clr_units_profile(2, "plasma"), clr_units_profile(2, "urine"))
    d_conc$subject <- switch(type, integer = as.integer(d_conc$subject), double = d_conc$subject, factor = factor(d_conc$subject), character = as.character(d_conc$subject))
    subjects <- unique(d_conc$subject)
    units_subject <-
      rbind(
        cbind(subject = subjects[1], pknca_units_table(concu = "ng/mL", amountu = "mg", timeu = "hr")),
        cbind(subject = subjects[2], pknca_units_table(concu = "ng/mL", amountu = "mg", timeu = "hr"))
      )
    d_clr <- clr_units_results(d_conc, units_subject)
    expect_equal(d_clr$PPORRES, rep(350/144, 2), info = type)
    expect_equal(d_clr$PPORRESU, rep("mg/(hr*ng/mL)", 2), info = type)
  }
})

test_that("a conversion of a metabolite ratio's own units applies in a single table and a table per analyte", {
  percent <- data.frame(PPORRESU = "unitless", PPSTRESU = "%", conversion_factor = 100)
  single <- pknca_units_table(concu = "ng/mL", timeu = "hr", conversions = percent)
  per_analyte <- rbind(cbind(analyte = "parent", single), cbind(analyte = "M1", single))
  for (units in list(single, per_analyte)) {
    d_mr <- mr_units_results(units)
    expect_equal(d_mr$PPORRESU, "g/g")
    expect_equal(d_mr$PPSTRESU, "%")
    expect_equal(d_mr$PPSTRES, d_mr$PPORRES * 100)
  }
  # Converting "fraction" to "%" leaves mr.auclast in g/g
  frac_percent <- data.frame(PPORRESU = "fraction", PPSTRESU = "%")
  single_frac <- pknca_units_table(concu = "ng/mL", timeu = "hr", conversions = frac_percent)
  per_analyte_frac <- rbind(cbind(analyte = "parent", single_frac), cbind(analyte = "M1", single_frac))
  for (units in list(single_frac, per_analyte_frac)) {
    d_mr <- mr_units_results(units)
    expect_equal(d_mr$PPORRESU, "g/g")
    expect_equal(d_mr$PPSTRESU, "g/g")
    expect_equal(d_mr$PPSTRES, d_mr$PPORRES)
  }
})

test_that("missing units of a metabolite ratio follow allow_partial_missing_units", {
  # The metabolite's units are not in the table
  units_parent <- units_mr_molar("parent", 325.8)
  expect_error(
    mr_units_results(units_parent),
    class = "pknca_error_units_partial_missing"
  )
  expect_warning(
    d_mr <- mr_units_results(units_parent, options = list(allow_partial_missing_units = TRUE)),
    class = "pknca_warning_units_partial_missing"
  )
  expect_equal(d_mr$PPORRESU, NA_character_)
  expect_false(is.na(d_mr$PPORRES))
})

test_that("a metabolite ratio of a unit that is neither a mass nor an amount of substance stays unitless", {
  d_conc <- d_conc_mr_units
  d_conc$concu <- "IU/g"
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / analyte, concu = "concu", timeu = "hr"),
      intervals = intervals_mr_units, group_ref = data.frame(analyte = "parent")
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD == "mr.auclast" & d_res$analyte == "M1"], "unitless")
  # Against a molar parent, a count per gram is not a mixed pair:  the units
  # are the quotient of the two
  d_conc$concu <- ifelse(d_conc$analyte == "parent", "nmol/L", "cpm/g")
  o_data_counts <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / analyte, concu = "concu", timeu = "hr"),
      intervals = intervals_mr_units, group_ref = data.frame(analyte = "parent")
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data_counts)))
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD == "mr.auclast" & d_res$analyte == "M1"], "(hr*cpm/g)/(hr*nmol/L)")
  expect_false(is.na(d_res$PPORRES[d_res$PPTESTCD == "mr.auclast" & d_res$analyte == "M1"]))
})

test_that("a given table per group composes the units of a secondary parameter from both groups", {
  # Renal clearance:  the urine row converts to L/hr, and its time is in
  # minutes, while the AUC comes from the plasma, in hours
  d_conc <- rbind(clr_units_profile(1, "plasma"), clr_units_profile(1, "urine"))
  for (urine_time in c("hr", "min")) {
    units_sample <-
      rbind(
        cbind(
          PCSPEC = "plasma",
          pknca_units_table(
            concu = "ng/mL", amountu = "mg", timeu = "hr",
            conversions = data.frame(PPORRESU = "mg/(hr*ng/mL)", PPSTRESU = "L/hr")
          )
        ),
        cbind(
          PCSPEC = "urine",
          pknca_units_table(
            concu = "ng/mL", amountu = "mg", timeu = urine_time,
            conversions = data.frame(PPORRESU = sprintf("mg/(%s*ng/mL)", urine_time), PPSTRESU = "L/hr")
          )
        )
      )
    d_clr <- clr_units_results(d_conc, units_sample)
    expect_equal(d_clr$PPORRES, 350/144, info = urine_time)
    expect_equal(d_clr$PPORRESU, "mg/(hr*ng/mL)", info = urine_time)
    expect_equal(d_clr$PPSTRES, 350/144 * 1000, info = urine_time)
    expect_equal(d_clr$PPSTRESU, "L/hr", info = urine_time)
  }
  # Ratios between analytes with time in hours and minutes
  units_time <-
    rbind(
      cbind(analyte = "parent", pknca_units_table(concu = "ng/mL", timeu = "hr")),
      cbind(analyte = "M1", pknca_units_table(concu = "ng/mL", timeu = "min"))
    )
  d_mr <- mr_units_results(units_time, c("mr.auclast", "ratio.cmax"))
  d_auc <- d_mr[d_mr$PPTESTCD == "mr.auclast", ]
  expect_equal(d_auc$PPORRESU, "(min*ng/mL)/(hr*ng/mL)")
  expect_equal(d_auc$PPSTRESU, "g/g")
  expect_equal(d_auc$PPSTRES, d_auc$PPORRES / 60)
  # cmax is in the same units for both, so its ratio is unchanged
  d_cmax <- d_mr[d_mr$PPTESTCD == "ratio.cmax", ]
  expect_equal(d_cmax$PPORRESU, "unitless")
  expect_equal(d_cmax$PPSTRES, 40 / 100)
})

# The units table `units`, given once per value of the group column `col`
units_per_group <- function(units, col, values) {
  do.call(rbind, lapply(X = values, FUN = function(value) cbind(stats::setNames(data.frame(value), col), units)))
}

# The PPTESTCD, PPSTRES, and PPSTRESU of the results `param` of `o_data`
secondary_std_results <- function(o_data, param) {
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  d_res <- d_res[d_res$PPTESTCD %in% param, ]
  data.frame(PPTESTCD = d_res$PPTESTCD, PPSTRES = d_res$PPSTRES, PPSTRESU = d_res$PPSTRESU)
}

# Renal clearance of one subject (see clr_units_profile()) with the units table
# `units`
clr_layout_results <- function(units) {
  d_clr <- rbind(clr_units_profile(1, "plasma"), clr_units_profile(1, "urine"))
  secondary_std_results(
    PKNCAdata(
      PKNCAconc(d_clr, conc ~ time | PCSPEC + subject, volume = "vol"),
      intervals = data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      units = units, options = list(auc.method = "linear")
    ),
    "clr.last"
  )
}

# Bioavailability of an oral dose of 20 against an IV dose of 10, with the
# units table `units`
f_layout_results <- function(units) {
  d_f <-
    rbind(
      data.frame(subject = 1, treatment = "iv", time = c(0, 1, 2, 4, 8), conc = c(32, 16, 8, 2, 0.125)),
      data.frame(subject = 1, treatment = "oral", time = c(0, 1, 2, 4, 8), conc = c(0, 8, 4, 1, 0.0625))
    )
  d_f_dose <- data.frame(subject = 1, treatment = c("iv", "oral"), time = 0, dose = c(10, 20), route = c("intravascular", "extravascular"))
  secondary_std_results(
    PKNCAdata(
      PKNCAconc(d_f, conc ~ time | treatment + subject),
      PKNCAdose(d_f_dose, dose ~ time | treatment + subject, route = "route"),
      intervals = data.frame(treatment = c("iv", "oral"), start = 0, end = 8, auclast = TRUE, f.last = c(FALSE, TRUE)),
      group_ref = data.frame(treatment = "iv"), units = units, options = list(auc.method = "linear")
    ),
    "f.last"
  )
}

# ratio.cmax and mr.auclast of the metabolite fixture with the units table
# `units`
ratio_layout_results <- function(units) {
  secondary_std_results(
    PKNCAdata(
      PKNCAconc(d_conc_mr_units, conc ~ time | subject / analyte),
      intervals = intervals_mr_units, group_ref = data.frame(analyte = "parent"), units = units
    ),
    c("ratio.cmax", "mr.auclast")
  )
}

test_that("the same conversions give the same units in one table and in a table per group", {
  # Renal clearance with the amount excreted converted from mg to ug
  units_clr <-
    pknca_units_table(
      concu = "ng/mL", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "mg", PPSTRESU = "ug"),
      auto_convert = FALSE
    )
  clr_single <- clr_layout_results(units_clr)
  expect_equal(clr_single$PPSTRES, 350/144 * 1000)
  expect_equal(clr_single$PPSTRESU, "ug/(hr*ng/mL)")
  expect_equal(clr_layout_results(units_per_group(units_clr, "PCSPEC", c("plasma", "urine"))), clr_single)
  # Renal clearance with the AUC alone converted, to hr*ug/mL
  units_clr_auc <-
    pknca_units_table(
      concu = "ng/mL", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "hr*ng/mL", PPSTRESU = "hr*ug/mL"),
      auto_convert = FALSE
    )
  clr_auc_single <- clr_layout_results(units_clr_auc)
  expect_equal(clr_auc_single$PPSTRES, 350/0.144)
  expect_equal(clr_auc_single$PPSTRESU, "mg/(hr*ug/mL)")
  expect_equal(clr_layout_results(units_per_group(units_clr_auc, "PCSPEC", c("plasma", "urine"))), clr_auc_single)
  # Bioavailability with the doses converted from mg to ug
  units_f <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "mg", PPSTRESU = "ug"),
      auto_convert = FALSE
    )
  f_single <- f_layout_results(units_f)
  expect_equal(f_layout_results(units_per_group(units_f, "treatment", c("iv", "oral"))), f_single)
  # Ratios and metabolite ratios with the concentration converted to ug/mL and
  # unitless explicitly converted to percent
  units_ratio <-
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(
        PPORRESU = c("ng/mL", "unitless"),
        PPSTRESU = c("ug/mL", "%"),
        conversion_factor = c(NA_real_, 100)
      )
    )
  ratio_single <- ratio_layout_results(units_ratio)
  expect_equal(ratio_single$PPSTRESU, c("%", "%"))
  expect_equal(ratio_layout_results(units_per_group(units_ratio, "analyte", c("parent", "M1"))), ratio_single)
  # Converting "fraction" to "%" leaves ratio.cmax unitless and mr.auclast in
  # g/g in both layouts
  units_ratio_frac <-
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(PPORRESU = c("ng/mL", "fraction"), PPSTRESU = c("ug/mL", "%"))
    )
  ratio_frac_single <- ratio_layout_results(units_ratio_frac)
  expect_equal(ratio_frac_single$PPSTRESU, c("unitless", "g/g"))
  expect_equal(
    ratio_layout_results(units_per_group(units_ratio_frac, "analyte", c("parent", "M1"))),
    ratio_frac_single
  )
})

test_that("a table without group columns composes only the results that name a reference", {
  units_clr <-
    pknca_units_table(
      concu = "ng/mL", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "mg", PPSTRESU = "ug"),
      auto_convert = FALSE
    )
  # A renal clearance within one interval names no reference:  the table is
  # used as it is
  result_own <- data.frame(
    PCSPEC = "urine", PPTESTCD = "clr.last", PPORRES = 1,
    PCSPEC_ref = NA_character_
  )
  expect_identical(pknca_units_table_compose_single(units_clr, result_own), units_clr)
  expect_identical(pknca_units_table_compose_single(units_clr, result_own[, 1:3]), units_clr)
  # A grouping column ending in `_ref` without a matching base column is not a
  # reference-group column
  result_group_ref <- data.frame(
    arm_ref = "A", PPTESTCD = "clr.last", PPORRES = 1
  )
  expect_identical(
    pknca_units_table_compose_single(units_clr, result_group_ref),
    units_clr
  )
  # One that names its reference gets the composed row, keyed on it
  result_ref <- data.frame(
    PCSPEC = "urine", PPTESTCD = "clr.last", PPORRES = 1,
    PCSPEC_ref = "plasma"
  )
  composed <- pknca_units_table_compose_single(units_clr, result_ref)
  expect_equal(nrow(composed), nrow(units_clr) + 1)
  row_ref <- composed[composed$PPTESTCD == "clr.last" & composed$PCSPEC_ref %in% "plasma", ]
  expect_equal(row_ref$PPSTRESU, "ug/(hr*ng/mL)")
  expect_equal(row_ref$conversion_factor, 1000)
  row_own <- composed[composed$PPTESTCD == "clr.last" & is.na(composed$PCSPEC_ref), ]
  expect_equal(row_own$PPSTRESU, "mg/(hr*ng/mL)")
  # With the AUC alone converted, a clearance within one interval keeps the
  # table's unconverted row while a linked one is composed from its two sides,
  # so the two show different units
  units_clr_auc <-
    pknca_units_table(
      concu = "ng/mL", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "hr*ng/mL", PPSTRESU = "hr*ug/mL"),
      auto_convert = FALSE
    )
  composed_auc <- pknca_units_table_compose_single(units_clr_auc, result_ref)
  row_auc_own <- composed_auc[composed_auc$PPTESTCD == "clr.last" & is.na(composed_auc$PCSPEC_ref), ]
  expect_equal(row_auc_own$PPSTRESU, "mg/(hr*ng/mL)")
  expect_equal(row_auc_own$conversion_factor, 1)
  row_auc_ref <- composed_auc[composed_auc$PPTESTCD == "clr.last" & composed_auc$PCSPEC_ref %in% "plasma", ]
  expect_equal(row_auc_ref$PPSTRESU, "mg/(hr*ug/mL)")
  expect_equal(row_auc_ref$conversion_factor, 1000)
})

test_that("a collected volume is in amount units per concentration unit", {
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h")
  params_collected <- pknca_find_units_param(unit_type = "collected_volume")
  expect_true("volpk" %in% params_collected)
  # Every parameter of the type has the same unit, not the dose-based volume
  for (current_param in params_collected) {
    expect_equal(units$PPORRESU[units$PPTESTCD == current_param], "ng/(ng/mL)", info = current_param)
  }
  expect_equal(units$PPORRESU[units$PPTESTCD == "vz.obs"], "mg/(ng/mL)")
  # It needs both the amount and the concentration units
  units_no_amount <- pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "h")
  expect_equal(units_no_amount$PPORRESU[units_no_amount$PPTESTCD == "volpk"], NA_character_)
  expect_equal(units_no_amount$PPORRESU[units_no_amount$PPTESTCD == "vz.obs"], "mg/(ng/mL)")
  units_no_conc <- pknca_units_table(doseu = "mg", amountu = "ng", timeu = "h")
  expect_equal(units_no_conc$PPORRESU[units_no_conc$PPTESTCD == "volpk"], NA_character_)
})

test_that("a collected volume converts to a volume unit", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  units <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = data.frame(PPORRESU = "ng/(ng/mL)", PPSTRESU = "mL")
    )
  row_volpk <- units[units$PPTESTCD == "volpk", ]
  expect_equal(row_volpk$PPSTRESU, "mL")
  expect_equal(row_volpk$conversion_factor, 1)
  # Preferred amount and concentration units give a factor that keeps the volume
  units_pref <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h",
      amountu_pref = "ug", concu_pref = "ng/mL", auto_convert = FALSE
    )
  row_volpk_pref <- units_pref[units_pref$PPTESTCD == "volpk", ]
  expect_equal(row_volpk_pref$PPSTRESU, "ug/(ng/mL)")
  expect_equal(row_volpk_pref$conversion_factor, 0.001)
  # With automatic conversion, the collected volume is in "L" instead
  units_pref_auto <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h",
      amountu_pref = "ug", concu_pref = "ng/mL"
    )
  expect_equal(units_pref_auto$PPSTRESU[units_pref_auto$PPTESTCD == "volpk"], "L")
  expect_equal(units_pref_auto$conversion_factor[units_pref_auto$PPTESTCD == "volpk"], 0.001)
})

test_that("volpk is reported in the collected volume units", {
  d_conc <- data.frame(subject = 1, time = c(4, 8), duration = 4, conc = c(100, 50), vol = c(1, 2))
  o_conc <-
    PKNCAconc(
      d_conc, conc ~ time | subject, volume = "vol", duration = "duration",
      concu = "ng/mL", amountu = "ng", timeu = "h"
    )
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 1), dose ~ time | subject, doseu = "mg")
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 8, volpk = TRUE, ae = TRUE))
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(res$PPORRES[res$PPTESTCD == "volpk"], 3)
  expect_equal(res$PPORRESU[res$PPTESTCD == "volpk"], "ng/(ng/mL)")
  expect_equal(res$PPORRESU[res$PPTESTCD == "ae"], "ng")
})

test_that("volpk takes its units per group from unit columns", {
  d_conc <-
    data.frame(
      analyte = rep(c("A", "B"), each = 2), subject = 1, time = c(4, 8), duration = 4,
      conc = c(100, 50), vol = c(1, 2),
      cu = rep(c("ng/mL", "ug/L"), each = 2), au = rep(c("ng", "ug"), each = 2)
    )
  o_conc <-
    PKNCAconc(
      d_conc, conc ~ time | subject / analyte, volume = "vol", duration = "duration",
      concu = "cu", amountu = "au", timeu = "h"
    )
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 1), dose ~ time | subject, doseu = "mg")
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 8, volpk = TRUE))
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(
    setNames(res$PPORRESU, res$analyte)[c("A", "B")],
    c(A = "ng/(ng/mL)", B = "ug/(ug/L)")
  )
})

test_that("without a volume, no column is taken for the volume", {
  # The volume column is read by its exact name, so no other column starting
  # with "volume" can stand in for it
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(1, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "h")
  o_conc$columns$volume_extra <- "conc"
  expect_null(o_conc$columns[["volume"]])
  expect_false("volume" %in% names(prepare_PKNCAconc(o_conc)$data_conc[[1]]))
  # Without a volume, the sample-type rule for a reference does not apply
  expect_null(
    find_secondary_reference_groups(
      intervals = data.frame(start = 0, end = 2), row = 1, param = "clr.last",
      info = NULL, conc = o_conc, group_ref = NULL
    )
  )
  # A calculation without a volume is unaffected
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 2, cmax = TRUE))
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(res$PPORRES, 2)
})

test_that("volumes, clearances, collected volumes, and fe convert automatically to conventional units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "hr")
  expected <-
    list(
      volume = c("L", 1000),
      clearance = c("L/hr", 1000),
      renal_clearance = c("L/hr", 0.001),
      collected_volume = c("L", 0.001),
      amount_dose = c("fraction", 1e-6)
    )
  # Every parameter of each unit type gets the conventional units
  for (current_type in names(expected)) {
    for (current_param in pknca_find_units_param(current_type)) {
      row <- units[units$PPTESTCD == current_param, ]
      expect_equal(row$PPSTRESU, expected[[current_type]][1], info = current_param)
      expect_equal(row$conversion_factor, as.numeric(expected[[current_type]][2]), info = current_param)
    }
  }
  # No other parameter is converted
  other <- units[!(units$PPTESTCD %in% unlist(lapply(names(expected), pknca_find_units_param))), ]
  expect_equal(other$PPSTRESU, other$PPORRESU)
  expect_equal(unique(other$conversion_factor), 1)
})

test_that("a dose per kg gives volumes in mL/kg and clearances in mL/kg/<time>", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr")
  expect_equal(units$PPSTRESU[units$PPTESTCD == "vz.inf.obs"], "mL/kg")
  expect_equal(units$conversion_factor[units$PPTESTCD == "vz.inf.obs"], 1e6)
  expect_equal(units$PPSTRESU[units$PPTESTCD == "cl.inf.obs"], "mL/kg/hr")
  expect_equal(units$conversion_factor[units$PPTESTCD == "cl.inf.obs"], 1e6)
  # The amount excreted is not per kg, so renal clearance is in L/hr
  expect_equal(units$PPSTRESU[units$PPTESTCD == "clr.last"], "L/hr")
  expect_equal(units$conversion_factor[units$PPTESTCD == "clr.last"], 1000)
  # Nor is the collected volume
  expect_equal(units$PPSTRESU[units$PPTESTCD == "volpk"], "L")
  expect_equal(units$conversion_factor[units$PPTESTCD == "volpk"], 1000)
  # An amount over a dose per kg is not a fraction
  expect_equal(units$PPSTRESU[units$PPTESTCD == "fe"], "mg/(mg/kg)")
  expect_equal(units$conversion_factor[units$PPTESTCD == "fe"], 1)
  # The preferred dose units decide whether the dose is per kg
  units_pref <- pknca_units_table(concu = "ng/mL", doseu = "mg/kg", timeu = "hr", doseu_pref = "ug/kg")
  expect_equal(units_pref$PPSTRESU[units_pref$PPTESTCD == "vz.inf.obs"], "mL/kg")
  expect_equal(units_pref$conversion_factor[units_pref$PPTESTCD == "vz.inf.obs"], 1e6)
})

test_that("automatic clearance units use the time units, and the preferred time units first", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  units_timeu <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "min")
  expect_equal(units_timeu$PPSTRESU[units_timeu$PPTESTCD == "cl.inf.obs"], "L/min")
  expect_equal(units_timeu$conversion_factor[units_timeu$PPTESTCD == "cl.inf.obs"], 1000)
  expect_equal(units_timeu$PPSTRESU[units_timeu$PPTESTCD == "clr.last"], "L/min")
  # Per kg, the time comes last:  mL/kg/<time>
  units_kg_timeu <- pknca_units_table(concu = "ng/mL", doseu = "mg/kg", timeu = "min")
  expect_equal(units_kg_timeu$PPSTRESU[units_kg_timeu$PPTESTCD == "cl.inf.obs"], "mL/kg/min")
  expect_equal(units_kg_timeu$conversion_factor[units_kg_timeu$PPTESTCD == "cl.inf.obs"], 1e6)
  units_kg_pref <- pknca_units_table(concu = "ng/mL", doseu = "mg/kg", timeu = "hr", timeu_pref = "min")
  expect_equal(units_kg_pref$PPSTRESU[units_kg_pref$PPTESTCD == "cl.inf.obs"], "mL/kg/min")
  expect_equal(units_kg_pref$conversion_factor[units_kg_pref$PPTESTCD == "cl.inf.obs"], 1e6/60)
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr", timeu_pref = "min")
  expect_equal(units$PPSTRESU[units$PPTESTCD == "cl.inf.obs"], "L/min")
  expect_equal(units$conversion_factor[units$PPTESTCD == "cl.inf.obs"], 1000/60)
  expect_equal(units$PPSTRESU[units$PPTESTCD == "tmax"], "min")
  # Without time units, clearances are not converted and volumes still are
  units_no_time <- pknca_units_table(concu = "ng/mL", doseu = "mg")
  expect_equal(units_no_time$PPSTRESU[units_no_time$PPTESTCD == "vz.inf.obs"], "L")
  expect_equal(units_no_time$PPSTRESU[units_no_time$PPTESTCD == "cl.inf.obs"], NA_character_)
})

test_that("preferred volume units set the volume part of the automatic units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Without collected volumes
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr", volumeu_pref = "mL")
  expected <-
    data.frame(
      PPTESTCD = c("vz.inf.obs", "cl.inf.obs", "clr.last", "fe"),
      PPSTRESU = c("mL", "mL/hr", "mL/hr", "fraction"),
      conversion_factor = c(1e6, 1e6, 1e6, 1)
    )
  actual <- units[match(expected$PPTESTCD, units$PPTESTCD), names(expected)]
  rownames(actual) <- NULL
  expect_equal(actual, expected)
  # The collected volume converts to the same units; with amountu equal to
  # doseu, it shares its units with the volume of distribution
  expect_equal(units$PPORRESU[units$PPTESTCD == "volpk"], "mg/(ng/mL)")
  expect_equal(units$PPSTRESU[units$PPTESTCD == "volpk"], "mL")
  expect_equal(units$conversion_factor[units$PPTESTCD == "volpk"], 1e6)
  # A dose per kg, with preferred time units:  renal clearance is not per kg
  units_kg <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr", timeu_pref = "min", volumeu_pref = "L"
    )
  expect_equal(units_kg$PPSTRESU[units_kg$PPTESTCD == "vz.inf.obs"], "L/kg")
  expect_equal(units_kg$conversion_factor[units_kg$PPTESTCD == "vz.inf.obs"], 1000)
  expect_equal(units_kg$PPSTRESU[units_kg$PPTESTCD == "cl.inf.obs"], "L/kg/min")
  expect_equal(units_kg$conversion_factor[units_kg$PPTESTCD == "cl.inf.obs"], 1000/60)
  expect_equal(units_kg$PPSTRESU[units_kg$PPTESTCD == "clr.last"], "L/min")
  expect_equal(units_kg$conversion_factor[units_kg$PPTESTCD == "clr.last"], 1000/60)
  expect_equal(units_kg$PPSTRESU[units_kg$PPTESTCD == "volpk"], "L")
  expect_equal(units_kg$conversion_factor[units_kg$PPTESTCD == "volpk"], 1000)
  # The other preferred units do not change the automatic targets
  units_other_pref <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      concu_pref = "ug/mL", amountu_pref = "ug", doseu_pref = "ug", volumeu_pref = "mL"
    )
  expect_equal(units_other_pref$PPSTRESU[match(expected$PPTESTCD, units_other_pref$PPTESTCD)], expected$PPSTRESU)
  # A given conversion still replaces the automatic one
  units_given <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", timeu = "hr", volumeu_pref = "mL",
      conversions = data.frame(PPORRESU = "mg/(ng/mL)", PPSTRESU = "L")
    )
  expect_equal(units_given$PPSTRESU[units_given$PPTESTCD == "vz.inf.obs"], "L")
  expect_equal(units_given$conversion_factor[units_given$PPTESTCD == "vz.inf.obs"], 1000)
  expect_equal(units_given$PPSTRESU[units_given$PPTESTCD == "cl.inf.obs"], "mL/hr")
  # From PKNCAconc(), without collected volumes
  o_conc <-
    PKNCAconc(
      data.frame(id = 1, time = 0:2, conc = c(0, 2, 1)), conc ~ time | id,
      concu = "ng/mL", timeu = "hr", volumeu_pref = "mL"
    )
  o_dose <- PKNCAdose(data.frame(id = 1, time = 0, dose = 1), dose ~ time | id, doseu = "mg")
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_data$units$PPSTRESU[o_data$units$PPTESTCD == "vz.inf.obs"], "mL")
  expect_equal(o_data$units$PPSTRESU[o_data$units$PPTESTCD == "cl.inf.obs"], "mL/hr")
  # PKNCAconc() takes it alone; there are no original volume units
  expect_equal(o_conc$units[["volumeu_pref"]], "mL", ignore_attr = TRUE)
  expect_null(o_conc$units[["volumeu"]])
  expect_null(o_conc$columns[["volumeu"]])
  # The other preferred units still need their original units
  expect_error(
    PKNCAconc(data.frame(id = 1, time = 0:2, conc = c(0, 2, 1)), conc ~ time | id, concu_pref = "ug/mL"),
    class = "pknca_error_pref_units_without_orig"
  )
  # End to end, with urine:  volpk, ae, and clr in mL
  d_urine <- data.frame(id = 1, time = c(4, 8), duration = 4, conc = c(100, 50), vol = c(1, 2))
  o_urine <-
    PKNCAconc(
      d_urine, conc ~ time | id, volume = "vol", duration = "duration",
      concu = "ng/mL", amountu = "ng", timeu = "hr", volumeu_pref = "mL"
    )
  res <-
    as.data.frame(pk.nca(PKNCAdata(o_urine, o_dose, intervals = data.frame(start = 0, end = 8, volpk = TRUE))))
  expect_equal(res$PPORRES[res$PPTESTCD == "volpk"], 3)
  expect_equal(res$PPORRESU[res$PPTESTCD == "volpk"], "ng/(ng/mL)")
  expect_equal(res$PPSTRES[res$PPTESTCD == "volpk"], 3)
  expect_equal(res$PPSTRESU[res$PPTESTCD == "volpk"], "mL")
})

test_that("preferred volume units are ignored, with a warning, without automatic conversion", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_warning(
    units <-
      pknca_units_table(
        concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr", volumeu_pref = "mL", auto_convert = FALSE
      ),
    class = "pknca_warning_volumeu_pref_without_auto_convert"
  )
  expect_equal(units, pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr", auto_convert = FALSE))
  # Once from PKNCAdata(), however many unit sets there are
  o_conc <-
    PKNCAconc(
      data.frame(id = rep(1:2, each = 3), time = rep(0:2, 2), conc = c(0, 2, 1), cu = rep(c("ng/mL", "ug/L"), each = 3)),
      conc ~ time | id, concu = "cu", timeu = "hr", volumeu_pref = "mL"
    )
  o_dose <- PKNCAdose(data.frame(id = 1:2, time = 0, dose = 1), dose ~ time | id, doseu = "mg")
  seen <- new.env(parent = emptyenv())
  seen$warnings <- character()
  o_data <-
    withCallingHandlers(
      PKNCAdata(o_conc, o_dose, options = list(auto_convert_units = FALSE)),
      pknca_warning_volumeu_pref_without_auto_convert = function(w) {
        seen$warnings <- c(seen$warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    )
  expect_length(seen$warnings, 1)
  # Two unit sets, and neither volumes nor clearances are converted
  expect_equal(sort(unique(o_data$units$PPORRESU[o_data$units$PPTESTCD == "cmax"])), c("ng/mL", "ug/L"))
  mask_vol_cl <- o_data$units$PPTESTCD %in% c("vz.inf.obs", "cl.inf.obs")
  expect_equal(sum(mask_vol_cl), 4)
  expect_false("PPSTRESU" %in% names(o_data$units))
  expect_equal(
    o_data$units$PPORRESU[mask_vol_cl],
    c("mg/(ng/mL)", "mg/(hr*ng/mL)", "mg/(ug/L)", "mg/(hr*ug/L)")
  )
})

test_that("preferred volume units must be a volume", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  for (current_auto in c(TRUE, FALSE)) {
    expect_error(
      pknca_units_table(
        concu = "ng/mL", doseu = "mg", timeu = "hr", volumeu_pref = "kg", auto_convert = current_auto
      ),
      class = "pknca_error_units_volumeu_pref_not_volume",
      info = current_auto
    )
  }
  expect_error(
    pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr", volumeu_pref = "mL/kg"),
    regexp = "`volumeu_pref` must be a unit of volume, not 'mL/kg'",
    class = "pknca_error_units_volumeu_pref_not_volume"
  )
  # PKNCAconc() checks it, too, so a units table given to PKNCAdata() does not
  # hide it
  expect_error(
    PKNCAconc(data.frame(id = 1, time = 0:2, conc = c(0, 2, 1)), conc ~ time | id, volumeu_pref = "mg"),
    class = "pknca_error_units_volumeu_pref_not_volume"
  )
})

test_that("given conversions and preferred units interact with automatic ones as documented", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # A given conversion replaces the automatic one for its units
  units <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "mg/(ng/mL)", PPSTRESU = "mL")
    )
  expect_equal(units$PPSTRESU[units$PPTESTCD == "vz.inf.obs"], "mL")
  expect_equal(units$conversion_factor[units$PPTESTCD == "vz.inf.obs"], 1e6)
  expect_equal(units$PPSTRESU[units$PPTESTCD == "cl.inf.obs"], "L/hr")
  # ... also with preferred units
  units_pref <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", timeu = "hr", concu_pref = "ug/mL",
      conversions = data.frame(PPORRESU = "mg/(ng/mL)", PPSTRESU = "mL")
    )
  expect_equal(units_pref$PPSTRESU[units_pref$PPTESTCD == "vz.inf.obs"], "mL")
  expect_equal(units_pref$PPSTRESU[units_pref$PPTESTCD == "cmax"], "ug/mL")
  # ... and with preferred units that leave the given units as they are
  units_time_pref <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", timeu = "hr", timeu_pref = "min",
      conversions = data.frame(PPORRESU = "mg/(ng/mL)", PPSTRESU = "mL")
    )
  expect_equal(units_time_pref$PPSTRESU[units_time_pref$PPTESTCD == "vz.inf.obs"], "mL")
  expect_equal(units_time_pref$conversion_factor[units_time_pref$PPTESTCD == "vz.inf.obs"], 1e6)
  expect_equal(units_time_pref$PPSTRESU[units_time_pref$PPTESTCD == "cl.inf.obs"], "L/min")
  expect_equal(units_time_pref$PPSTRESU[units_time_pref$PPTESTCD == "tmax"], "min")
  # An automatic conversion replaces the units composed from preferred units
  units_pref_only <- pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr", concu_pref = "ug/mL")
  expect_equal(units_pref_only$PPSTRESU[units_pref_only$PPTESTCD == "vz.inf.obs"], "L")
  expect_equal(units_pref_only$conversion_factor[units_pref_only$PPTESTCD == "vz.inf.obs"], 1000)
})

test_that("automatic conversion can be turned off", {
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr", auto_convert = FALSE)
  expect_equal(names(units), c("PPORRESU", "PPTESTCD"))
  expect_error(
    pknca_units_table(concu = "ng/mL", auto_convert = NA),
    regexp = "auto_convert"
  )
  saved_opts <- local_pknca_options(auto_convert_units = FALSE)
  expect_equal(names(pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr")), c("PPORRESU", "PPTESTCD"))
  PKNCA.options(auto_convert_units = saved_opts$auto_convert_units)
  expect_error(PKNCA.options(auto_convert_units = "yes"))
  # In PKNCAdata(), through its options
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4), conc = c(0, 4, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "hr")
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 1), dose ~ time | subject, doseu = "mg")
  o_data_off <- PKNCAdata(o_conc, o_dose, options = list(auto_convert_units = FALSE))
  expect_false("PPSTRESU" %in% names(o_data_off$units))
  skip_if_not_installed("units", minimum_version = "1.1-0")
  o_data_on <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_data_on$units$PPSTRESU[o_data_on$units$PPTESTCD == "cl.inf.obs"], "L/hr")
})

test_that("units that do not convert, or that another parameter shares, are left alone", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # A dose per m^2 is not per kg, and its volumes and clearances do not convert
  # to "L" or "L/hr"; nothing else is converted either
  units <- pknca_units_table(concu = "ng/mL", doseu = "mg/m^2", timeu = "hr")
  expect_equal(names(units), c("PPORRESU", "PPTESTCD"))
  units_m2 <- pknca_units_table(concu = "ng/mL", doseu = "mg/m^2", timeu = "hr", timeu_pref = "min")
  expect_equal(units_m2$PPSTRESU[units_m2$PPTESTCD == "vz.inf.obs"], "(mg/m^2)/(ng/mL)")
  expect_equal(units_m2$conversion_factor[units_m2$PPTESTCD == "vz.inf.obs"], 1)
  # Each parameter is converted on its own, even when another parameter shares
  # the same unit text
  units_shared <- data.frame(PPTESTCD = c("fe", "cmax.dn"), PPORRESU = "ng/mg")
  expected_fe <- data.frame(
    PPTESTCD = "fe",
    PPORRESU = "ng/mg",
    PPSTRESU = "fraction",
    conversion_factor = 1e-6
  )
  expect_equal(
    pknca_units_auto_conversions(units_shared, doseu = "mg", timeu = "hr"),
    expected_fe
  )
  expect_equal(
    pknca_units_auto_conversions(units_shared[1, ], doseu = "mg", timeu = "hr"),
    expected_fe
  )
  # Clearance and renal clearance share units when the amount and dose units
  # are the same, and both convert
  units_same <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  expect_equal(units_same$PPORRESU[units_same$PPTESTCD == "clr.last"], "mg/(hr*ng/mL)")
  for (current_param in c("cl.inf.obs", "clr.last")) {
    expect_equal(units_same$PPSTRESU[units_same$PPTESTCD == current_param], "L/hr", info = current_param)
    expect_equal(units_same$conversion_factor[units_same$PPTESTCD == current_param], 1000, info = current_param)
  }
  # Parameters with different targets convert independently: fe converts to
  # fraction while vz.inf.obs cannot convert to L
  units_mixed <- data.frame(PPTESTCD = c("fe", "vz.inf.obs"), PPORRESU = "mg/mg")
  expect_equal(
    pknca_units_auto_conversions(units_mixed, doseu = "mg", timeu = "hr"),
    data.frame(
      PPTESTCD = "fe",
      PPORRESU = "mg/mg",
      PPSTRESU = "fraction",
      conversion_factor = 1
    )
  )
})

test_that("pk.nca() reports volumes and clearances in the automatic units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 40, 20, 10, 5))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "hr")
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 1), dose ~ time | subject, doseu = "mg")
  o_data <-
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE, cl.inf.obs = TRUE, vz.inf.obs = TRUE)
    )
  res <- as.data.frame(pk.nca(o_data))
  for (current_param in c("cl.inf.obs", "vz.inf.obs")) {
    row <- res[res$PPTESTCD == current_param, ]
    expect_equal(row$PPSTRES, row$PPORRES * 1000, info = current_param)
  }
  expect_equal(res$PPSTRESU[res$PPTESTCD == "cl.inf.obs"], "L/hr")
  expect_equal(res$PPSTRESU[res$PPTESTCD == "vz.inf.obs"], "L")
  expect_equal(res$PPSTRESU[res$PPTESTCD == "cmax"], "ng/mL")
})

test_that("units_as_numeric() converts to the reference's unit and refuses a mismatch", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_identical(units_as_numeric(c(1, 2)), c(1, 2))
  expect_identical(units_as_numeric(NULL, reference = units::set_units(1, "hr")), NULL)
  expect_identical(units_as_numeric(units::set_units(c(1, 2), "hr")), c(1, 2))
  expect_equal(
    units_as_numeric(units::set_units(90, "min"), reference = units::set_units(1, "hr")),
    1.5
  )
  expect_equal(
    units_as_numeric(units::set_units(numeric(0), "min"), reference = units::set_units(1, "hr")),
    numeric(0)
  )
  expect_equal(
    units_as_numeric(units::set_units(NA_real_, "min"), reference = units::set_units(1, "hr")),
    NA_real_
  )
  expect_error(
    units_as_numeric(units::set_units(1, "min"), reference = 1, arg = "tmax", reference_arg = "time"),
    class = "pknca_error_units_without_reference"
  )
  # A unitless reference converts a unitless or percent value
  expect_equal(units_as_numeric(units::set_units(60, "1"), reference = units::set_units(1, "1")), 60)
  expect_equal(units_as_numeric(units::set_units(60, "%"), reference = units::set_units(1, "1")), 0.6)
  # mixed_units, as x or as the reference, is refused
  mixed <- units::mixed_units(c(1, 2), c("hr", "min"))
  expect_error(
    units_as_numeric(mixed, arg = "time"),
    class = "pknca_error_units_mixed",
    regexp = "`time` has mixed units; give it one unit",
    fixed = TRUE
  )
  expect_error(
    units_as_numeric(units::set_units(1, "hr"), reference = mixed, arg = "tmax", reference_arg = "time"),
    class = "pknca_error_units_mixed",
    regexp = "`time` has mixed units; give it one unit",
    fixed = TRUE
  )
  expect_error(
    units_as_numeric(units::set_units(1, "kg"), reference = units::set_units(1, "hr"), arg = "tmax", reference_arg = "time"),
    class = "pknca_error_units_incompatible",
    regexp = "`tmax` (kg) cannot be converted to the unit of `time` (h)",
    fixed = TRUE
  )
  expect_error(
    pknca_units_table(
      concu = "ng/mL",
      conversions = data.frame(
        PPORRESU = c("ng/mL", "ng/mL"),
        PPSTRESU = c("ug/mL", "mg/mL")
      )
    ),
    class = "pknca_error_units_pporresu_duplicated",
    regexp = "conversions\\$PPORRESU must not have duplicated values"
  )
})

test_that("pknca_units_table.PKNCAdata() drops subject columns for sparse and bootstrap PK", {
  d_sparse <-
    data.frame(
      id = 1:6,
      trt = rep("A", 6),
      time = rep(c(0, 1, 2), each = 2),
      conc = c(0, 0, 4, 6, 2, 3)
    )
  d_dose <- data.frame(id = 1:6, trt = rep("A", 6), dose = 100, time = 0)
  d_int <- data.frame(start = 0, end = 2, auclast = TRUE, cl.last = TRUE)

  # Sparse bootstrap with units and subject-grouped dose
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE, concu = "ng/mL", timeu = "hr")
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, doseu = "mg")
  o_boot <- sparse_bootstrap(o_conc, n_boot = 2, seed = 1)
  o_data_boot <- PKNCAdata(o_boot, o_dose, intervals = d_int)
  expect_true(is.data.frame(o_data_boot$units))
  expect_equal(
    o_data_boot$units$PPORRESU[o_data_boot$units$PPTESTCD == "cl.last"],
    "mg/(hr*ng/mL)"
  )

  # Non-bootstrap sparse with subject outside formula and subject-grouped dose
  o_conc_out <-
    PKNCAconc(
      d_sparse, conc ~ time | trt,
      subject = "id", sparse = TRUE, concu = "ng/mL", timeu = "hr"
    )
  o_dose_trt <- PKNCAdose(d_dose, dose ~ time | trt + id, doseu = "mg")
  o_data_out <- PKNCAdata(o_conc_out, o_dose_trt, intervals = d_int)
  expect_equal(
    o_data_out$units$PPORRESU[o_data_out$units$PPTESTCD == "cl.last"],
    "mg/(hr*ng/mL)"
  )

  # Conflicting doseu across subjects in the same sparse group still aborts
  d_dose_bad <- d_dose
  d_dose_bad$doseu <- c("mg", rep("ug", 5))
  o_dose_bad <- PKNCAdose(d_dose_bad, dose ~ time | id, doseu = "doseu")
  expect_error(
    PKNCAdata(o_boot, o_dose_bad, intervals = d_int),
    class = "pknca_error_units_nonuniform_groups"
  )
})

test_that("pknca_units_table.PKNCAdata() requires uniform per-subject units for non-bootstrap sparse PK", {
  d_sparse <-
    data.frame(
      id = 1:6,
      time = rep(c(0, 1, 2), each = 2),
      conc = c(0, 0, 4, 6, 2, 3)
    )
  d_dose <- data.frame(id = 1:6, dose = 100, time = 0)
  d_int <- data.frame(start = 0, end = 2, auclast = TRUE, cl.last = TRUE)

  # Mixed per-subject concu column aborts
  d_conc_mixed <- d_sparse
  d_conc_mixed$concu <- c("ng/mL", "ng/mL", "ug/L", "ug/L", "ng/mL", "ug/L")
  o_conc_mixed <-
    PKNCAconc(
      d_conc_mixed, conc ~ time | id,
      sparse = TRUE, concu = "concu", timeu = "hr"
    )
  o_dose_plain <- PKNCAdose(d_dose, dose ~ time | id, doseu = "mg")
  expect_error(
    PKNCAdata(o_conc_mixed, o_dose_plain, intervals = d_int),
    class = "pknca_error_units_nonuniform_groups"
  )

  # Mixed per-subject doseu column aborts
  o_conc_plain <-
    PKNCAconc(
      d_sparse, conc ~ time | id,
      sparse = TRUE, concu = "ng/mL", timeu = "hr"
    )
  d_dose_mixed <- d_dose
  d_dose_mixed$doseu <- c("mg", "mg", "ug", "ug", "mg", "ug")
  o_dose_mixed <- PKNCAdose(d_dose_mixed, dose ~ time | id, doseu = "doseu")
  expect_error(
    PKNCAdata(o_conc_plain, o_dose_mixed, intervals = d_int),
    class = "pknca_error_units_nonuniform_groups"
  )

  # Constant per-subject concu and doseu columns succeed with exact unit rows
  d_conc_const <- d_sparse
  d_conc_const$concu <- "ng/mL"
  d_dose_const <- d_dose
  d_dose_const$doseu <- "mg"
  o_conc_const <-
    PKNCAconc(
      d_conc_const, conc ~ time | id,
      sparse = TRUE, concu = "concu", timeu = "hr"
    )
  o_dose_const <- PKNCAdose(d_dose_const, dose ~ time | id, doseu = "doseu")
  o_data_const <- PKNCAdata(o_conc_const, o_dose_const, intervals = d_int)
  expected_units <-
    pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr")
  expect_equal(o_data_const$units, expected_units)
  expect_equal(
    o_data_const$units[
      o_data_const$units$PPTESTCD %in% c("auclast", "cl.last"),
      c("PPTESTCD", "PPORRESU")
    ],
    expected_units[
      expected_units$PPTESTCD %in% c("auclast", "cl.last"),
      c("PPTESTCD", "PPORRESU")
    ]
  )
})

test_that("pknca_units_table.PKNCAdata() keeps conc and dose units apart when sharing a column name", {
  d_conc <- data.frame(
    subject = 1,
    time = 0:4,
    conc = c(0, 10, 6, 3, 1),
    UNIT = "ng/mL"
  )
  d_dose <- data.frame(subject = 1, time = 0, dose = 100, UNIT = "mg")
  o <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, concu = "UNIT", timeu = "hr"),
    PKNCAdose(d_dose, dose ~ time | subject, doseu = "UNIT")
  )

  u_no_auto <- pknca_units_table(o, auto_convert = FALSE)
  expect_identical(u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "totdose"], "mg")
  expect_identical(
    u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "vz.obs"],
    "mg/(ng/mL)"
  )
  expect_identical(
    u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "vz.inf.obs"],
    "mg/(ng/mL)"
  )
  expect_identical(
    u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "cl.obs"],
    "mg/(hr*ng/mL)"
  )
  expect_identical(
    u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "cl.inf.obs"],
    "mg/(hr*ng/mL)"
  )
  expect_identical(u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(
    u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "auclast"],
    "hr*ng/mL"
  )

  skip_if_not_installed("units", minimum_version = "1.1-0")
  u_auto <- pknca_units_table(o, auto_convert = TRUE)
  expect_identical(u_auto$PPORRESU[u_auto$PPTESTCD == "totdose"], "mg")
  expect_identical(u_auto$PPSTRESU[u_auto$PPTESTCD == "totdose"], "mg")
  expect_equal(u_auto$conversion_factor[u_auto$PPTESTCD == "totdose"], 1)

  expect_identical(u_auto$PPORRESU[u_auto$PPTESTCD == "vz.obs"], "mg/(ng/mL)")
  expect_identical(u_auto$PPSTRESU[u_auto$PPTESTCD == "vz.obs"], "L")
  expect_equal(u_auto$conversion_factor[u_auto$PPTESTCD == "vz.obs"], 1000)

  expect_identical(
    u_auto$PPORRESU[u_auto$PPTESTCD == "cl.obs"],
    "mg/(hr*ng/mL)"
  )
  expect_identical(u_auto$PPSTRESU[u_auto$PPTESTCD == "cl.obs"], "L/hr")
  expect_equal(u_auto$conversion_factor[u_auto$PPTESTCD == "cl.obs"], 1000)
})

test_that("pknca_units_table.PKNCAdata() avoids collisions with internal unit column names", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  o_conc <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    concu = "ng/mL",
    timeu = "hr",
    amountu = "ug"
  )

  for (dose_col in c("timeu", "amountu", "concu")) {
    d_dose <- data.frame(subject = 1, time = 0, dose = 100)
    d_dose[[dose_col]] <- "mg"
    o_dose <- PKNCAdose(d_dose, dose ~ time | subject, doseu = dose_col)
    o <- PKNCAdata(o_conc, o_dose)
    u <- pknca_units_table(o, auto_convert = FALSE)
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "totdose"],
      "mg",
      info = dose_col
    )
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "vz.obs"],
      "mg/(ng/mL)",
      info = dose_col
    )
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "cl.obs"],
      "mg/(hr*ng/mL)",
      info = dose_col
    )
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "ae"],
      "ug",
      info = dose_col
    )
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "tmax"],
      "hr",
      info = dose_col
    )
    expect_identical(
      u$PPORRESU[u$PPTESTCD == "cmax"],
      "ng/mL",
      info = dose_col
    )
  }

  # Concentration column named doseu does not collide with scalar doseu
  d_conc_doseu <- d_conc
  d_conc_doseu$doseu <- "ng/mL"
  o_doseu_col <- PKNCAdata(
    PKNCAconc(
      d_conc_doseu,
      conc ~ time | subject,
      concu = "doseu",
      timeu = "hr"
    ),
    PKNCAdose(
      data.frame(subject = 1, time = 0, dose = 100),
      dose ~ time | subject,
      doseu = "mg"
    )
  )
  u_doseu_col <- pknca_units_table(o_doseu_col, auto_convert = FALSE)
  expect_identical(u_doseu_col$PPORRESU[u_doseu_col$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(u_doseu_col$PPORRESU[u_doseu_col$PPTESTCD == "totdose"], "mg")

  # Grouping column named timeu or .pknca_unit_concu stays intact
  d_conc_grp <- data.frame(
    timeu = rep(c("G1", "G2"), each = 3),
    time = rep(0:2, 2),
    conc = c(0, 10, 5, 0, 20, 10),
    cu = rep(c("ng/mL", "ug/mL"), each = 3)
  )
  d_dose_grp <- data.frame(
    timeu = c("G1", "G2"),
    time = 0,
    dose = 100,
    du = c("mg", "ug")
  )
  o_grp <- PKNCAdata(
    PKNCAconc(d_conc_grp, conc ~ time | timeu, concu = "cu", timeu = "hr"),
    PKNCAdose(d_dose_grp, dose ~ time | timeu, doseu = "du")
  )
  u_grp <- pknca_units_table(o_grp, auto_convert = FALSE)
  expect_false("timeu_ref" %in% names(u_grp))
  cmax_rows <- u_grp[u_grp$PPTESTCD == "cmax", ]
  totdose_rows <- u_grp[u_grp$PPTESTCD == "totdose", ]
  expect_identical(cmax_rows$timeu, c("G1", "G2"))
  expect_identical(cmax_rows$PPORRESU, c("ng/mL", "ug/mL"))
  expect_identical(totdose_rows$timeu, c("G1", "G2"))
  expect_identical(totdose_rows$PPORRESU, c("mg", "ug"))

  # ensure_column_unit_exists prefixes internal columns and avoids collisions
  o_ensured <- ensure_column_unit_exists(o_conc, c("concu", "timeu", "amountu"))
  expect_identical(o_ensured$columns$concu, ".pknca_unit_concu")
  expect_identical(o_ensured$columns$timeu, ".pknca_unit_timeu")
  expect_identical(o_ensured$columns$amountu, ".pknca_unit_amountu")
  expect_identical(ensure_column_unit_exists(o_conc, character(0)), o_conc)

  # pknca_internal_unit_cols handles empty and colliding names
  expect_identical(
    pknca_internal_unit_cols(character(0), character(0)),
    stats::setNames(character(0), character(0))
  )
  expect_identical(
    pknca_internal_unit_cols(c(".pknca_unit_concu"), c("concu", "doseu")),
    c(concu = ".pknca_unit_concu.1", doseu = ".pknca_unit_doseu")
  )
})

test_that("pknca_units_table.PKNCAdata() preserves grouped subject strata with shared unit column", {
  d_conc <- data.frame(
    subject = rep(c(1L, 2L), each = 3),
    time = rep(0:2, 2),
    conc = c(0, 10, 5, 0, 20, 10),
    UNIT = rep(c("ng/mL", "ug/mL"), each = 3)
  )
  d_dose <- data.frame(
    subject = c(1L, 2L),
    time = 0,
    dose = c(100, 50),
    UNIT = c("mg", "ug")
  )
  o <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, concu = "UNIT", timeu = "hr"),
    PKNCAdose(d_dose, dose ~ time | subject, doseu = "UNIT")
  )
  u <- pknca_units_table(o, auto_convert = FALSE)
  expect_false("subject_ref" %in% names(u))
  u_primary <- u

  expect_identical(
    u_primary$subject[u_primary$PPTESTCD == "cmax"],
    c("1", "2")
  )
  expect_identical(
    u_primary$PPORRESU[u_primary$PPTESTCD == "cmax"],
    c("ng/mL", "ug/mL")
  )
  expect_identical(
    u_primary$PPORRESU[u_primary$PPTESTCD == "totdose"],
    c("mg", "ug")
  )
  expect_identical(
    u_primary$PPORRESU[u_primary$PPTESTCD == "vz.obs"],
    c("mg/(ng/mL)", "ug/(ug/mL)")
  )
  expect_identical(
    u_primary$PPORRESU[u_primary$PPTESTCD == "cl.obs"],
    c("mg/(hr*ng/mL)", "ug/(hr*ug/mL)")
  )
})

test_that("pknca_units_table.PKNCAdata() errors on non-unique dose units per group", {
  d_conc <- data.frame(
    subject = 1L,
    time = 0:4,
    conc = c(0, 10, 6, 3, 1),
    UNIT = "ng/mL"
  )
  d_dose_dup <- data.frame(
    subject = 1L,
    time = c(0, 2),
    dose = c(100, 100),
    UNIT = c("mg", "ug")
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "UNIT", timeu = "hr")
  o_dose_dup <- PKNCAdose(d_dose_dup, dose ~ time | subject, doseu = "UNIT")
  d_int <- data.frame(start = 0, end = 4, cmax = TRUE)
  expect_error(
    PKNCAdata(o_conc, o_dose_dup, intervals = d_int),
    class = "pknca_error_units_nonuniform_groups",
    regexp = "Dose units in `UNIT` must be uniform within each group; found multiple values (mg, ug) for: subject=1",
    fixed = TRUE
  )

  # Composite grouping key with custom dose unit column and an NA value reports
  # the dose unit column name, offending values, and first offending group
  d_conc_comp <- data.frame(
    study = rep("A", 4),
    subject = rep(c(1L, 2L), each = 2),
    time = rep(0:1, 2),
    conc = c(0, 5, 0, 6),
    cu = "ng/mL"
  )
  d_dose_comp <- data.frame(
    study = c("A", "A", "A"),
    subject = c(1L, 2L, 2L),
    time = c(0, 0, 1),
    dose = c(10, 10, 10),
    du = c("mg", "mg", NA_character_)
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_comp, conc ~ time | study + subject, concu = "cu", timeu = "hr"),
      PKNCAdose(d_dose_comp, dose ~ time | study + subject, doseu = "du"),
      intervals = data.frame(start = 0, end = 1, cmax = TRUE)
    ),
    class = "pknca_error_units_nonuniform_groups",
    regexp = "Dose units in `du` must be uniform within each group; found multiple values (mg, NA) for: study=A, subject=2",
    fixed = TRUE
  )

  # Repeated doses with identical units collapse cleanly to one row per group
  d_dose_same <- data.frame(
    subject = 1L,
    time = c(0, 2),
    dose = c(100, 100),
    UNIT = c("mg", "mg")
  )
  o_same <- PKNCAdata(
    o_conc,
    PKNCAdose(d_dose_same, dose ~ time | subject, doseu = "UNIT"),
    intervals = d_int
  )
  u_same <- pknca_units_table(o_same, auto_convert = FALSE)
  expect_identical(u_same$PPORRESU[u_same$PPTESTCD == "totdose"], "mg")

  # Single-row data with all-NA unit column returns NULL
  d_conc_na <- data.frame(subject = 1L, time = 0, conc = 5, UNIT = NA_character_)
  d_dose_na <- data.frame(subject = 1L, time = 0, dose = 10, UNIT = NA_character_)
  o_na <- PKNCAdata(
    PKNCAconc(d_conc_na, conc ~ time | subject, concu = "UNIT"),
    PKNCAdose(d_dose_na, dose ~ time | subject, doseu = "UNIT"),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  expect_null(o_na$units)
})

test_that("pknca_error_units_nonuniform_groups names user unit columns, not roles", {
  d_conc <- data.frame(
    subject = 1L,
    time = 0:3,
    conc = c(0, 10, 5, 2),
    cu = c("ng/mL", "ng/mL", "ug/mL", "ug/mL")
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100, du = "mg")
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "cu", timeu = "hr")
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject, doseu = "du")

  err_msg <- expect_error(
    PKNCAdata(o_conc, o_dose),
    class = "pknca_error_units_nonuniform_groups"
  )
  expect_true(
    grepl(
      "subject=1, cu=ng/mL, amountu=NA, timeu=hr, du=mg",
      conditionMessage(err_msg),
      fixed = TRUE
    )
  )
  expect_true(
    grepl(
      "subject=1, cu=ug/mL, amountu=NA, timeu=hr, du=mg",
      conditionMessage(err_msg),
      fixed = TRUE
    )
  )

  # Shared user column name UNIT appears for both conc and dose
  d_conc_u <- d_conc
  names(d_conc_u)[names(d_conc_u) == "cu"] <- "UNIT"
  d_dose_u <- d_dose
  names(d_dose_u)[names(d_dose_u) == "du"] <- "UNIT"
  err_shared <- expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_u, conc ~ time | subject, concu = "UNIT", timeu = "hr"),
      PKNCAdose(d_dose_u, dose ~ time | subject, doseu = "UNIT")
    ),
    class = "pknca_error_units_nonuniform_groups"
  )
  expect_true(
    grepl(
      "subject=1, UNIT=ng/mL, amountu=NA, timeu=hr, UNIT=mg",
      conditionMessage(err_shared),
      fixed = TRUE
    )
  )

  # Without dose data, user conc column name is still preserved
  err_nodose <- expect_error(
    PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, cmax = TRUE)),
    class = "pknca_error_units_nonuniform_groups"
  )
  expect_true(
    grepl(
      "subject=1, cu=ng/mL, amountu=NA, timeu=hr",
      conditionMessage(err_nodose),
      fixed = TRUE
    )
  )
})

test_that("pknca_unit_conversion() validates explicit keys and preserves row count", {
  results <- data.frame(PPORRES = c(1, 2), PPTESTCD = c("cmax", "tmax"))

  # Duplicate keys in units table raise dplyr relationship error
  dup_units <- data.frame(
    PPTESTCD = c("cmax", "cmax", "tmax"),
    PPORRESU = c("ng/mL", "ug/mL", "hr")
  )
  expect_error(
    pknca_unit_conversion(results, units = dup_units),
    class = "dplyr_error_join_relationship_many_to_one",
    regexp = "Row 1 of `x` matches multiple rows in `y`"
  )

  # Missing group key in results raises dplyr missing-column error
  grouped_units <- data.frame(
    analyte = c("A", "B"),
    PPTESTCD = c("cmax", "cmax"),
    PPORRESU = c("ng/mL", "ug/mL")
  )
  expect_error(
    pknca_unit_conversion(results, units = grouped_units),
    regexp = "must be present"
  )

  # Zero-row results preserve 0 rows with PPORRESU added
  empty_results <- data.frame(PPORRES = numeric(0), PPTESTCD = character(0))
  u_valid <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")
  res_empty <- pknca_unit_conversion(empty_results, units = u_valid)
  expect_identical(nrow(res_empty), 0L)
  expect_identical(names(res_empty), c("PPORRES", "PPTESTCD", "PPORRESU"))
})

test_that("whitespace-delimited and compound unit strings compose and convert accurately", {
  # Composed labels without automatic conversion (independent of units package)
  u_space_raw <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg", amountu = "mg", timeu = "hr",
    auto_convert = FALSE
  )
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "cmax"], "ng mL-1")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "vz.obs"], "mg/(ng mL-1)")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "vss.obs"], "mg/(ng mL-1)")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "volpk"], "mg/(ng mL-1)")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "cmax.dn"], "(ng mL-1)/mg")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "cl.obs"], "mg/(hr*ng mL-1)")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "clr.last"], "mg/(hr*ng mL-1)")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "auclast"], "hr*ng mL-1")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "aumclast"], "hr^2*ng mL-1")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "auclast.dn"], "(hr*ng mL-1)/mg")
  expect_identical(u_space_raw$PPORRESU[u_space_raw$PPTESTCD == "aumclast.dn"], "(hr^2*ng mL-1)/mg")

  u_dose_space <- pknca_units_table(
    concu = "ng/mL", doseu = "mg kg-1", amountu = "mg", timeu = "hr",
    auto_convert = FALSE
  )
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "totdose"], "mg kg-1")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "fe"], "mg/(mg kg-1)")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "cmax.dn"], "(ng/mL)/(mg kg-1)")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "vz.obs"], "(mg kg-1)/(ng/mL)")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "auclast.dn"], "(hr*ng/mL)/(mg kg-1)")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "aumclast.dn"], "(hr^2*ng/mL)/(mg kg-1)")
  expect_identical(u_dose_space$PPORRESU[u_dose_space$PPTESTCD == "cl.obs"], "(mg kg-1)/(hr*ng/mL)")

  u_time_compound <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg", amountu = "mg", timeu = "hr/2",
    auto_convert = FALSE
  )
  expect_identical(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "lambda.z"], "1/(hr/2)")
  expect_identical(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "auclast"], "(hr/2)*ng mL-1")
  expect_identical(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "aumclast"], "(hr/2)^2*ng mL-1")
  expect_identical(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "cl.obs"], "mg/((hr/2)*ng mL-1)")
  expect_identical(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "ermax"], "mg/(hr/2)")

  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Verifier example: concu = "ng mL-1", doseu = "mg", timeu = "hr"
  u_space <- pknca_units_table(concu = "ng mL-1", doseu = "mg", timeu = "hr")
  row_vz <- u_space[u_space$PPTESTCD == "vz.obs", ]
  row_vss <- u_space[u_space$PPTESTCD == "vss.obs", ]
  row_cl <- u_space[u_space$PPTESTCD == "cl.obs", ]
  expect_identical(row_vz$PPORRESU, "mg/(ng mL-1)")
  expect_identical(row_vz$PPSTRESU, "L")
  expect_equal(row_vz$conversion_factor, 1e3, tolerance = 1e-12)
  expect_identical(row_vss$PPORRESU, "mg/(ng mL-1)")
  expect_identical(row_vss$PPSTRESU, "L")
  expect_equal(row_vss$conversion_factor, 1e3, tolerance = 1e-12)
  expect_identical(row_cl$PPORRESU, "mg/(hr*ng mL-1)")
  expect_identical(row_cl$PPSTRESU, "L/hr")
  expect_equal(row_cl$conversion_factor, 1e3, tolerance = 1e-12)

  # Equivalence between concu = "ng/mL" and concu = "ng mL-1" across all rows
  u_slash <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr"
  )
  u_space_full <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg", amountu = "mg", timeu = "hr"
  )
  expect_identical(u_space_full$PPTESTCD, u_slash$PPTESTCD)
  expect_equal(
    u_space_full$conversion_factor,
    u_slash$conversion_factor,
    tolerance = 1e-12
  )

  u_slash_pref <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
    concu_pref = "ug/mL", timeu_pref = "min"
  )
  u_space_pref <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg", amountu = "mg", timeu = "hr",
    concu_pref = "ug/mL", timeu_pref = "min"
  )
  expect_identical(u_space_pref$PPTESTCD, u_slash_pref$PPTESTCD)
  expect_equal(
    u_space_pref$conversion_factor,
    u_slash_pref$conversion_factor,
    tolerance = 1e-12
  )

  # Every composed label parses with units::as_units() to the intended dimension
  u_ref_kg <- pknca_units_table(
    concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr",
    auto_convert = FALSE
  )
  u_both_space <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg kg-1", amountu = "mg", timeu = "hr",
    auto_convert = FALSE
  )
  non_udunits <- c("unitless", "count")
  for (tbl in list(u_dose_space, u_both_space)) {
    check_idx <- which(!(tbl$PPORRESU %in% non_udunits))
    for (idx in check_idx) {
      param <- tbl$PPTESTCD[idx]
      u_got <- units::as_units(tbl$PPORRESU[idx])
      u_exp <- units::as_units(u_ref_kg$PPORRESU[u_ref_kg$PPTESTCD == param])
      expect_equal(
        as.numeric(units::set_units(u_got, units(u_exp), mode = "standard")),
        1,
        tolerance = 1e-12,
        info = paste(param, tbl$PPORRESU[idx])
      )
    }
  }

  # Compound timeu = "hr/2" parses to exact half-hour dimensions
  expect_equal(
    as.numeric(units::set_units(
      units::as_units(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "auclast"]),
      "hr*ng/mL",
      mode = "standard"
    )),
    0.5,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(units::set_units(
      units::as_units(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "aumclast"]),
      "hr^2*ng/mL",
      mode = "standard"
    )),
    0.25,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(units::set_units(
      units::as_units(u_time_compound$PPORRESU[u_time_compound$PPTESTCD == "cl.obs"]),
      "L/hr",
      mode = "standard"
    )),
    2e3,
    tolerance = 1e-12
  )

  # Non-bare volumeu_pref stays unwrapped standalone and wrapped in quotients
  u_cm3 <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
    volumeu_pref = "cm3"
  )
  expect_identical(u_cm3$PPSTRESU[u_cm3$PPTESTCD == "vz.obs"], "cm3")
  expect_equal(
    u_cm3$conversion_factor[u_cm3$PPTESTCD == "vz.obs"],
    1e6,
    tolerance = 1e-12
  )
  expect_identical(u_cm3$PPSTRESU[u_cm3$PPTESTCD == "volpk"], "cm3")
  expect_identical(u_cm3$PPSTRESU[u_cm3$PPTESTCD == "cl.obs"], "cm3/hr")
  expect_equal(
    u_cm3$conversion_factor[u_cm3$PPTESTCD == "cl.obs"],
    1e6,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(units::set_units(units::as_units("cm3/hr"), "mL/hr", mode = "standard")),
    1,
    tolerance = 1e-12
  )

  u_cm3_kg <- pknca_units_table(
    concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr",
    volumeu_pref = "cm3"
  )
  expect_identical(u_cm3_kg$PPSTRESU[u_cm3_kg$PPTESTCD == "vz.obs"], "cm3/kg")
  expect_identical(u_cm3_kg$PPSTRESU[u_cm3_kg$PPTESTCD == "cl.obs"], "cm3/kg/hr")
  expect_equal(
    as.numeric(units::set_units(units::as_units("cm3/kg/hr"), "mL/kg/hr", mode = "standard")),
    1,
    tolerance = 1e-12
  )
})

test_that("unit strings with '.' products and per-kg doses written with exponents compose and convert like '/'", {
  u_dot <- pknca_units_table(
    concu = "ng.mL-1", doseu = "mg", amountu = "mg", timeu = "hr"
  )
  u_slash <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr"
  )
  expect_identical(
    u_dot$PPORRESU[u_dot$PPTESTCD == "vz.obs"], "mg/(ng.mL-1)"
  )
  for (param in c("vz.obs", "vss.obs", "cl.obs", "volpk")) {
    expect_identical(
      u_dot$PPSTRESU[u_dot$PPTESTCD == param],
      u_slash$PPSTRESU[u_slash$PPTESTCD == param],
      info = param
    )
    expect_equal(
      u_dot$conversion_factor[u_dot$PPTESTCD == param],
      u_slash$conversion_factor[u_slash$PPTESTCD == param],
      tolerance = 1e-12,
      info = param
    )
  }

  # A dose per kg written with a negative exponent converts to mL/kg and
  # mL/kg/hr, the same as one written with "/"
  u_kg_exp <- pknca_units_table(
    concu = "ng/mL", doseu = "mg kg-1", amountu = "mg", timeu = "hr"
  )
  u_kg_slash <- pknca_units_table(
    concu = "ng/mL", doseu = "mg/kg", amountu = "mg", timeu = "hr"
  )
  for (param in c("vz.obs", "vss.obs", "cl.obs")) {
    expect_identical(
      u_kg_exp$PPSTRESU[u_kg_exp$PPTESTCD == param],
      u_kg_slash$PPSTRESU[u_kg_slash$PPTESTCD == param],
      info = param
    )
    expect_equal(
      u_kg_exp$conversion_factor[u_kg_exp$PPTESTCD == param],
      u_kg_slash$conversion_factor[u_kg_slash$PPTESTCD == param],
      tolerance = 1e-12,
      info = param
    )
  }
  expect_identical(
    u_kg_exp$PPSTRESU[u_kg_exp$PPTESTCD == "cl.obs"], "mL/kg/hr"
  )
  # A dose that is not per kg is not weight-based
  u_mg <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr"
  )
  expect_identical(u_mg$PPSTRESU[u_mg$PPTESTCD == "cl.obs"], "L/hr")
})

test_that("pknca_units_split() separates numerator and denominator factors", {
  expect_identical(
    pknca_units_split("ng/mL"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("ng mL-1"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("ng.mL-1"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("ng mL^-1"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("(ng/mL)"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("mg/kg/day"),
    list(numerator = "mg", denominator = c("kg", "day"))
  )
  expect_identical(
    pknca_units_split("mg kg-1 day-1"),
    list(numerator = "mg", denominator = c("kg", "day"))
  )
  expect_identical(
    pknca_units_split("hr*ng/mL"),
    list(numerator = c("hr", "ng"), denominator = "mL")
  )
  expect_identical(
    pknca_units_split("(hr^2)*ug/L"),
    list(numerator = c("hr^2", "ug"), denominator = "L")
  )
  expect_identical(
    pknca_units_split("ng eq/mL"),
    list(numerator = c("ng", "eq"), denominator = "mL")
  )
  expect_identical(
    pknca_units_split("1/hr"),
    list(numerator = "1", denominator = "hr")
  )
  expect_identical(
    pknca_units_split("%"),
    list(numerator = "%", denominator = character(0))
  )
  expect_identical(
    pknca_units_split("fraction"),
    list(numerator = "fraction", denominator = character(0))
  )
  expect_identical(
    pknca_units_split(""),
    list(numerator = character(0), denominator = character(0))
  )
  expect_identical(
    pknca_units_split(NA_character_),
    list(numerator = character(0), denominator = character(0))
  )
  expect_identical(
    pknca_units_split("   "),
    list(numerator = character(0), denominator = character(0))
  )
  expect_identical(
    pknca_units_split("*"),
    list(numerator = character(0), denominator = character(0))
  )
  expect_identical(
    pknca_units_split("."),
    list(numerator = character(0), denominator = character(0))
  )
  expect_identical(
    pknca_units_split("ng^1 mL-1"),
    list(numerator = "ng", denominator = "mL")
  )
  expect_identical(
    pknca_units_split("mg+1/kg^+1"),
    list(numerator = "mg", denominator = "kg")
  )

  # Parenthesized groups, nested divisions, and exponents
  expect_identical(
    pknca_units_split("(hr/2)*ng/mL"),
    list(numerator = c("hr", "ng"), denominator = c("2", "mL"))
  )
  expect_identical(
    pknca_units_split("(hr/2)*ng mL-1"),
    list(numerator = c("hr", "ng"), denominator = c("2", "mL"))
  )
  expect_identical(
    pknca_units_split("(hr/2)^2*ng/mL"),
    list(numerator = c("hr^2", "ng"), denominator = c("2^2", "mL"))
  )
  expect_identical(
    pknca_units_split("(ng/mL)*hr"),
    list(numerator = c("ng", "hr"), denominator = "mL")
  )
  expect_identical(
    pknca_units_split("ng/mL*hr"),
    list(numerator = c("ng", "hr"), denominator = "mL")
  )
  expect_identical(
    pknca_units_split("mg/(ng/mL)"),
    list(numerator = c("mg", "mL"), denominator = "ng")
  )
  expect_identical(
    pknca_units_split("mg/(kg*day)"),
    list(numerator = "mg", denominator = c("kg", "day"))
  )
  expect_identical(
    pknca_units_split("mg/(day/kg)"),
    list(numerator = c("mg", "kg"), denominator = "day")
  )
  expect_identical(
    pknca_units_split("mg/day kg-1"),
    list(numerator = "mg", denominator = c("day", "kg"))
  )
  expect_identical(
    pknca_units_split("mg/kg-1"),
    list(numerator = c("mg", "kg"), denominator = character(0))
  )
  expect_identical(
    pknca_units_split("mg kg-2"),
    list(numerator = "mg", denominator = "kg2")
  )
  expect_identical(
    pknca_units_split("mg kg^-2"),
    list(numerator = "mg", denominator = "kg^2")
  )
  expect_identical(
    pknca_units_split("mg/(kg)^2"),
    list(numerator = "mg", denominator = "kg^2")
  )
  expect_identical(
    pknca_units_split("mg (kg)-2"),
    list(numerator = "mg", denominator = "kg2")
  )
  expect_identical(
    pknca_units_split("(ng/mL)^-1"),
    list(numerator = "mL", denominator = "ng")
  )
  expect_identical(
    pknca_units_split("ng/0.1 mL"),
    list(numerator = "ng", denominator = c("0.1", "mL"))
  )
  expect_identical(
    pknca_units_split("mg/100 kg"),
    list(numerator = "mg", denominator = c("100", "kg"))
  )
  expect_identical(
    pknca_units_split("-1"),
    list(numerator = "-1", denominator = character(0))
  )
  expect_identical(
    pknca_units_split("1e-3 g/mL"),
    list(numerator = c("1e-3", "g"), denominator = "mL")
  )
  expect_error(pknca_units_split(character(0)))
  expect_error(pknca_units_split(c("ng/mL", "mg/kg")))
  expect_error(pknca_units_split(1))
})

test_that("pknca_units_amount_basis() and mr.* handle whitespace, dots, and parenthesized time units", {
  expect_identical(pknca_units_amount_basis("ng mL-1"), "g")
  expect_identical(pknca_units_amount_basis("ng.mL-1"), "g")
  expect_identical(pknca_units_amount_basis("ng mL^-1"), "g")
  expect_identical(pknca_units_amount_basis("nmol L-1"), "mol")
  expect_identical(pknca_units_amount_basis("(hr/2)*ng/mL"), "g")
  expect_identical(pknca_units_amount_basis("(hr/2)*ng mL-1"), "g")
  expect_identical(pknca_units_amount_basis("(hr/2)^2*ng/mL"), "g")
  expect_identical(pknca_units_amount_basis("(hr^2)*ug/L"), "g")
  expect_identical(pknca_units_amount_basis("ng.mL"), NA_character_)
  expect_identical(pknca_units_amount_basis("ng eq/mL"), NA_character_)
  expect_identical(pknca_units_amount_basis(""), NA_character_)
  expect_identical(pknca_units_amount_basis(NA_character_), NA_character_)

  u_half_hr <- pknca_units_table(
    concu = "ng mL-1", doseu = "mg", timeu = "hr/2", auto_convert = FALSE
  )
  expect_identical(u_half_hr$PPORRESU[u_half_hr$PPTESTCD == "mr.cmax"], "g/g")
  expect_identical(
    u_half_hr$PPORRESU[u_half_hr$PPTESTCD == "mr.auclast"],
    "g/g"
  )
})

test_that("pknca_units_auto_conversions() detects per-kg doses accurately", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  per_kg_doses <- list(
    list(doseu = "mg/kg", factor = 1e6),
    list(doseu = "mg kg-1", factor = 1e6),
    list(doseu = "mg.kg-1", factor = 1e6),
    list(doseu = "ug/kg", factor = 1e3)
  )
  for (case in per_kg_doses) {
    tbl <- pknca_units_table(
      concu = "ng/mL", doseu = case$doseu, timeu = "hr"
    )
    expect_identical(
      tbl$PPSTRESU[tbl$PPTESTCD == "vz.obs"], "mL/kg", info = case$doseu
    )
    expect_identical(
      tbl$PPSTRESU[tbl$PPTESTCD == "cl.obs"], "mL/kg/hr", info = case$doseu
    )
    expect_equal(
      tbl$conversion_factor[tbl$PPTESTCD == "vz.obs"],
      case$factor,
      tolerance = 1e-12,
      info = case$doseu
    )
  }

  # A dose in mg or kg (not per kg) converts to L and L/hr
  for (doseu in c("mg", "kg")) {
    tbl <- pknca_units_table(concu = "ng/mL", doseu = doseu, timeu = "hr")
    expect_identical(tbl$PPSTRESU[tbl$PPTESTCD == "vz.obs"], "L", info = doseu)
    expect_identical(
      tbl$PPSTRESU[tbl$PPTESTCD == "cl.obs"], "L/hr", info = doseu
    )
  }

  # Compound or non-unitary per-kg doses produce no volume/clearance conversion
  for (doseu in c("mg/(kg*day)", "mg kg-2", "mg/(day/kg)", "mg/kg-1")) {
    tbl_raw <- pknca_units_table(
      concu = "ng/mL", doseu = doseu, timeu = "hr", auto_convert = FALSE
    )
    ac <- pknca_units_auto_conversions(
      units = tbl_raw, doseu = doseu, timeu = "hr"
    )
    expect_identical(nrow(ac), 0L, info = doseu)
    tbl <- pknca_units_table(concu = "ng/mL", doseu = doseu, timeu = "hr")
    expect_false("PPSTRESU" %in% names(tbl), info = doseu)
  }
})

test_that("converting fraction to % leaves ratio parameters untouched", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  u <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr",
    conversions = data.frame(PPORRESU = "fraction", PPSTRESU = "%")
  )
  for (param in c("span.ratio", "ptr", "ratio.cmax", "ratio.auclast")) {
    row <- u[u$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "unitless", info = param)
    expect_identical(row$PPSTRESU, "unitless", info = param)
    expect_equal(row$conversion_factor, 1, info = param)
  }
  for (param in c("mr.cmax", "mr.auclast")) {
    row <- u[u$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "g/g", info = param)
    expect_identical(row$PPSTRESU, "g/g", info = param)
    expect_equal(row$conversion_factor, 1, info = param)
  }
  for (param in c("f.last", "f.all", "f.inf.obs", "f.inf.pred")) {
    row <- u[u$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "fraction", info = param)
    expect_identical(row$PPSTRESU, "%", info = param)
    expect_equal(row$conversion_factor, 100, info = param)
  }
  # fe has unit_type = "amount_dose" (PPORRESU = "mg/mg"); automatic conversion
  # yields "fraction" (factor 1) and an explicit "mg/mg" -> "%" conversion
  # yields "%" (factor 100) without touching ratio parameters
  row_fe <- u[u$PPTESTCD == "fe", ]
  expect_identical(row_fe$PPORRESU, "mg/mg")
  expect_identical(row_fe$PPSTRESU, "fraction")
  expect_equal(row_fe$conversion_factor, 1)

  u_fe_pct <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr",
    conversions = data.frame(PPORRESU = "mg/mg", PPSTRESU = "%")
  )
  expect_identical(u_fe_pct$PPSTRESU[u_fe_pct$PPTESTCD == "fe"], "%")
  expect_equal(u_fe_pct$conversion_factor[u_fe_pct$PPTESTCD == "fe"], 100)
  expect_identical(
    u_fe_pct$PPSTRESU[u_fe_pct$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_equal(u_fe_pct$conversion_factor[u_fe_pct$PPTESTCD == "span.ratio"], 1)
  expect_identical(u_fe_pct$PPSTRESU[u_fe_pct$PPTESTCD == "ptr"], "unitless")
  expect_equal(u_fe_pct$conversion_factor[u_fe_pct$PPTESTCD == "ptr"], 1)

  # Same with auto_convert = FALSE
  u_no_auto <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr",
    conversions = data.frame(PPORRESU = "fraction", PPSTRESU = "%"),
    auto_convert = FALSE
  )
  expect_identical(
    u_no_auto$PPSTRESU[u_no_auto$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_equal(
    u_no_auto$conversion_factor[u_no_auto$PPTESTCD == "span.ratio"],
    1
  )
  expect_identical(u_no_auto$PPSTRESU[u_no_auto$PPTESTCD == "ptr"], "unitless")
  expect_equal(u_no_auto$conversion_factor[u_no_auto$PPTESTCD == "ptr"], 1)
  expect_identical(u_no_auto$PPSTRESU[u_no_auto$PPTESTCD == "f.last"], "%")
  expect_equal(u_no_auto$conversion_factor[u_no_auto$PPTESTCD == "f.last"], 100)
  expect_identical(u_no_auto$PPORRESU[u_no_auto$PPTESTCD == "fe"], "mg/mg")
  expect_identical(u_no_auto$PPSTRESU[u_no_auto$PPTESTCD == "fe"], "mg/mg")
  expect_equal(u_no_auto$conversion_factor[u_no_auto$PPTESTCD == "fe"], 1)

  # Default (no conversions) units table assigns unitless to ratios and
  # fraction to bioavailability while leaving other parameter types as expected
  u_default <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr"
  )
  expect_identical(
    u_default$PPORRESU[u_default$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_identical(
    u_default$PPSTRESU[u_default$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_equal(
    u_default$conversion_factor[u_default$PPTESTCD == "span.ratio"],
    1
  )
  expect_identical(u_default$PPORRESU[u_default$PPTESTCD == "ptr"], "unitless")
  expect_identical(u_default$PPSTRESU[u_default$PPTESTCD == "ptr"], "unitless")
  expect_equal(u_default$conversion_factor[u_default$PPTESTCD == "ptr"], 1)
  expect_identical(
    u_default$PPORRESU[u_default$PPTESTCD == "ratio.cmax"],
    "unitless"
  )
  expect_identical(
    u_default$PPORRESU[u_default$PPTESTCD == "mr.cmax"],
    "g/g"
  )
  expect_identical(
    u_default$PPORRESU[u_default$PPTESTCD == "f.last"],
    "fraction"
  )
  expect_identical(u_default$PPORRESU[u_default$PPTESTCD == "fe"], "mg/mg")
  expect_identical(u_default$PPSTRESU[u_default$PPTESTCD == "fe"], "fraction")
  expect_identical(u_default$PPORRESU[u_default$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(u_default$PPSTRESU[u_default$PPTESTCD == "vz.obs"], "L")
  expect_identical(u_default$PPSTRESU[u_default$PPTESTCD == "cl.obs"], "L/hr")
  expect_identical(u_default$PPORRESU[u_default$PPTESTCD == "swing"], "%")
  expect_identical(u_default$PPORRESU[u_default$PPTESTCD == "deg.fluc"], "%")

  # Degenerate call with no units supplied
  u_empty <- pknca_units_table()
  expect_identical(
    u_empty$PPORRESU[u_empty$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_identical(u_empty$PPORRESU[u_empty$PPTESTCD == "ptr"], "unitless")
  expect_identical(
    u_empty$PPORRESU[u_empty$PPTESTCD == "ratio.cmax"],
    "unitless"
  )
  expect_identical(
    u_empty$PPORRESU[u_empty$PPTESTCD == "mr.cmax"],
    "unitless"
  )
  expect_identical(u_empty$PPORRESU[u_empty$PPTESTCD == "f.last"], "fraction")
})

test_that("converting unitless to % without conversion_factor converts ratios and unitless parameters", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Activity concentration units give mr.* no mass/molar basis, so mr.* stays
  # unitless and converts alongside the other unitless parameters
  u_activity <- pknca_units_table(
    concu = "IU/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr",
    conversions = data.frame(PPORRESU = "unitless", PPSTRESU = "%")
  )
  unitless_targets <- c(
    "span.ratio", "ptr", "ratio.cmax", "mr.cmax", "mr.auclast", "r.squared"
  )
  for (param in unitless_targets) {
    row <- u_activity[u_activity$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "unitless", info = param)
    expect_identical(row$PPSTRESU, "%", info = param)
    expect_equal(row$conversion_factor, 100, info = param)
  }
  expect_identical(u_activity$PPSTRESU[u_activity$PPTESTCD == "f.last"], "fraction")
  expect_equal(u_activity$conversion_factor[u_activity$PPTESTCD == "f.last"], 1)
  expect_identical(u_activity$PPSTRESU[u_activity$PPTESTCD == "fe"], "fraction")
  expect_equal(u_activity$conversion_factor[u_activity$PPTESTCD == "fe"], 1)

  # Mass concentration units give mr.* PPORRESU = "g/g" and still apply the
  # unitless -> % conversion to mr.* as well as the other unitless parameters
  u_mass <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    amountu = "mg",
    timeu = "hr",
    conversions = data.frame(PPORRESU = "unitless", PPSTRESU = "%")
  )
  for (param in c("span.ratio", "ptr", "ratio.cmax", "r.squared")) {
    row <- u_mass[u_mass$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "unitless", info = param)
    expect_identical(row$PPSTRESU, "%", info = param)
    expect_equal(row$conversion_factor, 100, info = param)
  }
  row_mr <- u_mass[u_mass$PPTESTCD == "mr.cmax", ]
  expect_identical(row_mr$PPORRESU, "g/g")
  expect_identical(row_mr$PPSTRESU, "%")
  expect_equal(row_mr$conversion_factor, 100)
  expect_identical(u_mass$PPSTRESU[u_mass$PPTESTCD == "f.last"], "fraction")
  expect_equal(u_mass$conversion_factor[u_mass$PPTESTCD == "f.last"], 1)
  expect_identical(u_mass$PPSTRESU[u_mass$PPTESTCD == "fe"], "fraction")
  expect_equal(u_mass$conversion_factor[u_mass$PPTESTCD == "fe"], 1)

  # Degenerate call with no base units supplied
  u_no_base <- pknca_units_table(
    conversions = data.frame(PPORRESU = "unitless", PPSTRESU = "%")
  )
  for (param in unitless_targets) {
    row <- u_no_base[u_no_base$PPTESTCD == param, ]
    expect_identical(row$PPORRESU, "unitless", info = param)
    expect_identical(row$PPSTRESU, "%", info = param)
    expect_equal(row$conversion_factor, 100, info = param)
  }
  expect_identical(u_no_base$PPSTRESU[u_no_base$PPTESTCD == "f.last"], "fraction")
  expect_equal(u_no_base$conversion_factor[u_no_base$PPTESTCD == "f.last"], 1)

  # Secondary ratio across different mass units with unitless -> % (no factor)
  units_diff <- rbind(
    cbind(
      analyte = "parent",
      pknca_units_table(
        concu = "ng/mL", timeu = "hr",
        conversions = data.frame(PPORRESU = "unitless", PPSTRESU = "%")
      )
    ),
    cbind(
      analyte = "M1",
      pknca_units_table(
        concu = "ug/mL", timeu = "hr",
        conversions = data.frame(PPORRESU = "unitless", PPSTRESU = "%")
      )
    )
  )
  d_ratio <- mr_units_results(units_diff, "ratio.cmax")
  expect_identical(d_ratio$PPORRESU, "(ug/mL)/(ng/mL)")
  expect_identical(d_ratio$PPSTRESU, "%")
  expect_equal(d_ratio$PPSTRES, 40000)
})

test_that("only bioavailability parameters are registered with unit_type fraction", {
  allowed_fraction <- c(
    "f.last", "f.all", "f.int.last", "f.int.all",
    "f.inf.obs", "f.inf.pred", "f.int.inf.obs", "f.int.inf.pred",
    "f.obs", "f.pred", "f.int.obs", "f.int.pred"
  )
  fraction_params <- pknca_find_units_param("fraction")
  expect_setequal(fraction_params, allowed_fraction)

  unitless_params <- pknca_find_units_param("unitless")
  expect_true(all(c("span.ratio", "ptr") %in% unitless_params))
  ratio_params <- grep("^ratio\\.", names(get.interval.cols()), value = TRUE)
  mr_params <- grep("^mr\\.", names(get.interval.cols()), value = TRUE)
  expect_true(length(ratio_params) > 0L)
  expect_true(length(mr_params) > 0L)
  expect_true(all(ratio_params %in% unitless_params))
  expect_true(all(mr_params %in% unitless_params))
  expect_identical(get.interval.cols()[["fe"]]$unit_type, "amount_dose")
})

test_that("preferred and automatic unit conversions are keyed by PPTESTCD + PPORRESU", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Tissue concentration ng/mg with doseu_pref = "ug": cmax stays ng/mg (1)
  u_dose_pref_no_auto <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    doseu_pref = "ug", auto_convert = FALSE
  )
  expect_identical(
    u_dose_pref_no_auto$PPSTRESU[u_dose_pref_no_auto$PPTESTCD == "cmax"],
    "ng/mg"
  )
  expect_equal(
    u_dose_pref_no_auto$conversion_factor[
      u_dose_pref_no_auto$PPTESTCD == "cmax"
    ],
    1
  )
  expect_identical(
    u_dose_pref_no_auto$PPSTRESU[u_dose_pref_no_auto$PPTESTCD == "fe"],
    "ng/ug"
  )
  expect_equal(
    u_dose_pref_no_auto$conversion_factor[u_dose_pref_no_auto$PPTESTCD == "fe"],
    0.001
  )

  # With default auto_convert = TRUE, cmax still stays ng/mg (1) while fe
  # converts automatically to fraction (1e-6)
  u_dose_pref <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    doseu_pref = "ug"
  )
  expect_identical(
    u_dose_pref$PPSTRESU[u_dose_pref$PPTESTCD == "cmax"],
    "ng/mg"
  )
  expect_equal(
    u_dose_pref$conversion_factor[u_dose_pref$PPTESTCD == "cmax"],
    1
  )
  expect_identical(
    u_dose_pref$PPSTRESU[u_dose_pref$PPTESTCD == "fe"],
    "fraction"
  )
  expect_equal(
    u_dose_pref$conversion_factor[u_dose_pref$PPTESTCD == "fe"],
    1e-6
  )

  # With both concu_pref = "ug/g" and doseu_pref = "ug": no duplicate-PPORRESU
  # error; cmax converts to ug/g (1), and fe converts to ng/ug (0.001) without
  # auto_convert or to fraction (1e-6) with auto_convert
  u_both_no_auto <- expect_no_error(
    pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      concu_pref = "ug/g", doseu_pref = "ug", auto_convert = FALSE
    )
  )
  expect_identical(
    u_both_no_auto$PPSTRESU[u_both_no_auto$PPTESTCD == "cmax"],
    "ug/g"
  )
  expect_equal(
    u_both_no_auto$conversion_factor[u_both_no_auto$PPTESTCD == "cmax"],
    1
  )
  expect_identical(
    u_both_no_auto$PPSTRESU[u_both_no_auto$PPTESTCD == "fe"],
    "ng/ug"
  )
  expect_equal(
    u_both_no_auto$conversion_factor[u_both_no_auto$PPTESTCD == "fe"],
    0.001
  )

  u_both_auto <- expect_no_error(
    pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      concu_pref = "ug/g", doseu_pref = "ug"
    )
  )
  expect_identical(
    u_both_auto$PPSTRESU[u_both_auto$PPTESTCD == "cmax"],
    "ug/g"
  )
  expect_equal(
    u_both_auto$conversion_factor[u_both_auto$PPTESTCD == "cmax"],
    1
  )
  expect_identical(
    u_both_auto$PPSTRESU[u_both_auto$PPTESTCD == "fe"],
    "fraction"
  )
  expect_equal(
    u_both_auto$conversion_factor[u_both_auto$PPTESTCD == "fe"],
    1e-6
  )

  # concu = "%" with concu_pref = "fraction": only concentration parameters
  # convert, while percentage parameters stay "%"
  u_pct <- pknca_units_table(
    concu = "%", doseu = "mg", amountu = "ng", timeu = "h",
    concu_pref = "fraction"
  )
  expect_identical(u_pct$PPSTRESU[u_pct$PPTESTCD == "cmax"], "fraction")
  expect_equal(u_pct$conversion_factor[u_pct$PPTESTCD == "cmax"], 0.01)
  for (param in c("aucpext.inf.obs", "deg.fluc", "swing")) {
    expect_identical(
      u_pct$PPSTRESU[u_pct$PPTESTCD == param], "%", info = param
    )
    expect_equal(
      u_pct$conversion_factor[u_pct$PPTESTCD == param], 1, info = param
    )
  }

  # Per-kg dose with amountu = "mg/kg": clearance converts to mL/kg/h while
  # renal clearance stays unconverted even though both share the same PPORRESU
  u_kg_same <- pknca_units_table(
    concu = "ng/mL", doseu = "mg/kg", amountu = "mg/kg", timeu = "h"
  )
  expect_identical(
    u_kg_same$PPORRESU[u_kg_same$PPTESTCD == "cl.obs"],
    "(mg/kg)/(h*ng/mL)"
  )
  expect_identical(
    u_kg_same$PPORRESU[u_kg_same$PPTESTCD == "clr.last"],
    "(mg/kg)/(h*ng/mL)"
  )
  expect_identical(
    u_kg_same$PPSTRESU[u_kg_same$PPTESTCD == "cl.obs"],
    "mL/kg/h"
  )
  expect_equal(
    u_kg_same$conversion_factor[u_kg_same$PPTESTCD == "cl.obs"],
    1e6
  )
  expect_identical(
    u_kg_same$PPSTRESU[u_kg_same$PPTESTCD == "clr.last"],
    "(mg/kg)/(h*ng/mL)"
  )
  expect_equal(
    u_kg_same$conversion_factor[u_kg_same$PPTESTCD == "clr.last"],
    1
  )
})

test_that("user conversions support optional PPTESTCD column and precedence", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Keyed row converts only fe and leaves cmax in ng/mg
  u_fe_only <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    conversions = data.frame(
      PPTESTCD = "fe", PPORRESU = "ng/mg", PPSTRESU = "fraction"
    ),
    auto_convert = FALSE
  )
  expect_identical(
    u_fe_only$PPSTRESU[u_fe_only$PPTESTCD == "fe"],
    "fraction"
  )
  expect_equal(
    u_fe_only$conversion_factor[u_fe_only$PPTESTCD == "fe"],
    1e-6
  )
  expect_identical(
    u_fe_only$PPSTRESU[u_fe_only$PPTESTCD == "cmax"],
    "ng/mg"
  )
  expect_equal(
    u_fe_only$conversion_factor[u_fe_only$PPTESTCD == "cmax"],
    1
  )

  # Keyed row for cmax does not block automatic conversion of fe
  u_cmax_only <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    conversions = data.frame(
      PPTESTCD = "cmax", PPORRESU = "ng/mg", PPSTRESU = "ug/g"
    ),
    auto_convert = TRUE
  )
  expect_identical(
    u_cmax_only$PPSTRESU[u_cmax_only$PPTESTCD == "cmax"],
    "ug/g"
  )
  expect_equal(
    u_cmax_only$conversion_factor[u_cmax_only$PPTESTCD == "cmax"],
    1
  )
  expect_identical(
    u_cmax_only$PPSTRESU[u_cmax_only$PPTESTCD == "fe"],
    "fraction"
  )
  expect_equal(
    u_cmax_only$conversion_factor[u_cmax_only$PPTESTCD == "fe"],
    1e-6
  )

  # Unkeyed row (absent PPTESTCD or NA PPTESTCD) converts every parameter with
  # that PPORRESU
  for (conv_unkeyed in list(
    data.frame(PPORRESU = "ng/mg", PPSTRESU = "ug/g"),
    data.frame(PPTESTCD = NA, PPORRESU = "ng/mg", PPSTRESU = "ug/g"),
    data.frame(PPTESTCD = NA_character_, PPORRESU = "ng/mg", PPSTRESU = "ug/g")
  )) {
    u_unkeyed <- pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = conv_unkeyed,
      auto_convert = FALSE
    )
    expect_identical(
      u_unkeyed$PPSTRESU[u_unkeyed$PPTESTCD == "cmax"],
      "ug/g"
    )
    expect_equal(
      u_unkeyed$conversion_factor[u_unkeyed$PPTESTCD == "cmax"],
      1
    )
    expect_identical(
      u_unkeyed$PPSTRESU[u_unkeyed$PPTESTCD == "fe"],
      "ug/g"
    )
    expect_equal(
      u_unkeyed$conversion_factor[u_unkeyed$PPTESTCD == "fe"],
      1
    )
  }

  # Keyed row overrides unkeyed row with the same PPORRESU, regardless of row
  # order
  conv_unkeyed_first <- data.frame(
    PPTESTCD = c(NA, "fe"),
    PPORRESU = c("ng/mg", "ng/mg"),
    PPSTRESU = c("ug/g", "fraction")
  )
  conv_keyed_first <- conv_unkeyed_first[c(2, 1), ]
  for (conv_mixed in list(conv_unkeyed_first, conv_keyed_first)) {
    u_mixed <- pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = conv_mixed,
      auto_convert = FALSE
    )
    expect_identical(u_mixed$PPSTRESU[u_mixed$PPTESTCD == "cmax"], "ug/g")
    expect_equal(u_mixed$conversion_factor[u_mixed$PPTESTCD == "cmax"], 1)
    expect_identical(u_mixed$PPSTRESU[u_mixed$PPTESTCD == "fe"], "fraction")
    expect_equal(u_mixed$conversion_factor[u_mixed$PPTESTCD == "fe"], 1e-6)
  }

  # Keyed user row overrides both preferred and automatic conversions
  u_override_all <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    doseu_pref = "ug",
    conversions = data.frame(
      PPTESTCD = "fe", PPORRESU = "ng/mg", PPSTRESU = "%"
    ),
    auto_convert = TRUE
  )
  expect_identical(
    u_override_all$PPSTRESU[u_override_all$PPTESTCD == "fe"],
    "%"
  )
  expect_equal(
    u_override_all$conversion_factor[u_override_all$PPTESTCD == "fe"],
    1e-4
  )
  expect_identical(
    u_override_all$PPSTRESU[u_override_all$PPTESTCD == "cmax"],
    "ng/mg"
  )
  expect_equal(
    u_override_all$conversion_factor[u_override_all$PPTESTCD == "cmax"],
    1
  )

  # Empty conversions data.frame with PPTESTCD column behaves like empty
  u_empty_conv <- pknca_units_table(
    concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
    conversions = data.frame(
      PPTESTCD = character(), PPORRESU = character(), PPSTRESU = character()
    ),
    auto_convert = FALSE
  )
  expect_identical(names(u_empty_conv), c("PPORRESU", "PPTESTCD"))

  # Degenerate pknca_units_auto_conversions() inputs: empty and all-NA PPORRESU
  expect_identical(
    pknca_units_auto_conversions(
      units = data.frame(PPTESTCD = character(), PPORRESU = character()),
      doseu = "mg", timeu = "hr"
    ),
    data.frame(
      PPTESTCD = character(),
      PPORRESU = character(),
      PPSTRESU = character(),
      conversion_factor = numeric()
    )
  )
  expect_identical(
    pknca_units_auto_conversions(
      units = data.frame(PPTESTCD = "fe", PPORRESU = NA_character_),
      doseu = "mg", timeu = "hr"
    ),
    data.frame(
      PPTESTCD = character(),
      PPORRESU = character(),
      PPSTRESU = character(),
      conversion_factor = numeric()
    )
  )
})

test_that("keyed conversions validate duplicates, unknown PPTESTCD, and unmatched rows", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Duplicated keyed (PPTESTCD, PPORRESU)
  expect_error(
    pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = data.frame(
        PPTESTCD = c("fe", "fe"),
        PPORRESU = c("ng/mg", "ng/mg"),
        PPSTRESU = c("fraction", "%")
      )
    ),
    class = "pknca_error_units_pporresu_duplicated",
    regexp = "^conversions must not have duplicated PPTESTCD and PPORRESU values$"
  )

  # Duplicated unkeyed PPORRESU
  expect_error(
    pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = data.frame(
        PPORRESU = c("ng/mg", "ng/mg"),
        PPSTRESU = c("ug/g", "fraction")
      )
    ),
    class = "pknca_error_units_pporresu_duplicated",
    regexp = "^conversions\\$PPORRESU must not have duplicated values$"
  )

  # Unknown PPTESTCD
  expect_error(
    pknca_units_table(
      concu = "ng/mg", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = data.frame(
        PPTESTCD = "not_a_param", PPORRESU = "ng/mg", PPSTRESU = "ug/g"
      )
    ),
    class = "pknca_error_invalid_param_name",
    regexp = "^not_a_param is not a valid PKNCA parameter name$"
  )

  # Unmatched keyed row (PPORRESU exists for cmax, but not for fe) warns
  expect_warning(
    u_unmatched <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h",
      conversions = data.frame(
        PPTESTCD = "fe", PPORRESU = "ng/mL", PPSTRESU = "ug/mL"
      ),
      auto_convert = FALSE
    ),
    class = "pknca_warning_units_unexpected_conversions",
    regexp = "^The following unit conversions were supplied but do not match any units to convert: 'fe \\(ng/mL\\)'$"
  )
  expect_identical(
    u_unmatched$PPSTRESU[u_unmatched$PPTESTCD == "cmax"],
    "ng/mL"
  )
  expect_equal(
    u_unmatched$conversion_factor[u_unmatched$PPTESTCD == "cmax"],
    1
  )

  # Unmatched keyed row with preferred units errors with no_match naming the row
  expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "h",
      timeu_pref = "min",
      conversions = data.frame(
        PPTESTCD = "fe", PPORRESU = "ng/mL", PPSTRESU = "ug/mL"
      )
    ),
    class = "pknca_error_units_pporresu_no_match",
    regexp = "^Cannot find PPORRESU match between conversions and preferred unit conversions for: 'fe \\(ng/mL\\)'\\.  Check PPORRESU values in 'conversions' argument\\.$"
  )
})

test_that("PKNCAdata end-to-end tissue ng/mg with doseu_pref = ug leaves cmax unconverted", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  d_conc <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 50, 40, 20, 10)
  )
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | subject,
    concu = "ng/mg", amountu = "ng", timeu = "h"
  )
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | subject,
    doseu = "mg", doseu_pref = "ug"
  )
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, cmax = TRUE, totdose = TRUE)
  )
  res <- pk.nca(o_data)
  res_df <- as.data.frame(res)
  row_cmax <- res_df[res_df$PPTESTCD == "cmax", ]
  expect_equal(row_cmax$PPORRES, 50)
  expect_equal(row_cmax$PPSTRES, row_cmax$PPORRES)
  expect_identical(row_cmax$PPORRESU, "ng/mg")
  expect_identical(row_cmax$PPSTRESU, "ng/mg")
  row_dose <- res_df[res_df$PPTESTCD == "totdose", ]
  expect_equal(row_dose$PPORRES, 10)
  expect_equal(row_dose$PPSTRES, 10000)
  expect_identical(row_dose$PPORRESU, "mg")
  expect_identical(row_dose$PPSTRESU, "ug")

  # PKNCAdata method of pknca_units_table() accepts keyed conversions
  u_keyed <- pknca_units_table(
    o_data,
    conversions = data.frame(
      PPTESTCD = "fe", PPORRESU = "ng/mg", PPSTRESU = "%"
    ),
    auto_convert = FALSE
  )
  expect_identical(u_keyed$PPSTRESU[u_keyed$PPTESTCD == "fe"], "%")
  expect_equal(u_keyed$conversion_factor[u_keyed$PPTESTCD == "fe"], 1e-4)
  expect_identical(u_keyed$PPSTRESU[u_keyed$PPTESTCD == "cmax"], "ng/mg")
  expect_equal(u_keyed$conversion_factor[u_keyed$PPTESTCD == "cmax"], 1)
})

test_that("pknca_units_table signals classed error when conversion factor cannot be computed", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  expected_classes <- c(
    "pknca_error_units_conversion_factor_needed",
    "pknca_error_units_conversion",
    "rlang_error",
    "error",
    "condition"
  )
  advice_lines <- c(
    "The units package could not convert the following unit(s). Give `PPORRESU`,",
    "`PPSTRESU`, and `conversion_factor` in `conversions` (and optionally `PPTESTCD`",
    "to target one parameter):"
  )

  # Example 1: unrecognized concentration unit with preferred time unit
  err_unknown <- expect_error(
    pknca_units_table(
      concu = "unknown", doseu = "mg", amountu = NA,
      timeu = "h", timeu_pref = "hr"
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(class(err_unknown), expected_classes)
  expect_s3_class(err_unknown$parent, "error")
  unknown_lines <- strsplit(err_unknown$message, "\n", fixed = TRUE)[[1L]]
  expect_true(all(nchar(unknown_lines) <= 80L))

  base_unknown <- pknca_units_table(
    concu = "unknown", doseu = "mg", amountu = NA,
    timeu = "h", auto_convert = FALSE
  )
  pref_unknown <- pknca_units_table(
    concu = "unknown", doseu = "mg", amountu = NA,
    timeu = "hr", auto_convert = FALSE
  )
  idx_unknown <- match(base_unknown$PPTESTCD, pref_unknown$PPTESTCD)
  mask_unknown_fail <-
    !is.na(base_unknown$PPORRESU) &
    !is.na(pref_unknown$PPORRESU[idx_unknown]) &
    base_unknown$PPORRESU != pref_unknown$PPORRESU[idx_unknown] &
    grepl("unknown", base_unknown$PPORRESU, fixed = TRUE)
  expected_unknown_pairs <- list(
    c("h*unknown", "hr*unknown"),
    c("h^2*unknown", "hr^2*unknown"),
    c("(h*unknown)/mg", "(hr*unknown)/mg"),
    c("(h^2*unknown)/mg", "(hr^2*unknown)/mg"),
    c("mg/(h*unknown)", "mg/(hr*unknown)")
  )
  expected_unknown_entries <- character()
  for (pair in expected_unknown_pairs) {
    pair_params <- base_unknown$PPTESTCD[
      mask_unknown_fail &
        base_unknown$PPORRESU == pair[1L] &
        pref_unknown$PPORRESU[idx_unknown] == pair[2L]
    ]
    pair_header <- strwrap(
      sprintf(
        "%s -> %s (cannot read '%s' or '%s'):",
        pair[1L], pair[2L], pair[1L], pair[2L]
      ),
      width = 80L,
      indent = 2L,
      exdent = 4L
    )
    pair_param_lines <- strwrap(
      paste(pair_params, collapse = ", "),
      width = 80L,
      indent = 4L,
      exdent = 4L
    )
    expected_unknown_entries <- c(
      expected_unknown_entries,
      pair_header,
      pair_param_lines
    )
  }
  expect_identical(
    err_unknown$message,
    paste(c(advice_lines, expected_unknown_entries), collapse = "\n")
  )
  expect_true(
    "  h*unknown -> hr*unknown (cannot read 'h*unknown' or 'hr*unknown'):" %in%
      unknown_lines
  )
  expect_false(grepl("tmax", err_unknown$message, fixed = TRUE))

  # Example 2: incompatible quantities (tissue ng/g vs plasma ug/mL)
  err_diff <- expect_error(
    pknca_units_table(
      concu = "ng/g", doseu = "mg", amountu = NA,
      timeu = "h", concu_pref = "ug/mL"
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(class(err_diff), expected_classes)
  expect_s3_class(err_diff$parent, "error")
  diff_lines <- strsplit(err_diff$message, "\n", fixed = TRUE)[[1L]]
  expect_true(all(nchar(diff_lines) <= 80L))

  base_diff <- pknca_units_table(
    concu = "ng/g", doseu = "mg", amountu = NA,
    timeu = "h", auto_convert = FALSE
  )
  pref_diff <- pknca_units_table(
    concu = "ug/mL", doseu = "mg", amountu = NA,
    timeu = "h", auto_convert = FALSE
  )
  idx_diff <- match(base_diff$PPTESTCD, pref_diff$PPTESTCD)
  mask_diff_fail <-
    !is.na(base_diff$PPORRESU) &
    !is.na(pref_diff$PPORRESU[idx_diff]) &
    base_diff$PPORRESU != pref_diff$PPORRESU[idx_diff] &
    !units_rows_mr(base_diff)
  diff_pairs <- unique(data.frame(
    from = base_diff$PPORRESU[mask_diff_fail],
    to = pref_diff$PPORRESU[idx_diff[mask_diff_fail]],
    stringsAsFactors = FALSE
  ))
  expected_diff_entries <- character()
  for (row_i in seq_len(nrow(diff_pairs))) {
    from_u <- diff_pairs$from[row_i]
    to_u <- diff_pairs$to[row_i]
    pair_params <- base_diff$PPTESTCD[
      mask_diff_fail &
        base_diff$PPORRESU == from_u &
        pref_diff$PPORRESU[idx_diff] == to_u
    ]
    pair_header <- strwrap(
      sprintf("%s -> %s (units measure different quantities):", from_u, to_u),
      width = 80L,
      indent = 2L,
      exdent = 4L
    )
    pair_param_lines <- strwrap(
      paste(pair_params, collapse = ", "),
      width = 80L,
      indent = 4L,
      exdent = 4L
    )
    expected_diff_entries <- c(
      expected_diff_entries,
      pair_header,
      pair_param_lines
    )
  }
  expect_identical(
    err_diff$message,
    paste(c(advice_lines, expected_diff_entries), collapse = "\n")
  )
  expect_true(
    "  ng/g -> ug/mL (units measure different quantities):" %in% diff_lines
  )
  expect_false(grepl("tmax", err_diff$message, fixed = TRUE))

  # Same as Example 1, with conversions giving factors for every PPORRESU
  conv_supplied <- data.frame(
    PPORRESU = c(
      "h", "1/h", "h*unknown", "h^2*unknown",
      "(h*unknown)/mg", "(h^2*unknown)/mg", "mg/(h*unknown)"
    ),
    PPSTRESU = c(
      "hr", "1/hr", "hr*unknown", "hr^2*unknown",
      "(hr*unknown)/mg", "(hr^2*unknown)/mg", "mg/(hr*unknown)"
    ),
    conversion_factor = c(1, 1, 2, 3, 4, 5, 6)
  )
  tbl_supplied <- pknca_units_table(
    concu = "unknown", doseu = "mg", amountu = NA,
    timeu = "h", timeu_pref = "hr",
    conversions = conv_supplied
  )
  expect_identical(
    tbl_supplied$PPSTRESU[tbl_supplied$PPTESTCD == "auclast"],
    "hr*unknown"
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "auclast"],
    2
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "aumclast"],
    3
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "auclast.dn"],
    4
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "aumclast.dn"],
    5
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "cl.last"],
    6
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "tmax"],
    1
  )
  expect_equal(
    tbl_supplied$conversion_factor[tbl_supplied$PPTESTCD == "cmax"],
    1
  )

  # A conversions row with NA factor between units that cannot be converted
  err_na_factor <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = "cmax",
        PPORRESU = "ng/mL",
        PPSTRESU = "mol/L",
        conversion_factor = NA_real_
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(class(err_na_factor), expected_classes)
  expect_s3_class(err_na_factor$parent, "error")
  expect_identical(
    err_na_factor$message,
    paste(
      c(
        advice_lines,
        "  ng/mL -> mol/L (units measure different quantities):",
        "    cmax"
      ),
      collapse = "\n"
    )
  )

  # Single-sided unreadable units and mixed failure reasons in one call
  err_from_only <- expect_error(
    pknca_units_table(
      concu = "unknown", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = "cmax",
        PPORRESU = "unknown",
        PPSTRESU = "ng/mL",
        conversion_factor = NA_real_
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(
    err_from_only$message,
    paste(
      c(
        advice_lines,
        "  unknown -> ng/mL (cannot read 'unknown'):",
        "    cmax"
      ),
      collapse = "\n"
    )
  )

  err_to_only <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = "cmax",
        PPORRESU = "ng/mL",
        PPSTRESU = "unknown",
        conversion_factor = NA_real_
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(
    err_to_only$message,
    paste(
      c(
        advice_lines,
        "  ng/mL -> unknown (cannot read 'unknown'):",
        "    cmax"
      ),
      collapse = "\n"
    )
  )

  err_same_unreadable <- expect_error(
    pknca_units_table(
      concu = "unknown", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = "cmax",
        PPORRESU = "unknown",
        PPSTRESU = "unknown",
        conversion_factor = NA_real_
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(
    err_same_unreadable$message,
    paste(
      c(
        advice_lines,
        "  unknown -> unknown (cannot read 'unknown'):",
        "    cmax"
      ),
      collapse = "\n"
    )
  )

  err_mixed <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = c("cmax", "tmax", "tlast"),
        PPORRESU = c("ng/mL", "h", "h"),
        PPSTRESU = c("mol/L", "min", "bogus"),
        conversion_factor = c(NA_real_, NA_real_, NA_real_)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(class(err_mixed), expected_classes)
  expect_s3_class(err_mixed$parent, "error")
  expect_identical(
    err_mixed$message,
    paste(
      c(
        advice_lines,
        "  ng/mL -> mol/L (units measure different quantities):",
        "    cmax",
        "  h -> bogus (cannot read 'bogus'):",
        "    tlast"
      ),
      collapse = "\n"
    )
  )

  # Degenerate inputs for internal helpers
  expect_false(pknca_units_can_read(NA_character_))
  expect_false(pknca_units_can_read(character(0)))
  empty_conv <- pknca_units_empty_conversions()
  expect_identical(pknca_units_fill_conversion_factors(empty_conv), empty_conv)

  err_na_target <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = NA, timeu = "h",
      conversions = data.frame(
        PPTESTCD = "cmax",
        PPORRESU = "ng/mL",
        PPSTRESU = NA_character_,
        conversion_factor = NA_real_
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_conversion_factor_needed"
  )
  expect_identical(
    err_na_target$message,
    paste(
      c(
        advice_lines,
        "  ng/mL -> NA (cannot read NA):",
        "    cmax"
      ),
      collapse = "\n"
    )
  )
})

test_that("metabolite ratio conversions match displayed units and pre-relabel unitless", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Keyed conversion using displayed unit g/g with explicit factor
  expect_no_warning(
    u_mr_keyed <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "g/g",
        PPSTRESU = "mg/g",
        conversion_factor = 1000
      ),
      auto_convert = FALSE
    )
  )
  row_mr_cmax <- u_mr_keyed[u_mr_keyed$PPTESTCD == "mr.cmax", ]
  expect_identical(row_mr_cmax$PPORRESU, "g/g")
  expect_identical(row_mr_cmax$PPSTRESU, "mg/g")
  expect_equal(row_mr_cmax$conversion_factor, 1000)
  row_mr_auc <- u_mr_keyed[u_mr_keyed$PPTESTCD == "mr.auclast", ]
  expect_identical(row_mr_auc$PPORRESU, "g/g")
  expect_identical(row_mr_auc$PPSTRESU, "g/g")
  expect_equal(row_mr_auc$conversion_factor, 1)

  # Keyed conversion using displayed unit g/g with factor computed by units
  expect_no_warning(
    u_mr_auto_factor <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "g/g",
        PPSTRESU = "mg/g"
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_auto_factor$PPSTRESU[u_mr_auto_factor$PPTESTCD == "mr.cmax"],
    "mg/g"
  )
  expect_equal(
    u_mr_auto_factor$conversion_factor[u_mr_auto_factor$PPTESTCD == "mr.cmax"],
    1000
  )

  # Unkeyed conversion using displayed unit g/g applies to all mass mr.* rows
  expect_no_warning(
    u_mr_unkeyed <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "g/g", PPSTRESU = "mg/g"),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_unkeyed$PPSTRESU[u_mr_unkeyed$PPTESTCD == "mr.cmax"],
    "mg/g"
  )
  expect_equal(
    u_mr_unkeyed$conversion_factor[u_mr_unkeyed$PPTESTCD == "mr.cmax"],
    1000
  )
  expect_identical(
    u_mr_unkeyed$PPSTRESU[u_mr_unkeyed$PPTESTCD == "mr.auclast"],
    "mg/g"
  )
  expect_equal(
    u_mr_unkeyed$conversion_factor[u_mr_unkeyed$PPTESTCD == "mr.auclast"],
    1000
  )
  expect_identical(
    u_mr_unkeyed$PPSTRESU[u_mr_unkeyed$PPTESTCD == "span.ratio"],
    "unitless"
  )
  expect_equal(
    u_mr_unkeyed$conversion_factor[u_mr_unkeyed$PPTESTCD == "span.ratio"],
    1
  )

  # Molar metabolite ratio using displayed unit mol/mol
  expect_no_warning(
    u_mr_molar <- pknca_units_table(
      concu = "nmol/L", doseu = "mg", amountu = "mmol", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "mol/mol",
        PPSTRESU = "mmol/mol"
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_molar$PPORRESU[u_mr_molar$PPTESTCD == "mr.cmax"],
    "mol/mol"
  )
  expect_identical(
    u_mr_molar$PPSTRESU[u_mr_molar$PPTESTCD == "mr.cmax"],
    "mmol/mol"
  )
  expect_equal(
    u_mr_molar$conversion_factor[u_mr_molar$PPTESTCD == "mr.cmax"],
    1000
  )

  # Keyed pre-relabel unitless row still matches mr.cmax
  expect_no_warning(
    u_mr_pre <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "unitless",
        PPSTRESU = "%"
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_pre$PPORRESU[u_mr_pre$PPTESTCD == "mr.cmax"],
    "g/g"
  )
  expect_identical(
    u_mr_pre$PPSTRESU[u_mr_pre$PPTESTCD == "mr.cmax"],
    "%"
  )
  expect_equal(
    u_mr_pre$conversion_factor[u_mr_pre$PPTESTCD == "mr.cmax"],
    100
  )

  # Keyed mr.cmax row overrides unkeyed unitless row (and vice versa)
  expect_no_warning(
    u_mr_override_disp <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", NA),
        PPORRESU = c("g/g", "unitless"),
        PPSTRESU = c("mg/g", "%")
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_override_disp$PPSTRESU[u_mr_override_disp$PPTESTCD == "mr.cmax"],
    "mg/g"
  )
  expect_equal(
    u_mr_override_disp$conversion_factor[
      u_mr_override_disp$PPTESTCD == "mr.cmax"
    ],
    1000
  )
  expect_identical(
    u_mr_override_disp$PPSTRESU[u_mr_override_disp$PPTESTCD == "mr.auclast"],
    "%"
  )
  expect_identical(
    u_mr_override_disp$PPSTRESU[u_mr_override_disp$PPTESTCD == "span.ratio"],
    "%"
  )

  expect_no_warning(
    u_mr_override_pre <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", NA),
        PPORRESU = c("unitless", "g/g"),
        PPSTRESU = c("%", "mg/g")
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_override_pre$PPSTRESU[u_mr_override_pre$PPTESTCD == "mr.cmax"],
    "%"
  )
  expect_equal(
    u_mr_override_pre$conversion_factor[
      u_mr_override_pre$PPTESTCD == "mr.cmax"
    ],
    100
  )
  expect_identical(
    u_mr_override_pre$PPSTRESU[u_mr_override_pre$PPTESTCD == "mr.auclast"],
    "mg/g"
  )
  expect_identical(
    u_mr_override_pre$PPSTRESU[u_mr_override_pre$PPTESTCD == "span.ratio"],
    "unitless"
  )

  # Separate keyed rows for distinct mr.* parameters do not conflict
  expect_no_warning(
    u_mr_distinct <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", "mr.auclast"),
        PPORRESU = c("g/g", "unitless"),
        PPSTRESU = c("mg/g", "%")
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_distinct$PPSTRESU[u_mr_distinct$PPTESTCD == "mr.cmax"],
    "mg/g"
  )
  expect_identical(
    u_mr_distinct$PPSTRESU[u_mr_distinct$PPTESTCD == "mr.auclast"],
    "%"
  )

  # Keyed mr.cmax conversion works alongside preferred units
  expect_no_warning(
    u_mr_pref <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      timeu_pref = "min",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "g/g",
        PPSTRESU = "mg/g",
        conversion_factor = 1000
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_pref$PPSTRESU[u_mr_pref$PPTESTCD == "mr.cmax"],
    "mg/g"
  )
  expect_equal(
    u_mr_pref$conversion_factor[u_mr_pref$PPTESTCD == "mr.cmax"],
    1000
  )
  expect_identical(
    u_mr_pref$PPSTRESU[u_mr_pref$PPTESTCD == "tmax"],
    "min"
  )

  # Base conversion from mass to molar still updates unconverted mr.cmax
  expect_no_warning(
    u_mr_to_molar <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPORRESU = "ng/mL",
        PPSTRESU = "nmol/L",
        conversion_factor = 3
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_mr_to_molar$PPORRESU[u_mr_to_molar$PPTESTCD == "mr.cmax"],
    "g/g"
  )
  expect_identical(
    u_mr_to_molar$PPSTRESU[u_mr_to_molar$PPTESTCD == "mr.cmax"],
    "mol/mol"
  )
  expect_equal(
    u_mr_to_molar$conversion_factor[u_mr_to_molar$PPTESTCD == "mr.cmax"],
    1
  )

  # Mismatched mr.cmax unit warns as unexpected
  expect_warning(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = "mr.cmax",
        PPORRESU = "mol/mol",
        PPSTRESU = "mmol/mol",
        conversion_factor = 1000
      ),
      auto_convert = FALSE
    ),
    class = "pknca_warning_units_unexpected_conversions",
    regexp = "'mr\\.cmax \\(mol/mol\\)'"
  )
})

test_that("conflicting displayed and pre-relabel metabolite ratio conversions error", {
  header <- paste0(
    "conversions must not supply both displayed and pre-relabel ",
    "('unitless') rows for the same metabolite ratio parameter:"
  )

  # Two keyed rows for the same mass mr.* parameter (displayed then pre-relabel)
  err_keyed <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", "mr.cmax"),
        PPORRESU = c("g/g", "unitless"),
        PPSTRESU = c("mg/g", "%"),
        conversion_factor = c(1000, 100)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_keyed),
    paste(
      header,
      "  row 1 (mr.cmax: 'g/g' -> 'mg/g') and row 2 (mr.cmax: 'unitless' -> '%'):",
      "    mr.cmax",
      sep = "\n"
    )
  )

  # Same in reverse order, with a leading non-conflicting row to check indices
  err_keyed_rev <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c(NA, "mr.cmax", "mr.cmax"),
        PPORRESU = c("ng/mL", "unitless", "g/g"),
        PPSTRESU = c("ug/mL", "%", "mg/g"),
        conversion_factor = c(0.001, 100, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_keyed_rev),
    paste(
      header,
      "  row 2 (mr.cmax: 'unitless' -> '%') and row 3 (mr.cmax: 'g/g' -> 'mg/g'):",
      "    mr.cmax",
      sep = "\n"
    )
  )

  # Two keyed rows for a molar mr.* parameter (mol/mol and unitless)
  err_keyed_molar <- expect_error(
    pknca_units_table(
      concu = "nmol/L", doseu = "mg", amountu = "mmol", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", "mr.cmax"),
        PPORRESU = c("mol/mol", "unitless"),
        PPSTRESU = c("mmol/mol", "%"),
        conversion_factor = c(1000, 100)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_keyed_molar),
    paste(
      header,
      "  row 1 (mr.cmax: 'mol/mol' -> 'mmol/mol') and row 2 (mr.cmax: 'unitless' -> '%'):",
      "    mr.cmax",
      sep = "\n"
    )
  )

  # Two unkeyed rows applying to one mass mr.* parameter (amountu only -> mr.ae)
  err_unkeyed_one <- expect_error(
    pknca_units_table(
      amountu = "mg",
      conversions = data.frame(
        PPORRESU = c("unitless", "g/g"),
        PPSTRESU = c("%", "mg/g"),
        conversion_factor = c(100, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_unkeyed_one),
    paste(
      header,
      "  row 1 ('unitless' -> '%') and row 2 ('g/g' -> 'mg/g'):",
      "    mr.ae",
      sep = "\n"
    )
  )

  # Two unkeyed rows applying to all mass mr.* parameters
  base_mass <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
    auto_convert = FALSE
  )
  mass_mr_params <- base_mass$PPTESTCD[base_mass$PPORRESU %in% "g/g"]
  err_unkeyed_mass <- expect_error(
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(
        PPORRESU = c("unitless", "g/g"),
        PPSTRESU = c("%", "mg/g"),
        conversion_factor = c(100, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_unkeyed_mass),
    paste(
      header,
      "  row 1 ('unitless' -> '%') and row 2 ('g/g' -> 'mg/g'):",
      paste0("    ", paste(mass_mr_params, collapse = ", ")),
      sep = "\n"
    )
  )

  # Two unkeyed rows with mixed mass and molar bases report both conflict pairs
  base_mixed <- pknca_units_table(
    concu = "ng/mL", amountu = "mmol", auto_convert = FALSE
  )
  mixed_g_params <- base_mixed$PPTESTCD[base_mixed$PPORRESU %in% "g/g"]
  err_unkeyed_mixed <- expect_error(
    pknca_units_table(
      concu = "ng/mL", amountu = "mmol",
      conversions = data.frame(
        PPORRESU = c("unitless", "g/g", "mol/mol"),
        PPSTRESU = c("%", "mg/g", "mmol/mol"),
        conversion_factor = c(100, 1000, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_unkeyed_mixed),
    paste(
      header,
      "  row 1 ('unitless' -> '%') and row 2 ('g/g' -> 'mg/g'):",
      paste0("    ", paste(mixed_g_params, collapse = ", ")),
      "  row 1 ('unitless' -> '%') and row 3 ('mol/mol' -> 'mmol/mol'):",
      "    mr.ae",
      sep = "\n"
    )
  )

  # Unrelabelled mr.* (activity units or NA units): no conflict error
  expect_warning(
    u_act <- pknca_units_table(
      concu = "IU/mL", timeu = "hr",
      conversions = data.frame(
        PPORRESU = c("unitless", "g/g"),
        PPSTRESU = c("%", "mg/g"),
        conversion_factor = c(100, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_warning_units_unexpected_conversions",
    regexp = "'g/g'"
  )
  expect_identical(u_act$PPSTRESU[u_act$PPTESTCD == "mr.cmax"], "%")

  expect_warning(
    u_na <- pknca_units_table(
      concu = NA_character_,
      conversions = data.frame(
        PPORRESU = c("unitless", "g/g"),
        PPSTRESU = c("%", "mg/g"),
        conversion_factor = c(100, 1000)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_warning_units_unexpected_conversions",
    regexp = "'g/g'"
  )
  expect_identical(u_na$PPSTRESU[u_na$PPTESTCD == "mr.cmax"], "%")

  # PKNCAdata method aborts when any unit stratum has conflicting mr.* rows
  d_conc_multi <- data.frame(
    subject = c(1, 1, 2, 2),
    analyte = c("A", "A", "B", "B"),
    time = c(0, 1, 0, 1),
    conc = c(1, 2, 1, 2),
    concu = c("ng/mL", "ng/mL", "IU/mL", "IU/mL")
  )
  o_data_multi <- PKNCAdata(
    PKNCAconc(d_conc_multi, conc ~ time | subject / analyte, concu = "concu"),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  err_data <- expect_error(
    pknca_units_table(
      o_data_multi,
      conversions = data.frame(
        PPTESTCD = c("mr.cmax", "mr.cmax"),
        PPORRESU = c("g/g", "unitless"),
        PPSTRESU = c("mg/g", "%"),
        conversion_factor = c(1000, 100)
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_duplicated"
  )
  expect_identical(
    conditionMessage(err_data),
    paste(
      header,
      "  row 1 (mr.cmax: 'g/g' -> 'mg/g') and row 2 (mr.cmax: 'unitless' -> '%'):",
      "    mr.cmax",
      sep = "\n"
    )
  )
})

test_that("factor columns in conversions behave identically to character columns", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  conv_char <- data.frame(
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    stringsAsFactors = FALSE
  )
  conv_fac <- data.frame(
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    stringsAsFactors = TRUE
  )
  for (auto_flag in c(TRUE, FALSE)) {
    u_char <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = conv_char,
      auto_convert = auto_flag
    )
    expect_no_warning(
      u_fac <- pknca_units_table(
        concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
        conversions = conv_fac,
        auto_convert = auto_flag
      )
    )
    expect_identical(u_fac, u_char)
  }

  # Keyed factor PPTESTCD
  conv_keyed_char <- data.frame(
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    stringsAsFactors = FALSE
  )
  conv_keyed_fac <- data.frame(
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    stringsAsFactors = TRUE
  )
  for (auto_flag in c(TRUE, FALSE)) {
    u_kchar <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = conv_keyed_char,
      auto_convert = auto_flag
    )
    expect_no_warning(
      u_kfac <- pknca_units_table(
        concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
        conversions = conv_keyed_fac,
        auto_convert = auto_flag
      )
    )
    expect_identical(u_kfac, u_kchar)
  }

  # All-NA factor PPTESTCD and empty factor columns
  conv_na_fac <- data.frame(
    PPTESTCD = factor(NA_character_),
    PPORRESU = factor("ng/mL"),
    PPSTRESU = factor("ug/mL")
  )
  expect_no_warning(
    u_na_fac <- pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = conv_na_fac,
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_na_fac,
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = conv_char,
      auto_convert = FALSE
    )
  )
  expect_identical(
    pknca_units_validate_conversions(
      data.frame(
        PPTESTCD = factor(),
        PPORRESU = factor(),
        PPSTRESU = factor()
      )
    ),
    pknca_units_empty_conversions()
  )

  # Invalid factor PPTESTCD still aborts with pknca_error_invalid_param_name
  expect_error(
    pknca_units_table(
      concu = "ng/mL", timeu = "hr",
      conversions = data.frame(
        PPTESTCD = factor("not_a_param"),
        PPORRESU = factor("ng/mL"),
        PPSTRESU = factor("ug/mL")
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_invalid_param_name"
  )
})

test_that("pknca_units_table.PKNCAdata warns only for conversions matching no group", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  d_conc <- data.frame(
    subject = 1,
    time = rep(c(0, 1, 2), 2L),
    conc = c(0, 10, 5, 0, 20, 10),
    analyte = rep(c("A", "B"), each = 3L),
    concu = rep(c("ng/mL", "ug/mL"), each = 3L)
  )
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | subject / analyte,
    concu = "concu", timeu = "hr"
  )
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject, doseu = "mg")
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE, cmin = TRUE)
  )

  # Unkeyed conversion matching analyte A only does not warn
  expect_no_warning(
    u_unkeyed <- pknca_units_table(
      o_data,
      conversions = data.frame(PPORRESU = "ng/mL", PPSTRESU = "pg/mL"),
      auto_convert = FALSE
    )
  )
  cmax_unkeyed <- u_unkeyed[u_unkeyed$PPTESTCD == "cmax", ]
  expect_identical(
    cmax_unkeyed$PPSTRESU[cmax_unkeyed$analyte == "A"],
    "pg/mL"
  )
  expect_equal(
    cmax_unkeyed$conversion_factor[cmax_unkeyed$analyte == "A"],
    1000
  )
  expect_identical(
    cmax_unkeyed$PPSTRESU[cmax_unkeyed$analyte == "B"],
    "ug/mL"
  )
  expect_equal(
    cmax_unkeyed$conversion_factor[cmax_unkeyed$analyte == "B"],
    1
  )

  # Keyed conversion matching analyte A only does not warn
  expect_no_warning(
    u_keyed <- pknca_units_table(
      o_data,
      conversions = data.frame(
        PPTESTCD = "cmax", PPORRESU = "ng/mL", PPSTRESU = "pg/mL"
      ),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_keyed$PPSTRESU[u_keyed$analyte == "A" & u_keyed$PPTESTCD == "cmax"],
    "pg/mL"
  )
  expect_equal(
    u_keyed$conversion_factor[u_keyed$analyte == "A" & u_keyed$PPTESTCD == "cmax"],
    1000
  )
  expect_identical(
    u_keyed$PPSTRESU[u_keyed$analyte == "A" & u_keyed$PPTESTCD == "cmin"],
    "ng/mL"
  )
  expect_identical(
    u_keyed$PPSTRESU[u_keyed$analyte == "B" & u_keyed$PPTESTCD == "cmax"],
    "ug/mL"
  )

  # Separate rows for analyte A and analyte B match without warning
  expect_no_warning(
    u_both <- pknca_units_table(
      o_data,
      conversions = data.frame(
        PPORRESU = c("ng/mL", "ug/mL"),
        PPSTRESU = c("pg/mL", "pg/mL")
      ),
      auto_convert = FALSE
    )
  )
  cmax_both <- u_both[u_both$PPTESTCD == "cmax", ]
  expect_identical(
    cmax_both$PPSTRESU[match(c("A", "B"), cmax_both$analyte)],
    c("pg/mL", "pg/mL")
  )
  expect_equal(
    cmax_both$conversion_factor[match(c("A", "B"), cmax_both$analyte)],
    c(1000, 1e6)
  )

  # A row matching no group warns once, naming only the unmatched row
  w_mixed <- testthat::capture_warnings(
    u_mixed <- pknca_units_table(
      o_data,
      conversions = data.frame(
        PPORRESU = c("ng/mL", "bogus"),
        PPSTRESU = c("pg/mL", "pg/mL")
      ),
      auto_convert = FALSE
    )
  )
  expect_length(w_mixed, 1L)
  expect_identical(
    w_mixed,
    paste0(
      "The following unit conversions were supplied but do not match any ",
      "units to convert: 'bogus'"
    )
  )
  expect_identical(
    u_mixed$PPSTRESU[u_mixed$analyte == "A" & u_mixed$PPTESTCD == "cmax"],
    "pg/mL"
  )

  # Keyed row matching no group warns once with class and row label
  expect_warning(
    pknca_units_table(
      o_data,
      conversions = data.frame(
        PPTESTCD = "cmax", PPORRESU = "bogus", PPSTRESU = "pg/mL"
      ),
      auto_convert = FALSE
    ),
    class = "pknca_warning_units_unexpected_conversions",
    regexp = "^The following unit conversions were supplied but do not match any units to convert: 'cmax \\(bogus\\)'$"
  )

  # With preferred units: matching one group succeeds; matching no group aborts
  o_conc_pref <- PKNCAconc(
    d_conc, conc ~ time | subject / analyte,
    concu = "concu", timeu = "hr", timeu_pref = "min"
  )
  o_data_pref <- PKNCAdata(
    o_conc_pref, o_dose,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  expect_no_warning(
    u_pref <- pknca_units_table(
      o_data_pref,
      conversions = data.frame(PPORRESU = "ng/mL", PPSTRESU = "pg/mL"),
      auto_convert = FALSE
    )
  )
  expect_identical(
    u_pref$PPSTRESU[u_pref$analyte == "A" & u_pref$PPTESTCD == "cmax"],
    "pg/mL"
  )
  expect_identical(
    u_pref$PPSTRESU[u_pref$analyte == "B" & u_pref$PPTESTCD == "cmax"],
    "ug/mL"
  )
  expect_error(
    pknca_units_table(
      o_data_pref,
      conversions = data.frame(
        PPTESTCD = "cmax", PPORRESU = "bogus", PPSTRESU = "pg/mL"
      ),
      auto_convert = FALSE
    ),
    class = "pknca_error_units_pporresu_no_match",
    regexp = "'cmax \\(bogus\\)'"
  )
})

pknca_test_custom_secondary_units_fun <- function(own, ref) {
  own - ref
}

test_that("secondary parameters without a known unit composition keep single-sided rows", {
  local_interval_cols()
  local_global_fun("pknca_test_custom_secondary_units_fun", pknca_test_custom_secondary_units_fun)

  add.interval.col(
    "pknca_test_custom_sec_u",
    FUN = "pknca_test_custom_secondary_units_fun",
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "Custom sec",
    desc = "Custom secondary parameter",
    formalsmap = list(own = "auclast", ref = pknca_ref("auclast")),
    depends = "auclast"
  )
  expect_null(PKNCA:::secondary_unit_sides("pknca_test_custom_sec_u"))

  d_conc <- data.frame(
    subject = c(1, 1, 1, 1),
    analyte = c("parent", "parent", "met", "met"),
    time = c(0, 1, 0, 1),
    conc = c(10, 5, 2, 1),
    cu = c("ng/mL", "ng/mL", "ug/mL", "ug/mL")
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject + analyte, concu = "cu", timeu = "hr"),
    intervals = data.frame(start = 0, end = 1, auclast = TRUE)
  )
  expect_false("analyte_ref" %in% names(o_data$units))
  u_rows <- o_data$units[o_data$units$PPTESTCD == "pknca_test_custom_sec_u", ]
  expect_equal(nrow(u_rows), 2L)
  expect_setequal(u_rows$analyte, c("parent", "met"))
  expect_equal(u_rows$PPORRESU, c("unitless", "unitless"))
  mock_res <- data.frame(
    analyte = "met", analyte_ref = "parent",
    PPTESTCD = "pknca_test_custom_sec_u", PPORRES = 1,
    stringsAsFactors = FALSE
  )
  u_joined <- PKNCA:::pknca_units_table_join_pairs(o_data$units, mock_res)
  u_joined_rows <- u_joined[u_joined$PPTESTCD == "pknca_test_custom_sec_u", ]
  expect_equal(nrow(u_joined_rows), 2L)
  expect_true(all(is.na(u_joined_rows$analyte_ref)))
})

test_that("pknca_units_table_mr() leaves metabolite ratios unchanged without a unique base row", {
  u_no_base <- data.frame(PPTESTCD = "mr.cmax", PPORRESU = "unitless")
  expect_equal(PKNCA:::pknca_units_table_mr(u_no_base), u_no_base)

  u_dup_mr <- data.frame(
    PPTESTCD = c("cmax", "mr.cmax", "mr.cmax"),
    PPORRESU = c("ng/mL", "unitless", "unitless")
  )
  expect_equal(PKNCA:::pknca_units_table_mr(u_dup_mr), u_dup_mr)

  u_dup_base <- data.frame(
    PPTESTCD = c("cmax", "cmax", "mr.cmax"),
    PPORRESU = c("ng/mL", "ng/mL", "unitless")
  )
  expect_equal(PKNCA:::pknca_units_table_mr(u_dup_base), u_dup_base)
})

test_that("assert_dose_units_unique() reports nonuniform dose units in NA group keys", {
  d_conc <- data.frame(
    subject = c(1, 1),
    trt = c(NA_character_, NA_character_),
    time = c(0, 1),
    conc = c(10, 5)
  )
  d_dose <- data.frame(
    subject = c(1, 1),
    trt = c(NA_character_, NA_character_),
    time = c(0, 1),
    dose = c(100, 100),
    du = c("mg", "ug")
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | trt + subject, concu = "ng/mL", timeu = "hr")
  o_dose <- PKNCAdose(d_dose, dose ~ time | trt + subject, doseu = "du")
  expect_error(
    PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 1, auclast = TRUE)),
    class = "pknca_error_units_nonuniform_groups",
    regexp = "Dose units in `du` must be uniform within each group; found multiple values \\(mg, ug\\) for: trt=NA, subject=1"
  )
})

test_that("pknca_unit_conversion() errors when units has no key columns", {
  results <- data.frame(PPORRES = c(10, 2), PPTESTCD = c("cmax", "tmax"))
  msg_re <- paste0(
    "`units` must have a `PPTESTCD` column ",
    "\\(and may have group columns\\) ",
    "to say which results each unit applies to"
  )

  # One-row table with only unit-value columns
  u_no_key <- data.frame(
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    conversion_factor = 0.001
  )
  expect_error(
    pknca_unit_conversion(results, units = u_no_key),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # Empty data.frame() (including on results with existing unit columns)
  results_prev <- data.frame(
    PPORRES = 10,
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    PPSTRES = 0.01
  )
  expect_error(
    pknca_unit_conversion(results_prev, units = data.frame()),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # Zero-row table with only PPORRESU
  u_zero_row <- data.frame(PPORRESU = character(0))
  expect_error(
    pknca_unit_conversion(results, units = u_zero_row),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # Table whose only non-unit column is an unmatched `_ref` column (with or
  # without a twin column in `units`)
  u_only_ref <- data.frame(subject_ref = NA_character_, PPORRESU = "ng/mL")
  expect_error(
    pknca_unit_conversion(results, units = u_only_ref),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )
  u_only_ref_twin <- data.frame(PPORRESU_ref = NA_character_, PPORRESU = "ng/mL")
  expect_error(
    pknca_unit_conversion(results, units = u_only_ref_twin),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # Degenerate results: empty, single NA row, and secondary results with _ref
  empty_results <- data.frame(PPORRES = numeric(0), PPTESTCD = character(0))
  expect_error(
    pknca_unit_conversion(empty_results, units = data.frame()),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )
  na_results <- data.frame(PPORRES = NA_real_, PPTESTCD = "cmax")
  expect_error(
    pknca_unit_conversion(na_results, units = u_no_key),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )
  ref_results <- data.frame(
    analyte = "M1",
    analyte_ref = "parent",
    PPTESTCD = "mr.cmax",
    PPORRES = 0.4
  )
  expect_error(
    pknca_unit_conversion(ref_results, units = data.frame()),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # PKNCAresults method reaches the same error
  d_conc <- as.data.frame(Theoph[Theoph$Subject %in% Theoph$Subject[1], ])
  o_conc <- PKNCAconc(d_conc, conc ~ Time | Subject, concu = "mg/L", timeu = "hr")
  o_dose <- PKNCAdose(
    d_conc[d_conc$Time == 0, ],
    Dose ~ Time | Subject,
    doseu = "mg/kg"
  )
  o_nca <- pk.nca(
    PKNCAdata(
      o_conc,
      o_dose,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  expect_error(
    pknca_unit_conversion(o_nca, units = u_no_key),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )
  expect_error(
    pknca_unit_conversion(o_nca, units = data.frame()),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )
  expect_error(
    pknca_unit_conversion(o_nca, units = u_zero_row),
    class = "pknca_error_units_missing_cols",
    regexp = msg_re
  )

  # A table keyed on group columns only (without PPTESTCD) still works
  results_grp <- data.frame(
    analyte = c("A", "B"),
    PPORRES = c(10, 20),
    PPTESTCD = c("cmax", "cmax")
  )
  u_grp_only <- data.frame(
    analyte = c("A", "B"),
    PPORRESU = c("ng/mL", "ug/mL")
  )
  expect_equal(
    pknca_unit_conversion(results_grp, units = u_grp_only),
    data.frame(
      analyte = c("A", "B"),
      PPORRES = c(10, 20),
      PPTESTCD = c("cmax", "cmax"),
      PPORRESU = c("ng/mL", "ug/mL")
    )
  )

  # A table keyed on a grouping column ending in `_ref` works the same way
  results_ref_grp <- data.frame(
    arm_ref = c("A", "B"),
    PPORRES = c(10, 20),
    PPTESTCD = c("cmax", "cmax")
  )
  u_ref_grp_only <- data.frame(
    arm_ref = c("A", "B"),
    PPORRESU = c("ng/mL", "ug/mL")
  )
  expect_equal(
    pknca_unit_conversion(results_ref_grp, units = u_ref_grp_only),
    data.frame(
      arm_ref = c("A", "B"),
      PPORRES = c(10, 20),
      PPTESTCD = c("cmax", "cmax"),
      PPORRESU = c("ng/mL", "ug/mL")
    )
  )
})

ref_suffix_clr_run <- function(arm_col, auto_convert, hand_units = FALSE,
                               multi_arm = FALSE) {
  d_plasma <- data.frame(
    subject = 1L,
    PCSPEC = "PLASMA",
    time = c(0, 1, 2, 4),
    conc = c(0, 10, 5, 2),
    volume = NA_real_,
    concu = "ng/mL",
    amountu = "ng",
    timeu = "hr",
    stringsAsFactors = FALSE
  )
  d_urine <- data.frame(
    subject = 1L,
    PCSPEC = "URINE",
    time = c(0, 4),
    conc = c(0, 50),
    volume = c(0, 200),
    concu = "ng/mL",
    amountu = "ng",
    timeu = "hr",
    stringsAsFactors = FALSE
  )
  d_conc <- rbind(d_plasma, d_urine)
  d_conc[[arm_col]] <- "A"
  d_dose <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    doseu = "mg",
    stringsAsFactors = FALSE
  )
  d_dose[[arm_col]] <- "A"
  if (multi_arm) {
    d_conc_b <- d_conc
    d_conc_b[[arm_col]] <- "B"
    d_conc_b$concu <- "ug/L"
    d_conc <- rbind(d_conc, d_conc_b)
    d_dose_b <- d_dose
    d_dose_b[[arm_col]] <- "B"
    d_dose <- rbind(d_dose, d_dose_b)
  }
  form_conc <- stats::as.formula(
    sprintf("conc ~ time | %s + PCSPEC + subject", arm_col)
  )
  form_dose <- stats::as.formula(
    sprintf("dose ~ time | %s + subject", arm_col)
  )
  expect_suffix_warn <- endsWith(arm_col, "_ref") || endsWith(arm_col, "_ref_vary")
  if (expect_suffix_warn) {
    expect_no_warning(
      expect_warning(
        o_conc <- PKNCAconc(
          d_conc, form_conc,
          volume = "volume",
          concu = "concu", amountu = "amountu", timeu = "timeu"
        ),
        class = "pknca_warning_group_col_ref_suffix",
        regexp = arm_col
      )
    )
    expect_no_warning(
      expect_warning(
        o_dose <- PKNCAdose(d_dose, form_dose, doseu = "doseu"),
        class = "pknca_warning_group_col_ref_suffix",
        regexp = arm_col
      )
    )
  } else {
    expect_no_warning(
      o_conc <- PKNCAconc(
        d_conc, form_conc,
        volume = "volume",
        concu = "concu", amountu = "amountu", timeu = "timeu"
      )
    )
    expect_no_warning(
      o_dose <- PKNCAdose(d_dose, form_dose, doseu = "doseu")
    )
  }
  intervals <- data.frame(
    start = 0,
    end = 4,
    PCSPEC = c("PLASMA", "URINE"),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    stringsAsFactors = FALSE
  )
  opts <- list(auto_convert_units = auto_convert)
  if (hand_units) {
    u_a <- pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "ng", timeu = "hr",
      conversions = data.frame(PPORRESU = "hr*ng/mL", PPSTRESU = "hr*ug/mL"),
      auto_convert = auto_convert
    )
    u_a[[arm_col]] <- "A"
    u_tbl <- u_a
    if (multi_arm) {
      u_b <- pknca_units_table(
        concu = "ug/L", doseu = "mg", amountu = "ng", timeu = "hr",
        conversions = data.frame(PPORRESU = "hr*ug/L", PPSTRESU = "hr*ug/mL"),
        auto_convert = auto_convert
      )
      u_b[[arm_col]] <- "B"
      u_tbl <- rbind(u_a, u_b)
    }
    expect_no_warning(
      o_data <- PKNCAdata(
        o_conc, o_dose,
        intervals = intervals,
        units = u_tbl,
        options = opts
      )
    )
  } else {
    expect_no_warning(
      o_data <- PKNCAdata(
        o_conc, o_dose,
        intervals = intervals,
        options = opts
      )
    )
  }
  expect_no_warning(
    res <- suppressMessages(pk.nca(o_data))
  )
  df <- as.data.frame(res)
  names(df) <- sub(paste0("^", arm_col, "(_ref)?$"), "arm\\1", names(df))
  df
}

test_that("grouping columns ending in _ref or _ref_vary match plain names with linked clr.last and units", {
  for (auto_convert in c(TRUE, FALSE)) {
    for (hand_units in c(FALSE, TRUE)) {
      for (multi_arm in c(FALSE, TRUE)) {
        res_arm <- ref_suffix_clr_run(
          "arm",
          auto_convert = auto_convert,
          hand_units = hand_units,
          multi_arm = multi_arm
        )
        res_ref <- ref_suffix_clr_run(
          "arm_ref",
          auto_convert = auto_convert,
          hand_units = hand_units,
          multi_arm = multi_arm
        )
        res_vary <- ref_suffix_clr_run(
          "arm_ref_vary",
          auto_convert = auto_convert,
          hand_units = hand_units,
          multi_arm = multi_arm
        )
        expect_identical(res_ref, res_arm)
        expect_identical(res_vary, res_arm)
      }
    }
  }
})

test_that("unit conversion with _ref group column handles primary-only and unmatched mr units", {
  # Multi-stratum units table built with arm_ref and arm_ref_ref, joined to
  # primary-only results (no arm_ref_ref column in results)
  d_conc <- data.frame(
    arm_ref = c(rep("A", 3), rep("B", 3)),
    subject = c(rep(1L, 3), rep(2L, 3)),
    time = rep(0:2, 2),
    conc = rep(c(0, 10, 5), 2),
    concu = c(rep("ng/mL", 3), rep("ug/L", 3)),
    timeu = "hr",
    stringsAsFactors = FALSE
  )
  expect_warning(
    o_conc <- PKNCAconc(
      d_conc, conc ~ time | arm_ref + subject,
      concu = "concu", timeu = "timeu"
    ),
    class = "pknca_warning_group_col_ref_suffix"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 2, auclast = TRUE)
  )
  expect_true("arm_ref" %in% names(o_data$units))
  expect_false("arm_ref_ref" %in% names(o_data$units))
  expect_no_warning(res <- pk.nca(o_data))
  df_res <- as.data.frame(res)
  expect_equal(df_res$arm_ref, c("A", "B"))
  expect_equal(df_res$PPORRESU, c("hr*ng/mL", "hr*ug/L"))

  # Metabolite ratio with mixed mass/molar units still aborts cleanly when a
  # grouping column ends in `_ref`
  d_mr <- d_conc_mr_units
  d_mr$arm_ref <- "A"
  d_mr$concu <- ifelse(d_mr$analyte == "parent", "ng/mL", "nmol/L")
  expect_warning(
    o_conc_mr <- PKNCAconc(
      d_mr, conc ~ time | arm_ref + subject / analyte,
      concu = "concu", timeu = "hr"
    ),
    class = "pknca_warning_group_col_ref_suffix"
  )
  o_data_mr <- PKNCAdata(
    o_conc_mr,
    intervals = intervals_mr_units,
    group_ref = data.frame(analyte = "parent")
  )
  expect_error(
    suppressMessages(pk.nca(o_data_mr)),
    class = "pknca_error_mr_units_mixed"
  )

  # Missing analyte units in a hand-made table with arm_ref aborts cleanly
  u_parent <- units_mr_molar("parent", 325.8)
  u_parent$arm_ref <- "A"
  o_data_mr_miss <- PKNCAdata(
    o_conc_mr,
    intervals = intervals_mr_units,
    group_ref = data.frame(analyte = "parent"),
    units = u_parent
  )
  expect_error(
    suppressMessages(pk.nca(o_data_mr_miss)),
    class = "pknca_error_units_secondary_missing"
  )
})

test_that("units table naming only a reference column drops reference rows when results lack it", {
  u_ref_only <- data.frame(
    PPTESTCD = c("cmax", "clr.last"),
    PCSPEC_ref = c(NA_character_, "plasma"),
    PPORRESU = c("ng/mL", "L/hr"),
    stringsAsFactors = FALSE
  )
  u_plain <- data.frame(
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )

  # Direct pknca_unit_conversion() on a data.frame without PCSPEC_ref
  res_df <- data.frame(
    PPORRES = 10,
    PPTESTCD = "cmax",
    stringsAsFactors = FALSE
  )
  out_df <- pknca_unit_conversion(res_df, units = u_ref_only)
  expect_identical(
    out_df,
    data.frame(
      PPORRES = 10,
      PPTESTCD = "cmax",
      PPORRESU = "ng/mL",
      stringsAsFactors = FALSE
    )
  )
  expect_identical(out_df, pknca_unit_conversion(res_df, units = u_plain))

  # With unit conversions
  u_ref_only_conv <- data.frame(
    PPTESTCD = c("cmax", "clr.last"),
    PCSPEC_ref = c(NA_character_, "plasma"),
    PPORRESU = c("ng/mL", "L/hr"),
    PPSTRESU = c("ug/mL", "mL/hr"),
    conversion_factor = c(0.001, 1000),
    stringsAsFactors = FALSE
  )
  expect_equal(
    pknca_unit_conversion(res_df, units = u_ref_only_conv),
    data.frame(
      PPORRES = 10,
      PPTESTCD = "cmax",
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/mL",
      PPSTRES = 0.01,
      stringsAsFactors = FALSE
    )
  )

  # Degenerate inputs: empty results, NA result, and unmatched reference row
  empty_df <- data.frame(
    PPORRES = numeric(0),
    PPTESTCD = character(0),
    stringsAsFactors = FALSE
  )
  expect_identical(
    pknca_unit_conversion(empty_df, units = u_ref_only),
    data.frame(
      PPORRES = numeric(0),
      PPTESTCD = character(0),
      PPORRESU = character(0),
      stringsAsFactors = FALSE
    )
  )
  na_df <- data.frame(
    PPORRES = NA_real_,
    PPTESTCD = "cmax",
    stringsAsFactors = FALSE
  )
  expect_identical(
    pknca_unit_conversion(na_df, units = u_ref_only),
    data.frame(
      PPORRES = NA_real_,
      PPTESTCD = "cmax",
      PPORRESU = "ng/mL",
      stringsAsFactors = FALSE
    )
  )
  clr_only_df <- data.frame(
    PPORRES = 2,
    PPTESTCD = "clr.last",
    stringsAsFactors = FALSE
  )
  expect_error(
    pknca_unit_conversion(clr_only_df, units = u_ref_only),
    class = "pknca_error_units_partial_missing"
  )

  # When results carry PCSPEC_ref, the reference column and rows are retained
  res_with_ref <- data.frame(
    PCSPEC_ref = c(NA_character_, "plasma"),
    PPORRES = c(10, 2),
    PPTESTCD = c("cmax", "clr.last"),
    stringsAsFactors = FALSE
  )
  expect_identical(
    pknca_unit_conversion(res_with_ref, units = u_ref_only),
    data.frame(
      PCSPEC_ref = c(NA_character_, "plasma"),
      PPORRES = c(10, 2),
      PPTESTCD = c("cmax", "clr.last"),
      PPORRESU = c("ng/mL", "L/hr"),
      stringsAsFactors = FALSE
    )
  )

  # Through pk.nca() with PKNCAdata(units = )
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2),
    conc = c(0, 10, 5)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_int <- data.frame(start = 0, end = 2, cmax = TRUE)
  res_ref_only <- pk.nca(
    PKNCAdata(o_conc, intervals = d_int, units = u_ref_only)
  )
  res_plain <- pk.nca(
    PKNCAdata(o_conc, intervals = d_int, units = u_plain)
  )
  df_ref_only <- as.data.frame(res_ref_only)
  expect_identical(df_ref_only, as.data.frame(res_plain))
  expect_false("PCSPEC_ref" %in% names(df_ref_only))
  expect_identical(df_ref_only$PPTESTCD, "cmax")
  expect_equal(df_ref_only$PPORRES, 10)
  expect_identical(df_ref_only$PPORRESU, "ng/mL")

  # Re-applying pknca_unit_conversion() on a PKNCAresults object
  res_no_units <- pk.nca(PKNCAdata(o_conc, intervals = d_int))
  res_reapplied <- pknca_unit_conversion(res_no_units, units = u_ref_only)
  expect_identical(as.data.frame(res_reapplied), as.data.frame(res_plain))

  # A real grouping column ending in `_ref` stays untouched while an unmatched
  # reference column in the same units table is dropped
  d_conc_arm <- data.frame(
    arm_ref = c(rep("A", 3), rep("B", 3)),
    subject = c(rep(1L, 3), rep(2L, 3)),
    time = rep(0:2, 2),
    conc = rep(c(0, 10, 5), 2),
    stringsAsFactors = FALSE
  )
  expect_warning(
    o_conc_arm <- PKNCAconc(d_conc_arm, conc ~ time | arm_ref + subject),
    class = "pknca_warning_group_col_ref_suffix"
  )
  u_arm_and_ref <- data.frame(
    arm_ref = c("A", "A", "B", "B"),
    PCSPEC_ref = c(NA_character_, "plasma", NA_character_, "plasma"),
    PPTESTCD = c("cmax", "clr.last", "cmax", "clr.last"),
    PPORRESU = c("ng/mL", "L/hr", "ug/L", "mL/hr"),
    stringsAsFactors = FALSE
  )
  expect_no_warning(
    res_arm <- pk.nca(
      PKNCAdata(o_conc_arm, intervals = d_int, units = u_arm_and_ref)
    )
  )
  df_arm <- as.data.frame(res_arm)
  expect_false("PCSPEC_ref" %in% names(df_arm))
  expect_identical(df_arm$arm_ref, c("A", "B"))
  expect_identical(df_arm$PPTESTCD, c("cmax", "cmax"))
  expect_equal(df_arm$PPORRES, c(10, 10))
  expect_identical(df_arm$PPORRESU, c("ng/mL", "ug/L"))
})

test_that("factor unit columns match character columns for one unit with *_pref and CDISC output", {
  d_conc_char <- data.frame(
    subject = rep(1:2, each = 3L),
    time = rep(c(0, 60, 120), 2L),
    conc = c(0, 10, 5, 0, 20, 10),
    volume = rep(c(0, 50, 50), 2L),
    cu = rep("ng/mL", 6L),
    au = rep("ng", 6L),
    tu = rep("min", 6L),
    stringsAsFactors = FALSE
  )
  d_dose_char <- data.frame(
    subject = 1:2,
    time = c(0, 0),
    dose = c(100, 100),
    du = c("mg", "mg"),
    stringsAsFactors = FALSE
  )
  d_conc_fac <- d_conc_char
  d_conc_fac$cu <- factor(d_conc_char$cu, levels = c("unused_c", "mg/L", "ng/mL"))
  d_conc_fac$au <- factor(d_conc_char$au, levels = c("unused_a", "ug", "ng"))
  d_conc_fac$tu <- factor(d_conc_char$tu, levels = c("unused_t", "hr", "min"))
  d_dose_fac <- d_dose_char
  d_dose_fac$du <- factor(d_dose_char$du, levels = c("unused_d", "ug", "mg"))

  ivl <- data.frame(
    start = 0,
    end = 120,
    cmax = TRUE,
    auclast = TRUE,
    cl.last = TRUE,
    ae = TRUE,
    fe = TRUE,
    clr.last = TRUE
  )

  o_conc_char <- PKNCAconc(
    d_conc_char,
    conc ~ time | subject,
    volume = "volume",
    concu = "cu",
    amountu = "au",
    timeu = "tu",
    concu_pref = "ug/L",
    amountu_pref = "ug",
    timeu_pref = "hr"
  )
  o_dose_char <- PKNCAdose(
    d_dose_char,
    dose ~ time | subject,
    doseu = "du",
    doseu_pref = "mg"
  )
  o_conc_fac <- PKNCAconc(
    d_conc_fac,
    conc ~ time | subject,
    volume = "volume",
    concu = "cu",
    amountu = "au",
    timeu = "tu",
    concu_pref = "ug/L",
    amountu_pref = "ug",
    timeu_pref = "hr"
  )
  o_dose_fac <- PKNCAdose(
    d_dose_fac,
    dose ~ time | subject,
    doseu = "du",
    doseu_pref = "mg"
  )

  o_data_char <- PKNCAdata(o_conc_char, o_dose_char, intervals = ivl)
  o_data_fac <- PKNCAdata(o_conc_fac, o_dose_fac, intervals = ivl)
  expect_identical(o_data_fac$units, o_data_char$units)

  res_char <- pk.nca(o_data_char)
  res_fac <- pk.nca(o_data_fac)
  df_char <- as.data.frame(res_char)
  df_fac <- as.data.frame(res_fac)
  expect_identical(df_fac, df_char)

  # Exact checks on original units (not column names or factor codes)
  sub1 <- df_fac[df_fac$subject == 1L, ]
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "auclast"], "min*ng/mL")
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "cl.last"], "mg/(min*ng/mL)")
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "ae"], "ng")
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "fe"], "ng/mg")
  expect_identical(sub1$PPORRESU[sub1$PPTESTCD == "clr.last"], "ng/(min*ng/mL)")

  # CDISC output matches identically
  cdisc_char <- as.data.frame(res_char, out_format = "cdisc")
  cdisc_fac <- as.data.frame(res_fac, out_format = "cdisc")
  expect_identical(cdisc_fac, cdisc_char)

  # Without timeu_pref, CDISC reads the timeu column directly
  o_conc_nopref_char <- PKNCAconc(
    d_conc_char,
    conc ~ time | subject,
    concu = "cu",
    timeu = "tu"
  )
  o_conc_nopref_fac <- PKNCAconc(
    d_conc_fac,
    conc ~ time | subject,
    concu = "cu",
    timeu = "tu"
  )
  ivl_min <- data.frame(start = 0, end = 120, cmax = TRUE, auclast = TRUE)
  res_nopref_char <- pk.nca(PKNCAdata(o_conc_nopref_char, intervals = ivl_min))
  res_nopref_fac <- pk.nca(PKNCAdata(o_conc_nopref_fac, intervals = ivl_min))
  cdisc_nopref_char <- as.data.frame(res_nopref_char, out_format = "cdisc")
  cdisc_nopref_fac <- as.data.frame(res_nopref_fac, out_format = "cdisc")
  expect_identical(cdisc_nopref_fac, cdisc_nopref_char)
  expect_identical(unique(cdisc_nopref_fac$PPSTINT), "PT0M")
  expect_identical(unique(cdisc_nopref_fac$PPENINT), "PT120M")

  # Defense in depth: pknca_cdisc_get_timeu_orig() still returns character when
  # the timeu column is mutated back to a factor after construction
  res_mutated <- res_nopref_fac
  res_mutated$data$conc$data$tu <- factor(
    res_mutated$data$conc$data$tu,
    levels = c("unused_t", "hr", "min")
  )
  expect_identical(PKNCA:::pknca_cdisc_get_timeu_orig(res_mutated), "min")
  expect_identical(
    as.data.frame(res_mutated, out_format = "cdisc"),
    cdisc_nopref_char
  )
})

test_that("factor unit columns match character columns for two units by group and auto intervals", {
  d_conc_char <- data.frame(
    group = rep(c("A", "B"), each = 4L),
    subject = rep(1:2, each = 4L),
    time = c(0, 60, 120, 240, 0, 1, 2, 4),
    conc = c(0, 10, 5, 2, 0, 20, 10, 4),
    volume = rep(c(0, 10, 10, 10), 2L),
    cu = rep(c("ng/mL", "ug/mL"), each = 4L),
    au = rep(c("ng", "ug"), each = 4L),
    tu = rep(c("min", "hr"), each = 4L),
    stringsAsFactors = FALSE
  )
  d_dose_char <- data.frame(
    group = c("A", "A", "B", "B"),
    subject = c(1L, 1L, 2L, 2L),
    time = c(0, 240, 0, 4),
    dose = c(100, 100, 50, 50),
    du = c("mg", "mg", "ug", "ug"),
    stringsAsFactors = FALSE
  )
  d_conc_fac <- d_conc_char
  d_conc_fac$cu <- factor(d_conc_char$cu, levels = c("unused_c", "ug/mL", "ng/mL"))
  d_conc_fac$au <- factor(d_conc_char$au, levels = c("unused_a", "ug", "ng"))
  d_conc_fac$tu <- factor(d_conc_char$tu, levels = c("unused_t", "hr", "min"))
  d_dose_fac <- d_dose_char
  d_dose_fac$du <- factor(d_dose_char$du, levels = c("unused_d", "ug", "mg"))

  o_conc_char <- PKNCAconc(
    d_conc_char,
    conc ~ time | group + subject,
    volume = "volume",
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  o_dose_char <- PKNCAdose(
    d_dose_char,
    dose ~ time | group + subject,
    doseu = "du"
  )
  o_conc_fac <- PKNCAconc(
    d_conc_fac,
    conc ~ time | group + subject,
    volume = "volume",
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  o_dose_fac <- PKNCAdose(
    d_dose_fac,
    dose ~ time | group + subject,
    doseu = "du"
  )

  # Auto-generated intervals exercise pknca_group_timeu() per group
  o_data_auto_char <- PKNCAdata(o_conc_char, o_dose_char)
  o_data_auto_fac <- PKNCAdata(o_conc_fac, o_dose_fac)
  expect_identical(o_data_auto_fac$intervals, o_data_auto_char$intervals)
  expect_identical(o_data_auto_fac$units, o_data_auto_char$units)

  ivl <- data.frame(
    group = c("A", "B"),
    start = c(0, 0),
    end = c(240, 4),
    cmax = TRUE,
    auclast = TRUE,
    cl.last = TRUE,
    ae = TRUE,
    fe = TRUE
  )
  o_data_char <- PKNCAdata(o_conc_char, o_dose_char, intervals = ivl)
  o_data_fac <- PKNCAdata(o_conc_fac, o_dose_fac, intervals = ivl)
  expect_identical(o_data_fac$units, o_data_char$units)

  res_char <- pk.nca(o_data_char)
  res_fac <- pk.nca(o_data_fac)
  df_char <- as.data.frame(res_char)
  df_fac <- as.data.frame(res_fac)
  expect_identical(df_fac, df_char)

  grp_a <- df_fac[df_fac$group == "A", ]
  grp_b <- df_fac[df_fac$group == "B", ]
  expect_identical(grp_a$PPORRESU[grp_a$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(grp_a$PPORRESU[grp_a$PPTESTCD == "auclast"], "min*ng/mL")
  expect_identical(grp_a$PPORRESU[grp_a$PPTESTCD == "cl.last"], "mg/(min*ng/mL)")
  expect_identical(grp_a$PPORRESU[grp_a$PPTESTCD == "ae"], "ng")
  expect_identical(grp_a$PPORRESU[grp_a$PPTESTCD == "fe"], "ng/mg")
  expect_identical(grp_b$PPORRESU[grp_b$PPTESTCD == "cmax"], "ug/mL")
  expect_identical(grp_b$PPORRESU[grp_b$PPTESTCD == "auclast"], "hr*ug/mL")
  expect_identical(grp_b$PPORRESU[grp_b$PPTESTCD == "cl.last"], "ug/(hr*ug/mL)")
  expect_identical(grp_b$PPORRESU[grp_b$PPTESTCD == "ae"], "ug")
  expect_identical(grp_b$PPORRESU[grp_b$PPTESTCD == "fe"], "ug/ug")
})

test_that("factor unit columns match character columns for sparse PK", {
  d_conc_char <- data.frame(
    group = rep(c("A", "B"), each = 6L),
    subject = rep(1:12),
    time = rep(c(0, 0, 1, 1, 2, 2), 2L),
    conc = c(0, 0, 10, 12, 5, 7, 0, 0, 20, 22, 10, 12),
    cu = rep(c("ng/mL", "ug/mL"), each = 6L),
    tu = rep(c("hr", "min"), each = 6L),
    stringsAsFactors = FALSE
  )
  d_dose_char <- data.frame(
    group = c("A", "B"),
    time = c(0, 0),
    dose = c(100, 50),
    du = c("mg", "ug"),
    stringsAsFactors = FALSE
  )
  d_conc_fac <- d_conc_char
  d_conc_fac$cu <- factor(d_conc_char$cu, levels = c("unused", "ug/mL", "ng/mL"))
  d_conc_fac$tu <- factor(d_conc_char$tu, levels = c("unused", "min", "hr"))
  d_dose_fac <- d_dose_char
  d_dose_fac$du <- factor(d_dose_char$du, levels = c("unused", "ug", "mg"))

  ivl <- data.frame(start = 0, end = 2, auclast = TRUE, cmax = TRUE)
  o_data_char <- PKNCAdata(
    PKNCAconc(
      d_conc_char,
      conc ~ time | group + subject,
      sparse = TRUE,
      concu = "cu",
      timeu = "tu"
    ),
    PKNCAdose(d_dose_char, dose ~ time | group, doseu = "du"),
    intervals = ivl
  )
  o_data_fac <- PKNCAdata(
    PKNCAconc(
      d_conc_fac,
      conc ~ time | group + subject,
      sparse = TRUE,
      concu = "cu",
      timeu = "tu"
    ),
    PKNCAdose(d_dose_fac, dose ~ time | group, doseu = "du"),
    intervals = ivl
  )
  expect_identical(o_data_fac$units, o_data_char$units)
  expect_identical(
    as.data.frame(pk.nca(o_data_fac)),
    as.data.frame(pk.nca(o_data_char))
  )
})

test_that("factor unit column that is also a grouping column preserves class, levels, and summary order", {
  d_fac <- data.frame(
    u = factor(
      rep(c("ug/mL", "ng/mL"), each = 3L),
      levels = c("ug/mL", "ng/mL")
    ),
    subject = rep(1:2, each = 3L),
    time = rep(c(0, 1, 2), 2L),
    conc = c(0, 10, 5, 0, 20, 10)
  )
  d_char <- d_fac
  d_char$u <- as.character(d_fac$u)

  o_conc_fac <- PKNCAconc(d_fac, conc ~ time | u + subject, concu = "u")
  o_conc_char <- PKNCAconc(d_char, conc ~ time | u + subject, concu = "u")
  expect_identical(class(o_conc_fac$data$u), "factor")
  expect_identical(levels(o_conc_fac$data$u), c("ug/mL", "ng/mL"))

  ivl <- data.frame(start = 0, end = 2, cmax = TRUE)
  o_data_fac <- PKNCAdata(o_conc_fac, intervals = ivl)
  o_data_char <- PKNCAdata(o_conc_char, intervals = ivl)
  expect_identical(o_data_fac$units, o_data_char$units)

  res_fac <- pk.nca(o_data_fac)
  res_char <- pk.nca(o_data_char)
  df_fac <- as.data.frame(res_fac)
  df_char <- as.data.frame(res_char)

  expect_identical(class(df_fac$u), "factor")
  expect_identical(levels(df_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(as.character(df_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(df_fac$PPORRESU, c("ug/mL", "ng/mL"))
  expect_identical(df_fac$PPORRES, c(10, 20))

  # Values match character-column results once aligned by group and parameter
  df_fac_cmp <- df_fac
  df_fac_cmp$u <- as.character(df_fac_cmp$u)
  df_fac_cmp <- df_fac_cmp[order(df_fac_cmp$u, df_fac_cmp$subject, df_fac_cmp$PPTESTCD), ]
  df_char_cmp <- df_char[order(df_char$u, df_char$subject, df_char$PPTESTCD), ]
  row.names(df_fac_cmp) <- NULL
  row.names(df_char_cmp) <- NULL
  expect_identical(df_fac_cmp, df_char_cmp)

  # Summary keeps factor class, levels, and factor-level row order
  s_fac <- summary(res_fac)
  s_char <- summary(res_char)
  expect_identical(class(s_fac$u), "factor")
  expect_identical(levels(s_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(as.character(s_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(s_char$u, c("ng/mL", "ug/mL"))
  expect_identical(s_fac$Cmax, c("10.0 ug/mL", "20.0 ng/mL"))

  # Sparse PK with factor unit column as grouping column
  d_sp_fac <- data.frame(
    u = factor(
      rep(c("ug/mL", "ng/mL"), each = 6L),
      levels = c("ug/mL", "ng/mL")
    ),
    subject = 1:12,
    time = rep(c(0, 0, 1, 1, 2, 2), 2L),
    conc = c(0, 0, 10, 12, 5, 7, 0, 0, 20, 22, 10, 12),
    tu = factor(rep(c("min", "hr"), each = 6L), levels = c("unused", "hr", "min"))
  )
  d_sp_char <- d_sp_fac
  d_sp_char$u <- as.character(d_sp_fac$u)
  d_sp_char$tu <- as.character(d_sp_fac$tu)

  o_sp_fac <- PKNCAconc(
    d_sp_fac,
    conc ~ time | u + subject,
    sparse = TRUE,
    concu = "u",
    timeu = "tu"
  )
  o_sp_char <- PKNCAconc(
    d_sp_char,
    conc ~ time | u + subject,
    sparse = TRUE,
    concu = "u",
    timeu = "tu"
  )
  expect_identical(o_sp_fac$data_sparse$u, d_sp_fac$u)
  expect_identical(o_sp_fac$data_sparse$tu, d_sp_fac$tu)

  ivl_sp <- data.frame(start = 0, end = 2, cmax = TRUE, auclast = TRUE)
  res_sp_fac <- pk.nca(PKNCAdata(o_sp_fac, intervals = ivl_sp))
  res_sp_char <- pk.nca(PKNCAdata(o_sp_char, intervals = ivl_sp))
  df_sp_fac <- as.data.frame(res_sp_fac)
  df_sp_char <- as.data.frame(res_sp_char)
  expect_identical(class(df_sp_fac$u), "factor")
  expect_identical(levels(df_sp_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(
    df_sp_fac$PPORRESU[df_sp_fac$PPTESTCD == "cmax"],
    c("ug/mL", "ng/mL")
  )
  expect_identical(
    df_sp_fac$PPORRESU[df_sp_fac$PPTESTCD == "auclast"],
    c("min*ug/mL", "hr*ng/mL")
  )

  df_sp_fac_cmp <- df_sp_fac
  df_sp_fac_cmp$u <- as.character(df_sp_fac_cmp$u)
  df_sp_fac_cmp <- df_sp_fac_cmp[order(df_sp_fac_cmp$u, df_sp_fac_cmp$PPTESTCD), ]
  df_sp_char_cmp <- df_sp_char[order(df_sp_char$u, df_sp_char$PPTESTCD), ]
  row.names(df_sp_fac_cmp) <- NULL
  row.names(df_sp_char_cmp) <- NULL
  expect_identical(df_sp_fac_cmp, df_sp_char_cmp)

  s_sp_fac <- summary(res_sp_fac)
  expect_identical(class(s_sp_fac$u), "factor")
  expect_identical(levels(s_sp_fac$u), c("ug/mL", "ng/mL"))
  expect_identical(as.character(s_sp_fac$u), c("ug/mL", "ng/mL"))
})

test_that("factor unit columns are read as labels across auto intervals, difftime durations, warnings, and errors", {
  # Auto-generated intervals when timeu is also a factor grouping column
  d_conc_fac <- data.frame(
    tu = factor(rep(c("min", "hr"), each = 4L), levels = c("min", "hr")),
    subject = rep(1:2, each = 4L),
    time = c(0, 60, 120, 240, 0, 1, 2, 4),
    conc = c(0, 10, 5, 2, 0, 20, 10, 4),
    cu = factor(rep(c("ng/mL", "ug/mL"), each = 4L), levels = c("ug/mL", "ng/mL"))
  )
  d_dose_fac <- data.frame(
    tu = factor(c("min", "min", "hr", "hr"), levels = c("min", "hr")),
    subject = c(1L, 1L, 2L, 2L),
    time = c(0, 240, 0, 4),
    dose = c(100, 100, 50, 50),
    du = factor(c("mg", "mg", "ug", "ug"), levels = c("ug", "mg"))
  )
  d_conc_char <- d_conc_fac
  d_conc_char$tu <- as.character(d_conc_fac$tu)
  d_conc_char$cu <- as.character(d_conc_fac$cu)
  d_dose_char <- d_dose_fac
  d_dose_char$tu <- as.character(d_dose_fac$tu)
  d_dose_char$du <- as.character(d_dose_fac$du)

  o_data_fac <- PKNCAdata(
    PKNCAconc(d_conc_fac, conc ~ time | tu + subject, concu = "cu", timeu = "tu"),
    PKNCAdose(d_dose_fac, dose ~ time | tu + subject, doseu = "du")
  )
  o_data_char <- PKNCAdata(
    PKNCAconc(d_conc_char, conc ~ time | tu + subject, concu = "cu", timeu = "tu"),
    PKNCAdose(d_dose_char, dose ~ time | tu + subject, doseu = "du")
  )
  expect_identical(class(o_data_fac$intervals$tu), "factor")
  expect_identical(levels(o_data_fac$intervals$tu), c("min", "hr"))
  expect_identical(o_data_fac$units, o_data_char$units)
  expect_identical(
    as.character(o_data_fac$intervals$tu),
    c("min", "hr")
  )
  expect_identical(o_data_fac$intervals$end, c(240, 4))

  # difftime duration conversion and legacy single-dose warning read factor timeu
  d_dt_conc_fac <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(c(0, 30, 60, 90, 120), 2L),
    conc = c(0, 20, 10, 5, 2.5, 0, 40, 20, 10, 5),
    tu = factor(rep("min", 10L), levels = c("hr", "min"))
  )
  d_dt_dose_fac <- data.frame(
    subject = 1:2,
    time = c(0, 0),
    dose = c(100, 100),
    dur = as.difftime(c(30, 30), units = "mins"),
    du = factor(c("mg", "mg"), levels = c("ug", "mg"))
  )
  d_dt_conc_char <- d_dt_conc_fac
  d_dt_conc_char$tu <- as.character(d_dt_conc_fac$tu)
  d_dt_dose_char <- d_dt_dose_fac
  d_dt_dose_char$du <- as.character(d_dt_dose_fac$du)

  ivl_dt <- data.frame(start = 0, end = 120, cmax = TRUE, mrt.iv.last = TRUE)
  res_dt_fac <- pk.nca(PKNCAdata(
    PKNCAconc(d_dt_conc_fac, conc ~ time | subject, concu = "ng/mL", timeu = "tu"),
    PKNCAdose(
      d_dt_dose_fac,
      dose ~ time | subject,
      route = "intravascular",
      duration = "dur",
      doseu = "du"
    ),
    intervals = ivl_dt
  ))
  res_dt_char <- pk.nca(PKNCAdata(
    PKNCAconc(d_dt_conc_char, conc ~ time | subject, concu = "ng/mL", timeu = "tu"),
    PKNCAdose(
      d_dt_dose_char,
      dose ~ time | subject,
      route = "intravascular",
      duration = "dur",
      doseu = "du"
    ),
    intervals = ivl_dt
  ))
  expect_identical(as.data.frame(res_dt_fac), as.data.frame(res_dt_char))

  expect_warning(
    PKNCAdata(
      PKNCAconc(d_dt_conc_fac, conc ~ time | subject, timeu = "tu"),
      PKNCAdose(
        d_dt_dose_fac[, c("subject", "time", "dose", "du")],
        dose ~ time | subject,
        doseu = "du"
      ),
      options = list(auto.interval.method = "legacy")
    ),
    regexp = "'min'",
    class = "pknca_warning_single_dose_aucs_unit"
  )

  # Nonuniform unit errors report factor labels rather than integer codes
  d_nu_conc <- data.frame(
    subject = c(1L, 1L),
    time = c(0, 1),
    conc = c(0, 10),
    cu = factor(c("ng/mL", "ug/mL"), levels = c("ug/mL", "ng/mL"))
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_nu_conc, conc ~ time | subject, concu = "cu"),
      intervals = data.frame(start = 0, end = 1, cmax = TRUE)
    ),
    regexp = "ng/mL.*ug/mL",
    class = "pknca_error_units_nonuniform_groups"
  )
  d_nu_dose <- data.frame(
    subject = c(1L, 1L),
    time = c(0, 12),
    dose = c(100, 100),
    du = factor(c("mg", "ug"), levels = c("ug", "mg"))
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_nu_conc[1L, ], conc ~ time | subject, concu = "cu"),
      PKNCAdose(d_nu_dose, dose ~ time | subject, doseu = "du"),
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    ),
    regexp = "mg, ug",
    class = "pknca_error_units_nonuniform_groups"
  )
})

test_that("pknca_units_table.PKNCAdata() scales linearly in group strata and deduplicates unit tuples", {
  n_params <- nrow(
    pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  )
  unit_pool <- as.vector(
    outer(c("ng", "ug", "mg", "pg"), c("mL", "L", "dL", "uL"), paste, sep = "/")
  )
  for (k in c(1L, 4L, 8L)) {
    analytes <- paste0("A", seq_len(k))
    d_conc <- expand.grid(
      time = c(0, 1, 2, 4),
      subject = 1:2,
      analyte = analytes,
      stringsAsFactors = FALSE
    )
    d_conc$conc <- 1
    d_conc$cu <- unit_pool[match(d_conc$analyte, analytes)]
    o_conc <- PKNCAconc(
      d_conc, conc ~ time | analyte + subject,
      concu = "cu", timeu = "hr", amountu = "mg"
    )
    o_dose <- PKNCAdose(
      data.frame(subject = 1:2, time = 0, dose = 1),
      dose ~ time | subject,
      doseu = "mg"
    )
    o_data <- PKNCAdata(o_conc, o_dose)
    expect_equal(nrow(o_data$units), k * n_params)
    expect_false(any(grepl("_ref$", names(o_data$units))))
    if (k == 1L) {
      expect_false("analyte" %in% names(o_data$units))
    } else {
      expect_true("analyte" %in% names(o_data$units))
      expect_equal(
        o_data$units$PPORRESU[o_data$units$PPTESTCD == "cmax"],
        unit_pool[seq_len(k)]
      )
    }
  }

  # Many subjects sharing two distinct unit tuples keep one block per subject
  # and match the per-stratum units exactly
  n_subj <- 16L
  d_sub <- expand.grid(
    time = c(0, 1, 2, 4),
    subject = seq_len(n_subj),
    stringsAsFactors = FALSE
  )
  d_sub$conc <- 1
  d_sub$cu <- ifelse(d_sub$subject <= n_subj / 2L, "ng/mL", "ug/L")
  o_sub <- PKNCAconc(d_sub, conc ~ time | subject, concu = "cu", timeu = "hr")
  o_dose_sub <- PKNCAdose(
    data.frame(subject = seq_len(n_subj), time = 0, dose = 1),
    dose ~ time | subject,
    doseu = "mg"
  )
  o_data_sub <- PKNCAdata(o_sub, o_dose_sub)
  expect_equal(nrow(o_data_sub$units), n_subj * n_params)
  expect_false("subject_ref" %in% names(o_data_sub$units))
  u_cmax_sub <- o_data_sub$units[o_data_sub$units$PPTESTCD == "cmax", ]
  expect_equal(u_cmax_sub$subject, as.character(seq_len(n_subj)))
  expect_equal(
    u_cmax_sub$PPORRESU,
    ifelse(seq_len(n_subj) <= n_subj / 2L, "ng/mL", "ug/L")
  )
})

test_that("auto-built, manual per-group, and legacy _ref units tables give identical secondary results", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(
    subject = rep(1:2, each = 5L),
    PCSPEC = rep(c("plasma", "urine"), times = c(3L, 2L)),
    time = c(0, 12, 24, 0, 12),
    conc = c(10, 6, 2, 2, 1),
    vol = c(NA, NA, NA, 100, 150)
  )
  d_conc$cu <- ifelse(d_conc$PCSPEC == "plasma", "ng/mL", "mg/L")
  iv <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0,
    end = 24,
    interval_id = c("plasma024", NA),
    auclast = c(TRUE, FALSE),
    cmax = TRUE,
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = c(NA, "plasma024"),
    ratio.cmax = c(FALSE, TRUE),
    ratio.cmax_ref = c(NA, "plasma024")
  )

  for (ac in c(TRUE, FALSE)) {
    for (time_pref in list(NULL, "day")) {
      o_conc <- PKNCAconc(
        d_conc, conc ~ time | PCSPEC + subject, volume = "vol",
        concu = "cu", timeu = "hr", amountu = "mg", timeu_pref = time_pref
      )
      o_auto <- PKNCAdata(
        o_conc, intervals = iv,
        options = list(auc.method = "linear", auto_convert_units = ac)
      )
      r_auto <- as.data.frame(pk.nca(o_auto))

      # Manual per-group table without _ref columns
      u_plasma <- pknca_units_table(
        concu = "ng/mL", timeu = "hr", amountu = "mg",
        timeu_pref = time_pref, auto_convert = ac
      )
      u_urine <- pknca_units_table(
        concu = "mg/L", timeu = "hr", amountu = "mg",
        timeu_pref = time_pref, auto_convert = ac
      )
      u_manual <- rbind(
        cbind(PCSPEC = "plasma", u_plasma),
        cbind(PCSPEC = "urine", u_urine)
      )
      o_manual <- PKNCAdata(
        o_conc, intervals = iv, units = u_manual,
        options = list(auc.method = "linear", auto_convert_units = ac)
      )
      r_manual <- as.data.frame(pk.nca(o_manual))
      expect_equal(r_manual, r_auto)

      # Legacy table with eager _ref columns
      u_legacy <- PKNCA:::pknca_units_table_secondary(
        units = u_manual,
        unit_tables = list(u_plasma, u_urine),
        group_values = data.frame(PCSPEC = c("plasma", "urine")),
        own_conversions = ac
      )
      o_legacy <- PKNCAdata(
        o_conc, intervals = iv, units = u_legacy,
        options = list(auc.method = "linear", auto_convert_units = ac)
      )
      r_legacy <- as.data.frame(pk.nca(o_legacy))
      expect_equal(r_legacy, r_auto)
    }
  }
})

test_that("unit-parsing and registry helpers handle degenerate inputs", {
  expect_identical(PKNCA:::pknca_units_amount_basis_vec(character(0)), character(0))
  expect_identical(
    PKNCA:::pknca_units_amount_basis_vec(NA_character_),
    NA_character_
  )
  expect_identical(
    PKNCA:::pknca_units_amount_basis_vec(c("ng/mL", "nmol/L", "ng/mL", NA, "IU/mL")),
    c("g", "mol", "g", NA_character_, NA_character_)
  )
  expect_identical(PKNCA:::pknca_units_amount_ratio("ng/mL", "ng/mL"), "g/g")
  expect_identical(PKNCA:::pknca_units_amount_ratio("IU/mL", "IU/mL"), NA_character_)
  expect_false(PKNCA:::pknca_units_amount_mixed("ng/mL", "ng/mL"))
  expect_true(PKNCA:::pknca_units_amount_mixed("ng/mL", "nmol/L"))

  by_type <- PKNCA:::pknca_units_params_by_type()
  expect_identical(
    pknca_find_units_param("conc", params_by_type = by_type),
    pknca_find_units_param("conc")
  )
  expect_error(
    pknca_find_units_param("not_a_type", params_by_type = by_type),
    class = "pknca_error_units_no_params_for_type"
  )

  expect_identical(PKNCA:::is_metabolite_ratio(character(0)), logical(0))
  expect_identical(
    PKNCA:::is_metabolite_ratio(c("mr.cmax", "cmax", "mr.not_registered", NA_character_)),
    c(TRUE, FALSE, FALSE, FALSE)
  )

  # pknca_units_table_join_pairs() leaves units untouched when all _ref values are NA
  u_two <- rbind(
    cbind(analyte = "parent", pknca_units_table(concu = "ng/mL", timeu = "hr", auto_convert = FALSE)),
    cbind(analyte = "M1", pknca_units_table(concu = "ug/mL", timeu = "hr", auto_convert = FALSE))
  )
  res_all_na_ref <- data.frame(
    analyte = c("parent", "M1"),
    analyte_ref = c(NA_character_, NA_character_),
    PPTESTCD = c("cmax", "cmax"),
    PPORRES = c(10, 5),
    stringsAsFactors = FALSE
  )
  expect_identical(
    PKNCA:::pknca_units_table_join_pairs(u_two, res_all_na_ref),
    u_two
  )
})

test_that("metabolite ratio mixed units are decided on standardized units when present", {
  # Exact linear-AUC and log-linear half-life fixture:
  # parent: cmax = 80, auclast = 145, lambda.z = log(2),
  #         aucinf.obs = 145 + 10 / log(2)
  # M1:     cmax = 40, auclast = 66,  lambda.z = log(2),
  #         aucinf.obs = 66 + 4 / log(2)
  d_conc <- data.frame(
    subject = rep(1L, 10L),
    analyte = rep(c("parent", "M1"), each = 5L),
    time = rep(0:4, 2L),
    conc = c(0, 80, 40, 20, 10, 0, 40, 16, 8, 4),
    stringsAsFactors = FALSE
  )
  iv_all <- data.frame(
    analyte = c("parent", "M1"),
    start = c(0, 0),
    end = c(Inf, Inf),
    interval_id = c("p", NA_character_),
    cmax = c(TRUE, TRUE),
    auclast = c(TRUE, TRUE),
    aucinf.obs = c(TRUE, TRUE),
    mr.cmax = c(FALSE, TRUE),
    mr.cmax_ref = c(NA_character_, "p"),
    mr.auclast = c(FALSE, TRUE),
    mr.auclast_ref = c(NA_character_, "p"),
    mr.aucinf.obs = c(FALSE, TRUE),
    mr.aucinf.obs_ref = c(NA_character_, "p"),
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject / analyte)

  exp_cmax_raw <- 40 / 80
  exp_auclast_raw <- 66 / 145
  exp_aucinf_raw <- (66 + 4 / log(2)) / (145 + 10 / log(2))

  conv_molar <- data.frame(
    PPORRESU = c("ng/mL", "hr*ng/mL"),
    PPSTRESU = c("nmol/L", "hr*nmol/L"),
    conversion_factor = c(5, 5),
    stringsAsFactors = FALSE
  )

  # (a) Bound tables: parent converted to nmol/L, M1 unconverted in ng/mL
  # (M1 lacks PPSTRESU and conversion_factor before bind_rows)
  u_parent_molar <- pknca_units_table(
    concu = "ng/mL", timeu = "hr",
    conversions = conv_molar, auto_convert = FALSE
  )
  u_parent_molar$analyte <- "parent"
  u_m1_mass <- pknca_units_table(
    concu = "ng/mL", timeu = "hr", auto_convert = FALSE
  )
  u_m1_mass$analyte <- "M1"
  u_mixed_bind <- as.data.frame(dplyr::bind_rows(u_parent_molar, u_m1_mass))

  for (param in c("mr.cmax", "mr.auclast", "mr.aucinf.obs")) {
    base <- sub("^mr\\.", "", param)
    iv_one <- data.frame(
      analyte = c("parent", "M1"),
      start = c(0, 0),
      end = c(Inf, Inf),
      interval_id = c("p", NA_character_),
      stringsAsFactors = FALSE
    )
    iv_one[[base]] <- c(TRUE, TRUE)
    iv_one[[param]] <- c(FALSE, TRUE)
    iv_one[[paste0(param, "_ref")]] <- c(NA_character_, "p")
    dat_mixed <- PKNCAdata(
      o_conc, intervals = iv_one, units = u_mixed_bind,
      options = list(auc.method = "linear")
    )
    expect_error(
      pk.nca(dat_mixed),
      class = "pknca_error_mr_units_mixed"
    )
  }

  # Reverse of (a): M1 converted to molar, parent left unconverted mass
  u_m1_molar_a <- u_parent_molar
  u_m1_molar_a$analyte <- "M1"
  u_parent_mass_a <- u_m1_mass
  u_parent_mass_a$analyte <- "parent"
  u_mixed_bind_rev <- as.data.frame(
    dplyr::bind_rows(u_parent_mass_a, u_m1_molar_a)
  )
  expect_error(
    pk.nca(
      PKNCAdata(
        o_conc, intervals = iv_all, units = u_mixed_bind_rev,
        options = list(auc.method = "linear")
      )
    ),
    class = "pknca_error_mr_units_mixed"
  )

  # (b1) Parent measured in nmol/L (explicit PPSTRESU) + M1 in ng/mL converted
  # to nmol/L with factor 5
  u_parent_nmol_std <- pknca_units_table(
    concu = "nmol/L", timeu = "hr", auto_convert = FALSE
  )
  u_parent_nmol_std$PPSTRESU <- u_parent_nmol_std$PPORRESU
  u_parent_nmol_std$conversion_factor <- 1
  u_parent_nmol_std$analyte <- "parent"

  u_m1_to_nmol <- pknca_units_table(
    concu = "ng/mL", timeu = "hr",
    conversions = conv_molar, auto_convert = FALSE
  )
  u_m1_to_nmol$analyte <- "M1"
  u_b1 <- as.data.frame(dplyr::bind_rows(u_parent_nmol_std, u_m1_to_nmol))

  # (b2) Same via bind_rows() without manually adding PPSTRESU to parent
  u_parent_nmol_raw <- pknca_units_table(
    concu = "nmol/L", timeu = "hr", auto_convert = FALSE
  )
  u_parent_nmol_raw$analyte <- "parent"
  u_b2 <- as.data.frame(dplyr::bind_rows(u_parent_nmol_raw, u_m1_to_nmol))

  # (b3) Same via pknca_units_table(PKNCAdata) with concu column + conversion
  d_conc_cu <- d_conc
  d_conc_cu$cu <- ifelse(d_conc_cu$analyte == "parent", "nmol/L", "ng/mL")
  o_conc_cu <- PKNCAconc(
    d_conc_cu, conc ~ time | subject / analyte,
    concu = "cu", timeu = "hr"
  )
  u_b3 <- pknca_units_table(
    PKNCAdata(o_conc_cu, intervals = iv_all),
    conversions = conv_molar,
    auto_convert = FALSE
  )

  for (u_case in list(u_b1, u_b2, u_b3)) {
    res <- as.data.frame(
      pk.nca(
        PKNCAdata(
          o_conc, intervals = iv_all, units = u_case,
          options = list(auc.method = "linear")
        )
      )
    )

    row_parent_auc <- res[res$analyte == "parent" & res$PPTESTCD == "auclast", ]
    expect_equal(row_parent_auc$PPORRES, 145)
    expect_identical(row_parent_auc$PPORRESU, "hr*nmol/L")
    expect_equal(row_parent_auc$PPSTRES, 145)
    expect_identical(row_parent_auc$PPSTRESU, "hr*nmol/L")

    row_cmax <- res[res$analyte == "M1" & res$PPTESTCD == "mr.cmax", ]
    expect_equal(row_cmax$PPORRES, exp_cmax_raw)
    expect_identical(row_cmax$PPORRESU, "(ng/mL)/(nmol/L)")
    expect_equal(row_cmax$PPSTRES, exp_cmax_raw * 5)
    expect_identical(row_cmax$PPSTRESU, "mol/mol")

    row_auclast <- res[res$analyte == "M1" & res$PPTESTCD == "mr.auclast", ]
    expect_equal(row_auclast$PPORRES, exp_auclast_raw, tolerance = 1e-12)
    expect_identical(row_auclast$PPORRESU, "(hr*ng/mL)/(hr*nmol/L)")
    expect_equal(row_auclast$PPSTRES, exp_auclast_raw * 5, tolerance = 1e-12)
    expect_identical(row_auclast$PPSTRESU, "mol/mol")

    row_aucinf <- res[res$analyte == "M1" & res$PPTESTCD == "mr.aucinf.obs", ]
    expect_equal(row_aucinf$PPORRES, exp_aucinf_raw, tolerance = 1e-12)
    expect_identical(row_aucinf$PPORRESU, "(hr*ng/mL)/(hr*nmol/L)")
    expect_equal(row_aucinf$PPSTRES, exp_aucinf_raw * 5, tolerance = 1e-12)
    expect_identical(row_aucinf$PPSTRESU, "mol/mol")
  }

  # Reverse of (b): parent measured in ng/mL converted to nmol/L (factor 5),
  # M1 measured in nmol/L
  u_parent_to_nmol <- u_m1_to_nmol
  u_parent_to_nmol$analyte <- "parent"
  u_m1_nmol_raw <- u_parent_nmol_raw
  u_m1_nmol_raw$analyte <- "M1"
  u_rev_b <- as.data.frame(dplyr::bind_rows(u_parent_to_nmol, u_m1_nmol_raw))
  res_rev <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc, intervals = iv_all, units = u_rev_b,
        options = list(auc.method = "linear")
      )
    )
  )
  row_cmax_rev <- res_rev[
    res_rev$analyte == "M1" & res_rev$PPTESTCD == "mr.cmax",
  ]
  expect_equal(row_cmax_rev$PPORRES, exp_cmax_raw)
  expect_identical(row_cmax_rev$PPORRESU, "(nmol/L)/(ng/mL)")
  expect_equal(row_cmax_rev$PPSTRES, exp_cmax_raw / 5)
  expect_identical(row_cmax_rev$PPSTRESU, "mol/mol")

  row_auclast_rev <- res_rev[
    res_rev$analyte == "M1" & res_rev$PPTESTCD == "mr.auclast",
  ]
  expect_equal(row_auclast_rev$PPORRES, exp_auclast_raw, tolerance = 1e-12)
  expect_identical(row_auclast_rev$PPORRESU, "(hr*nmol/L)/(hr*ng/mL)")
  expect_equal(row_auclast_rev$PPSTRES, exp_auclast_raw / 5, tolerance = 1e-12)
  expect_identical(row_auclast_rev$PPSTRESU, "mol/mol")

  row_aucinf_rev <- res_rev[
    res_rev$analyte == "M1" & res_rev$PPTESTCD == "mr.aucinf.obs",
  ]
  expect_equal(row_aucinf_rev$PPORRES, exp_aucinf_raw, tolerance = 1e-12)
  expect_identical(row_aucinf_rev$PPORRESU, "(hr*nmol/L)/(hr*ng/mL)")
  expect_equal(row_aucinf_rev$PPSTRES, exp_aucinf_raw / 5, tolerance = 1e-12)
  expect_identical(row_aucinf_rev$PPSTRESU, "mol/mol")

  # Partial conversion: M1 converts only concentration (not AUC) to nmol/L;
  # mr.cmax succeeds in mol/mol while mr.auclast errors as mixed
  u_m1_conc_only <- pknca_units_table(
    concu = "ng/mL", timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL", PPSTRESU = "nmol/L", conversion_factor = 5,
      stringsAsFactors = FALSE
    ),
    auto_convert = FALSE
  )
  u_m1_conc_only$analyte <- "M1"
  u_partial <- as.data.frame(dplyr::bind_rows(u_parent_nmol_raw, u_m1_conc_only))
  iv_cmax_only <- data.frame(
    analyte = c("parent", "M1"),
    start = c(0, 0),
    end = c(Inf, Inf),
    interval_id = c("p", NA_character_),
    cmax = c(TRUE, TRUE),
    mr.cmax = c(FALSE, TRUE),
    mr.cmax_ref = c(NA_character_, "p"),
    stringsAsFactors = FALSE
  )
  res_cmax_only <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc, intervals = iv_cmax_only, units = u_partial,
        options = list(auc.method = "linear")
      )
    )
  )
  row_mr_cmax <- res_cmax_only[
    res_cmax_only$analyte == "M1" & res_cmax_only$PPTESTCD == "mr.cmax",
  ]
  expect_equal(row_mr_cmax$PPSTRES, exp_cmax_raw * 5)
  expect_identical(row_mr_cmax$PPSTRESU, "mol/mol")

  iv_auc_only <- data.frame(
    analyte = c("parent", "M1"),
    start = c(0, 0),
    end = c(Inf, Inf),
    interval_id = c("p", NA_character_),
    auclast = c(TRUE, TRUE),
    mr.auclast = c(FALSE, TRUE),
    mr.auclast_ref = c(NA_character_, "p"),
    stringsAsFactors = FALSE
  )
  expect_error(
    pk.nca(
      PKNCAdata(
        o_conc, intervals = iv_auc_only, units = u_partial,
        options = list(auc.method = "linear")
      )
    ),
    class = "pknca_error_mr_units_mixed"
  )
})

test_that("metabolite ratio reconciles different molar standardized units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(
    subject = rep(1L, 6L),
    analyte = rep(c("parent", "M1"), each = 3L),
    time = rep(0:2, 2L),
    conc = c(0, 10, 5, 0, 4, 2),
    stringsAsFactors = FALSE
  )
  iv <- data.frame(
    analyte = c("parent", "M1"),
    start = c(0, 0),
    end = c(2, 2),
    interval_id = c("p", NA_character_),
    auclast = c(TRUE, TRUE),
    mr.auclast = c(FALSE, TRUE),
    mr.auclast_ref = c(NA_character_, "p"),
    stringsAsFactors = FALSE
  )
  u_parent <- pknca_units_table(
    concu = "nmol/L", timeu = "hr", auto_convert = FALSE
  )
  u_parent$analyte <- "parent"
  u_m1 <- pknca_units_table(
    concu = "ng/mL", timeu = "hr",
    conversions = data.frame(
      PPORRESU = c("ng/mL", "hr*ng/mL"),
      PPSTRESU = c("umol/L", "hr*umol/L"),
      conversion_factor = c(0.005, 0.005),
      stringsAsFactors = FALSE
    ),
    auto_convert = FALSE
  )
  u_m1$analyte <- "M1"
  u_bind <- as.data.frame(dplyr::bind_rows(u_parent, u_m1))
  res <- as.data.frame(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | subject / analyte),
        intervals = iv, units = u_bind,
        options = list(auc.method = "linear")
      )
    )
  )
  row_mr <- res[res$analyte == "M1" & res$PPTESTCD == "mr.auclast", ]
  expect_equal(row_mr$PPORRES, 0.4)
  expect_identical(row_mr$PPORRESU, "(hr*ng/mL)/(hr*nmol/L)")
  expect_equal(row_mr$PPSTRES, 2)
  expect_identical(row_mr$PPSTRESU, "mol/mol")
})

test_that("pknca_units_fill_unconverted_std() and pknca_units_mr_pair_mixed() handle edge cases", {
  # Empty table and table without standardization columns are unchanged
  empty_std <- data.frame(
    PPTESTCD = character(0),
    PPORRESU = character(0),
    PPSTRESU = character(0),
    conversion_factor = numeric(0),
    stringsAsFactors = FALSE
  )
  expect_identical(PKNCA:::pknca_units_fill_unconverted_std(empty_std), empty_std)

  no_cf <- data.frame(
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    PPSTRESU = NA_character_,
    stringsAsFactors = FALSE
  )
  expect_false(PKNCA:::pknca_units_has_std_cols(no_cf))
  expect_identical(PKNCA:::pknca_units_fill_unconverted_std(no_cf), no_cf)

  # Fills NA PPSTRESU when factor is NA or 1; preserves NA PPORRESU and non-1 factor
  tbl <- data.frame(
    PPTESTCD = c("cmax", "auclast", "tlast", "aucinf.obs"),
    PPORRESU = factor(c("ng/mL", "hr*ng/mL", NA_character_, "hr*ng/mL")),
    PPSTRESU = factor(c(NA_character_, NA_character_, NA_character_, NA_character_)),
    conversion_factor = c(NA_real_, 1, NA_real_, 5)
  )
  filled <- PKNCA:::pknca_units_fill_unconverted_std(tbl)
  expect_identical(
    filled$PPSTRESU,
    c("ng/mL", "hr*ng/mL", NA_character_, NA_character_)
  )
  expect_equal(filled$conversion_factor, c(1, 1, NA_real_, 5))

  # Mixed-pair helper: standardized units win when present, original otherwise
  expect_false(
    PKNCA:::pknca_units_mr_pair_mixed("ng/mL", "nmol/L", "nmol/L", "nmol/L")
  )
  expect_true(
    PKNCA:::pknca_units_mr_pair_mixed("ng/mL", "ng/mL", "ng/mL", "nmol/L")
  )
  expect_true(
    PKNCA:::pknca_units_mr_pair_mixed("ng/mL", "ng/mL", NA_character_, "nmol/L")
  )
  expect_true(
    PKNCA:::pknca_units_mr_pair_mixed("ng/mL", "nmol/L", NA_character_, NA_character_)
  )
  expect_false(
    PKNCA:::pknca_units_mr_pair_mixed(NA_character_, "nmol/L", NA_character_, NA_character_)
  )
  expect_false(
    PKNCA:::pknca_units_mr_pair_mixed(NA_character_, NA_character_, NA_character_, NA_character_)
  )
})

test_that("bound converted and unconverted units tables fill PPSTRES and PPSTRESU for ordinary parameters", {
  d_conc <- data.frame(
    subject = rep(1L, 4L),
    analyte = c("A", "A", "B", "B"),
    time = c(0, 1, 0, 1),
    conc = c(0, 10, 0, 4),
    stringsAsFactors = FALSE
  )
  iv <- data.frame(start = 0, end = Inf, cmax = TRUE)
  u_conv <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/mL",
      conversion_factor = 0.001,
      stringsAsFactors = FALSE
    ),
    auto_convert = FALSE
  )
  u_conv$analyte <- "A"
  u_plain <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    auto_convert = FALSE
  )
  u_plain$analyte <- "B"
  u_bind <- as.data.frame(dplyr::bind_rows(u_conv, u_plain))

  # Unconverted rows have NA standardization columns before unit conversion
  u_plain_cmax <- u_bind[u_bind$analyte == "B" & u_bind$PPTESTCD == "cmax", ]
  expect_identical(u_plain_cmax$PPSTRESU, NA_character_)
  expect_identical(u_plain_cmax$conversion_factor, NA_real_)

  o_conc <- PKNCAconc(d_conc, conc ~ time | subject / analyte)
  o_data <- PKNCAdata(o_conc, intervals = iv, units = u_bind)
  res <- as.data.frame(pk.nca(o_data))

  row_a <- res[res$analyte == "A" & res$PPTESTCD == "cmax", ]
  expect_equal(row_a$PPORRES, 10)
  expect_identical(row_a$PPORRESU, "ng/mL")
  expect_equal(row_a$PPSTRES, 0.01)
  expect_identical(row_a$PPSTRESU, "ug/mL")

  row_b <- res[res$analyte == "B" & res$PPTESTCD == "cmax", ]
  expect_equal(row_b$PPORRES, 4)
  expect_identical(row_b$PPORRESU, "ng/mL")
  expect_equal(row_b$PPSTRES, 4)
  expect_identical(row_b$PPSTRESU, "ng/mL")

  # Direct data.frame method fills unconverted rows identically
  df_in <- data.frame(
    analyte = c("A", "B"),
    PPTESTCD = c("cmax", "cmax"),
    PPORRES = c(10, 4),
    stringsAsFactors = FALSE
  )
  df_out <- pknca_unit_conversion(df_in, units = u_bind)
  expect_equal(df_out$PPORRES, c(10, 4))
  expect_identical(df_out$PPORRESU, c("ng/mL", "ng/mL"))
  expect_equal(df_out$PPSTRES, c(0.01, 4))
  expect_identical(df_out$PPSTRESU, c("ug/mL", "ng/mL"))
})

test_that("hand-edited own rows of data$units apply to linked secondary parameters", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- rbind(
    clr_units_profile(1, "plasma"),
    clr_units_profile(1, "urine")
  )
  d_conc$cu <- ifelse(d_conc$PCSPEC == "plasma", "ng/mL", "mg/L")
  iv <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0,
    end = 24,
    interval_id = c("plasma024", NA),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = c(NA, "plasma024"),
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | PCSPEC + subject, volume = "vol",
    concu = "cu", timeu = "hr", amountu = "mg"
  )

  # Editing every clr.last row to custom PPSTRESU = "X" and factor = 5 applies
  # under both auto_convert = TRUE and auto_convert = FALSE
  for (ac in c(TRUE, FALSE)) {
    o_edit <- PKNCAdata(
      o_conc, intervals = iv,
      options = list(auc.method = "linear", auto_convert_units = ac)
    )
    if (!("PPSTRESU" %in% names(o_edit$units))) {
      o_edit$units$PPSTRESU <- o_edit$units$PPORRESU
      o_edit$units$conversion_factor <- 1
    }
    mask_clr <- o_edit$units$PPTESTCD == "clr.last"
    o_edit$units$PPSTRESU[mask_clr] <- "X"
    o_edit$units$conversion_factor[mask_clr] <- 5
    res_df <- as.data.frame(pk.nca(o_edit))
    clr_row <- res_df[res_df$PPTESTCD == "clr.last", ]
    expect_equal(clr_row$PPORRES, 350 / 144, info = ac)
    expect_equal(clr_row$PPORRESU, "mg/(hr*ng/mL)", info = ac)
    expect_equal(clr_row$PPSTRESU, "X", info = ac)
    expect_equal(clr_row$PPSTRES, 350 / 144 * 5, info = ac)
  }

  # Editing clr.last with a udunits target ("L/hr") but custom factor (5 != 1)
  # uses the user's factor instead of reconciling via udunits
  o_custom_factor <- PKNCAdata(
    o_conc, intervals = iv,
    options = list(auc.method = "linear", auto_convert_units = TRUE)
  )
  mask_clr <- o_custom_factor$units$PPTESTCD == "clr.last"
  o_custom_factor$units$PPSTRESU[mask_clr] <- "L/hr"
  o_custom_factor$units$conversion_factor[mask_clr] <- 5
  res_cf <- as.data.frame(pk.nca(o_custom_factor))
  clr_cf <- res_cf[res_cf$PPTESTCD == "clr.last", ]
  expect_equal(clr_cf$PPSTRESU, "L/hr")
  expect_equal(clr_cf$PPSTRES, 350 / 144 * 5)

  # Editing only conversion_factor (leaving PPSTRESU equal to PPORRESU) applies
  o_same_unit <- PKNCAdata(
    o_conc, intervals = iv,
    options = list(auc.method = "linear", auto_convert_units = FALSE)
  )
  o_same_unit$units$PPSTRESU <- o_same_unit$units$PPORRESU
  o_same_unit$units$conversion_factor <- 1
  mask_clr <- o_same_unit$units$PPTESTCD == "clr.last"
  o_same_unit$units$conversion_factor[mask_clr] <- 5
  res_su <- as.data.frame(pk.nca(o_same_unit))
  clr_su <- res_su[res_su$PPTESTCD == "clr.last", ]
  expect_equal(clr_su$PPSTRESU, "mg/(hr*mg/L)")
  expect_equal(clr_su$PPSTRES, 350 / 144 * 5)

  # Editing clr.last with timeu_pref = "day" overrides the preferred-unit factor
  o_conc_day <- PKNCAconc(
    d_conc, conc ~ time | PCSPEC + subject, volume = "vol",
    concu = "cu", timeu = "hr", amountu = "mg", timeu_pref = "day"
  )
  o_day_edit <- PKNCAdata(
    o_conc_day, intervals = iv,
    options = list(auc.method = "linear", auto_convert_units = TRUE)
  )
  mask_clr <- o_day_edit$units$PPTESTCD == "clr.last"
  o_day_edit$units$PPSTRESU[mask_clr] <- "X"
  o_day_edit$units$conversion_factor[mask_clr] <- 5
  res_day <- as.data.frame(pk.nca(o_day_edit))
  clr_day <- res_day[res_day$PPTESTCD == "clr.last", ]
  expect_equal(clr_day$PPSTRESU, "X")
  expect_equal(clr_day$PPSTRES, 350 / 144 * 5)

  # Editing PPORRESU on clr.last applies to the composed original units
  o_orig_edit <- PKNCAdata(
    o_conc, intervals = iv,
    options = list(auc.method = "linear", auto_convert_units = FALSE)
  )
  mask_clr <- o_orig_edit$units$PPTESTCD == "clr.last"
  o_orig_edit$units$PPORRESU[mask_clr] <- "MY_CLR"
  res_orig <- as.data.frame(pk.nca(o_orig_edit))
  clr_orig <- res_orig[res_orig$PPTESTCD == "clr.last", ]
  expect_equal(clr_orig$PPORRESU, "MY_CLR")
  expect_equal(clr_orig$PPSTRESU, "MY_CLR")
  expect_equal(clr_orig$PPSTRES, 350 / 144)

  # Hand-editing mr.auclast on unconverted mass profiles to mol/mol with a
  # custom factor applies
  o_mr_conc <- PKNCAconc(
    d_conc_mr_units, conc ~ time | subject / analyte,
    concu = "ng/mL", timeu = "hr"
  )
  u_mr <- pknca_units_table(concu = "ng/mL", timeu = "hr", auto_convert = FALSE)
  u_mr$PPSTRESU <- u_mr$PPORRESU
  u_mr$conversion_factor <- 1
  u_mr$PPSTRESU[u_mr$PPTESTCD == "mr.auclast"] <- "mol/mol"
  u_mr$conversion_factor[u_mr$PPTESTCD == "mr.auclast"] <- 0.95
  o_mr_edit <- PKNCAdata(
    o_mr_conc,
    intervals = intervals_mr_units,
    group_ref = data.frame(analyte = "parent"),
    units = u_mr
  )
  res_mr <- as.data.frame(suppressMessages(pk.nca(o_mr_edit)))
  mr_row <- res_mr[res_mr$analyte == "M1" & res_mr$PPTESTCD == "mr.auclast", ]
  expect_equal(mr_row$PPORRESU, "g/g")
  expect_equal(mr_row$PPSTRESU, "mol/mol")
  expect_equal(mr_row$PPSTRES, mr_row$PPORRES * 0.95)
})

test_that("pknca_units_table(o, auto_convert = FALSE) restores PPSTRES/PPSTRESU when strata reconcile", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- rbind(
    clr_units_profile(1, "plasma"),
    clr_units_profile(1, "urine")
  )
  d_conc$cu <- ifelse(d_conc$PCSPEC == "plasma", "ng/mL", "mg/L")
  iv <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0,
    end = 24,
    interval_id = c("plasma024", NA),
    auclast = c(TRUE, FALSE),
    cmax = TRUE,
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = c(NA, "plasma024"),
    ratio.cmax = c(FALSE, TRUE),
    ratio.cmax_ref = c(NA, "plasma024"),
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(
    d_conc, conc ~ time | PCSPEC + subject, volume = "vol",
    concu = "cu", timeu = "hr", amountu = "mg"
  )
  o_data <- PKNCAdata(
    o_conc, intervals = iv[, 1:9],
    options = list(auc.method = "linear", auto_convert_units = FALSE)
  )
  u_off <- pknca_units_table(o_data, auto_convert = FALSE)
  expect_false(any(c("PPSTRESU", "conversion_factor") %in% names(u_off)))
  res_off <- as.data.frame(pk.nca(o_data))
  expect_true(all(c("PPSTRESU", "PPSTRES") %in% names(res_off)))
  expect_equal(res_off$PPSTRESU[res_off$PPTESTCD == "clr.last"], "mg/(hr*ng/mL)")
  expect_equal(res_off$PPSTRES[res_off$PPTESTCD == "clr.last"], 350 / 144)
  # Applying pknca_units_table(o, auto_convert = FALSE) via
  # pknca_unit_conversion() also keeps PPSTRESU and PPSTRES in the results
  o_auto <- PKNCAdata(
    o_conc, intervals = iv[, 1:9],
    options = list(auc.method = "linear", auto_convert_units = TRUE)
  )
  res_reconv <- as.data.frame(
    pknca_unit_conversion(pk.nca(o_auto), units = u_off)
  )
  expect_equal(res_reconv, res_off)

  # Non-convertible differing strata (IU/mL vs mg/L) do not add PPSTRESU/PPSTRES
  d_conc_iu <- d_conc
  d_conc_iu$cu <- ifelse(d_conc_iu$PCSPEC == "plasma", "IU/mL", "mg/L")
  o_conc_iu <- PKNCAconc(
    d_conc_iu, conc ~ time | PCSPEC + subject, volume = "vol",
    concu = "cu", timeu = "hr", amountu = "mg"
  )
  o_data_iu <- PKNCAdata(
    o_conc_iu, intervals = iv[, 1:9],
    options = list(auc.method = "linear", auto_convert_units = FALSE)
  )
  res_iu <- as.data.frame(pk.nca(o_data_iu))
  expect_false(any(c("PPSTRESU", "PPSTRES") %in% names(res_iu)))

  # User conversions apply to secondary parameters with auto_convert = FALSE
  u_conv <- pknca_units_table(
    o_data,
    conversions = data.frame(
      PPORRESU = c("mg/(hr*mg/L)", "unitless"),
      PPSTRESU = c("mL/hr", "pct"),
      conversion_factor = c(NA_real_, 100)
    ),
    auto_convert = FALSE
  )
  o_conv <- PKNCAdata(
    o_conc, intervals = iv, units = u_conv,
    options = list(auc.method = "linear", auto_convert_units = FALSE)
  )
  res_conv <- as.data.frame(pk.nca(o_conv))
  clr_conv <- res_conv[res_conv$PPTESTCD == "clr.last", ]
  expect_equal(clr_conv$PPORRESU, "mg/(hr*ng/mL)")
  expect_equal(clr_conv$PPSTRESU, "mL/hr")
  expect_equal(clr_conv$PPSTRES, 350 / 144 * 1e6)
  ratio_conv <- res_conv[res_conv$PPTESTCD == "ratio.cmax", ]
  expect_equal(ratio_conv$PPORRESU, "(mg/L)/(ng/mL)")
  expect_equal(ratio_conv$PPSTRESU, "pct")
  expect_equal(ratio_conv$PPSTRES, (350 / 10) * 1000 * 100)
})

test_that("secondary unit equality and strata-reconcile helpers handle degenerate inputs", {
  expect_false(PKNCA:::pknca_units_factors_equal(numeric(0), 1))
  expect_false(PKNCA:::pknca_units_factors_equal(NA_real_, 1))
  expect_false(PKNCA:::pknca_units_factors_equal(1, Inf))
  expect_true(PKNCA:::pknca_units_factors_equal(Inf, Inf))
  expect_true(PKNCA:::pknca_units_factors_equal(1, 1 + 1e-12))
  expect_false(PKNCA:::pknca_units_factors_equal(1, 5))

  cache <- new.env(parent = emptyenv())
  expect_false(PKNCA:::pknca_units_any_convertible_pair(character(0), cache))
  expect_false(PKNCA:::pknca_units_any_convertible_pair(NA_character_, cache))
  expect_false(PKNCA:::pknca_units_any_convertible_pair(c("ng/mL", "ng/mL"), cache))
  expect_false(PKNCA:::pknca_units_any_cross_convertible(character(0), "mg", cache))
  expect_false(PKNCA:::pknca_units_any_cross_convertible("mg", character(0), cache))
  expect_false(PKNCA:::pknca_units_any_cross_convertible("mg", "mg", cache))

  empty_units <- data.frame(
    PPTESTCD = character(0), PPORRESU = character(0),
    stringsAsFactors = FALSE
  )
  expect_false(PKNCA:::pknca_units_table_strata_reconcile(empty_units))
  one_units <- data.frame(
    PPTESTCD = "cmax", PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  expect_false(PKNCA:::pknca_units_table_strata_reconcile(one_units))
  two_units_conv <- data.frame(
    PPTESTCD = c("cmax", "cmax"), PPORRESU = c("ng/mL", "mg/L"),
    stringsAsFactors = FALSE
  )
  expect_true(PKNCA:::pknca_units_table_strata_reconcile(two_units_conv))
  two_units_nonconv <- data.frame(
    PPTESTCD = c("cmax", "cmax"), PPORRESU = c("IU/mL", "mg/L"),
    stringsAsFactors = FALSE
  )
  expect_false(PKNCA:::pknca_units_table_strata_reconcile(two_units_nonconv))

  expect_identical(
    PKNCA:::secondary_own_self_unit("unitless", FALSE, character(0), character(0)),
    character(0)
  )
  expect_identical(
    PKNCA:::secondary_own_self_unit("fraction", FALSE, "hr*ng/mL", "hr*ng/mL"),
    "fraction"
  )
  expect_identical(
    PKNCA:::secondary_own_self_unit("unitless", TRUE, c("hr*ng/mL", "hr*nmol/L", "IU/mL", NA), c("hr*ng/mL", "hr*nmol/L", "IU/mL", NA)),
    c("g/g", "mol/mol", "unitless", "unitless")
  )
  expect_identical(
    PKNCA:::secondary_own_self_unit("renal_clearance", FALSE, "mg", "hr*mg/L"),
    "mg/(hr*mg/L)"
  )
})

test_that("pknca_unit_reconcile_factor_cached() keeps keys containing '|' distinct", {
  cache <- new.env(parent = emptyenv())
  k1 <- pknca_interval_group_key(list(from = "a|b", to = "c"), c("from", "to"))
  k2 <- pknca_interval_group_key(list(from = "a", to = "b|c"), c("from", "to"))
  expect_false(identical(k1, k2))
  cache[[k1]] <- 10
  cache[[k2]] <- 20
  expect_identical(pknca_unit_reconcile_factor_cached(cache, "a|b", "c"), 10)
  expect_identical(pknca_unit_reconcile_factor_cached(cache, "a", "b|c"), 20)
})

test_that("pknca_unit_conversion() handles zero-row PKNCAresults and conversion_factor tables", {
  d_conc <- data.frame(
    analyte = c("A", "A", "B", "B"),
    ID = c(1, 1, 1, 1),
    time = c(10, 12, 10, 12),
    conc = c(5, 2, 8, 4),
    cu = c("ng/mL", "ng/mL", "ug/mL", "ug/mL")
  )
  d_int <- data.frame(start = 0, end = 5, cmax = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | ID / analyte, concu = "cu", timeu = "hr"),
    intervals = d_int
  )
  res_empty <- suppressWarnings(pk_nca_run(o_data))
  expect_identical(nrow(res_empty$result), 0L)
  expect_true("PPORRESU" %in% names(res_empty$result))

  u_conv <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/L",
      conversion_factor = 1
    )
  )
  res_conv <- pknca_unit_conversion(res_empty, units = u_conv)
  expect_identical(nrow(res_conv$result), 0L)
  expect_true(all(c("PPORRESU", "PPSTRESU", "PPSTRES") %in% names(res_conv$result)))
  expect_false("conversion_factor" %in% names(res_conv$result))
  expect_identical(res_conv$result$PPSTRES, numeric(0))

  # Direct data.frame method with conversion_factor on 0 rows
  df_zero <- data.frame(PPORRES = numeric(0), PPTESTCD = character(0))
  df_conv <- pknca_unit_conversion(df_zero, units = u_conv)
  expect_identical(nrow(df_conv), 0L)
  expect_identical(
    names(df_conv),
    c("PPORRES", "PPTESTCD", "PPORRESU", "PPSTRESU", "PPSTRES")
  )
  expect_identical(df_conv$PPSTRES, numeric(0))
})

test_that("abort_mr_units_unmatched() handles degenerate and partial-overlap inputs", {
  expect_null(PKNCA:::abort_mr_units_unmatched(data.frame(), data.frame()))

  # A grouping column ending in `_ref` without a base column is ignored
  res_suffix <- data.frame(
    arm_ref = "A",
    PPTESTCD = "mr.auclast",
    PPORRESU = NA_character_,
    stringsAsFactors = FALSE
  )
  u_suffix <- data.frame(
    arm_ref = "A",
    PPTESTCD = "auclast",
    PPORRESU = "hr*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_null(PKNCA:::abort_mr_units_unmatched(res_suffix, u_suffix))

  # Secondary `_ref` columns absent from `units` yield no error here
  res_no_unit_ref <- data.frame(
    analyte = "M1",
    analyte_ref = "parent",
    PPTESTCD = "mr.auclast",
    PPORRESU = NA_character_,
    stringsAsFactors = FALSE
  )
  u_no_ref <- data.frame(
    analyte = "parent",
    PPTESTCD = "auclast",
    PPORRESU = "hr*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_null(PKNCA:::abort_mr_units_unmatched(res_no_unit_ref, u_no_ref))

  # NA reference value does not trigger the missing-pair abort
  res_na_ref <- data.frame(
    analyte = "M1",
    analyte_ref = NA_character_,
    PPTESTCD = "mr.auclast",
    PPORRESU = NA_character_,
    stringsAsFactors = FALSE
  )
  u_with_ref <- data.frame(
    analyte = "parent",
    analyte_ref = NA_character_,
    PPTESTCD = "auclast",
    PPORRESU = "hr*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_null(PKNCA:::abort_mr_units_unmatched(res_na_ref, u_with_ref))

  # Unmatched metabolite ratio pair aborts unless allow_partial_missing_units is TRUE
  expect_error(
    PKNCA:::abort_mr_units_unmatched(res_no_unit_ref, u_with_ref),
    class = "pknca_error_units_secondary_missing"
  )
  expect_null(
    PKNCA:::abort_mr_units_unmatched(
      res_no_unit_ref,
      u_with_ref,
      allow_partial_missing_units = TRUE
    )
  )
})

test_that("pknca_units_table_join_pairs matches mixed integer and double subject IDs", {
  pairs <- list(
    list(res = c(100000L, 200000L), units = c(100000, 200000)),
    list(res = c(100000, 200000), units = c(100000L, 200000L))
  )
  u_base1 <- pknca_units_table(concu = "ng/mL", timeu = "hr")
  u_base2 <- pknca_units_table(concu = "ug/L", timeu = "hr")
  for (pair in pairs) {
    u1 <- u_base1
    u1$subject <- pair$units[1L]
    u2 <- u_base2
    u2$subject <- pair$units[2L]
    u_tbl <- rbind(u1, u2)
    res_df <- data.frame(
      subject = pair$res,
      subject_ref = pair$res,
      PPTESTCD = c("ratio.cmax", "ratio.cmax"),
      PPORRES = c(2, 2),
      stringsAsFactors = FALSE
    )
    joined <- PKNCA:::pknca_units_table_join_pairs(u_tbl, res_df)
    pair_rows <- joined[
      joined$PPTESTCD == "ratio.cmax" & !is.na(joined$subject_ref), ,
      drop = FALSE
    ]
    pair_rows <- pair_rows[order(pair_rows$subject), , drop = FALSE]
    expect_identical(nrow(pair_rows), 2L)
    expect_equal(pair_rows$subject, c(100000, 200000))
    expect_equal(pair_rows$subject_ref, c(100000, 200000))
    expect_identical(pair_rows$PPORRESU, c("unitless", "unitless"))
  }
})

test_that("pknca_units_table derives metabolite ratio base parameter via secondary_param_info for non-ratio FUN", {
  local_interval_cols()

  add.interval.col(
    "mr.custom_test",
    FUN = "pk.calc.clr",
    formalsmap = list(ae = "auclast", auc = pknca_ref("auclast")),
    depends = "auclast",
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "Custom MR",
    desc = "Custom metabolite ratio test",
    selection = list(concept = "metabolite_ratio")
  )
  ut <- pknca_units_table(concu = "ng/mL", timeu = "hr")
  expect_identical(ut$PPORRESU[ut$PPTESTCD == "mr.custom_test"], "g/g")
})

test_that("pknca_unit_conversion handles cross-convertible amount/auc strata and units without PPTESTCD", {
  skip_if_not_installed("units")

  d_c <- data.frame(
    subject = c(1, 1, 1, 1),
    matrix = c("plasma", "plasma", "urine", "urine"),
    time = c(0, 12, 0, 12),
    conc = c(10, 5, 100, 50),
    vol = c(NA, NA, 10, 10)
  )
  o_conc <- PKNCAconc(d_c, conc ~ time | subject + matrix, volume = "vol")
  iv_ratio <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(12, 12),
    cmax = c(TRUE, TRUE),
    ratio.cmax = c(FALSE, TRUE),
    interval_id = c("p", NA_character_),
    ratio.cmax_ref = c(NA_character_, "p")
  )
  res_ratio <- pk.nca(PKNCAdata(o_conc, intervals = iv_ratio))
  u_cross <- data.frame(
    matrix = c("urine", "urine", "urine", "plasma", "plasma", "plasma"),
    PPTESTCD = c("ae", "cmax", "ratio.cmax", "auclast", "cmax", "ratio.cmax"),
    PPORRESU = c("mg", "ng/mL", "unitless", "ug", "ng/mL", "unitless")
  )
  df_cross <- as.data.frame(pknca_unit_conversion(res_ratio, units = u_cross))
  expect_identical(df_cross$PPSTRESU, c("ng/mL", "ng/mL", "unitless"))
  expect_equal(df_cross$PPSTRES, c(10, 100, 10))

  # Normalized results with a units table keyed only on a group column (no
  # PPTESTCD column) still derive normalized units from the base parameter
  d_one <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  res_one <- pk.nca(PKNCAdata(
    PKNCAconc(d_one, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  res_norm <- normalize(
    res_one,
    data.frame(normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".wt"
  )
  df_noparam <- as.data.frame(pknca_unit_conversion(
    res_norm,
    units = data.frame(subject = 1, PPORRESU = "ng/mL")
  ))
  expect_identical(df_noparam$PPTESTCD, c("cmax", "cmax.wt"))
  expect_identical(df_noparam$PPORRESU, c("ng/mL", "(ng/mL)/kg"))
})

test_that("pknca_unit_conversion rejects unknown arguments in ... on both methods", {
  d_one <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  res_one <- pk.nca(PKNCAdata(
    PKNCAconc(d_one, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  u_tbl <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")

  err_res <- expect_error(
    pknca_unit_conversion(res_one, units = u_tbl, allow_partial = TRUE),
    class = "pknca_error_unknown_argument"
  )
  expect_match(
    conditionMessage(err_res),
    "did you mean `allow_partial_missing_units`?",
    fixed = TRUE
  )

  # Even when units = NULL on PKNCAresults, unknown ... still aborts
  expect_error(
    pknca_unit_conversion(res_one, units = NULL, bogus = 1),
    class = "pknca_error_unknown_argument"
  )

  err_df <- expect_error(
    pknca_unit_conversion(as.data.frame(res_one), units = u_tbl, allow_partial = TRUE),
    class = "pknca_error_unknown_argument"
  )
  expect_match(
    conditionMessage(err_df),
    "did you mean `allow_partial_missing_units`?",
    fixed = TRUE
  )
})
