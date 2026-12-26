local calm = theme("calm")

local cipher = {
  base = "calm",
  colors = {
    sky = { "#0a0603", "#1c0f05" },
    panel = "#1d1208",
    text = "#ffe3b0",
    muted = "#9a6f3a",
    accent = "#ffab2e",
    accent_alt = "#ff5a3c",
  },
  timing = { mark = 0.6, ok = 1.3 },
}

local paint = {
  R = 0xf2542d,
  D = 0xb8371c,
  W = 0xfff1dc,
  K = 0x3b1a12,
  E = 0x140a08,
}

local walk = {
  "................R..R",
  "................RRRR",
  "...............RRRRRR",
  "RR.............RRERRRK",
  "RRRR...........RRRWWW",
  "WRRRRR.RRRRRRRRRRWW",
  ".WRRRRRRRRRRRRRRWW",
  "...DDRRRRRRRRRRRWW",
  "......DDRRRRRDRRR",
}

local steps = {
  { "......RR.DD..RR.DD", "......K...K..K...K" },
  { "......RRDD....RRDD", ".......KK......KK" },
}

local sitting = {
  "....R..R",
  "....RRRR",
  "...RRRRRR",
  "..KRRERRR",
  "...WWWRRR",
  "....WWRRRR",
  "....WWRRRRR",
  "....WWRRRRR.RR",
  "....WRRRRRRRRRR",
  "....RR.RRRRRDRW",
  "....KK.KKDDDWW",
}

local letters = { "0", "1", "7", "a", "f", "x", "{", "}", "<", ">", "=", "+", "*", "#", "$", ";", "/", "?" }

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

local function letter(x, y, time)
  local turn = (time * (1 + noise(x, y) * 4)) // 1
  return letters[(noise(x * 7 + turn, y * 3) * #letters) // 1 + 1] or "0"
end

local fox = { x = -100, y = 0 }

function cipher.background(canvas, state)
  local height = canvas.height
  local w = state.window
  local span = canvas.width + 60
  fox.x = (state.time * 11) % span - 26
  if state.marked > 0 or state.phase == "ok" then
    fox.x = w.x + w.width - 18
  end
  for x = 1, canvas.width do
    if noise(x, 1) < 0.62 then
      local size = 5 + noise(x, 2) * 14
      local speed = 5 + noise(x, 3) * 13
      local head = (state.time * speed + noise(x, 4) * height * 3) % (height + size + 8)
      local near = x > fox.x and x < fox.x + 22
      for y = math.max(1, (head - size) // 1), math.min(height, head // 1) do
        local age = (head - y) / size
        local tone = age < 0.08 and 0xfff0c8 or near and 0xff4a2a or 0xffa02a
        canvas:put(x, y, letter(x, y, state.time), mix(tone, canvas:bg(x, y), math.min(1, age * 0.9 + 0.08)))
      end
    end
  end
  if state.marked > 0 or state.phase == "ok" then
    local blink = state.time % 3.1 < 0.15 and { E = paint.D } or nil
    sprite(canvas, sitting, fox.x, (w.y - 1) * 2 - math.min(11, (w.y - 1) * 2), blink)
  else
    local rows = {}
    for i, row in ipairs(walk) do
      rows[i] = row
    end
    for _, row in ipairs(steps[(state.time * 6 // 1) % 2 + 1]) do
      rows[#rows + 1] = row
    end
    sprite(canvas, rows, fox.x, height * 2 - 11)
  end
end

function cipher.mark(canvas, state)
  calm.mark(canvas, state)
  local w, row = state.window, state.row
  for i = 1, 14 do
    local wave = state.progress * 1.5 - i / 14
    if wave > 0 and wave < 0.5 then
      for _, x in ipairs({ w.x - i, w.x + w.width - 1 + i }) do
        canvas:put(x, row.y, letter(x, row.y, state.time * 5), mix(0xfff0c8, canvas:bg(x, row.y), wave * 2))
      end
    end
  end
end

function cipher.ok(canvas, state)
  local w = state.window
  local drop = canvas.height - w.y + 12
  for x = w.x, w.x + w.width - 1 do
    local late = noise(x, 91) * 0.4
    local fall = math.max(0, (state.progress - late) / 0.6)
    local head = w.y + fall * fall * drop
    if fall > 0 then
      for y = w.y, math.min(w.y + w.height - 1, head // 1) do
        canvas:erase(x, y)
      end
      for y = math.max(w.y, (head - 9) // 1), math.min(canvas.height, head // 1) do
        local age = (head - y) / 9
        local tone = age < 0.15 and 0xffffff or noise(x, 92) < 0.2 and 0xff4a2a or 0xffb347
        canvas:put(x, y, letter(x, y, state.time * 3), mix(tone, canvas:bg(x, y), math.min(1, age)))
      end
    elseif late - state.progress < 0.12 then
      for y = w.y, w.y + w.height - 1 do
        if noise(x + (state.time * 20) // 1, y) < 0.5 then
          canvas:put(x, y, letter(x, y, state.time * 4), 0xffb347)
        end
      end
    end
  end
end

return cipher
