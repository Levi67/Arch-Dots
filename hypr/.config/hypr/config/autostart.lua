local hl = hl or hyprland
local autostart_apps = {
    "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
    -- "awww-daemon",
    "qs  --no-duplicate",
    "qs --no-duplicate --path ~/.config/quickshell/popups.qml",
    "easyeffects --gapplication-service",
    "flatpak run me.amankhanna.opendeck --hide",
    "~/.config/scripts/wallpaper/wallpaper-set --restore",  -- awww for images, mpvpaper for videos
    "systemctl --user start hyprpolkitagent",
    "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1",
    "env GDK_BACKEND=x11 WEBKIT_DISABLE_DMABUF_RENDERER=1 rquickshare",
    "sh -c 'sleep 3 && ~/.config/winter/winterctl apply'"  -- load snow caps plugin if winter mode is on
}

-- Daily apps, each sent to its desktop. The rules only apply to this launch,
-- so windows opened later go wherever you open them.
-- (their files are preloaded into RAM while ly waits: scripts/maintenance/preload-apps)
local daily_apps = {
    { cmd = "spotifast",   rules = { workspace = "1 silent" } },
    { cmd = "vesktop",     rules = { workspace = "1 silent" } },
    { cmd = "zen-browser", rules = { workspace = "3 silent" } },
    { cmd = "steam",       rules = { workspace = "special:magic silent" } },  -- SUPER + S (see below)
}

-- Some apps open a throwaway window first, and the exec rule above only catches
-- that one: Steam's real window comes from a child process, and Vesktop shows a
-- splash screen before the real Discord window. These rules catch every window of
-- those apps, but only during the first minutes of the session; opening them
-- later lands where you are.
-- Uses Hyprland's own process age, so config reloads (winterctl) don't reset it.
local STARTUP_SECS = 300
local startup_rules = {
    { class = "^steam$",   workspace = "special:magic silent" },
    { class = "^vesktop$", workspace = "1 silent" },
}
local function session_age()
    local stat_f, up_f = io.open("/proc/self/stat"), io.open("/proc/uptime")
    if not stat_f or not up_f then return math.huge end
    local stat, up = stat_f:read("*a"), up_f:read("*a")
    stat_f:close(); up_f:close()
    local start = tonumber(stat:match("%) %S+" .. string.rep(" %S+", 18) .. " (%d+)"))  -- field 22, in 1/100 s
    local uptime = tonumber(up:match("^(%S+)"))
    if not start or not uptime then return math.huge end
    return uptime - start / 100
end

local age = session_age()
if age < STARTUP_SECS then
    local rules = {}
    for _, r in ipairs(startup_rules) do
        table.insert(rules, hl.window_rule({ match = { class = r.class }, workspace = r.workspace }))
    end
    hl.timer(function()
        for _, rule in ipairs(rules) do rule:set_enabled(false) end
    end, { timeout = math.ceil((STARTUP_SECS - age) * 1000), type = "oneshot" })
end

-- Run once the compositor is up (WAYLAND_DISPLAY exists). Running exec_cmd
-- at top level fires during the very first config parse, before the Wayland
-- socket exists, so qs etc. die. "hyprland.start" fires once per session and
-- not on config reloads (e.g. when winterctl loads the snowcaps plugin).
hl.on("hyprland.start", function()
    for _, cmd in ipairs(autostart_apps) do
        hl.exec_cmd(cmd)
    end
    for _, app in ipairs(daily_apps) do
        hl.exec_cmd(app.cmd, app.rules)
    end
end)
