-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
-- Your own gestures replace Omarchy's defaults.
omarchy_default_gestures = false

require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")
require("hypr.scrolling-memory")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Exact macOS 27.3 HIDScrollAccelerationTable (Curve 5, idx=20480=0.3125, header.scale=0.5)
-- extracted from Mac15,6 IOKit registry using Apple's inch/s -> 72-DPI pt/s units.
-- Rebased 10x (Y_SCALE=0.0945, scroll_factor=0.081) so every per-app scroll_touchpad
-- rule (including Chrome 0.041) stays safely above Hyprland's 0.01 window-rule minimum.
hl.device({
  name = "apple-mtp-multi-touch",
  scroll_factor = 0.081,
  scroll_points = "0.4 0.000000 0.010151 0.020301 0.041954 0.098573 0.155192 0.211811 0.277534 0.345869 0.414204 0.482540 0.550875 0.619210 0.695958 0.779479 0.863000 0.946520 1.030041 1.113562 1.199955 1.292153 1.384352 1.476550 1.568748 1.660947 1.753145 1.845343 1.937542 2.029740 2.121938 2.217005 2.315711 2.414418 2.513124 2.611830 2.710537 2.809243 2.907950 3.006656 3.105363 3.204069 3.302775 3.401482 3.495992 3.590480 3.684969 3.779457 3.873945 3.968433 4.062921 4.157409 4.251898 4.346386 4.440874 4.535362 4.629850 4.724339 4.828701 4.933133 5.037565 5.141997 5.246429 5.350861 5.455293",
})
