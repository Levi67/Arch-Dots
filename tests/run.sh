#!/usr/bin/env bash
# Tiny test runner (no bats on this machine): runs every tests/*.test.sh (or the ones given).
# Each file defines test_* functions; a test fails when it returns non-zero.
#   tests/run.sh                 all tests
#   tests/run.sh statusline      only tests/statusline.test.sh
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
REPO="$(dirname "$TESTS_DIR")"
export TESTS_DIR REPO

files=()
if (($#)); then
    for n in "$@"; do files+=("$TESTS_DIR/${n%.test.sh}.test.sh"); done
else
    files=("$TESTS_DIR"/*.test.sh)
fi

pass=0 fail=0
for f in "${files[@]}"; do
    [[ -f $f ]] || { echo "no such test file: $f" >&2; fail=$((fail + 1)); continue; }
    echo "== ${f##*/}"
    # each file in its own bash so test functions/vars can't leak between files
    out=$(bash -c '
        set -uo pipefail
        source "$TESTS_DIR/lib.sh"
        source "$1"
        p=0 f=0
        for t in $(declare -F | awk "\$3 ~ /^test_/ {print \$3}"); do
            T=$(mktemp -d); export T
            if ( cd "$T" && "$t" ) >"$T.log" 2>&1; then
                echo "  ok   $t"; p=$((p + 1))
            else
                echo "  FAIL $t"; sed "s/^/       /" "$T.log"; f=$((f + 1))
            fi
            chmod -R u+w "$T" 2>/dev/null; rm -rf "$T" "$T.log"
        done
        echo "#result $p $f"
    ' _ "$f")
    grep -v '^#result' <<<"$out"
    read -r _ p f2 < <(grep '^#result' <<<"$out" || echo "#result 0 1")
    pass=$((pass + p)) fail=$((fail + f2))
done
echo
echo "passed: $pass  failed: $fail"
((fail == 0))
