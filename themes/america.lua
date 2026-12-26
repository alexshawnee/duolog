local calm = theme("calm")

local america = {
  base = "calm",
  colors = {
    sky = { "#070b26", "#3a2a5c" },
    panel = "#101c44",
    text = "#ffffff",
    muted = "#8fa0d0",
    accent = "#ff4d5e",
    accent_alt = "#7fb2ff",
  },
  timing = { mark = 0.5, ok = 1.5 },
}

local paint = {
  G = 0x7cc4ae,
  D = 0x4f927f,
  S = 0x8a7f86,
  T = 0x655c66,
  F = 0xffd45e,
  B = 0x5a3a26,
  N = 0x3c2619,
  W = 0xffffff,
  E = 0x1b1410,
  Y = 0xffbe2e,
}

local statue = {
  "..........F",
  ".........FFF",
  "..........S",
  "..G.G.G...G",
  "...GGG....G",
  "...GGG...GG",
  "...GGG...G",
  "....G...GG",
  "..GGGGGGGG",
  ".GGGGGGGG",
  ".GGGDGGG",
  ".SSGDGGG",
  "SSSGDGGG",
  "SSSGGDGG",
  "..GGGDGG",
  "..GGDGGG",
  "..GGDGGGG",
  "..GDGGDGG",
  ".GGDGGDGG",
  ".GGGGGGGGG",
  ".SSSSSSSSS",
  "SSSSSSSSSSS",
  "SSTTSSSTTSS",
  "SSTTSSSTTSS",
  "SSSSSSSSSSS",
}

local eagle = {
  {
    rise = 5,
    rows = {
      "......NN",
      "......NBNB",
      ".......NBBNB",
      "........NBBBBB",
      ".........BBBBBBB",
      "..........BBBBBBB.WWWW",
      "WWW.......BBBBBBBWWWEWYY",
      "WWWWWBBBBBBBBBBBBWWWWWYYY",
      ".WWWWBBBBBBBBBBBBWWWW...Y",
      "WWW....NBBBBBBBBB",
      "..........YY.YY",
    },
  },
  {
    rise = 0,
    rows = {
      "..................WWWW",
      "WWW..............WWWEWYY",
      "WWWWWBBBBBBBBBBBBWWWWWYYY",
      ".WWWWBBBBBBBBBBBBWWWW...Y",
      "WWW....BBBBBBBBBB",
      "........BBBBBBBB",
      ".......NBBBBBB",
      "......NBNBBB",
      "......NBNB",
      ".....NN",
    },
  },
}

local tones = { 0xff4d5e, 0xffffff, 0x6fa8ff, 0xffd45e }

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

local function burst(canvas, cx, cy, age, size, tone, seed, life)
  local spread = size * (1 - math.exp(-age * 3.2))
  local fade = math.max(0, 1 - age / (life or 1.5))
  for i = 1, 34 do
    local angle = i * 6.2832 / 34 + seed
    local reach = spread * (i % 2 == 0 and 1 or 0.6)
    for tail = 0, 2 do
      local r = reach * (1 - tail * 0.13)
      local x = cx + math.cos(angle) * r * 1.9
      local y = cy + math.sin(angle) * r + age * age * 1.6
      local glyph = tail == 0 and (i % 2 == 0 and "✦" or "•") or "·"
      canvas:put(x, y, glyph, mix(canvas:bg(x, y), tone, fade * (1 - tail * 0.25)))
    end
  end
end

local function city(canvas, time)
  local base = canvas.height
  for x = 1, canvas.width do
    local block = x // 7
    local gap = x % 7 == 0
    local top = base - (gap and 1 or 2 + noise(block, 41) * canvas.height * 0.2) // 1
    for y = math.max(1, top), base do
      canvas:put(x, y, " ", nil, 0x0c1030)
      if not gap and y > top and x % 2 == 0 and noise(x, y + 7) < 0.4 then
        local on = noise(x + (time * 0.3 + noise(x, y)) // 1, y) < 0.85
        canvas:put(x, y, "▪", on and 0xffd98a or 0x2a2f55)
      end
    end
  end
end

function america.background(canvas, state)
  for i = 1, canvas.width * canvas.height // 60 do
    local x, y = 1 + noise(i, 11) * canvas.width, 1 + noise(i, 23) * canvas.height * 0.7
    canvas:put(x, y, i % 6 == 0 and "★" or "·", mix(canvas:bg(x, y), 0xffffff, 0.35 + 0.3 * math.sin(state.time * 1.5 + i)))
  end
  for i = 1, math.min(8, 3 + state.marked * 2) do
    local clock = state.time / 2.6 + i * 0.37
    local turn, age = clock // 1, clock % 1 * 2.6
    local cx = canvas.width * (0.06 + noise(turn, i) * 0.88)
    local cy = canvas.height * (0.12 + noise(turn, i + 50) * 0.38)
    local tone = tones[(noise(turn, i + 90) * #tones) // 1 + 1] or 0xffffff
    if age < 0.7 then
      local y = canvas.height - (canvas.height - cy) * (age / 0.7)
      canvas:put(cx, y, "╵", 0xffe7b0)
    elseif age < 2.2 then
      burst(canvas, cx, cy, age - 0.7, 5 + noise(turn, i + 20) * 4, tone, turn)
    end
  end
  city(canvas, state.time)
  sprite(canvas, statue, canvas.width * 0.08, canvas.height * 2 - 25)
  local x, y = canvas.width * 0.08 // 1 + 11, canvas.height - 12
  canvas:put(x, y, "✦", mix(0xffd45e, 0xffffff, 0.5 + 0.5 * math.sin(state.time * 9)))
end

function america.mark(canvas, state)
  local w, tone = state.window, tones[state.marked % #tones + 1]
  local age, life = state.elapsed, america.timing.mark
  burst(canvas, w.x - 11, state.row.y, age, 5, tone, state.seed % 7, life)
  burst(canvas, w.x + w.width + 10, state.row.y, age, 5, tone, state.seed % 5, life)
  if age < 0.15 then
    for x = state.row.x, state.row.x + state.row.width - 1 do
      canvas:tint(x, state.row.y, tone, 0.45 * (1 - age / 0.15))
    end
  end
end

function america.ok(canvas, state)
  local w = state.window
  local middle = (w.y - 1) * 2 + w.height
  local tail = state.progress / 0.8 * (canvas.width + 28) - 26
  local fade = math.max(0, (state.progress - 0.78) / 0.22)
  for y = w.y, w.y + w.height - 1 do
    for x = w.x, math.min(w.x + w.width - 1, (tail + 6) // 1) do
      if x < tail + 3 + noise(x, y) * 3 then
        canvas:erase(x, y)
      end
    end
  end
  for x = 1, math.min(canvas.width, (tail + 1) // 1) do
    local wave = math.sin(x * 0.16 - state.time * 11) * 1.8
    local from = middle - 13 + wave
    for y = from // 2, (from + 26) // 2 + 1 do
      local colors = {}
      for half = 0, 1 do
        local row = ((y - 1) * 2 + half - from) // 1
        if row >= 0 and row < 26 then
          if tail - x < 24 and row < 14 then
            colors[half + 1] = 0x24438f
          else
            colors[half + 1] = row // 2 % 2 == 0 and 0xe03a4b or 0xffffff
          end
        end
      end
      if colors[1] or colors[2] then
        local behind = canvas:bg(x, y)
        canvas:pixels(x, y, colors[1] and mix(colors[1], behind, fade) or behind, colors[2] and mix(colors[2], behind, fade) or behind)
        local step = (tail - x) // 1
        if colors[1] == 0x24438f and colors[2] == colors[1] and step % 4 == 2 and y % 2 == 0 then
          canvas:put(x, y, "★", mix(0xffffff, behind, fade), mix(0x24438f, behind, fade))
        end
      end
    end
  end
  local frame = eagle[(state.time * 7 // 1) % 2 + 1]
  sprite(canvas, frame.rows, tail, middle - 6 - frame.rise + math.sin(state.time * 8) * 1.5)
end

return america
