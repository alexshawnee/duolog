local calm = theme("calm")

local unicorn = {
  base = "calm",
  colors = {
    sky = { "#3a3a86", "#f2a0cf" },
    panel = "#2b2560",
    text = "#fdf1ff",
    muted = "#a08fd6",
    accent = "#ff8fd0",
    accent_alt = "#ffe27a",
  },
  timing = { mark = 1.0, ok = 1.25 },
}

local paint = {
  W = 0xfffafc,
  L = 0xe6d3f2,
  P = 0xff8fb0,
  E = 0x3a1f33,
  M = 0xff6fb5,
  V = 0xa66bff,
  B = 0x5ec8ff,
  N = 0xffd84d,
  H = 0xb58ad6,
}

local pony = {
  "..................N...",
  ".................NN...",
  "............MMM.WN....",
  "..........MMVVWWWW....",
  ".........MMVVWWWWWW...",
  ".........MVVBWWWEWWW..",
  "..MM.....MVVBWWWEWWWW.",
  ".MMVV...MMVBWWWWWWPPW.",
  "MMVVB...MVVBWWWWWWWW..",
  "MVVBWWWWWWWWWWWLL.....",
  "MVB.WWWWWWWWWWWL......",
  "MVB.WWWWWWWWWWWL......",
  "MV..WWWWWWWWWWLL......",
  "V...LWWLLLLWWWL.......",
}

local stand = {
  "....WW.LW...WW.LW.....",
  "....WW.LW...WW.LW.....",
  "....HH.HH...HH.HH.....",
}

local gallop = {
  {
    "...WWL.WW..WW.LWW.....",
    "..WWL...WW.WW...WW....",
    ".HH......HHHH....HH...",
  },
  {
    "....WWLW....WLWW......",
    "....LWW......WWW......",
    "....HHH.....HHH.......",
  },
}

local bands = { 0xff6b7f, 0xffa95c, 0xffe26b, 0x7fe09a, 0x6bc3ff, 0xb48bff }

local function sprite(canvas, rows, left, top, extra)
  left, top = left // 1, top // 1
  local first = top % 2
  for line = 0, (#rows + first + 1) // 2 - 1 do
    local upper = rows[line * 2 + 1 - first]
    local lower = rows[line * 2 + 2 - first]
    local y = (top - first) // 2 + line + 1
    for column = 1, #rows[1] do
      local a = upper and utf8.char(utf8.codepoint(upper, column)) or "."
      local b = lower and utf8.char(utf8.codepoint(lower, column)) or "."
      local high = extra and extra[a] or paint[a]
      local low = extra and extra[b] or paint[b]
      if high or low then
        local behind = canvas:bg(left + column, y)
        canvas:pixels(left + column, y, high or behind, low or behind)
      end
    end
  end
end

local function assemble(legs)
  local rows = {}
  for i, row in ipairs(pony) do
    rows[i] = row
  end
  for _, row in ipairs(legs) do
    rows[#rows + 1] = row
  end
  return rows
end

local function mirror(rows)
  local flipped = {}
  for i, row in ipairs(rows) do
    local letters = {}
    for column = #row, 1, -1 do
      letters[#letters + 1] = utf8.char(utf8.codepoint(row, column))
    end
    flipped[i] = table.concat(letters)
  end
  return flipped
end

local right = { assemble(stand), assemble(gallop[2]), assemble(gallop[1]) }
local left = { mirror(right[1]), mirror(right[2]), mirror(right[3]) }

local function stars(canvas, state)
  local glyphs = { "·", "✦", "+", "·", "*", "·" }
  for i = 1, canvas.width * canvas.height // 38 do
    local x = 1 + noise(i, 11) * canvas.width
    local y = 1 + noise(i, 23) * canvas.height
    local shine = 0.45 + 0.45 * math.sin(state.time * (0.8 + noise(i, 5) * 2) + i)
    local tone = i % 5 == 0 and "#ffe7a8" or i % 7 == 0 and "#a8f5e6" or "#ffffff"
    canvas:put(x, y, glyphs[i % #glyphs + 1], mix(canvas:bg(x, y), tone, shine))
  end
end

local function planet(canvas, cx, cy, radius, light, dark, ringed)
  for y = (cy - radius) // 2, (cy + radius) // 2 + 1 do
    for x = (cx - radius * 2) // 1, (cx + radius * 2) // 1 do
      local colors = {}
      for half = 0, 1 do
        local dx, dy = x - cx, (y - 1) * 2 + half + 0.5 - cy
        local tilt = dy + dx * 0.28
        local ring = (dx / (radius * 1.75)) ^ 2 + (tilt / (radius * 0.42)) ^ 2
        local ball = dx * dx + dy * dy <= radius * radius
        if ringed and ring <= 1 and ring >= 0.62 and (tilt > 0 or not ball) then
          colors[half + 1] = 0xffe2a3
        elseif ball then
          local shade = (dx + dy) / radius * 0.4 + 0.45 + (math.sin(tilt * 1.3) > 0.3 and 0.15 or 0)
          colors[half + 1] = mix(light, dark, shade)
        end
      end
      if colors[1] or colors[2] then
        local behind = canvas:bg(x, y)
        canvas:pixels(x, y, colors[1] or behind, colors[2] or behind)
      end
    end
  end
end

local perch = { x = 0, y = 0, horn = 0 }

function unicorn.background(canvas, state)
  stars(canvas, state)
  local sway = math.sin(state.time * 0.4) * 2
  planet(canvas, canvas.width * 0.87, canvas.height * 1.5 + sway, 9, 0xffc6d9, 0xa974c9, true)
  planet(canvas, canvas.width * 0.1, canvas.height * 0.5 - sway, 5, 0xc4fff0, 0x5aa6b8, false)
  if state.phase == "ok" then
    return
  end
  local w = state.window
  local stroll = state.time * 0.45
  local range = math.max(0, w.width / 2 - 10)
  local forward = math.cos(stroll) >= 0
  local walking = math.abs(math.cos(stroll)) > 0.25 and range > 2
  local step = walking and (state.time * 5 // 1) % 2 + 1 or 1
  local hop = 0
  if state.marked > 0 then
    hop = math.abs(math.sin(state.time * 6)) * 3
    step = hop > 1 and 3 or 1
  end
  local room = math.max(0, math.min(17, (w.y - 1) * 2 - 3))
  local rise = math.min(1, state.time / 0.8)
  local blink = state.time % 3.7 < 0.16 and { E = paint.L } or nil
  perch.x = w.x + w.width / 2 - 12 + math.sin(stroll) * range
  perch.y = (w.y - 1) * 2 - room * rise - hop
  perch.horn = perch.x + (forward and 19 or 4)
  sprite(canvas, (forward and right or left)[step], perch.x, perch.y, blink)
  if state.marked > 0 then
    for i = 1, 5 do
      local age = (state.time * 1.3 + i / 5) % 1
      local x = perch.horn + math.sin(age * 5 + i * 2) * (1 + age * 4)
      local y = perch.y / 2 + 1 - age * 4
      canvas:put(x, y, i % 2 == 0 and "✦" or "·", mix(canvas:bg(x, y), "#fff0a8", 1 - age))
    end
  end
end

function unicorn.mark(canvas, state)
  calm.mark(canvas, state)
  for i = 1, 14 do
    local age = state.elapsed - i * 0.025
    if age > 0 then
      local angle = 3.14 * i / 15
      local x = state.row.x + 2 + math.cos(angle) * -14 * age * 2
      local y = state.row.y - math.sin(angle) * 9 * age * 1.6 + 6 * age * age
      canvas:put(x, y, i % 3 == 0 and "✦" or "♥", mix(canvas:bg(x, y), bands[i % #bands + 1], 1 - state.progress))
    end
  end
end

function unicorn.ok(canvas, state)
  local w = state.window
  local travel = canvas.width + 30
  local nose = state.progress / 0.85 * travel - 4
  local tail = nose - 22
  local middle = w.y + w.height / 2 - 1
  for y = w.y, w.y + w.height - 1 do
    for x = w.x, w.x + w.width - 1 do
      if x < tail + 5 + noise(x, y) * 4 then
        canvas:erase(x, y)
      end
    end
  end
  local fade = math.max(0, (state.progress - 0.7) / 0.3)
  local height = 6
  for x = 1, math.min(canvas.width, tail + 3) do
    local wave = math.sin(x * 0.28 - state.time * 14) * 1.2
    for row = 0, height do
      local y = middle - height / 2 + row
      local top = bands[(row * 2 - wave + 0.5) // 2 + 1]
      local bottom = bands[(row * 2 + 1 - wave + 0.5) // 2 + 1]
      if top or bottom then
        local behind = canvas:bg(x, y)
        canvas:pixels(x, y, top and mix(top, behind, fade) or behind, bottom and mix(bottom, behind, fade) or behind)
      end
    end
  end
  for i = 1, 24 do
    local x = tail - noise(i, 3) * 30
    local y = middle + (noise(i, 5) - 0.5) * 14
    if (state.time * 9 + i) % 3 < 1.6 then
      canvas:put(x, y, i % 2 == 0 and "✦" or "♥", mix("#ffffff", "#ffd86b", noise(i, 9)))
    end
  end
  local step = (state.time * 10 // 1) % 2 + 2
  sprite(canvas, right[step], tail, (middle - 1) * 2 - 8 - math.abs(math.sin(state.time * 15)) * 2)
end

return unicorn
