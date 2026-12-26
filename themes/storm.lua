local calm = theme("calm")

local storm = {
  base = "calm",
  colors = {
    sky = { "#05070d", "#1b2a3c" },
    panel = "#101820",
    text = "#dfeaf4",
    muted = "#6f8598",
    accent = "#7cc4f2",
    accent_alt = "#f4f6c8",
  },
  timing = { mark = 0.45, ok = 0.9 },
}

local function bolt(canvas, x, last, seed, strength)
  local core = mix("#5a86b0", "#ffffff", strength)
  for y = 1, last do
    local lean = noise(seed, y)
    local step = lean < 0.38 and -1 or lean > 0.62 and 1 or 0
    local glyph = step < 0 and "╱" or step > 0 and "╲" or "│"
    for side = -2, 2 do
      canvas:tint(x + side, y, "#8fc6ff", strength * (0.34 - 0.12 * math.abs(side)))
    end
    canvas:put(x, y, glyph, core)
    if noise(seed + 7, y) > 0.86 then
      local way = noise(seed + 9, y) > 0.5 and 1 or -1
      for reach = 1, 3 + noise(seed, y + 50) * 5 do
        canvas:put(x + reach * way, y + reach * 0.6, way > 0 and "╲" or "╱", mix(canvas:bg(x + reach * way, y + reach * 0.6), core, 0.6 / reach + 0.2))
      end
    end
    x = x + step
  end
  return x
end

local function flash(canvas, amount)
  if amount < 0.02 then
    return
  end
  for y = 1, canvas.height do
    for x = 1, canvas.width do
      canvas:tint(x, y, "#a8cdf0", amount * (1 - 0.6 * y / canvas.height))
    end
  end
end

local rain = calm.particles({ "╷", "│", "╷", "·" }, 9)
local strike = { at = 1.5, seed = 1, x = 0.3 }

function storm.background(canvas, state)
  rain(canvas, state)
  if state.time > strike.at + 0.35 then
    strike.at = state.time + 1.5 + math.random() * 4
    strike.seed = math.random(1000)
    strike.x = math.random()
  end
  local since = state.time - strike.at
  if since >= 0 then
    local glow = (1 - since / 0.35) * (since % 0.12 < 0.07 and 1 or 0.35)
    flash(canvas, glow * 0.3)
    bolt(canvas, 1 + strike.x * canvas.width, canvas.height, strike.seed, glow)
  end
end

function storm.mark(canvas, state)
  calm.mark(canvas, state)
  local glow = 1 - state.elapsed / 0.22
  if glow > 0 then
    bolt(canvas, state.row.x + 1, state.row.y - 1, state.seed * 13, glow)
  end
end

function storm.ok(canvas, state)
  local w, p = state.window, state.progress
  local hit = 0.35
  if p < hit then
    local glow = 1 - 0.6 * p / hit
    flash(canvas, glow * 0.45)
    for i = 1, 3 do
      local seed = i * 31 + state.elapsed * 14 // 1
      bolt(canvas, w.x + w.width * i / 4, w.y + w.height - 1, seed, glow)
    end
    return
  end
  state.progress = (p - hit) / (1 - hit)
  calm.ok(canvas, state)
  flash(canvas, 0.2 * (1 - state.progress))
end

return storm
