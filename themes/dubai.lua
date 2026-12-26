local dubai = {
  base = "calm",
  colors = {
    sky = { "#33285f", "#ff9e5e" },
    panel = "#33203f",
    text = "#fff3df",
    muted = "#b48f9c",
    accent = "#ffc65c",
    accent_alt = "#ff7f6b",
  },
  timing = { mark = 0.55, ok = 1.7 },
}

local paint = {
  W = 0xfffdf6,
  L = 0xd8cfc4,
  K = 0x2b2530,
  B = 0x4a5a78,
  H = 0xffffff,
  A = 0x1a1418,
  S = 0xc98d62,
  T = 0x1d191f,
  R = 0xb9b4bd,
  Q = 0x77727e,
  Y = 0xffe37a,
  C = 0xe8483f,
}

local cruiser = {
  {
    "......K.K.K.K.K.K",
    ".....KKKKKKKKKKKKK",
    "....WWWWWWWWWWWWWWW",
    "....WBBAABWBBAABWBBW",
    "....WBHHHHWBHHHHWBBBW",
    ".KK.WBHHSSWBHHSSWBBBBW",
    ".KKKWBHHSSWBHHSSWBBBBWWWWW",
    ".KKKWWHHHWWWHHHWWWWWWWWWWWWW",
    "..CWWWWWWWKWWWWWKWWWWWWWWWWYY",
    "..CWWWWWWWWWWWWWWWWWWWWWWWWYY",
    "..WLLTTTTLLLLLLLLLLLTTTTLLLWK",
    "..KKTTTTTTLLLLLLLLLTTTTTTLKKK",
    "....TTRQTT.........TTRQTT",
    "....TTQRTT.........TTQRTT",
    ".....TTTT...........TTTT",
  },
  {
    "......K.K.K.K.K.K",
    ".....KKKKKKKKKKKKK",
    "....WWWWWWWWWWWWWWW",
    "....WBBAABWBBAABWBBW",
    "....WBHHHHWBHHHHWBBBW",
    ".KK.WBHHSSWBHHSSWBBBBW",
    ".KKKWBHHSSWBHHSSWBBBBWWWWW",
    ".KKKWWHHHWWWHHHWWWWWWWWWWWWW",
    "..CWWWWWWWKWWWWWKWWWWWWWWWWYY",
    "..CWWWWWWWWWWWWWWWWWWWWWWWWYY",
    "..WLLTTTTLLLLLLLLLLLTTTTLLLWK",
    "..KKTTTTTTLLLLLLLLLTTTTTTLKKK",
    "....TTQRTT.........TTQRTT",
    "....TTRQTT.........TTRQTT",
    ".....TTTT...........TTTT",
  },
}

local function sprite(canvas, rows, left, top, extra)
  left, top = left // 1, top // 1
  local first = top % 2
  for line = 0, (#rows + first + 1) // 2 - 1 do
    local upper = rows[line * 2 + 1 - first] or ""
    local lower = rows[line * 2 + 2 - first] or ""
    local y = (top - first) // 2 + line + 1
    for column = 1, math.max(#upper, #lower) do
      local a = column <= #upper and utf8.char(utf8.codepoint(upper, column)) or "."
      local b = column <= #lower and utf8.char(utf8.codepoint(lower, column)) or "."
      local high = extra and extra[a] or paint[a]
      local low = extra and extra[b] or paint[b]
      if high or low then
        local behind = canvas:bg(left + column, y)
        canvas:pixels(left + column, y, high or behind, low or behind)
      end
    end
  end
end

local function pixel(canvas, x, py, color)
  local y = py // 2 + 1
  if x < 1 or x > canvas.width or y < 1 or y > canvas.height then
    return
  end
  local behind = canvas:bg(x, y)
  if py % 2 == 0 then
    canvas:pixels(x, y, color, behind)
  else
    canvas:put(x, y, " ", nil, color)
  end
end

local function sun(canvas, cx, cy, radius)
  for y = (cy - radius) // 2, (cy + radius) // 2 + 1 do
    for x = (cx - radius) // 1, (cx + radius) // 1 do
      local colors = {}
      for half = 0, 1 do
        local dx, dy = x - cx, (y - 1) * 2 + half + 0.5 - cy
        if dx * dx + dy * dy <= radius * radius then
          colors[half + 1] = mix(0xfff0b8, 0xff8a5c, (dy / radius + 1) / 2)
        end
      end
      if colors[1] or colors[2] then
        local behind = canvas:bg(x, y)
        canvas:pixels(x, y, colors[1] or behind, colors[2] or behind)
      end
    end
  end
end

local function tower(canvas, cx, ground, height, half, color, time)
  for x = (cx - half) // 1, (cx + half) // 1 do
    local off = math.abs(x - cx // 1)
    local share = off == 0 and 1 or 0.86 * (1 - (off - 1) / half) ^ 0.7
    local top = ground - height * share
    for py = ground - 1, top // 1, -1 do
      if py % 2 == 1 or py - 1 < top // 1 then
        pixel(canvas, x, py, color)
      end
    end
    if off > 0 then
      for y = top // 2 + 2, ground // 2 do
        if noise(x, y) < 0.3 and noise(x + (time * 0.5 + noise(y, x)) // 1, y) < 0.85 then
          canvas:put(x, y, "▪", 0xffd98a)
        end
      end
    end
  end
  if time % 1.6 < 0.8 then
    pixel(canvas, cx // 1, (ground - height) // 1 - 1, 0xff4b4b)
  end
end

local function sail(canvas, cx, ground, height, color)
  for step = 0, height // 1 do
    local share = step / height
    local width = 9 * math.sqrt(math.max(0, 1 - share * share))
    local py = ground - 1 - step
    if py % 2 == 1 or step == height // 1 then
      for x = cx // 1, (cx + width) // 1 do
        pixel(canvas, x, py, (step // 4) % 2 == 0 and color or mix(color, 0xffd98a, 0.18))
      end
      pixel(canvas, cx // 1 - 1, py, mix(color, 0xffffff, 0.35))
    end
  end
end

local function dune(canvas, x, time, level)
  return level + math.sin(x * 0.055 + 1) * 2.6 + math.sin(x * 0.13 + time * 0.05) * 1.2
end

function dubai.background(canvas, state)
  local width, height = canvas.width, canvas.height * 2
  local ground = height - math.max(4, height * 0.16) // 1
  for i = 1, width * canvas.height // 90 do
    local x, y = 1 + noise(i, 11) * width, 1 + noise(i, 23) * canvas.height * 0.4
    canvas:put(x, y, "·", mix(canvas:bg(x, y), 0xffffff, 0.3 + 0.3 * math.sin(state.time + i)))
  end
  sun(canvas, width * 0.8, height * 0.62, math.min(12, height * 0.2))
  local far, near = 0x8d4f74, 0x5a2f5c
  for x = 1, width do
    local block = x // 6
    if x % 6 ~= 0 then
      local top = ground - (3 + noise(block, 77) * height * 0.26) // 1
      for y = top // 2 + 1, ground // 2 + 1 do
        canvas:put(x, y, " ", nil, far)
      end
    end
  end
  for x = 1, width do
    local block = x // 9
    if x % 9 > 1 and noise(block, 31) < 0.6 then
      local top = ground - (4 + noise(block, 32) * height * 0.2) // 1
      for y = top // 2 + 1, ground // 2 + 1 do
        canvas:put(x, y, " ", nil, near)
        if x % 2 == 0 and noise(x, y + 3) < 0.35 then
          canvas:put(x, y, "▪", 0xffcf7d)
        end
      end
    end
  end
  tower(canvas, width * 0.13, ground + 2, height * 0.8, 6, 0x46264f, state.time)
  sail(canvas, width * 0.9, ground + 2, height * 0.42, 0x46264f)
  for x = 1, width do
    local top = dune(canvas, x, state.time, ground)
    local front = dune(canvas, x * 1.7 + 40, state.time, ground + height * 0.08)
    for y = math.max(1, top // 2 + 1), canvas.height do
      local color = y * 2 > front and 0xe0a35c or 0xc07f55
      canvas:put(x, y, " ", nil, mix(color, 0x8a4f4a, math.max(0, (y * 2 - top) / height)))
    end
  end
  for i = 1, width // 4 do
    local speed = 9 + noise(i, 61) * 16 + state.marked * 5
    local x = (noise(i, 62) * width + state.time * speed) % width + 1
    local y = canvas.height - noise(i, 63) * canvas.height * 0.28
    canvas:put(x, y, i % 3 == 0 and "~" or "·", mix(canvas:bg(x, y), 0xffe2a8, 0.55))
  end
end

function dubai.mark(canvas, state)
  local w, row = state.window, state.row
  local fade = 1 - state.progress
  for i = 1, 44 do
    local age = state.elapsed - noise(state.seed, i) * 0.12
    if age > 0 then
      local reach = age * (12 + noise(state.seed, i + 60) * 44)
      local x = i % 2 == 0 and w.x + w.width + reach or w.x - 1 - reach
      local y = row.y - math.sin(math.min(3.1, age * 6)) * noise(state.seed, i + 120) * 4
      canvas:put(x, y, i % 3 == 0 and "~" or "•", mix(canvas:bg(x, y), 0xffe0a0, fade))
    end
  end
  if state.elapsed < 0.15 then
    for x = row.x, row.x + row.width - 1 do
      canvas:tint(x, row.y, 0xffd28a, 0.45 * (1 - state.elapsed / 0.15))
    end
  end
end

function dubai.ok(canvas, state)
  local w, p = state.window, state.progress
  local middle = (w.y - 1) * 2 + w.height
  local lead = p / 0.72 * (canvas.width + 70) - 34
  local storm = lead - 2
  local fade = math.max(0, (p - 0.68) / 0.32)
  for y = w.y, w.y + w.height - 1 do
    for x = w.x, w.x + w.width - 1 do
      if x < storm - 4 + noise(x, y) * 8 then
        canvas:erase(x, y)
      end
    end
  end
  local reach = w.height + 12
  for y = math.max(1, (middle - reach) // 2), math.min(canvas.height, (middle + reach) // 2) do
    local off = math.abs(y * 2 - 1 - middle) / reach
    for x = 1, math.min(canvas.width, (storm + 4) // 1) do
      local behind = storm - x
      local puff = 0.5 + 0.28 * math.sin(x * 0.21 - state.time * 9 + y * 0.8) + 0.3 * math.sin(x * 0.08 + y * 0.55 + state.time * 5)
      local open = math.min(1, (behind + 6) / 26)
      local thick = (puff + 0.65) * (1 - fade) * (off < open and 1 - (off / open) ^ 3 or 0)
      if thick > 0.12 then
        local grain = noise(x + (state.time * 30) // 1, y)
        local tone = mix(0xf4c47c, 0xb97a48, grain * 0.5 + off * 0.4)
        canvas:put(x, y, grain > 0.86 and "·" or " ", 0xfff0cc, mix(canvas:bg(x, y), tone, math.min(1, thick)))
      end
    end
  end
  local wheel = (state.time * 14 // 1) % 2 + 1
  local bounce = math.abs(math.sin(state.time * 13)) * 1.6
  sprite(canvas, cruiser[wheel], lead - 30, middle - 16 - bounce, { W = 0xe9c98f, L = 0xb9945f })
  sprite(canvas, cruiser[wheel], lead, middle - 5 - math.abs(math.cos(state.time * 12)) * 1.6)
end

return dubai
