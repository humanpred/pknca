# Extract markdown link targets from the first column of tables in README lines
design_readme_table_files <- function(lines) {
  if (length(lines) == 0L) {
    return(character())
  }
  lines <- lines[!is.na(lines)]
  table_lines <- lines[grepl(pattern = "^\\s*\\|", x = lines)]
  if (length(table_lines) == 0L) {
    return(character())
  }
  first_col <- trimws(
    sub(
      pattern = "^\\s*\\|([^|]*)\\|.*$",
      replacement = "\\1",
      x = table_lines
    )
  )
  link_pattern <- "^\\[[^\\]]+\\]\\(([^)]+)\\)$"
  is_link <- grepl(pattern = link_pattern, x = first_col, perl = TRUE)
  sub(
    pattern = link_pattern,
    replacement = "\\1",
    x = first_col[is_link],
    perl = TRUE
  )
}

test_that("design_readme_table_files handles empty, NA, single, and link-in-description rows", {
  expect_equal(design_readme_table_files(character()), character())
  expect_equal(design_readme_table_files(NA_character_), character())
  expect_equal(
    design_readme_table_files(c("# Title", "", "Not a table [a.md](a.md)")),
    character()
  )
  expect_equal(
    design_readme_table_files(
      c(
        "| File | Contents |",
        "|------|----------|",
        "| [one.md](one.md) | Single row with [other](other.md) link |"
      )
    ),
    "one.md"
  )
  expect_equal(
    design_readme_table_files(
      c(
        NA_character_,
        "| [a.md](a.md) | First |",
        "| [b.md](b.md) | Second |"
      )
    ),
    c("a.md", "b.md")
  )
})

test_that("design/README.md table matches the markdown files in design/", {
  testthat::skip_on_cran()
  design_dir <- testthat::test_path("..", "..", "design")
  testthat::skip_if_not(
    dir.exists(design_dir),
    "design/ is absent from built packages"
  )

  readme_path <- file.path(design_dir, "README.md")
  expect_true(file.exists(readme_path))

  linked_files <- design_readme_table_files(
    readLines(readme_path, warn = FALSE)
  )
  design_files <- setdiff(
    list.files(design_dir, pattern = "\\.md$", full.names = FALSE),
    "README.md"
  )

  # Every file linked in the README table must exist in design/
  expect_equal(setdiff(linked_files, design_files), character())
  expect_true(all(file.exists(file.path(design_dir, linked_files))))
  # Every design/*.md file (except README.md) must be listed once in the table
  expect_equal(setdiff(design_files, linked_files), character())
  expect_equal(sort(linked_files), sort(design_files))
})
