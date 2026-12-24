# clean-caches: which yay cache folders / files go, with pacman, pip and uv stubbed.

CC="$REPO/scripts/.config/scripts/maintenance/clean-caches"

setup() {
    export XDG_CACHE_HOME="$T/cache" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
    Y="$XDG_CACHE_HOME/yay"
    mkdir -p "$Y"
    stub pacman 'printf "%s\n" foo bar fresh-pkg'
    stub pip 'echo "pip $*" >>"$T/calls"'
    stub uv 'echo "uv $*" >>"$T/calls"'
}

pkgdir() { # name age_days [pkgname...]
    local d="$Y/$1" age=$2; shift 2
    mkdir -p "$d"
    if (($#)); then
        { echo "pkgbase = x"; for n in "$@"; do echo "pkgname = $n"; done; } >"$d/.SRCINFO"
    fi
    touch -d "$age days ago" "$d"
}

test_removes_uninstalled_and_stale_keeps_split_packages() {
    setup
    pkgdir gone 1                  # not installed
    pkgdir foo-git 1 foo-git foo   # split package: foo is installed
    pkgdir bar 40                  # installed but untouched for 40 days
    pkgdir fresh-pkg 2
    "$CC" >"$T/out" || return 1
    assert_missing "$Y/gone" && assert_missing "$Y/bar" &&
    assert_exists "$Y/foo-git" && assert_exists "$Y/fresh-pkg" &&
    grep -qx 'not installed: gone' "$T/out" &&
    grep -qx 'unused for 30+ days: bar' "$T/out" &&
    assert_eq $'pip cache purge\nuv cache clean' "$(cat "$T/calls")"
}

test_old_untracked_files_go_tracked_and_new_stay() {
    setup
    local d="$Y/foo"
    mkdir -p "$d"
    git -C "$d" init -q
    echo pkgbuild >"$d/PKGBUILD"; git -C "$d" add PKGBUILD
    GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t \
        git -C "$d" commit -qm init
    touch -d "20 days ago" "$d/PKGBUILD"
    echo old >"$d/foo-1.0.pkg.tar.zst"; touch -d "10 days ago" "$d/foo-1.0.pkg.tar.zst"
    mkdir -p "$d/src"; touch -d "10 days ago" "$d/src"
    echo new >"$d/foo-1.1.pkg.tar.zst"
    touch -d "1 day ago" "$d"
    "$CC" >/dev/null || return 1
    assert_exists "$d/PKGBUILD" && assert_exists "$d/foo-1.1.pkg.tar.zst" &&
    assert_missing "$d/foo-1.0.pkg.tar.zst" && assert_missing "$d/src"
}

test_custom_day_limits() {
    setup
    pkgdir foo 10
    "$CC" 5 >/dev/null || return 1
    assert_missing "$Y/foo"
}

test_no_yay_cache_is_fine() {
    setup
    rm -rf "$Y"
    "$CC" >/dev/null
}
