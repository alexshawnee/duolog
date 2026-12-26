local glitch = {
  base = "calm",
  colors = {
    sky = { "#07080f", "#141426" },
    panel = "#10111c",
    text = "#e8f0ff",
    muted = "#7078a0",
    accent = "#ff3d81",
    accent_alt = "#2de2e6",
  },
  timing = { mark = 0.35, ok = 1.5 },
}

local function ease(t)
  t = math.max(0, math.min(1, t))
  return t * t * (3 - 2 * t)
end

local function flash(canvas, state, tone)
  if state.elapsed < 0.15 then
    for x = state.row.x, state.row.x + state.row.width - 1 do
      canvas:tint(x, state.row.y, tone, 0.45 * (1 - state.elapsed / 0.15))
    end
  end
end

local bars = { 0xc8c8c8, 0xc8c832, 0x32c8c8, 0x32c832, 0xc832c8, 0xc83232, 0x3232c8 }

function glitch.background(canvas, state)
  local width, height, time = canvas.width, canvas.height, state.time
  local tick = time * 12 // 1
  local burst = noise(time * 2.5 // 1, 5) < 0.3 + state.marked * 0.08
  for y = 1, height do
    local slip = burst and noise(tick % 9973, y // 3 + 20) < 0.22 and (noise(tick % 9973, y // 3) - 0.5) * 24 or 0
    local wave = math.sin(y * 0.35 + time * 2) * 1.2
    for x = 1, width do
      local bar = (x + slip + wave) * 7 // (width + 1) % 7
      local dim = y % 2 == 0 and 0.13 or 0.19
      if y > height * 0.82 then
        bar = 6 - bar
        dim = dim * 0.5
      end
      canvas:tint(x, y, bars[bar + 1], dim)
    end
  end
  local roll = (time * 9) % (height + 14) - 7
  for y = math.max(1, roll // 1), math.min(height, (roll + 4) // 1) do
    for x = 1, width do
      canvas:tint(x, y, 0xffffff, noise(x + tick % 31 * 200, y) * 0.22)
    end
  end
  for i = 1, width * height // 45 do
    local x = 1 + noise(i, tick % 9973) * width
    local y = 1 + noise(i + 3000, tick % 9973) * height
    canvas:put(x, y, noise(i, 9) < 0.5 and "▖" or "▝", mix(canvas:bg(x, y), 0xffffff, 0.35))
  end
  if burst then
    for i = 1, 5 do
      local y = 1 + noise(i, tick % 9973 + 7) * height
      local x = 1 + noise(i + 50, tick % 9973) * width
      for dx = 0, 6 + noise(i + 90, tick % 9973) * 22 do
        canvas:tint(x + dx, y, i % 2 == 0 and 0xff3d81 or 0x2de2e6, 0.55)
      end
    end
  end
end

function glitch.mark(canvas, state)
  local w = state.window
  flash(canvas, state, 0x2de2e6)
  for i = 1, 12 do
    local y = state.row.y + (noise(state.seed, i) - 0.5) * 7
    local reach = (2 + noise(state.seed, i + 20) * 14) * (1 - state.progress)
    for dx = 1, reach // 1 do
      canvas:tint(w.x - dx, y, 0xff3d81, 0.7 * (1 - dx / 17))
      canvas:tint(w.x + w.width - 1 + dx, y, 0x2de2e6, 0.7 * (1 - dx / 17))
    end
  end
end

function glitch.ok(canvas, state)
  local w, now = state.window, state.elapsed
  local width, height = canvas.width, canvas.height
  local power = math.min(1, now / 0.6)
  local tick = now * 24 // 1
  for y = w.y, w.y + w.height - 1 do
    local slip = 0
    if noise(tick, y // 2 + 11) < 0.25 + power * 0.7 then
      slip = ((noise(tick, y // 2 + 40) - 0.5) * power * 30) // 1
    end
    if slip ~= 0 then
      for x = w.x, w.x + w.width - 1 do
        canvas:erase(x, y)
      end
      for x = w.x, w.x + w.width - 1 do
        canvas:copy(x, y, x + slip, y)
      end
      for i = 0, 2 do
        canvas:tint(w.x + slip + i, y, 0xff3d81, 0.6)
        canvas:tint(w.x + w.width - 1 + slip - i, y, 0x2de2e6, 0.6)
      end
    end
  end
  if now < 0.6 then
    return
  end
  local squeeze = ease((now - 0.6) / 0.25)
  local shrink = ease((now - 0.88) / 0.3)
  local fade = ease((now - 1.2) / 0.28)
  local middle = (height + 1) // 2
  local open = (1 - squeeze) * height / 2
  local half = (1 - shrink) * width / 2 + 0.6
  for y = 1, height do
    for x = 1, width do
      if math.abs(y - middle) > open then
        canvas:put(x, y, " ", nil, 0x020204)
      elseif shrink == 0 then
        canvas:tint(x, y, 0xffffff, squeeze * 0.9)
      else
        local far = math.abs(x - width / 2) / half
        canvas:put(x, y, " ", nil, far <= 1 and mix(0xffffff, 0x020204, math.max(fade, far * far * 0.4)) or 0x020204)
      end
    end
  end
end

return glitch
