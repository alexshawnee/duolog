local ufo = {
  base = "calm",
  colors = {
    sky = { "#040716", "#1b4257" },
    panel = "#0f2233",
    text = "#eafff2",
    muted = "#7da3a6",
    accent = "#7dffa8",
    accent_alt = "#ffd66b",
  },
  timing = { mark = 0.5, ok = 1.8 },
}

local paint = {
  C = 0x5fb6cf,
  G = 0xd9f7ff,
  A = 0x8df06a,
  E = 0x10201a,
  M = 0xb9c3d6,
  L = 0xe6ecf7,
  D = 0x6d778f,
  B = 0xc9ffd8,
  W = 0xf7f3ec,
  K = 0x2a2530,
  P = 0xf2a3b3,
  H = 0xd8c39a,
}

local saucer = {
  "............CCCCCCCC",
  "..........CCGGCCCCCCCC",
  ".........CCGCCAAAACCCCC",
  ".........CCCCAEAAEACCCC",
  ".........CCCCCAAAACCCCC",
  "......MMMMMMMMMMMMMMMMMMMM",
  "...MMMLLLLLLLLLLLLLLLLLLLLMMM",
  ".MMM11MMM22MMM33MM11MMM22MMM33M",
  "MMMM11MMM22MMM33MM11MMM22MMM33MM",
  "...DDDDDDDDDDDDDDDDDDDDDDDDDD",
  ".........DDDBBBBBBBBDDD",
}

local cow = {
  ".H.H",
  ".WWWW",
  "WEWWWWWWWWWWW",
  "PPWWKKWWWKKWWK",
  "PPWWKKKWWKKWWK",
  "...WWKWWWWWWWK",
  "...WWWWWWWPPW",
}

local legs = {
  { "...WK.....WK", "...WK.....WK", "...KK.....KK" },
  { "..WK.......WK", ".WK.........WK", ".KK.........KK" },
  { "....WK...WK", ".....WK.WK", ".....KK.KK" },
}

local glow = { 0xff5d73, 0xffd66b, 0x6bd0ff }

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

local function standing(pose)
  local rows = {}
  for i, row in ipairs(cow) do
    rows[i] = row
  end
  for _, row in ipairs(legs[pose]) do
    rows[#rows + 1] = row
  end
  return rows
end

local cows = { standing(1), standing(2), standing(3) }
local ship = { x = 0, y = 0 }
local lifted = {}

local function fly(canvas, x, y, time, speed)
  local turn = (time * speed) // 1
  local lights = {}
  for i = 1, 3 do
    lights[tostring(i)] = glow[(turn + i) % 3 + 1]
  end
  sprite(canvas, saucer, x, y, lights)
end

local function beam(canvas, cx, from, to, narrow, wide, strength, time)
  for y = math.max(1, from // 1), math.min(canvas.height, to // 1) do
    local share = (y - from) / math.max(1, to - from)
    local half = narrow + (wide - narrow) * share
    local pulse = 0.75 + 0.25 * math.sin(y * 1.1 + time * 16)
    for x = math.max(1, (cx - half) // 1), math.min(canvas.width, (cx + half) // 1) do
      local edge = 1 - (math.abs(x - cx) / math.max(1, half)) ^ 4 * 0.6
      canvas:tint(x, y, 0xa6ffc4, strength * pulse * edge * (1 - share * 0.35))
    end
  end
end

local function hill(x, height, level, seed)
  return height * level + math.sin(x * 0.05 + seed) * 3 + math.sin(x * 0.11 + seed * 2) * 1.6
end

local function field(canvas)
  local height = canvas.height * 2
  for x = 1, canvas.width do
    local far, near = hill(x, height, 0.8, 1) // 1, hill(x, height, 0.88, 4) // 1
    for y = math.max(1, math.min(far, near) // 2 + 1), canvas.height do
      local colors = {}
      for half = 0, 1 do
        local at = (y - 1) * 2 + half
        colors[half + 1] = at >= near and 0x12331f or at >= far and 0x0d2622 or canvas:bg(x, y)
      end
      canvas:pixels(x, y, colors[1], colors[2])
    end
  end
end

function ufo.background(canvas, state)
  local width, height, time = canvas.width, canvas.height, state.time
  for i = 1, width * height // 45 do
    local x, y = 1 + noise(i, 11) * width, 1 + noise(i, 23) * height * 0.8
    local shine = 0.35 + 0.35 * math.sin(time * (0.7 + noise(i, 5)) + i)
    canvas:put(x, y, i % 9 == 0 and "✦" or "·", mix(canvas:bg(x, y), 0xffffff, shine))
  end
  field(canvas)
  for i = 1, width // 26 do
    local x = (i - 1) * 26 + 4 + noise(i, 71) * 9
    local y = hill(x + 6, height * 2, 0.88, 4) - 7 + noise(i, 72) * 3
    sprite(canvas, cows[1], x, y)
  end

  local w = state.window
  local phase = time * 0.7
  ship.x = w.x + w.width / 2 - 17 + math.sin(phase) * math.max(0, w.width / 2 - 13)
  ship.y = math.max(0, (w.y - 1) * 2 - 14 + math.sin(time * 2.2) * 1.4)
  for i = 1, 6 do
    local target = i <= state.marked and 1 or 0
    lifted[i] = lifted[i] or 0
    lifted[i] = lifted[i] + (target - lifted[i]) * (1 - math.exp(-3.5 * math.max(0, state.dt)))
  end
  if state.phase == "ok" then
    return
  end
  for i = 1, 6 do
    if lifted[i] > 0.03 then
      local side = i % 2 == 1 and w.x + w.width + 4 or w.x - 20
      local x = side + (i % 2 == 1 and 1 or -1) * ((i - 1) // 2) * 15
      local base = height * 2 - 9
      local y = base - (base - (w.y - 1) * 2 - (i - 1) % 3 * 5) * lifted[i] + math.sin(time * 2.4 + i) * 1.6
      beam(canvas, x + 7, y // 2 + 2, height, 7, 9, 0.22 * lifted[i], time)
      sprite(canvas, cows[(time * 4 + i) // 1 % 2 + 2], x, y)
    end
  end
  fly(canvas, ship.x, ship.y, time, state.marked > 0 and 9 or 3)
end

function ufo.mark(canvas, state)
  local row = state.row
  local fade = 1 - state.progress
  for i = 0, 21 do
    local angle = i * 6.2832 / 22
    local reach = 6 + state.elapsed * 34
    local x = ship.x + 17 + math.cos(angle) * reach * 1.8
    local y = ship.y / 2 + 3 + math.sin(angle) * reach * 0.6
    if y < state.window.y then
      canvas:put(x, y, "•", mix(canvas:bg(x, y), 0x7dffa8, fade))
    end
  end
  if state.elapsed < 0.15 then
    for x = row.x, row.x + row.width - 1 do
      canvas:tint(x, row.y, 0x7dffa8, 0.45 * (1 - state.elapsed / 0.15))
    end
  end
end

local function ease(t)
  t = math.max(0, math.min(1, t))
  return t * t * (3 - 2 * t)
end

function ufo.ok(canvas, state)
  local w, p, time = state.window, state.progress, state.time
  local cx = w.x + w.width / 2
  local settle = ease(p / 0.14)
  local x = ship.x + (cx - 17 - ship.x) * settle
  local y = ship.y
  local mouth = y / 2 + 6
  if p > 0.14 then
    canvas:erase()
    local pull = (p - 0.14) / 0.6
    for row = w.y + w.height - 1, w.y, -1 do
      local wait = (row - w.y) / w.height * 0.45
      for column = w.x, w.x + w.width - 1 do
        local t = ease((pull - wait - noise(column, row) * 0.12) / 0.43)
        if t < 1 then
          local squeeze = 1 - t * 0.9
          local swing = math.sin(time * 14 + row * 0.6) * t * (1 - t) * 6
          canvas:copy(column, row, cx + (column - cx) * squeeze + swing, row + (mouth - row) * t)
        end
      end
    end
  end
  if p < 0.8 then
    local power = math.min(1, p / 0.12) * math.min(1, (0.8 - p) / 0.08)
    beam(canvas, cx, mouth, math.min(canvas.height, w.y + w.height + 2), 5, w.width / 2 + 5, 0.5 * power, time)
  end
  for i = 1, math.min(6, state.marked) do
    local t = ease((p - 0.1 - i * 0.05) / 0.45)
    if t < 0.97 then
      local side = i % 2 == 1 and w.x + w.width + 4 or w.x - 20
      local from = side + (i % 2 == 1 and 1 or -1) * ((i - 1) // 2) * 15
      local level = (w.y - 1) * 2 + (i - 1) % 3 * 5
      sprite(canvas, cows[(time * 12 + i) // 1 % 2 + 2], from + (cx - 7 - from) * t, level + (y + 4 - level) * t)
    end
  end
  local away = math.max(0, (p - 0.8) / 0.2)
  local dash = away * away * (canvas.width * 0.6 + 40)
  local climb = away * away * 16
  if away > 0 then
    for step = 1, 26 do
      local back = step / 26
      local sx, sy = x + 16 + dash * (1 - back), (y + 7 - climb * (1 - back)) / 2 + 1
      canvas:put(sx, sy, "━", mix(0xa6ffc4, canvas:bg(sx, sy), back))
    end
  end
  fly(canvas, x + dash, y - climb + math.sin(time * 40) * (p < 0.8 and 0.7 or 0), time, 16)
end

return ufo
