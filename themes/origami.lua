local origami = {
  base = "calm",
  colors = {
    sky = { "#27435a", "#7fa6a8" },
    panel = "#f5ecdb",
    text = "#33302f",
    muted = "#8d8478",
    accent = "#c8553d",
    accent_alt = "#2f7f86",
  },
  timing = { mark = 0.7, ok = 2.4 },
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

local papers = { 0xe9795d, 0xf2c14e, 0x8fc1a9, 0xf5ecdb, 0xd98ba3, 0x86a9d6 }
local folds = {}

local function triangle(sheet, ax, ay, bx, by, cx, cy, tone, amount)
  local area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
  if math.abs(area) < 0.01 then
    return
  end
  for y = math.min(ay, by, cy) // 1, math.max(ay, by, cy) // 1 do
    for x = math.min(ax, bx, cx) // 1, math.max(ax, bx, cx) // 1 do
      local u = ((bx - x) * (cy - y) - (by - y) * (cx - x)) / area
      local v = ((cx - x) * (ay - y) - (cy - y) * (ax - x)) / area
      if u >= -0.02 and v >= -0.02 and u + v <= 1.02 then
        dot(sheet, x, y, tone, amount)
      end
    end
  end
end

local small = {
  "...L......",
  "D..LL...T.",
  ".D.LLL.T.L",
  "..DLLLT...",
  "...TTT....",
  "....T.....",
}

local poses = {
  {
    "........L...............",
    "........LL..............",
    "D.......LLL.......TT....",
    "DD......LLLLD....TTTL...",
    ".DD.....LLLLDD..TT..LL..",
    "..DDD...LLLLLDDTT.......",
    "...DDDD.LLLLLDTTT.......",
    ".....DDTTLLLLTTT........",
    ".......TTTTTTTT.........",
    ".........TTTTT..........",
    "...........T............",
  },
  {
    "........................",
    "........................",
    "D.................TT....",
    "DD...............TTTL...",
    ".DD.............TT..LL..",
    "..DDD..........TT.......",
    "...DDDDTTTTTTTTTT.......",
    ".LLLLLLLLLLLLTTT........",
    "...LLLLLLLLLTTT.........",
    ".........TTTTT..........",
    "...........T............",
  },
  {
    "........................",
    "........................",
    "D.................TT....",
    "DD...............TTTL...",
    ".DD.............TT..LL..",
    "..DDD..........TT.......",
    "...DDDDTTTTTTTTTT.......",
    ".....DDTLLLLLTTT........",
    ".......TLLLLLTT.........",
    "........LLLLTT..........",
    "........LLL.............",
    "........LL..............",
    "........L...............",
  },
}

local function shades(tone)
  return { T = tone, D = mix(tone, 0x1d2a36, 0.35), L = mix(tone, 0xffffff, 0.4) }
end

function origami.background(canvas, state)
  local width, height, time = canvas.width, canvas.height, state.time
  if folds.width ~= width or folds.height ~= height then
    folds = { width = width, height = height }
    for y = 1, height do
      for x = 1, width do
        local u, v = (x + y * 2) // 22, (x - y * 2) // 22
        local shade = noise((u + 50) * 7, v + 90)
        folds[#folds + 1] = { x, y, shade < 0.5 and 0x10222f or 0xf5ecdb, math.abs(shade - 0.5) * 0.24 }
      end
    end
  end
  for _, fold in ipairs(folds) do
    canvas:tint(fold[1], fold[2], fold[3], fold[4])
  end
  local sheet = {}
  local count = 4 + math.min(8, state.marked)
  for i = 1, count do
    local slot = (i * 5) % 12
    local x = (slot + 0.5) / 12 * width
    local drop = height * 2 * (0.12 + noise(i, 4) * 0.62)
    local sway = math.sin(time * 0.9 + i * 1.7) * 2
    for y = 0, drop // 1 - 2 do
      dot(sheet, x + sway * y / drop, y, 0xf5ecdb, 0.35)
    end
    sprite(sheet, small, x + sway - 5, drop - 3, shades(papers[i % #papers + 1]))
  end
  flush(canvas, sheet)
end

function origami.mark(canvas, state)
  local w, p = state.window, state.progress
  flash(canvas, state, 0x2f7f86)
  local sheet = {}
  for i = 1, 8 do
    local side = i % 2 == 0 and 1 or -1
    local far = 2 + ease(p) * (6 + noise(state.seed, i) * 16)
    local x = side == 1 and w.x + w.width + far or w.x - 1 - far
    local y = (state.row.y - 1) * 2 + (noise(state.seed, i + 20) - 0.5) * 12 + p * p * 8
    local turn = p * 7 + i
    triangle(sheet, x + math.cos(turn) * 2.6, y + math.sin(turn) * 2.6, x + math.cos(turn + 2) * 2.6,
      y + math.sin(turn + 2) * 2.6, x + math.cos(turn + 4.2) * 2.6, y + math.sin(turn + 4.2) * 2.6,
      papers[(state.seed + i) % #papers + 1], 1 - p * p)
  end
  flush(canvas, sheet)
end

function origami.ok(canvas, state)
  local w, p = state.window, state.progress
  local first = ease(p / 0.2) * math.pi
  local second = ease((p - 0.2) / 0.2) * math.pi
  local paper, back = 0xf5ecdb, 0xe9795d
  local half, tall = w.width // 2, w.height
  local sheet = {}
  if p < 0.4 then
    for x = w.x + half, w.x + w.width - 1 do
      for y = w.y, w.y + tall - 1 do
        canvas:erase(x, y)
      end
    end
    local reach = math.cos(first)
    if second == 0 then
      for i = 0, w.width - half - 1 do
        local x = w.x + half + i * reach
        for y = w.y, w.y + tall - 1 do
          if reach > 0 then
            canvas:copy(w.x + half + i, y, x, y)
            canvas:tint(x, y, 0x2a2420, 0.35 * (1 - reach))
          else
            canvas:put(x, y, " ", nil, mix(back, 0x2a2420, 0.35 * (1 + reach)))
          end
        end
      end
    else
      for y = w.y, w.y + tall - 1 do
        for x = w.x, w.x + half do
          canvas:erase(x, y)
        end
      end
      local middle = (w.y - 1) * 2 + tall
      local lift = math.cos(second)
      for x = w.x, w.x + half do
        for i = 0, tall - 1 do
          dot(sheet, x, middle + i, back)
        end
      end
      for x = w.x, w.x + half do
        for i = 0, tall - 1 do
          local tone = lift > 0 and back or paper
          dot(sheet, x, middle - i * lift, mix(tone, 0x2a2420, 0.35 * (1 - math.abs(lift))))
        end
      end
    end
  else
    for y = w.y, w.y + tall - 1 do
      for x = w.x, w.x + w.width - 1 do
        canvas:erase(x, y)
      end
    end
    local x, y = w.x + half / 2, (w.y - 1) * 2 + tall * 1.5
    local shape = ease((p - 0.4) / 0.14)
    if shape < 1 then
      local wide, high = half / 2, tall / 2
      triangle(sheet, x - wide, y + high, x + wide, y + high, x - wide * (1 - shape), y - high - shape * 5, paper)
      triangle(sheet, x + wide, y + high, x - wide * (1 - shape), y - high - shape * 5, x + wide, y - high * (1 - 2 * shape), back)
    else
      local fly = math.max(0, (p - 0.58) / 0.42)
      local flap = math.sin((p - 0.54) * 42)
      x = x + fly * fly * (canvas.width - x + 26)
      y = y - fly * fly * canvas.height * 1.3 - math.sin(fly * 9) * 2
      local pose = flap > 0.35 and 1 or flap > -0.35 and 2 or 3
      sprite(sheet, poses[pose], x - 12, y - 7, shades(back))
    end
  end
  flush(canvas, sheet)
end

return origami
