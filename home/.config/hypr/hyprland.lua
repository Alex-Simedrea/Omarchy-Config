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

-- Physically calibrated macOS-like scroll curve for apple-mtp-multi-touch (98 units/mm).
-- Trackpad Plus uses step=0.1 (raw units/ms), which saturates by ~22-36 mm/s on Apple's
-- high-res sensor. Using step=0.5 spans 0..321 mm/s: 0.75x for slow reading (0..40 mm/s),
-- smoothly ramping to 3.0x only on real fast flicks (100..220 mm/s).
hl.device({
  name = "apple-mtp-multi-touch",
  scroll_points = "0.5 0.000000 0.375000 0.750000 1.125000 1.500917 1.881897 2.273523 2.682361 3.115741 3.581561 4.088102 4.643870 5.257450 5.937359 6.691920 7.529133 8.456551 9.481163 10.609281 11.846424 13.197209 14.665246 16.253029 17.961833 19.791611 21.740892 23.806683 25.984367 28.267606 30.648246 33.116217 35.659441 38.263734 40.912717 43.587716 46.267676 48.929063 51.545779 54.089063 56.527409 58.826469 60.948968 62.854611 64.500000 66.000000 67.500000 69.000000 70.500000 72.000000 73.500000 75.000000 76.500000 78.000000 79.500000 81.000000 82.500000 84.000000 85.500000 87.000000 88.500000 90.000000 91.500000 93.000000 94.500000",
})
