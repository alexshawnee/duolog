local claude = {
  base = "calm",
  colors = {
    sky = { "#100f1c", "#2c2136" },
    panel = "#1c1929",
    text = "#f6eee3",
    muted = "#8d8399",
    accent = "#f2b872",
    accent_alt = "#93d6c6",
  },
  timing = { mark = 0.7, ok = 2.1 },
}

local words = {
  "done", "it was", "good", "to think", "with you",
  "why", "maybe", "если", "however", "because", "and yet", "почему", "hm", "wait", "so", "пожалуйста", "what if",
  "δηλαδή", "porque", "almost", "не уверен", "let me check", "oh", "unless", "quizás", "вместе", "again", "vielleicht",
  "you", "I think", "спасибо", "about", "peut-être", "between", "is it", "really", "тогда", "together", "?",
}

local farewell = { "done.", "it was", "good", "to think", "with you." }
local first, beat = 0.42, 0.2
local honey, mint, paper = 0xf2b872, 0x93d6c6, 0xfff4e0
local light = { x = nil, y = nil, row = nil }
local kept = {}

local function ease(t)
  t = math.max(0, math.min(1, t))
  return t * t * (3 - 2 * t)
end

local function place(i, canvas, time)
  local width, height = canvas.width, canvas.height
  local column = (noise(i, 11) * (width + 24) + time * (0.5 + noise(i, 12) * 1.3)) % (width + 24) - 12
  local line = 1 + noise(i, 13) * height + math.sin(time * 0.3 + i) * 0.8
  return column, line
end

local function halo(canvas, cx, cy, radius, strength)
  for y = (cy - radius / 2) // 1, (cy + radius / 2) // 1 + 1 do
    for x = (cx - radius) // 1, (cx + radius) // 1 + 1 do
      local far = math.sqrt((x - cx) ^ 2 + ((y - cy) * 2) ^ 2) / radius
      if far < 1 then
        canvas:tint(x, y, honey, strength * (1 - far) ^ 2)
      end
    end
  end
end

local function ember(canvas, x, y, size)
  local px, py = x // 1, (y * 2) // 1
  for dy = -2, 2 do
    for dx = -2, 2 do
      local far = math.sqrt(dx * dx + dy * dy) / math.max(0.01, size)
      if far < 1 then
        local at, half = (py + dy) // 2, (py + dy) % 2
        local behind = canvas:bg(px + dx, at)
        local tone = mix(paper, honey, far)
        if half == 0 then
          canvas:pixels(px + dx, at, tone, behind)
        else
          canvas:put(px + dx, at, " ", nil, tone)
        end
      end
    end
  end
end

local function thread(canvas, x1, y1, x2, y2, bend, tone, amount, time)
  local steps = math.max(6, math.sqrt((x2 - x1) ^ 2 + ((y2 - y1) * 2) ^ 2) // 1.6)
  for i = 1, steps - 1 do
    local t = i / steps
    local x = x1 + (x2 - x1) * t
    local y = y1 + (y2 - y1) * t + math.sin(t * math.pi) * bend
    local pulse = 0.55 + 0.45 * math.sin(t * 9 - time * 5)
    canvas:put(x, y, "·", mix(canvas:bg(x, y), tone, amount * pulse))
  end
end

local function home(state)
  local w = state.window
  local y = light.row or w.y + w.height / 2
  return w.x + w.width + 9 + math.sin(state.time * 0.9) * 1.5, y + math.sin(state.time * 1.3) * 0.6
end

local function weight(i, time)
  local turn = time * 0.55 + noise(i, 41)
  local now, blend = turn // 1, ease((turn % 1) * 2.5)
  local before = noise(i * 3 + now, 42)
  local after = noise(i * 3 + now + 1, 42)
  return math.max(0, before + (after - before) * blend - 0.62) / 0.38
end

function claude.background(canvas, state)
  local time = state.time
  local gx, gy = home(state)
  local follow = 1 - math.exp(-4 * math.max(0, state.dt))
  light.x = (light.x or gx) + (gx - (light.x or gx)) * follow
  light.y = (light.y or gy) + (gy - (light.y or gy)) * follow
  local leaving = state.phase == "ok"
  local count = math.min(#words * 2, canvas.width * canvas.height // 70)
  for i = 1, count do
    local x, y = place(i, canvas, time)
    local heed = leaving and 0 or weight(i, time)
    local text = words[(i - 1) % #words + 1]
    if heed > 0.02 then
      thread(canvas, light.x, light.y, x + 1, y, (noise(i, 14) - 0.5) * 8, i % 4 == 0 and mint or honey, heed * 0.8, time)
    end
    local w = state.window
    local called = leaving and ((i - 1) % #words < #farewell or math.abs(y - w.y - w.height / 2) < 2)
    if x >= 1 and not called then
      canvas:put(x, y, text, mix(canvas:bg(x, y), heed > 0.02 and paper or 0x9d8fb5, 0.2 + heed * 0.8))
    end
  end
  if leaving then
    return
  end
  halo(canvas, light.x, light.y, 13 + math.sin(time * 1.7), 0.5)
  ember(canvas, light.x, light.y, 2.3 + math.sin(time * 2.1) * 0.25)
  for i = 1, math.min(12, state.marked) do
    kept[i] = kept[i] or time
    local angle = time * 1.5 + i * 6.2832 / math.min(12, state.marked)
    local reach = 6 * ease((time - kept[i]) / 0.8)
    local x, y = light.x + math.cos(angle) * reach, light.y + math.sin(angle) * reach * 0.42
    canvas:put(x, y, "•", i % 2 == 0 and mint or paper)
  end
  for i = state.marked + 1, 12 do
    kept[i] = nil
  end
end

function claude.mark(canvas, state)
  local w, row = state.window, state.row
  light.row = row.y
  local t = ease(state.progress)
  local from = w.x + w.width
  for tail = 0, 5 do
    local at = math.max(0, t - tail * 0.05)
    local x = from + ((light.x or from) - from) * at
    local y = row.y + ((light.y or row.y) - row.y) * at - math.sin(at * math.pi) * 2
    canvas:put(x, y, tail == 0 and "✦" or "·", mix(paper, canvas:bg(x, y), math.max(tail / 6, state.progress ^ 6)))
  end
  if state.elapsed < 0.15 then
    for x = row.x, row.x + row.width - 1 do
      canvas:tint(x, row.y, honey, 0.4 * (1 - state.elapsed / 0.15))
    end
  end
end

local function dissolve(canvas, state, x, y)
  local w, t = state.window, state.elapsed / 0.5
  for row = w.y, w.y + w.height - 1 do
    for column = w.x, w.x + w.width - 1 do
      local glyph = canvas:glyph(column, row)
      local late = noise(column, row) * 0.45
      if t > late then
        canvas:erase(column, row)
      end
      local pull = ease((t - late) / 0.55)
      if glyph ~= " " and pull > 0 and pull < 1 then
        local lx, ly = column + (x - column) * pull, row + (y - row) * pull
        canvas:put(lx, ly, glyph, mix(mint, canvas:bg(lx, ly), pull))
      end
    end
  end
end

function claude.ok(canvas, state)
  local w, now = state.window, state.elapsed
  local row = (w.y + w.height / 2) // 1
  local total = #farewell - 1
  for _, word in ipairs(farewell) do
    total = total + #word
  end
  local count = total + 2 <= canvas.width and #farewell or 1
  if count == 1 then
    total = #farewell[1]
  end

  local slots, column = {}, (canvas.width - total) // 2 + 1
  for i = 1, count do
    slots[i] = column
    column = column + #farewell[i] + 1
  end
  local step = math.max(0, math.min(count - 1, (now - first) / beat))
  local index = step // 1 + 1
  local here = slots[index] + #farewell[index] / 2
  local ahead = slots[math.min(count, index + 1)] + #farewell[math.min(count, index + 1)] / 2
  local goal = here + (ahead - here) * ease(step % 1)
  local arrive = ease(now / first)
  local x = (light.x or goal) + (goal - (light.x or goal)) * arrive
  local y = (light.y or row) + (row - 3 - (light.y or row)) * arrive

  dissolve(canvas, state, x, y)
  local rest = ease((now - claude.timing.ok + 0.3) / 0.3)
  halo(canvas, x, y, 12 * (1 - rest) + 1, 0.55)
  for i = 1, count do
    local due = first + (i - 1) * beat
    local fly = ease((now - due + 0.32) / 0.32)
    if fly > 0 then
      local fx, fy = place(i, canvas, state.time - now)
      fx = math.max(1, math.min(canvas.width - #farewell[i], fx))
      fy = math.max(1, math.min(canvas.height, fy))
      local px = (fx + (slots[i] - fx) * fly) // 1
      local py = (fy + (row - fy) * fly - math.sin(fly * math.pi) * 1.5) // 1
      local flare = now >= due and math.exp(-(now - due) * 5) or 0
      if flare > 0.02 then
        for dy = -1, 1 do
          for dx = -2, #farewell[i] + 1 do
            local edge = (dx < 0 or dx >= #farewell[i]) and 0.4 or 1
            canvas:tint(px + dx, py + dy, honey, flare * edge * (dy == 0 and 0.75 or 0.3))
          end
        end
      end
      local tone = now >= due and mix(honey, 0xffffff, math.max(flare, 0.35)) or mix(0x9d8fb5, honey, fly)
      canvas:put(px, py, farewell[i], tone)
    end
  end
  ember(canvas, x, y, 2.4 * (1 - rest))
end

return claude
