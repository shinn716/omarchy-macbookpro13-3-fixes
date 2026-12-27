-- The Mac keyboard's 中/英 (Caps Lock) key switches the input language, like
-- Super+I. caps:none keeps it from also toggling Caps Lock.
hl.config({ input = { kb_options = "caps:none" } })
o.bind("code:66", "Switch input language (中/英 key)", "omarchy-input-method cycle")

-- macOS-style three-finger drag: three fingers hold the left button and drag.
-- Omarchy's three-finger gestures are off (hyprland.lua) and live on four fingers.
-- One finger never holds the button (no tap-then-rest drag); only three fingers do.
hl.config({ input = { touchpad = { drag_3fg = 1, tap_and_drag = false } } })
hl.gesture({ fingers = 4, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r-1" })) end })
hl.gesture({ fingers = 4, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r+1" })) end })
hl.gesture({ fingers = 4, direction = "up", action = "special", workspace_name = "qconsole" })
hl.gesture({ fingers = 4, direction = "down", action = function() hl.dispatch(hl.dsp.global("omarchy:menu.root")) end })
