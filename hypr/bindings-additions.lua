-- Cmd+Z undoes, like Super+C/V/X (same down/up split as Omarchy's clipboard.lua).
-- Skipped in terminals, where Ctrl+Z suspends the running program.
o.bind("SUPER + Z", "Undo", function()
  local window = hl.get_active_window()
  for _, tag in ipairs(window and window.tags or {}) do
    if tag:gsub("%*$", "") == "terminal" then return end
  end
  hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = "Z", state = "down" }))
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = "Z", state = "up" }))
  end, { timeout = 50, type = "oneshot" })
end)
