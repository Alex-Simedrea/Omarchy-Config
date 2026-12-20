-- Keep only your personal input overrides here. Uncommented settings below
-- replace Omarchy's defaults.

hl.config({
  input = {
    accel_profile = "adaptive",
    -- Apple ISO: extra key beside left Shift acts as Shift; ± becomes ` / ~.
    kb_layout = "apple_iso_ansi",
    kb_variant = "",
    -- Caps acts as Control; bindings.lua sends Escape on an unused release.
    kb_options = "ctrl:nocaps",
  },
  plugin = {
    kinetic_scroll = {
      enabled = 1,
      -- Unify vertical momentum physics across browsers and all other apps,
      -- with a fast ~80ms horizontal snap in browsers for Chrome back/forward navigation.
      disable_in_browser = 0,
      disable_horizontal_in_browser = 0,
      browser_horizontal_decel = 0.65,
      browser_horizontal_multiplier = 3.5,
      -- macOS 27.3 fitted viscous+Coulomb decay (lambda=0.0025/ms, vc=0.15 pt/ms).
      -- 0.39375 matches the 10x-rebased scroll_points / scroll_factor scale.
      decel = 0.961,
      coulomb_vel = 0.39375,
      delta_multiplier = 1.35,
      -- Effective post-scroll_factor floor (px per 16 ms) with local scaling fix.
      -- Finite-time Coulomb stop reaches 0 smoothly without an abrupt cutoff.
      min_velocity = 0.01,
      velocity_window_ms = 30,
      lift_tail_grace_ms = 28,
      lift_tail_fade_ms = 75,
    },
  },
})

-- Keyboard layout and options.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input
-- hl.config({
--   input = {
--     -- Use multiple keyboard layouts and switch between them with Left Alt + Right Alt.
--     kb_layout = "us,dk,eu",
--     kb_options = "omarchy:shift_caps_compose,grp:alts_toggle",
--
--     -- Use a specific keyboard variant if needed (e.g. intl for international keyboards).
--     kb_variant = "intl",
--
--     -- Change speed of keyboard repeat.
--     repeat_rate = 40,
--     repeat_delay = 250,
--
--     -- Start with numlock on by default.
--     numlock_by_default = true,
--
--     -- Increase sensitivity for mouse/trackpad (default: 0).
--     sensitivity = 0.35,
--
--     -- Turn off mouse acceleration (default: adaptive).
--     accel_profile = "flat",
--
--     touchpad = {
--       -- Use natural (inverse) scrolling.
--       natural_scroll = true,
--
--       -- Use two-finger clicks for right-click instead of lower-right corner.
--       clickfinger_behavior = true,
--
--       -- Control the speed of your scrolling.
--       scroll_factor = 0.4,
--
--       -- Enable the touchpad while typing.
--       disable_while_typing = false,
--
--       -- Left-click-and-drag with three fingers.
--       drag_3fg = 1,
--     },
--   },
-- })

-- Automatic toolkit-based touchpad scroll scaling.
-- Global scroll_factor (0.0081) is calibrated for browsers/Electron (~4x internal
-- scaling). Qt5/Qt6 apps scroll 1:1 logical pixels (~4x slower -> 0.032), and
-- GTK4 apps sit in between (~1.5x -> 0.0125). Detect by loaded toolkit library
-- in /proc/<pid>/maps so every Qt / GTK4 app works without listing each one.
local scroll_skip_classes = {
  ["chromium"] = true,
  ["google-chrome"] = true,
  ["firefox"] = true,
  ["brave-browser"] = true,
  ["vivaldi-stable"] = true,
  ["zen"] = true,
  ["librewolf"] = true,
  ["com.mitchellh.ghostty"] = true,
  ["foot"] = true,
  ["Alacritty"] = true,
  ["kitty"] = true,
}

local function detect_toolkit_scroll(pid)
  if not pid or pid <= 0 then return nil end
  local f = io.open("/proc/" .. tostring(pid) .. "/maps", "r")
  if not f then return nil end
  local is_qt, is_qt_webengine, is_gtk4 = false, false, false
  for line in f:lines() do
    if line:find("libQt[56]WebEngineCore%.so") then
      is_qt_webengine = true
      break
    elseif not is_qt and line:find("libQt[56]Gui%.so") then
      is_qt = true
    elseif not is_gtk4 and line:find("libgtk%-4%.so") then
      is_gtk4 = true
    end
  end
  f:close()
  if is_qt_webengine then return nil end
  if is_qt then return "0.32" end
  if is_gtk4 then return "0.125" end
  return nil
end

local function apply_window_scroll_speed(window)
  if not window or not window.address then return end
  if scroll_skip_classes[window.class] then return end
  if window.initial_title == "foot" or window.initial_title == "Ghostty" then return end
  local factor = detect_toolkit_scroll(window.pid)
  if factor then
    hl.dispatch(hl.dsp.window.set_prop({
      prop = "scroll_touchpad",
      value = factor,
      window = "address:" .. window.address,
    }))
  end
end

hl.on("window.open", apply_window_scroll_speed)
hl.on("config.reloaded", function()
  for _, window in ipairs(hl.get_windows({ mapped = true })) do
    apply_window_scroll_speed(window)
  end
end)

-- Chromium/Chrome (~6.27x Blink 5.333 / 0.85 scale vs Qt6 folio 0.32 -> 0.051).
o.window("^(chromium|google-chrome)$", { scroll_touchpad = 0.051 })

-- Foot scrolls whole rows. Replace Omarchy's 2.0 override with a gentler
-- factor; libinput's global progressive scroll curve still applies first.
o.window("foot", { scroll_touchpad = 1.0 })
o.window({ class = "(org\\.omarchy\\..*|TUI\\..*)", initial_title = "foot" }, { scroll_touchpad = 1.0 })
o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.125 })
o.window({ class = "(org\\.omarchy\\..*|TUI\\..*)", initial_title = "Ghostty" }, { scroll_touchpad = 0.125 })
-- o.window("(Alacritty|kitty)", { scroll_touchpad = 1.5 })
-- o.window("foot", { scroll_touchpad = 2.0 })
-- o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })

-- Three-finger horizontal swipes slide the window tape in scrolling layout.
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })

-- Enable touchpad gestures for changing workspaces.
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Gestures/
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Enable touchpad gestures for moving focus (helpful on scrolling layout).
-- hl.gesture({ fingers = 3, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ direction = "l" })) end })
-- hl.gesture({ fingers = 3, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ direction = "r" })) end })
