local tao = {
  base = "calm",
  colors = {
    sky = { "#ece7da", "#b7c3bf" },
    panel = "#f6f2e8",
    text = "#2a2927",
    muted = "#85857b",
    accent = "#c4604a",
    accent_alt = "#4d7f78",
  },
  timing = { mark = 1.1, ok = 1.4 },
}

local ink, snow, seal = 0x23262a, 0xfdfbf4, 0xb8442f

local boat = {
  "......H",
  ".....HHH...R",
  "......BB..R",
  ".....BBBBR",
  "....BBBBR",
  "D...BBBR.....D",
  "DDDDDDRDDDDDDD",
  ".DDDDDDDDDDDD",
}

local lotus = {
  "...P",
  ".P.P.P",
  ".PPWPP",
  "GGPPPGG",
  ".GGGGG",
}

local paint = {
  H = 0x6d6552,
  B = 0x3a3f43,
  R = 0x55564f,
  D = 0x2c2f31,
  P = 0xd98a93,
  W = 0xfff3ea,
  G = 0x5c8a76,
}

local body = { 1.5, 2.1, 2.5, 2.7, 2.7, 2.5, 2.2, 1.8, 1.4, 1.0, 0.7, 1.2, 1.7, 2.0 }
local bloom = {}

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

local function print_sheet(canvas, sheet)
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

local function sprite(sheet, rows, left, top, size)
  local lowest = #rows
  for i, row in ipairs(rows) do
    if lowest - i < lowest * size then
      for column = 1, #row do
        local color = paint[utf8.char(utf8.codepoint(row, column))]
        if color then
          dot(sheet, left + column, top + i, color)
        end
      end
    end
  end
end

local function fish(sheet, cx, cy, rx, ry, angle, time, color, eye, amount)
  local stride = 1.35 / math.max(5, (rx + ry) / 2)
  local spine = {}
  for i = 1, #body do
    local at = angle - (i - 1) * stride
    local sway = 1 + math.sin(time * 5 - i * 0.55) * 0.006 * i
    spine[i] = { cx + math.cos(at) * rx * sway, cy + math.sin(at) * ry * sway }
  end
  for i = #body, 1, -1 do
    disc(sheet, spine[i][1], spine[i][2], body[i] + 0.9, ink, 0.28 * amount)
  end
  for i = #body, 1, -1 do
    disc(sheet, spine[i][1], spine[i][2], body[i], color, amount)
  end
  disc(sheet, spine[2][1], spine[2][2], 0.8, eye, amount)
end

local function ridge(x, height, layer)
  local shift = layer * 37
  local wave = math.sin((x + shift) * 0.045) * 0.5 + math.sin((x + shift) * 0.11 + layer) * 0.28
  local crag = math.abs(math.sin((x + shift) * 0.031 + layer * 2)) ^ 3
  return height * (0.36 + layer * 0.11) - (wave * 0.09 + crag * 0.2) * height
end

local scene = { width = 0, height = 0 }

local function paint_mountains(canvas)
  local height = canvas.height * 2
  for layer = 0, 2 do
    local depth = height * 0.2
    for x = 1, canvas.width do
      local top = ridge(x, height, layer)
      for y = math.max(1, top // 2 + 1), math.min(canvas.height, (top + depth) // 2) do
        local cell = scene[y * 1000 + x]
        local tones = cell or { canvas:bg(x, y), canvas:bg(x, y) }
        for half = 0, 1 do
          local down = ((y - 1) * 2 + half - top) / depth
          if down >= 0 then
            local shade = (0.24 + layer * 0.16) * math.max(0, 1 - down) ^ 1.4
            tones[half + 1] = mix(tones[half + 1], 0x46545a, shade)
          end
        end
        scene[y * 1000 + x] = tones
      end
    end
  end
end

local function mountains(canvas, time)
  if scene.width ~= canvas.width or scene.height ~= canvas.height then
    scene = { width = canvas.width, height = canvas.height }
    paint_mountains(canvas)
    scene.cells = {}
    for key, tones in pairs(scene) do
      if type(key) ~= "string" then
        scene.cells[#scene.cells + 1] = { key % 1000, key // 1000, tones[1], tones[2] }
      end
    end
  end
  for _, cell in ipairs(scene.cells) do
    canvas:pixels(cell[1], cell[2], cell[3], cell[4])
  end
  for i = 1, 5 do
    local long = 16 + noise(i, 3) * 22
    local span = canvas.width + long * 2
    local x = (noise(i, 1) * span + time * (1.2 + noise(i, 2) * 2)) % span - long
    local y = (canvas.height * (0.34 + i * 0.075)) // 1
    for row = 0, 1 do
      local reach = long * (1 - row * 0.3)
      for dx = -reach // 1, reach // 1 do
        local soft = math.max(0, 1 - (dx / reach) ^ 2) * (0.4 - row * 0.2)
        canvas:tint(x // 1 + dx + row * 4, y + row, 0xf0eee4, soft)
      end
    end
  end
end

local function water(canvas, time, level)
  for y = level, canvas.height do
    local near = (y - level + 1) / (canvas.height - level + 1)
    for x = 1, canvas.width do
      local flow = math.sin(x * (0.32 - near * 0.17) + time * 0.7 + y * 1.9) + math.sin(x * 0.07 - time * 0.4 + y)
      if flow > 1.15 then
        canvas:put(x, y, "─", mix(canvas:bg(x, y), 0x50666a, 0.2 + near * 0.3))
      end
    end
  end
end

local function shore(canvas)
  return (canvas.height * 0.8) // 1
end

local function bed(i, canvas)
  local level = shore(canvas)
  local x = (0.08 + ((i * 0.382 + 0.05) % 1) * 0.84) * canvas.width
  local y = level * 2 + noise(i, 9) * math.max(1, (canvas.height - level) * 2 - 6)
  return x // 1, y // 1
end

local function orbit(state)
  local w = state.window
  return w.x + w.width / 2, (w.y - 1) * 2 + w.height, w.width / 2 + 9, w.height + 7
end

function tao.background(canvas, state)
  local time, level = state.time, shore(canvas)
  local sheet = {}
  disc(sheet, canvas.width * 0.8, canvas.height * 0.42, math.min(8, canvas.height * 0.25), snow, 0.75)
  print_sheet(canvas, sheet)
  mountains(canvas, time)
  water(canvas, time, level)

  sheet = {}
  local drift = (time * 0.7 + canvas.width * 0.12) % (canvas.width + 20) - 16
  sprite(sheet, boat, drift, level * 2 - 6 + (math.sin(time * 0.9) > 0 and 1 or 0), 1)
  for i = 1, 8 do
    local open = i <= state.marked and 1 or 0
    bloom[i] = (bloom[i] or 0) + (open - (bloom[i] or 0)) * (1 - math.exp(-3 * math.max(0, state.dt)))
    if bloom[i] > 0.05 then
      local x, y = bed(i, canvas)
      sprite(sheet, lotus, x - 4, y, bloom[i])
    end
  end
  print_sheet(canvas, sheet)
  if state.phase == "ok" then
    return
  end
  sheet = {}
  local cx, cy, rx, ry = orbit(state)
  local open = ease(time / 1.2)
  fish(sheet, cx, cy, rx, ry, time * 0.45, time, ink, snow, open)
  fish(sheet, cx, cy, rx, ry, time * 0.45 + math.pi, time, snow, ink, open)
  print_sheet(canvas, sheet)
end

function tao.mark(canvas, state)
  local x, y = bed(math.max(1, math.min(8, state.marked)), canvas)
  local w = state.window
  for ring = 0, 1 do
    local age = state.progress - ring * 0.22
    if age > 0 then
      local reach = 3 + age * 15
      for i = 0, 47 do
        local angle = i * 6.2832 / 48
        local px, py = x + math.cos(angle) * reach, y / 2 + 2 + math.sin(angle) * reach * 0.2
        local inside = px >= w.x and px < w.x + w.width and py >= w.y and py < w.y + w.height
        if not inside then
          canvas:put(px, py, "·", mix(ink, canvas:bg(px, py), math.min(1, 0.35 + age)))
        end
      end
    end
  end
  if state.elapsed < 0.3 then
    for column = state.row.x, state.row.x + state.row.width - 1 do
      canvas:tint(column, state.row.y, seal, 0.22 * (1 - state.elapsed / 0.3))
    end
  end
end

local function dissolve(canvas, state)
  local w, t = state.window, state.progress * 2.4
  for row = w.y + w.height - 1, w.y, -1 do
    for column = w.x, w.x + w.width - 1 do
      local late = noise(column, row) * 0.35 + (row - w.y) / w.height * 0.2
      local glyph = canvas:glyph(column, row)
      if t > late then
        canvas:erase(column, row)
        local age = (t - late) / 0.75
        if glyph ~= " " and age < 1 then
          local x = column + math.sin(age * 4 + row * 0.7) * age * 3
          local y = row + age * age * 4
          canvas:put(x, y, glyph, mix(ink, canvas:bg(x, y), age))
        end
      end
    end
  end
end

local function whole(sheet, cx, cy, radius, angle, amount)
  local c, s = math.cos(angle), math.sin(angle)
  for y = (cy - radius) // 1 - 1, (cy + radius) // 1 + 1 do
    for x = (cx - radius) // 1 - 1, (cx + radius) // 1 + 1 do
      local dx, dy = x + 0.5 - cx, y + 0.5 - cy
      local far = math.sqrt(dx * dx + dy * dy)
      if far <= radius then
        local u, v = dx * c + dy * s, dy * c - dx * s
        local dark, pale = math.sqrt(u * u + (v + radius / 2) ^ 2), math.sqrt(u * u + (v - radius / 2) ^ 2)
        local tone = u > 0 and ink or snow
        if dark < radius / 6 then
          tone = snow
        elseif pale < radius / 6 then
          tone = ink
        elseif dark < radius / 2 then
          tone = ink
        elseif pale < radius / 2 then
          tone = snow
        end
        dot(sheet, x, y, tone, amount)
      elseif far <= radius + 1 then
        dot(sheet, x, y, ink, 0.3 * amount)
      end
    end
  end
end

function tao.ok(canvas, state)
  local now, time = state.progress * 2.4, state.time
  dissolve(canvas, state)
  local cx, cy, rx, ry = orbit(state)
  local radius = math.max(3, math.min(11, canvas.height * 0.4))
  local meet = ease((now - 0.1) / 1.0)
  local turn = time * 0.45 + meet * 4.2 + math.max(0, now - 0.9) * 0.9
  local union = ease((now - 0.95) / 0.35)
  local rest = 1 - ease((now - 1.95) / 0.42)
  local sheet = {}
  if union < 1 then
    local a, b = rx + (radius / 2 - rx) * meet, ry + (radius / 2 - ry) * meet
    fish(sheet, cx, cy, a, b, turn, time, ink, snow, 1 - union)
    fish(sheet, cx, cy, a, b, turn + math.pi, time, snow, ink, 1 - union)
  end
  if union > 0 then
    whole(sheet, cx, cy, radius, turn + math.pi / 2, union * rest)
  end
  print_sheet(canvas, sheet)
end

return tao
