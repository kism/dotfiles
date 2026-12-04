#!/usr/bin/env bash

# Local version of .github/workflows/check-*.yml, for mac and linux.
# A missing tool is skipped rather than failed, CI is the real gate.
# Only tracked files are checked, same as CI.
# --fix: let shfmt and uv format rewrite files instead of printing a diff.

set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

shfmt_mode=-d
uv_mode="--check --diff"
case "${1:-}" in
'') ;;
--fix)
    shfmt_mode=-w
    uv_mode=
    ;;
*)
    echo "usage: $0 [--fix]" >&2
    exit 2
    ;;
esac

rc=0
h() { printf '\n\033[0;34m==> %s\033[0m\n' "$1"; }
skip() { printf '\033[0;33mskipped, %s not installed\033[0m\n' "$1"; }

check() { # check <label> <command...>
    label=$1
    shift
    if "$@"; then
        echo "ok $label"
    else
        printf '\033[0;31mFAIL %s\033[0m\n' "$label"
        rc=1
    fi
}

# No spaces in any of these paths, so word splitting is fine and intended
# .local/bin holds python and zsh too, so only take sh/bash shebangs (shellcheck and shfmt can't parse the rest)
# shellcheck disable=SC2046
shell_files=$(
    git ls-files '*.sh' '.bash*'
    grep -lE '^#!.*[ /](ba)?sh( |$)' $(git ls-files .local/bin)
)

# zsh scripts, for shfmt -ln zsh, zsh-lint and zsh -n (shellcheck can't read zsh)
# shellcheck disable=SC2046
zsh_files=$(
    echo .zshrc
    grep -lE '^#!.*[ /]zsh( |$)' $(git ls-files .local/bin)
)

h "shellcheck"
if type shellcheck >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    check shellcheck shellcheck -e SC1091 $shell_files
else
    skip shellcheck
fi

h "shfmt"
if type shfmt >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    check shfmt shfmt "$shfmt_mode" -i 4 $shell_files
else
    skip shfmt
fi

h "zsh -n"
if type zsh >/dev/null 2>&1; then
    for f in $zsh_files; do check "$f" zsh -n "$f"; done
else
    skip zsh
fi

h "shfmt (zsh)"
if type shfmt >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    check shfmt-zsh shfmt -ln zsh "$shfmt_mode" -i 4 $zsh_files
else
    skip shfmt
fi

h "zsh-lint"
if type zsh-lint >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    check zsh-lint zsh-lint $zsh_files
else
    skip zsh-lint
fi

h "toml"
for f in $(git ls-files '*.toml'); do
    check "$f" python3 -c "import tomllib,sys; tomllib.load(open(sys.argv[1],'rb'))" "$f"
done

h "lua"
lua_bin=$(command -v lua5.4 || command -v lua || true)
if [ -n "$lua_bin" ]; then
    for f in $(git ls-files '*.lua'); do
        check "$f" "$lua_bin" -e "assert(loadfile('$f'))" # compile only, never runs it
    done
else
    skip lua
fi

h "plists and mobileconfigs"
while IFS= read -r -d '' f; do
    check "$f" python3 -c "import plistlib,sys; plistlib.load(open(sys.argv[1],'rb'))" "$f"
done < <(git ls-files -z '*.plist' '*.mobileconfig')

h "uv format (python)"
if type uv >/dev/null 2>&1; then
    # .local/bin python scripts have no .py, so go by shebang like the shell files
    # shellcheck disable=SC2046
    py_files=$(
        git ls-files '*.py'
        grep -lE '^#!.*python' $(git ls-files .local/bin)
    )
    # shellcheck disable=SC2086
    check "uv format" uv format --preview-features format-command $uv_mode -- $py_files
else
    skip uv
fi

h "actionlint"
if type actionlint >/dev/null 2>&1; then
    check actionlint actionlint
else
    skip actionlint
fi

h "powershell"
echo "run '__scripts/lint.ps1' with pwsh for the .ps1 files"

if [ "$rc" -eq 0 ]; then
    printf '\n\033[0;32mAll checks passed\033[0m\n'
else
    printf '\n\033[0;31mSome checks failed\033[0m\n'
fi
exit "$rc"
