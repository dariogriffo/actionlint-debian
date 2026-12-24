<div align="center">

# actionlint

**Static checker for GitHub Actions workflow files.**

![GitHub Release](https://img.shields.io/github/v/release/rhysd/actionlint)
![GitHub License](https://img.shields.io/github/license/rhysd/actionlint)

</div>

## About

actionlint checks the workflow files in `.github/workflows/` and reports
problems with their position: YAML syntax errors, type errors in `${{ }}`
expressions, unknown or misspelled contexts, invalid inputs to popular
actions, bad cron syntax, unknown runner labels, script injection risks
from untrusted input, and more.

Run `actionlint` with no arguments from the root of a repository to check
every workflow, or pass file paths to check only those. `man actionlint`
and `actionlint -h` list every option.

## Optional helpers

- **shellcheck**: when it is installed, actionlint also checks the shell
  scripts in `run:` steps (`sudo apt install shellcheck`).
- **pyflakes**: actionlint checks Python `run:` steps with a `pyflakes`
  command. Debian and Ubuntu install it as `pyflakes3`
  (`sudo apt install pyflakes3`), so run `actionlint -pyflakes pyflakes3`.

**[Read the documentation](https://github.com/rhysd/actionlint/tree/main/docs)**
