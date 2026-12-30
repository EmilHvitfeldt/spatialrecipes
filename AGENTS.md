# NA

## This package

### Reference packages

spatialrecipes is an extension package for
[recipes](https://github.com/tidymodels/recipes). When you are unsure
how to write a step, a
`prep()`/`bake()`/[`tidy()`](https://generics.r-lib.org/reference/tidy.html)/[`print()`](https://rdrr.io/r/base/print.html)
method, a tunable method, an input check, or a test, look at how recipes
does it first. Prefer a local copy of the source if one is available
(for example a sibling directory or a cloned checkout), and otherwise
read it on GitHub.

The other recipes extension packages are also useful for conventions and
worked examples. The same applies: use a local copy if available,
otherwise GitHub.

- [textrecipes](https://github.com/tidymodels/textrecipes): steps for
  text data.
- [embed](https://github.com/tidymodels/embed): steps for embeddings and
  encodings.
- [themis](https://github.com/tidymodels/themis): steps for class
  imbalance. Its `R/misc.R` and `R/tunable.R` are good references for
  shared checks and tunable methods.
- [extrasteps](https://github.com/EmilHvitfeldt/extrasteps):
  miscellaneous steps that don’t fit elsewhere.

### Step constructor conventions

Constructors and `step_*_new()` functions follow the argument order used
by recipes, embed and textrecipes:
`recipe, ..., role, trained = FALSE, <step arguments>, <state placeholders = NULL>, columns = NULL, keep_original_cols, skip = FALSE, id = rand_id("<subclass>")`.

- Step arguments (such as `ref`, `metric` or `crs`) go after `role` and
  `trained`, never before them. The exception is a step that selects
  columns by bare name, like `lon` and `lat` in
  [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md),
  which come right after `recipe`.
- Constructors only capture arguments. The exceptions are
  [`rlang::check_required()`](https://rlang.r-lib.org/reference/check_required.html)
  for required arguments, which can’t be stored when missing, and
  [`rlang::arg_match()`](https://rlang.r-lib.org/reference/arg_match.html)
  for arguments with a vector of choices as default. All other argument
  checks (such as `check_reference()`, `check_target_crs()`,
  `check_xy_names()` and `check_string()`) and any conversion before
  storing (such as `as_target_crs()`) happen in `prep()`, with an
  explicit `arg` name. Untrained steps therefore hold the raw argument,
  so [`print()`](https://rdrr.io/r/base/print.html) and
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) must
  convert it before use.
- Argument checks and helpers handle optional (`NULL`) arguments
  themselves, with an `allow_null` argument for checks (like
  `check_target_crs()` and `check_reference()`) or an early return for
  helpers (like `check_same_crs()` and `references_in_crs()`), so
  `prep()` calls them unconditionally instead of wrapping them in
  `if (!is.null(...))`.
- `crs` always means the target CRS supplied by the user. The CRS
  recorded for each column when the recipe is trained is the placeholder
  `from_crs`.
- `role` is `NA` for steps that modify columns in place and
  `"predictor"` for steps that create columns. Only column-creating
  steps have `keep_original_cols`, defaulting to `FALSE`.
- `step_*_new()` has no defaults, lists its arguments in the same order
  as the constructor, and passes every field to
  [`step()`](https://rdrr.io/r/stats/step.html) by name. `prep()` ends
  with a full `step_*_new()` call in that order too.

### Infrastructure test section

Each step test file ends with a `# Infrastructure ---` section. It
contains only generic boilerplate tests that apply to every step equally
(e.g. empty selection, printing, missing role columns). Tests that are
specific to the behavior of a particular step, such as tunable parameter
integration or edge cases in the step’s logic, must go above the
Infrastructure line.

## Package development

### Key commands

(All these functions have been optimized for agentic use, so they can be
called directly without other arguments.)

``` r

# Executing code
devtools::load_all()
code

# Tests
devtools::test() # all tests
devtools::test(filter = "^{name}") # tests for files starting with {name}
devtools::test_active_file("R/{name}.R") # tests for R/{name}.R
devtools::test_active_file("R/{name}.R", desc = 'blah') # single test with exact description "blah" (no regexp)

# Test coverage
devtools::test_coverage() # all files
devtools::test_coverage_active_file("R/{name}.R") # coverage for R/{name}.R from tests in tests/testthat/test-{name}.R

# Documentation
devtools::document() # redocument package
pkgdown::check_pkgdown() # check website

# Run complete R CMD check
devtools::check()
```

### Running R

There are three possible ways to run code, listed in rough order of
desirability:

- If you’re running inside Posit Assistant or otherwise have an
  `executeCode()` tool available, use it to run code in a session that
  the user can also interact with.

- Otherwise, if an R REPL (e.g. `mcp__r__repl` or `btw::run_r`) is
  available, use that. Note that `mcp__r__repl` uses a sandbox that
  blocks network requests and reads/writes outside of the current
  directory.

- Otherwise, use `Rscript -e "code"`. On Windows, `Rscript -e` can
  segfault on multiline or complex code; in that case, write it to a
  temporary `.R` file and run `Rscript path/to/file.R`.

### Code style

- Follow the tidyverse style guide
- Always run `air format .` after generating code. (air is bundled with
  Positron so look there if you can’t otherwise find it.)
- Use the base pipe operator (`|>`), not the magrittr pipe (`%>%`).
- Use `\() ...` for single-line anonymous functions. For all other
  cases, use `function() {...}`.

### Test style

- Tests for `R/{name}.R` go in `tests/testthat/test-{name}.R`.
- All new code should have an accompanying test.
- If there are existing tests, place new tests next to similar existing
  tests.
- Strive to keep your tests minimal.
- Never put code in a `test-{name}.R` file outside of a `test_that()`
  block. Instead, use `tests/testthat/helper.R` or
  `tests/testthat/helper-{name}.R`.
- Always use `expect_identical()` over `expect_equal()`. Only fall back
  to `expect_equal()` with an explicit `tolerance` when exact comparison
  is genuinely impossible.
- Avoid `expect_true()` and `expect_false()` in favor of a specific
  expectation with a better failure message. A few expectations in newer
  releases that you might not know about are `expect_all_true()`,
  `expect_all_equal()`, and `expect_r6_class()`.
- When testing errors and warnings:
  - Only use `expect_error()` or `expect_warning()` if the error or
    warning has a known class.
  - Generally, prefer `expect_snapshot(error = TRUE)` for errors and
    `expect_snapshot()` for warnings because these allow the user to
    review the full text of the output.
- Avoid the `.package` argument to `local_mocked_bindings()`; this
  modifies the namespace of another package, which is not good practice.
  Instead create a mockable version of the function in the current
  package. See `?local_mocked_bindings` for more details.

### Documentation

- Every user-facing function should be exported and have roxygen2
  documentation.
- Internal functions should not have roxygen documentation.
- Wrap roxygen2 comments to 80 characters.
- Whenever you add a new (non-internal) documentation topic, also add
  the topic to `_pkgdown.yml`.
- Always re-document the package after changing a roxygen2 comment.
- Use
  [`pkgdown::check_pkgdown()`](https://pkgdown.r-lib.org/reference/check_pkgdown.html)
  to check that all topics are included in the reference index.

### `NEWS.md`

- Every user-facing change should be given a bullet in `NEWS.md`.
- Changes that shouldn’t get a bullet:
  - Small documentation changes.
  - Internal refactorings.
  - Fixes to bugs introduced in the current dev version.
- Each bullet should briefly describe the change to the end user and
  mention the related issue in parentheses.
- A bullet can consist of multiple sentences but should not contain any
  newlines (i.e. DO NOT line wrap).
- If the change is related to a function, put the name of the function
  early in the bullet.
- If the change is related to an issue, include the issue number in
  parentheses.
- Only include a GitHub username if the PR was created by someone who
  isn’t an author.
- Order bullets alphabetically by function name. Put all bullets that
  don’t mention function names at the beginning.

## Specialized skills

- Do you need to deprecate a function or argument? Read
  `usethis::learn_tidy_skill("deprecate")`.
- Are you adding input checking to an existing function or writing a new
  exported function? Read `usethis::learn_tidy_skill("arg-checking")`.
- Are you creating a new package? Read
  `usethis::learn_tidy_skill("package-setup")`.

## Git

- If the user asks you to commit, use markdown in the commit message,
  and don’t line wrap.
- If the commit fixes an issue, include `Fixes #num.` on its own line.
- Only push when the user explicitly requests it.

## Comments

Do not write comments in code. The only exceptions are roxygen2
documentation on exported functions, the `# Infrastructure ---` line
that ends each step test file, and directives that tools read (such as
`# nolint`, `# air-skip` or `## usethis namespace: start`).

This is not “write fewer comments”, it is “write none”. Do not explain
what the code does, justify a choice, label a section, flag a tricky
line, or summarize a block. Not even one short line. If you think a
comment is the exception because it explains something genuinely
non-obvious, it is not.

Comments already in the code stay. Leave them exactly as they are, and
do not add new ones next to them.

If something needs explaining, say it in the pull request or in your
response, not in the source.

## Writing

- Use sentence case for headings.
- Use US English.

### Proofreading

If the user asks you to proofread a file, act as an expert proofreader
and editor with a deep understanding of clear, engaging, and
well-structured writing.

Work paragraph by paragraph, always starting by making a TODO list that
includes individual items for each top-level section.

Fix spelling, grammar, and other minor problems without asking the user.
Label any unclear, confusing, or ambiguous sentences with a FIXME
comment.

Only report what you have changed.
