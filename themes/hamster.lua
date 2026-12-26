local hamster = {
  base = "calm",
  colors = {
    sky = { "#3a2f4d", "#6b4f5e" },
    panel = "#2b2233",
    text = "#fff3e0",
    muted = "#a78f9f",
    accent = "#ffb74d",
    accent_alt = "#8fd6a3",
  },
  timing = { mark = 0.6, ok = 2 },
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

local running = {
  {
    "....BBBBB..EE.",
    "..BBBBBBBBBBB.",
    ".BBBBBBBBBBKBB",
    "TBBBBBBBBBBBBP",
    ".BBWWWWWBWWWB.",
    "..BWWWWWWWWB..",
    "..LL......LL..",
    ".L..........L.",
  },
  {
    "....BBBBB..EE.",
    "..BBBBBBBBBBB.",
    ".BBBBBBBBBBKBB",
    "TBBBBBBBBBBBBP",
    ".BBWWWWWBWWWB.",
    "..BWWWWWWWWB..",
    "....LL..LL....",
    ".....L..L.....",
  },
}

local paint = {
  B = 0xd99a5b,
  W = 0xfff0d8,
  K = 0x241a1a,
  E = 0xe8a7a0,
  T = 0xe8a7a0,
  P = 0xf08c8c,
  L = 0xe8a7a0,
}

local wheel, stride, speed = 0, 0, 0

local function effort(state)
  if state.percent then
    return 0.1 + state.percent / 100
  end
  return 0.25 + 0.75 * state.marked / math.max(1, state.total)
end

local function ground(canvas)
  return (canvas.height * 2 * 0.88) // 1
end

function hamster.background(canvas, state)
  local width, height = canvas.width, canvas.height
  local floor = ground(canvas)
  local leaving = state.phase == "ok"
  speed = speed + ((leaving and 0 or effort(state)) - speed) * math.min(1, state.dt * 3)
  wheel = wheel + state.dt * speed * 9
  stride = stride + state.dt * speed * 16
  for x = 1, width do
    if x // 6 % 2 == 0 then
      for y = 1, floor // 2 do
        canvas:tint(x, y, 0xffffff, 0.035)
      end
    end
  end
  for y = floor // 2 + 1, height do
    for x = 1, width do
      canvas:put(x, y, " ", nil, (x + y * 7) % 19 == 0 and 0x5a3a2c or 0x7a5140)
    end
  end
  local w = state.window
  local radius = math.min(12, floor * 0.3)
  local cx, cy = math.max(radius + 3, w.x / 2), floor - radius - 2
  local lamp = math.min(width - 6, w.x + w.width + (width - w.x - w.width) / 2)
  local top = floor - math.min(26, floor * 0.6)
  local glow = speed * (0.93 + 0.07 * math.sin(state.time * 23))
  for y = 1, height do
    for x = math.max(1, (lamp - 24) // 1), math.min(width, (lamp + 24) // 1) do
      local far = math.sqrt((x - lamp) ^ 2 + (y * 2 - top - 3) ^ 2) / 25
      if far < 1 then
        canvas:tint(x, y, 0xffdc8a, 0.6 * glow * (1 - far) ^ 1.5)
      end
    end
  end
  local sheet = {}
  for x = cx // 1, lamp // 1 do
    local spark = (x - state.time * 40) % 26 < 3 and speed > 0.05
    dot(sheet, x, floor + 2, spark and 0xffe9a0 or 0x2a1d22)
  end
  for y = top // 1, floor do
    dot(sheet, lamp, y, 0x33262d)
  end
  for dx = -3, 3 do
    dot(sheet, lamp + dx, floor, 0x33262d)
  end
  for y = 0, 5 do
    for dx = -3 - y // 1, 3 + y // 1 do
      dot(sheet, lamp + dx, top + y - 2, mix(0x5c4650, 0xffd27a, math.min(1, glow)))
    end
  end
  for i = 0, 5 do
    local angle = wheel + i * math.pi / 3
    for far = 1, radius // 1 do
      dot(sheet, cx + math.cos(angle) * far, cy + math.sin(angle) * far, 0x9b8794, 0.55)
    end
  end
  for step = 0, 95 do
    local angle = step * math.pi / 48
    local rung = (step - wheel * 48 / math.pi) // 1 % 8 == 0
    dot(sheet, cx + math.cos(angle) * radius, cy + math.sin(angle) * radius, rung and 0xffd9a0 or 0xc9b3bd)
  end
  for y = 0, radius // 1 + 2 do
    dot(sheet, cx - y * 0.45, cy + y, 0x4a3842)
    dot(sheet, cx + y * 0.45, cy + y, 0x4a3842)
  end
  if not leaving then
    sprite(sheet, running[stride // 1 % 2 + 1], cx - 8, cy + radius - 9 - math.abs(math.sin(stride * 1.5)), paint)
  end
  flush(canvas, sheet)
end

function hamster.mark(canvas, state)
  local w, p = state.window, state.progress
  flash(canvas, state, 0xffb74d)
  local sheet = {}
  for i = 1, 14 do
    local side = i % 2 == 0 and 1 or -1
    local far = 1 + p * (4 + noise(state.seed, i) * 16)
    local x = side == 1 and w.x + w.width + far or w.x - 1 - far
    local y = (state.row.y - 1) * 2 - math.sin(p * 2.6) * (3 + noise(state.seed, i + 30) * 7) + p * 9
    dot(sheet, x, y, 0xf2d08a, 1 - p * p)
    dot(sheet, x, y + 1, 0x5a4636, 1 - p * p)
  end
  flush(canvas, sheet)
end

function hamster.ok(canvas, state)
  local w, p = state.window, state.progress
  local rope = 6
  local bottom = (w.y + w.height - 1) * 2
  local start = w.x + w.width + rope
  local arrive = ease(p / 0.26)
  local pull = math.max(0, (p - 0.32) / 0.68)
  local shift = (pull * pull * (canvas.width - w.x + 20)) // 1
  if shift > 0 then
    for y = w.y, w.y + w.height - 1 do
      for x = w.x, w.x + w.width - 1 do
        canvas:erase(x, y)
      end
    end
    for y = w.y, w.y + w.height - 1 do
      for x = w.x, w.x + w.width - 1 do
        canvas:copy(x, y, x + shift, y)
      end
    end
  end
  local sheet = {}
  local from = -16
  local x = from + (start - from) * arrive + shift
  local hop = p < 0.26 and math.abs(math.sin(p * 60)) * 1.5 or 0
  if p > 0.26 then
    for dx = 0, rope + 1 do
      dot(sheet, w.x + w.width + shift + dx - 1, bottom - 5 + math.sin(dx) * 0.4, 0xe8d3a8)
    end
  end
  sprite(sheet, running[(state.elapsed * 14) // 1 % 2 + 1], x, bottom - 9 - hop, paint)
  if p > 0.3 then
    for i = 1, 12 do
      local age = (state.elapsed * 3 + i / 12) % 1
      dot(sheet, x - age * 12 + noise(i, 3) * 6, bottom - age * 5 * noise(i, 4), 0xe9d9cf, 0.7 * (1 - age))
    end
  end
  flush(canvas, sheet)
end

return hamster
