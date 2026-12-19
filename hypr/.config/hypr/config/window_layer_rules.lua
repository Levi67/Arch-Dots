local hl = hl or hyprland

hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ match = { class = "^(steam_app_553850)$" }, animation = "none" })
hl.window_rule({ match = { class = "^(cs2)$" }, size = { 2560, 1440 } })
hl.window_rule({ match = { title = "Open File" }, float = true, center = true, size = { 800, 600 } })

-- For Rquickshare hidden:
hl.window_rule({
  match = { class = "^(?i)(rquickshare)$" },
  workspace = "special:rqs silent",
  float = true,
  size = { 900, 600 },
  center = true,
})

hl.layer_rule({ match = { namespace = "launcher" }, blur = true, ignore_alpha = 0.0, animation = "slide" })
hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "quickshell-quick" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "quickshell-settings" }, blur = true, ignore_alpha = 0.3 })
-- wallpaper picker: only its card (alpha >= 0.85) is blurred, not the dimmed backdrop (0.6)
hl.layer_rule({ match = { namespace = "quickshell-wallpaper" }, blur = true, ignore_alpha = 0.7 })
hl.layer_rule({ match = { namespace = "notifications" }, blur = true, ignore_alpha = 0.3, animation = "slide" })
-- slurp (hyprshot region picker): no slide/fade-out, or grim captures the overlay
-- mid-animation and screenshots get dark bars / fragments
hl.layer_rule({ match = { namespace = "selection" }, animation = "none" })
hl.layer_rule({ match = { namespace = "hyprpicker" }, animation = "none" })  -- hyprshot -z freeze overlay

-- Apps that get blur, with the window opacity for each (nil = leave opacity alone)
local blur_apps = {
    { class = "kitty",           opacity = 0.9 },
    { class = "vesktop",         opacity = 0.9 },
    { class = "codium",            opacity = 0.9  },
    { class = "md.obsidian.Obsidian",        opacity = 0.9  },
    { class = "org.kde.dolphin", opacity = 0.9  },
}

-- 1) Blur off for everything
hl.window_rule({
    match = { class = ".*" },
    no_blur = true,
})

-- 2) Blur and opacity for the listed apps
for _, app in ipairs(blur_apps) do
    local rule = {
        match = { class = "^(?i)" .. app.class .. "$" },
        no_blur = false,
    }
    if app.opacity then
        rule.opacity = tostring(app.opacity) .. " " .. tostring(app.opacity)  -- active inactive
    end
    hl.window_rule(rule)
end

-- Enpass Assistant (opened by the browser extension) closes when it loses focus.
-- While it's open, hovering the browser must not steal focus from it; hovering
-- any other window still focuses that window as usual (follow_mouse).
hl.window_rule({
    match = { class = "^(?i)enpass$", title = "^Enpass Assistant$" },
    float = true,
    center = true,
})

local enpass_browser_rule = hl.window_rule({
    match = { class = "^(zen)$" },
    no_follow_mouse = true,
    enabled = false,
})

local enpass_assistants = {}

local function is_enpass_assistant(w)
    return w and w.class and w.class:lower() == "enpass" and w.title == "Enpass Assistant"
end

local function update_enpass_rule()
    enpass_browser_rule:set_enabled(next(enpass_assistants) ~= nil)
    hl.exec_scheduled_prop_refresh_immediately()
end

hl.on("window.open", function(w)
    if is_enpass_assistant(w) then
        enpass_assistants[w.address] = true
        update_enpass_rule()
    end
end)

local function on_enpass_gone(w)
    if w and enpass_assistants[w.address] then
        enpass_assistants[w.address] = nil
        update_enpass_rule()
    end
end
hl.on("window.close", on_enpass_gone)
hl.on("window.destroy", on_enpass_gone)
