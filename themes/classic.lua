local classic = {
  base = "calm",
  colors = {
    sky = { "#1b2f8f", "#14226b" },
    panel = "#c9ccd3",
    text = "#16181d",
    muted = "#686d7c",
    accent = "#2440b5",
    accent_alt = "#101f66",
  },
  marked = false,
  open = false,
  mark = false,
  ok = false,
  cancel = false,
}

function classic.background(canvas, state)
  local time = state.time * 10 // 1 / 10
  for y = 1, canvas.height do
    local lean = y * 0.09 - time * 0.45
    for x = 1, canvas.width do
      local wave = math.sin(x * 0.035 + lean) + math.sin(x * 0.017 - y * 0.05 + time * 0.3)
      canvas:tint(x, y, 0x2f8fd0, 0.2 + wave * 0.1)
    end
  end
end

return classic
