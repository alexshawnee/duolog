local winter = {
  base = "calm",
  colors = {
    sky = { "#0b1530", "#41618a" },
    panel = "#15243c",
    text = "#f1f7ff",
    muted = "#89a2c4",
    accent = "#9ad2ff",
    accent_alt = "#ffd08a",
  },
  timing = { mark = 0.6, ok = 1.9 },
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

local function covered(w, x, y)
  return x >= w.x and x < w.x + w.width and y >= w.y and y < w.y + w.height
end

local cabin = {
  "...........CC",
  "....SSSSSSSCCSS",
  "..SSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSSSSS",
  "..BBBBBBBBBBBBBBB",
  "..BBYYYBBBBBBYYYB",
  "..BBYYYBBDDBBYYYB",
  "..BBBBBBBDDBBBBBB",
  "..BBBBBBBDDBBBBBB",
}

local paint = { S = 0xf4f9ff, B = 0x5b3b33, C = 0x7a5148, Y = 0xffcc6e, D = 0x3a2422 }
local heap = {}
local falls = 0

local function pine(sheet, x, ground, size)
  for y = 0, size do
    local half = (y % 5 + y * 0.32) * 0.55
    for dx = -half // 1, half // 1 do
      dot(sheet, x + dx, ground - size + y, y % 5 < 2 and 0xdcebfa or 0x21433f)
    end
  end
  dot(sheet, x, ground + 1, 0x3b2a26)
end

local function drift(x, canvas)
  return canvas.height * 2 * 0.86 + math.sin(x * 0.07) * 1.6 + math.sin(x * 0.023 + 2) * 2
end

function winter.background(canvas, state)
  local width, height, time = canvas.width, canvas.height * 2, state.time
  for i = 1, width * canvas.height // 70 do
    local x, y = 1 + noise(i, 11) * width, 1 + noise(i, 23) * canvas.height * 0.5
    canvas:put(x, y, "·", mix(canvas:bg(x, y), 0xffffff, 0.4 + 0.3 * math.sin(time * 1.4 + i)))
  end
  local sheet = {}
  for i = 1, width // 9 do
    local x = i * 9 - 4 + noise(i, 7) * 5
    pine(sheet, x // 1, (drift(x, canvas) + 1) // 1, 9 + noise(i, 8) * 11 // 1)
  end
  flush(canvas, sheet)
  sheet = {}
  for x = 1, width do
    for y = drift(x, canvas) // 1, height do
      dot(sheet, x, y, mix(0xe8f2fd, 0x9fb9d8, (y - drift(x, canvas)) / 14))
    end
  end
  local cx = width * 0.1
  sprite(sheet, cabin, cx, drift(cx + 8, canvas) - 8, paint)
  flush(canvas, sheet)
  for i = 1, 9 do
    local age = (time * 0.22 + i / 9) % 1
    local x = cx // 1 + 12 + math.sin(age * 5 + i) * 1.5 + age * 7
    canvas:put(x, (drift(cx + 8, canvas) - 8) / 2 - age * 8, age < 0.5 and "o" or "°", mix(0xdfe8f4, canvas:bg(x, 1), age))
  end

  local w = state.window
  if heap.x ~= w.x or heap.width ~= w.width or heap.y ~= w.y then
    heap = { x = w.x, y = w.y, width = w.width }
    for i = 1, w.width do
      heap[i] = 0
    end
  end
  local limit = math.min((w.y - 1) * 2, 2.5 + state.marked * 1.5, 8)
  for _ = 1, math.min(40, (math.max(0, state.dt) * w.width * 2.2) // 1 + 1) do
    falls = falls + 1
    local i = (noise(falls % 60000, 91) * w.width) // 1 + 1
    local edge = math.min(i, w.width + 1 - i) / 4
    if heap[i] and heap[i] < limit * math.min(1, edge) then
      heap[i] = heap[i] + 0.35
    end
  end
  for i = 2, w.width - 1 do
    heap[i] = heap[i] * 0.9 + (heap[i - 1] + heap[i + 1]) * 0.05
  end
  sheet = {}
  if state.phase ~= "ok" then
    for i = 1, w.width do
      for up = 1, heap[i] // 1 do
        dot(sheet, w.x + i - 1, (w.y - 1) * 2 - up, up >= heap[i] // 1 and 0xffffff or 0xdbe8f7)
      end
    end
  end
  for i = 1, width * canvas.height // 26 do
    local y = (noise(i, 31) * height + time * (6 + noise(i, 32) * 9)) % height
    local x = (noise(i, 33) * width + math.sin(time * 0.8 + i) * 3 + time * 1.5) % width + 1
    dot(sheet, x, y, 0xffffff, 0.45 + noise(i, 34) * 0.5)
  end
  flush(canvas, sheet)
end

function winter.mark(canvas, state)
  local w = state.window
  flash(canvas, state, 0x9ad2ff)
  local sheet = {}
  for i = 1, 30 do
    local x = i % 2 == 0 and w.x - 1 - noise(state.seed, i) * 5 or w.x + w.width + noise(state.seed, i) * 5
    local y = (w.y - 1) * 2 - 3 + state.elapsed * state.elapsed * 90 * (0.5 + noise(state.seed, i + 40))
    dot(sheet, x, y, 0xffffff, 1 - state.progress)
  end
  flush(canvas, sheet)
end

function winter.ok(canvas, state)
  local w, p = state.window, state.progress
  local sheet = {}
  local far = canvas.height * 2 - (w.y - 1) * 2 + 34
  local melt = 1 - ease((p - 0.78) / 0.22)
  for x = w.x - 7, w.x + w.width + 6 do
    local late = noise(x // 3, 61) * 0.14 + math.abs(x - w.x - w.width / 2) / w.width * 0.08
    local t = math.max(0, (p - late) / 0.72)
    local front = (w.y - 1) * 2 - 2 + t * t * far
    local back = front - 3 - t * 26
    local side = math.min(x - w.x + 8, w.x + w.width + 7 - x) / 8
    if covered(w, x, w.y) then
      for y = w.y, math.min(w.y + w.height - 1, front // 2) do
        canvas:erase(x, y)
      end
    end
    for y = math.max(0, back // 1), math.min(canvas.height * 2, front // 1) do
      if t > 0 and noise(x, (y - front // 1) % 997) < (0.35 + (y - back) / (front - back) * 0.9) * math.min(1, side) then
        local shade = noise(x // 2, (y - front // 1) // 2 % 997)
        dot(sheet, x, y, mix(0xffffff, 0xb9d0ea, shade * 0.8), melt)
      end
    end
  end
  for i = 1, 70 do
    local t = p - noise(i, 62) * 0.3
    if t > 0 then
      local x = w.x + noise(i, 63) * w.width + (noise(i, 64) - 0.5) * t * 60
      local y = (w.y - 1) * 2 + t * t * far - noise(i, 65) * 20
      dot(sheet, x, y, 0xffffff, 0.8 * melt)
    end
  end
  flush(canvas, sheet)
end

return winter
