# Helpers for tests/*.test.sh (sourced by run.sh). $T is a fresh temp dir per test.

fail() { echo "$*" >&2; return 1; }

assert_eq() { # expected actual [message]
    [[ $1 == "$2" ]] && return 0
    printf '%s\n  expected: %q\n  actual:   %q\n' "${3:-values differ}" "$1" "$2" >&2
    return 1
}

assert_file_eq() { # expected_file actual_file
    cmp -s "$1" "$2" && return 0
    echo "files differ: $1 vs $2" >&2
    diff <(od -c "$1") <(od -c "$2") | head -20 >&2
    return 1
}

assert_exists()  { [[ -e $1 ]] || fail "missing: $1"; }
assert_missing() { [[ ! -e $1 ]] || fail "should not exist: $1"; }

# put fake commands first on PATH: stub <name> <body>
stub() {
    mkdir -p "$T/bin"
    printf '#!/usr/bin/env bash\n%s\n' "$2" >"$T/bin/$1"
    chmod +x "$T/bin/$1"
    [[ :$PATH: == *":$T/bin:"* ]] || export PATH="$T/bin:$PATH"
}
