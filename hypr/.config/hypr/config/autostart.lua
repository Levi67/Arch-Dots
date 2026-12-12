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
    { cmd = "steam",       rules = { workspace = "special:magic silent" } },  -- SUPER + S
}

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
