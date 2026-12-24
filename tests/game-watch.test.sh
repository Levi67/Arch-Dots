# game-watch: event parsing, socket choice, game detection (sourced, the loop doesn't run).

source "$REPO/scripts/.config/scripts/game-mode/game-watch"

test_parse_openwindow() {
    parse_openwindow 'openwindow>>55d1a2b3c4e0,2,FortniteClient-Win64-Shipping.exe,Fortnite, the game'
    assert_eq 0x55d1a2b3c4e0 "$addr" && assert_eq FortniteClient-Win64-Shipping.exe "$class"
}

test_newest_socket_picks_latest_instance() {
    export XDG_RUNTIME_DIR="$T/run"
    local a b
    for i in old new; do
        mkdir -p "$T/run/hypr/$i"
        python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$T/run/hypr/$i/.socket2.sock"
    done
    touch -h -d '1 hour ago' "$T/run/hypr/old/.socket2.sock"
    assert_eq "$T/run/hypr/new/.socket2.sock" "$(newest_socket)"
}

test_newest_socket_empty_without_hyprland() {
    export XDG_RUNTIME_DIR="$T/run"
    assert_eq "" "$(newest_socket)"
}

test_is_game() {
    env SteamAppId=1172470 sleep 30 & local steam=$!
    env SteamAppId=0 sleep 30 & local steam0=$!
    sleep 30 & local plain=$!
    bash -c 'exec -a "game.exe -epicapp=Fortnite" sleep 30' & local epic=$!
    sleep 0.2
    local rc=0
    is_game "$steam" kitty || { echo "steam game not detected"; rc=1; }
    is_game "$epic" x || { echo "epic game not detected"; rc=1; }
    is_game "$plain" "FortniteClient-Win64-Shipping.exe" || { echo "class rule missed"; rc=1; }
    is_game "$plain" gamescope || { echo "gamescope missed"; rc=1; }
    is_game "$plain" kitty && { echo "kitty counted as game"; rc=1; }
    is_game "$steam0" kitty && { echo "SteamAppId=0 counted as game"; rc=1; }
    is_game 999999999 x && { echo "dead pid counted"; rc=1; }
    kill "$steam" "$steam0" "$plain" "$epic" 2>/dev/null
    return $rc
}

test_check_window_registers_once() {
    stub gamemoded 'echo "$*" >>"$T/calls"'
    env SteamAppId=5 sleep 30 & local p=$!
    sleep 0.2
    check_window "$p" steam_app_5 >/dev/null
    check_window "$p" steam_app_5 >/dev/null
    check_window "" x >/dev/null
    kill "$p"
    assert_eq "-r$p" "$(cat "$T/calls")"
}
