-- Alt+Tab through the active workspace's windows in most-recently-used order.
-- The order is captured on the first Tab press and kept until Alt is
-- released, so repeated presses walk further back instead of toggling
-- between the two most recent windows.
local M = {}

-- xkb keycodes of Alt_L and Alt_R. input.keyboard.key fires before Hyprland
-- updates its pressed-key list, so hl.is_key_down can't detect the release.
local ALT_KEYCODES = { [64] = true, [108] = true }

-- Active walk, or nil while Alt is up.
--   windows: HL.Window list, most recently used first; windows[1] is where
--            the walk started.
--   index:   position of the currently focused window in `windows`.
--   deepest: highest position visited.
--   seen:    set of positions visited; visited is its size.
local walk

local function focus(window)
  hl.dispatch(hl.dsp.focus({ window = window }))
end

-- hl.get_window returns nil for a window object whose window has closed.
local function alive(window)
  return hl.get_window(window) ~= nil
end

local function start()
  local active = hl.get_active_window()
  if not active or not active.workspace then
    return nil
  end

  local windows = hl.get_windows({ workspace = active.workspace })
  if #windows < 2 then
    return nil
  end

  table.sort(windows, function(a, b)
    return a.focus_history_id < b.focus_history_id
  end)
  return { windows = windows, index = 1, deepest = 1, visited = 0, seen = {} }
end

local function finish()
  local w = walk
  walk = nil
  if w.visited < 2 then
    return
  end

  -- Each step pushed its window onto Hyprland's focus history, which
  -- focus_on_close and the next walk read. Refocus the start window and
  -- every window walked past, least recent first, then the chosen one, so
  -- the history reads: chosen, start, then the original order.
  for i = w.deepest, 1, -1 do
    if i ~= w.index and alive(w.windows[i]) then
      focus(w.windows[i])
    end
  end
  if alive(w.windows[w.index]) then
    focus(w.windows[w.index])
  end
end

-- direction: 1 steps to less recently used windows, -1 wraps around to the
-- least recently used one first.
function M.step(direction)
  walk = walk or start()
  if not walk then
    return
  end

  local count = #walk.windows
  local index = walk.index
  repeat
    index = (index - 1 + direction) % count + 1
  until index == walk.index or alive(walk.windows[index])
  if index == walk.index then
    return
  end

  walk.index = index
  walk.deepest = math.max(walk.deepest, index)
  if not walk.seen[index] then
    walk.seen[index] = true
    walk.visited = walk.visited + 1
  end

  focus(walk.windows[index])
  hl.dispatch(hl.dsp.window.bring_to_top())
end

-- Ends the walk when Alt is released. An Alt press also ends a walk whose
-- release went unseen.
function M.watch_alt()
  hl.on("input.keyboard.key", function(keycode)
    if walk and ALT_KEYCODES[keycode] then
      finish()
    end
  end)
end

return M
