# wallpaper-save / -set / -theme with every external tool stubbed (no real wallpaper change).

W="$REPO/scripts/.config/scripts/wallpaper"

setup() {
    export HOME="$T/home" XDG_CACHE_HOME="$T/cache" XDG_STATE_HOME="$T/state" XDG_CONFIG_HOME="$T/cfg"
    export WAYLAND_DISPLAY=wayland-test
    mkdir -p "$HOME/Wallpaper"
    printf 'img' >"$HOME/Wallpaper/my wall.png"
    stub file 'case "$3" in *.png) echo image/png ;; *.mp4) echo video/mp4 ;; *) echo text/plain ;; esac'
    stub pgrep 'exit 1'
    stub pkill 'echo "pkill $*" >>"$T/calls"; exit 1'
    stub setsid 'echo "setsid $*" >>"$T/calls"'
}

current() { cat "$XDG_CACHE_HOME/wallpaper/current"; }
logged() { grep -q -- "$1" "$XDG_STATE_HOME/wallpaper/wallpaper.log" || fail "not in log: $1"; }

test_save_strips_waypaper_quotes() {
    setup
    "$W/wallpaper-save" "'$HOME/Wallpaper/my wall.png'" 2>/dev/null || return 1
    assert_eq "$HOME/Wallpaper/my wall.png" "$(current)" &&
    logged '\[save\] \[INFO \] saved '
}

test_save_fails_on_missing_file() {
    setup
    "$W/wallpaper-save" "$HOME/nope.png" 2>/dev/null && return 1
    logged '\[save\] \[ERROR\] file not found' && assert_missing "$XDG_CACHE_HOME/wallpaper/current"
}

test_set_image_uses_awww_and_saves() {
    setup
    stub awww 'echo "awww $*" >>"$T/calls"'
    "$W/wallpaper-set" "$HOME/Wallpaper/my wall.png" 2>/dev/null || return 1
    assert_eq "$HOME/Wallpaper/my wall.png" "$(current)" &&
    grep -q "awww img --resize crop --transition-type any" "$T/calls" &&
    logged '\[set\] \[INFO \] awww is showing the image'
}

test_set_restore_does_not_rewrite_current() {
    setup
    stub awww 'echo "awww $*" >>"$T/calls"'
    mkdir -p "$XDG_CACHE_HOME/wallpaper"
    printf '%s\n' "$HOME/Wallpaper/my wall.png" >"$XDG_CACHE_HOME/wallpaper/current"
    touch -d '1 hour ago' "$XDG_CACHE_HOME/wallpaper/current"
    local before; before=$(stat -c %Y "$XDG_CACHE_HOME/wallpaper/current")
    "$W/wallpaper-set" --restore 2>/dev/null || return 1
    grep -q -- "--transition-type none" "$T/calls" &&
    assert_eq "$before" "$(stat -c %Y "$XDG_CACHE_HOME/wallpaper/current")"
}

test_set_rejects_unsupported_type() {
    setup
    printf 'x' >"$HOME/notes.txt"
    "$W/wallpaper-set" "$HOME/notes.txt" 2>/dev/null && return 1
    logged 'unsupported file type: text/plain'
}

test_theme_runs_wallust_and_logs_palette() {
    setup
    local q="$XDG_CONFIG_HOME/quickshell"
    mkdir -p "$q/defaults" "$XDG_CONFIG_HOME/desktop" "$HOME/.config/kitty" "$HOME/.config/quickshell/theme" "$HOME/.config/cava/themes"
    printf '{"wallust":{"saturation":40,"checkContrast":true}}\n' >"$q/defaults/theme.json"
    stub ffmpeg 'exit 1'
    # fake wallust: record args, "write" the three targets
    stub wallust 'echo "wallust $*" >>"$T/calls"
printf "background #101010\nforeground #eeeeee\ncolor4 #4444ff\ncolor8 #888888\n" >"$HOME/.config/kitty/wallust-colors.conf"
touch "$HOME/.config/quickshell/theme/Theme.qml" "$HOME/.config/cava/themes/wallust"'
    "$W/wallpaper-theme" "$HOME/Wallpaper/my wall.png" 2>/dev/null || return 1
    grep -qx "wallust run -q --saturation 40 --check-contrast $HOME/Wallpaper/my wall.png" "$T/calls" &&
    logged 'palette: background=#101010 foreground=#eeeeee accent(color4)=#4444ff inactive(color8)=#888888' &&
    logged "updated: $HOME/.config/kitty/wallust-colors.conf" &&
    logged '=== done in'
}

test_theme_video_frame_fallback() {
    setup
    printf 'vid' >"$HOME/Wallpaper/clip.mp4"
    # first call (-ss 3) gives nothing, the fallback (first frame) works
    stub ffmpeg 'for a; do last=$a; done; [[ " $* " == *" -ss "* ]] && exit 1; printf png >"$last"'
    stub wallust 'echo "wallust $*" >>"$T/calls"'
    "$W/wallpaper-theme" "$HOME/Wallpaper/clip.mp4" 2>/dev/null || return 1
    grep -q "wallust run -q $XDG_CACHE_HOME/wallpaper/frame.png" "$T/calls" &&
    logged 'falling back to the first frame'
}
