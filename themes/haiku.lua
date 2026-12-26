local haiku = {
  base = "calm",
  colors = {
    sky = { "#17242c", "#4b6a70" },
    panel = "#1f2e36",
    text = "#f4efe4",
    muted = "#8ba0a2",
    accent = "#f0a9bb",
    accent_alt = "#a9cfa4",
  },
  timing = { mark = 0.8, ok = 3 },
}

local verse = { "the window closes", "rain keeps falling on the pond", "nothing was missing" }
local signs = { "花", "雨", "風", "月", "水", "春", "音", "夜" }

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

local lantern = {
  "....SS",
  "..SSSSSS",
  ".SSSSSSSS",
  "SSSSSSSSSS",
  "..SYYYYS",
  "..SYWWYS",
  "..SYYYYS",
  ".SSSSSSSS",
  "...SSSS",
  "...SSSS",
  "...SSSS",
  "..SSSSSS",
}

local paint = { S = 0x59676a, Y = 0xffc56b, W = 0xfff0c0 }

local function petals(sheet, canvas, state, count)
  local width, height = canvas.width, canvas.height * 2
  for i = 1, count do
    local fall = 5 + noise(i, 31) * 7
    local y = (noise(i, 32) * height + state.time * fall) % (height + 4) - 2
    local x = (noise(i, 33) * width + state.time * 3 + math.sin(state.time * 1.4 + i) * 4) % (width + 4) - 1
    local tone = i % 3 == 0 and 0xffd9e2 or 0xf0a9bb
    dot(sheet, x, y, tone)
    if math.sin(state.time * 3 + i * 2) > 0 then
      dot(sheet, x + 1, y, tone, 0.8)
    else
      dot(sheet, x, y + 1, tone, 0.8)
    end
  end
end

function haiku.background(canvas, state)
  local width, height, time = canvas.width, canvas.height, state.time
  local pond = (height * 0.82) // 1
  for y = pond, height do
    for x = 1, width do
      canvas:tint(x, y, 0x0e1c22, 0.45)
    end
  end
  for i = 1, width // 9 do
    local beat = time * 0.8 + noise(i, 41) * 3
    local turn, age = beat // 1, beat % 1
    local cx = 1 + noise(turn, i + 60) * width
    local cy = pond + 1 + noise(turn, i + 90) * (height - pond)
    for step = 0, 19 do
      local angle = step * 0.33
      local x, y = cx + math.cos(angle) * age * 7, cy + math.sin(angle) * age * 1.3
      if y >= pond then
        canvas:put(x, y, "·", mix(0xb8d4d6, canvas:bg(x, y), age))
      end
    end
  end
  local sheet = {}
  for stalk = 0, 2 do
    local x = 3 + stalk * 5
    for y = 0, height * 2 do
      local bend = math.sin(time * 0.6 + stalk) * (1 - y / (height * 2)) * 2.5
      local joint = (y + stalk * 4) % 11 == 0
      dot(sheet, x + bend, y, joint and 0x9cc48f or 0x4f7f5c)
      dot(sheet, x + bend + 1, y, joint and 0x86ad7c or 0x3f6a4d)
      if (y + stalk * 4) % 22 == 0 then
        for leaf = 1, 6 do
          dot(sheet, x + bend + 1 + leaf, y + leaf * 0.5, 0x5f9468)
        end
      end
    end
  end
  sprite(sheet, lantern, width - 16, pond * 2 - 13, paint)
  flush(canvas, sheet)
  local lx, ly = width - 11, pond - 3
  for dy = -5, 5 do
    for dx = -10, 10 do
      local far = math.sqrt(dx * dx + dy * dy * 4) / 10
      if far < 1 then
        canvas:tint(lx + dx, ly + dy, 0xffc56b, 0.28 * (1 - far) * (0.9 + 0.1 * math.sin(time * 7)))
      end
    end
  end
  for i = 1, width * height // 50 do
    local speed = 26 + noise(i, 51) * 14
    local y = (noise(i, 52) * height + time * speed) % height + 1
    local x = (noise(i, 53) * width - time * 3) % width + 1
    if y < pond + 1 then
      canvas:put(x, y, "╷", mix(canvas:bg(x, y), 0xbfd6da, 0.35))
    end
  end
  for i = 1, width // 14 do
    local y = (noise(i, 71) * height + time * (1.2 + noise(i, 72))) % (height + 2)
    local x = 1 + noise(i, 73) * (width - 3) + math.sin(time * 0.8 + i) * 2
    canvas:put(x, y, signs[i % #signs + 1], mix(canvas:bg(x, y), 0xf4efe4, 0.45))
  end
  sheet = {}
  petals(sheet, canvas, state, 14 + math.min(8, state.marked) * 9)
  flush(canvas, sheet)
end

function haiku.mark(canvas, state)
  local w = state.window
  flash(canvas, state, 0xf0a9bb)
  local sheet = {}
  for i = 1, 26 do
    local side = i % 2 == 0 and 1 or -1
    local reach = state.elapsed * (8 + noise(state.seed, i) * 26)
    local x = (side == 1 and w.x + w.width or w.x - 1) + side * reach
    local y = (state.row.y - 1) * 2 - math.sin(state.progress * 3) * noise(state.seed, i + 40) * 10 + state.progress * 6
    dot(sheet, x, y, 0xffc4d2, 1 - state.progress)
  end
  flush(canvas, sheet)
end

function haiku.ok(canvas, state)
  local w, now = state.window, state.elapsed
  for x = w.x, w.x + w.width - 1 do
    local t = math.max(0, now - noise(x // 2, 81) * 0.35)
    local slide = t * t * 38
    for y = w.y + w.height - 1, w.y, -1 do
      if slide >= 1 then
        canvas:erase(x, y)
      end
    end
  end
  for x = w.x, w.x + w.width - 1 do
    local t = math.max(0, now - noise(x // 2, 81) * 0.35)
    local slide = t * t * 38
    if slide >= 1 then
      for y = w.y, w.y + w.height - 1 do
        if y + slide <= canvas.height then
          canvas:copy(x, y, x, y + slide)
        end
      end
    end
  end
  if canvas.width < 34 or canvas.height < 9 then
    return now > 1.1
  end
  local top = canvas.height // 2 - 2
  for i, line in ipairs(verse) do
    local born = ease((now - 0.35 - i * 0.3) / 0.35)
    if born > 0 then
      local left = (canvas.width - #line) // 2
      for x = left - 1, left + #line + 2 do
        canvas:tint(x, top + i * 2 - 2, 0x14222a, 0.7 * born)
      end
      for column = 1, #line do
        local x, y = left + column, top + i * 2 - 2
        canvas:put(x, y, utf8.char(utf8.codepoint(line, column)), mix(canvas:bg(x, y), 0xfff6ea, born))
      end
    end
  end
end

return haiku
