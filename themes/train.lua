local train = {
  base = "calm",
  colors = {
    sky = { "#2b3a70", "#f6ab84" },
    panel = "#2a2036",
    text = "#fff2e2",
    muted = "#a48fae",
    accent = "#ffcf7a",
    accent_alt = "#ee7d6c",
  },
  timing = { mark = 0.45, ok = 2.3 },
}

local function ease(t)
  t = math.max(0, math.min(1, t))
  return t * t * (3 - 2 * t)
end

local function dot(sheet, x, y, color, amount)
  x, y = x // 1, y // 1
  if x < 1 or y < 0 or x > 999 then
    return
  end
  local key = y // 2 * 1000 + x
  local cell = sheet[key] or {}
  cell[y % 2 + 1] = { color, amount or 1 }
  sheet[key] = cell
end

local function disc(sheet, cx, cy, radius, color, amount)
  for y = (cy - radius) // 1, (cy + radius) // 1 + 1 do
    for x = (cx - radius) // 1, (cx + radius) // 1 + 1 do
      if (x - cx) ^ 2 + (y - cy) ^ 2 <= radius * radius then
        dot(sheet, x, y, color, amount)
      end
    end
  end
end

local function flush(canvas, sheet)
  for key, cell in pairs(sheet) do
    local x, y = key % 1000, key // 1000 + 1
    if x <= canvas.width and y <= canvas.height then
      local behind = canvas:bg(x, y)
      local tones = {}
      for half = 1, 2 do
        local spot = cell[half]
        tones[half] = spot and mix(behind, spot[1], spot[2]) or behind
      end
      canvas:pixels(x, y, tones[1], tones[2])
    end
  end
end

local function sprite(sheet, rows, left, top, paint)
  for i, row in ipairs(rows) do
    for column = 1, #row do
      local tone = paint[utf8.char(utf8.codepoint(row, column))]
      if tone then
        dot(sheet, left + column, top + i, tone)
      end
    end
  end
end

local function flash(canvas, state, tone)
  if state.elapsed < 0.15 then
    for x = state.row.x, state.row.x + state.row.width - 1 do
      canvas:tint(x, state.row.y, tone, 0.45 * (1 - state.elapsed / 0.15))
    end
  end
end

local function covered(w, x, y)
  return x >= w.x and x < w.x + w.width and y >= w.y and y < w.y + w.height
end

local house = {
  "....RRRRRR",
  "..RRRRRRRRRR",
  "RRRRRRRRRRRRRR",
  ".WWWWWWWWWWWW",
  ".WYYWWDDWWYYW",
  ".WYYWWDDWWYYW",
  ".WWWWWDDWWWWW",
}

local tree = {
  "...GG",
  "..GGGG",
  ".GGGGGG",
  "GGGHGGGG",
  "GGGGGGHG",
  ".GGGGGG",
  "...BB",
  "...BB",
}

local paint = {
  R = 0x8d3f4a,
  W = 0xd9b9a0,
  Y = 0xffe08a,
  D = 0x5a3340,
  G = 0x2f5547,
  H = 0x437058,
  B = 0x4a3436,
}

local function fill(canvas, x, top, bottom, tone)
  for y = math.max(1, top // 1), math.min(canvas.height, bottom // 1) do
    canvas:put(x, y, " ", nil, tone)
  end
end

function train.background(canvas, state)
  local width, height, time = canvas.width, canvas.height, state.time
  local land = (height * 0.66) // 1
  local sheet = {}
  disc(sheet, width * 0.7, height * 0.95, math.min(9, height * 0.3), 0xffe7b0)
  flush(canvas, sheet)
  for x = 1, width do
    local far = x + time * 3
    fill(canvas, x, land - 3 - (math.sin(far * 0.05) + math.sin(far * 0.021 + 1) * 1.4 + 2.4) * height * 0.045, land, 0x6a5684)
    local mid = x + time * 11
    fill(canvas, x, land - 1 - (math.sin(mid * 0.07) + math.sin(mid * 0.033) + 2) * height * 0.03, land, 0x4d4a6b)
  end
  for y = land, height do
    local near = (y - land) / math.max(1, height - land)
    local speed = 18 + near * near * 90
    for x = 1, width do
      local furrow = ((x - width / 2) * (1 - near * 0.5) + time * speed) // (5 + near * 14) % 2
      canvas:put(x, y, " ", nil, mix(furrow == 0 and 0x6f6a48 or 0x5b5c43, 0x2d3036, near * 0.55))
    end
  end
  sheet = {}
  local shift = time * 26
  for i = shift // 34, (shift + width) // 34 + 1 do
    local x = i * 34 - shift + noise(i, 3) * 14
    if noise(i, 5) < 0.4 then
      sprite(sheet, house, x, land * 2 - 7, paint)
    else
      sprite(sheet, tree, x, land * 2 - 8, paint)
      if noise(i, 6) < 0.5 then
        sprite(sheet, tree, x + 9, land * 2 - 7, paint)
      end
    end
  end
  for i = 1, math.min(10, 2 + state.marked * 2) do
    local x = width * (0.12 + noise(i, 21) * 0.76) + math.sin(time * 0.7 + i) * 5
    local y = height * (0.1 + noise(i, 22) * 0.45) * 2 + math.sin(time * 1.3 + i * 2) * 2
    local wing = math.sin(time * 9 + i * 1.7) > 0 and -1 or 1
    dot(sheet, x, y, 0x2a2340)
    dot(sheet, x - 1, y + wing, 0x2a2340)
    dot(sheet, x + 1, y + wing, 0x2a2340)
    dot(sheet, x - 2, y + wing, 0x2a2340)
    dot(sheet, x + 2, y + wing, 0x2a2340)
  end
  flush(canvas, sheet)
  local run, gap = time * 85, 58
  local top = (height * 0.2) // 1
  for x = 1, width do
    local along = ((x + run) % gap) / gap
    local sag = 4 * along * (1 - along) * height * 0.09
    canvas:put(x, top + sag, "─", 0x2a2233)
    canvas:put(x, top + 2 + sag, "─", 0x3a2f42)
  end
  for i = run // gap, (run + width) // gap + 1 do
    local x = (i * gap - run) // 1
    if x >= 1 and x <= width then
      fill(canvas, x, top - 1, height, 0x221b2a)
      fill(canvas, x + 1, top - 1, height, 0x30263a)
      for dx = -2, 3 do
        canvas:put(x + dx, top, " ", nil, 0x221b2a)
      end
    end
  end
end

function train.mark(canvas, state)
  local w = state.window
  flash(canvas, state, 0xffcf7a)
  local x = canvas.width * (1.1 - state.progress * 1.25)
  for dx = -5, 5 do
    for y = 1, canvas.height do
      if not covered(w, (x + dx) // 1, y) then
        canvas:tint(x + dx, y, 0xffe3a6, 0.5 * (1 - math.abs(dx) / 6))
      end
    end
  end
end

function train.ok(canvas, state)
  local p, w, width, time = state.progress, state.window, canvas.width, state.time
  local enter = width + 4 - ease(p / 0.26) * (width + 10)
  local leave = width + 8 - ease((p - 0.68) / 0.24) * (width + 16)
  for y = w.y, w.y + w.height - 1 do
    for x = math.max(w.x, enter // 1), w.x + w.width - 1 do
      canvas:erase(x, y)
    end
  end
  for x = math.max(1, enter // 1), math.min(width, leave // 1) do
    for y = 1, canvas.height do
      local brick = (y + (x + time * 150) // 9) % 5 == 0 and 0x17131c or 0x0d0b12
      canvas:put(x, y, " ", nil, brick)
    end
  end
  local run = time * 170
  for i = run // 46, (run + width) // 46 + 1 do
    local x = i * 46 - run
    for dx = 0, 15 do
      local at = x + dx
      if at >= enter and at <= leave then
        local glow = (1 - dx / 16) ^ 1.5
        local y = canvas.height * 0.3
        canvas:put(at, y, " ", nil, mix(0x0d0b12, 0xffd27a, glow))
        canvas:tint(at, y - 1, 0xffb45a, glow * 0.35)
        canvas:tint(at, y + 1, 0xffb45a, glow * 0.35)
      end
    end
  end
  for dx = -2, 9 do
    for y = 1, canvas.height do
      canvas:tint(leave + dx, y, 0xfff3d6, 0.85 * (1 - math.abs(dx - 1) / 9))
    end
  end
end

return train
