-- Extra autostart processes.
-- o.launch_on_start("my-service")

-- Load compositor-level kinetic scrolling at login.
o.exec_on_start(os.getenv("HOME") .. "/.local/bin/kinetic-scroll-load")

-- Load Niri 1D horizontal scroll physics plugin at login.
o.exec_on_start(os.getenv("HOME") .. "/.local/bin/niri-scroll-load")
