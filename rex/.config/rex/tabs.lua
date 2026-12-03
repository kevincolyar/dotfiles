-- Shared by init.lua (tab picker), tab_labels.lua (sidebar labels) and
-- tabs_remote.lua (remote tabs for the picker).
--
-- `api` is `rex` for the local server or `rex.server(label)` for a remote one;
-- only its `call` is used.
local M = {}

local function block_call(api, method, session_id, block_id)
  local ok, res = pcall(api.call, "com.superlogical.terminal." .. method, {
    session_id = session_id,
    block_id = block_id,
  })
  return ok and res or {}
end

-- First and last directories in full, one character for each in between
-- (a leading dot is kept): ~/.dotfiles/emacs/.emacs.d/config/rex.el ->
-- .dotfiles/e/.e/c/rex.el. Paths outside home keep their leading "/".
local function shorten_cwd(path, home)
  local prefix = "/"
  home = home and home:gsub("/+$", "")
  if home and (path .. "/"):sub(1, #home + 1) == home .. "/" then
    path, prefix = path:sub(#home + 1), ""
  end
  local dirs = {}
  for dir in path:gmatch("[^/]+") do
    dirs[#dirs + 1] = dir
  end
  if #dirs == 0 then
    return prefix == "" and "~" or "/"
  end
  for i = 2, #dirs - 1 do
    dirs[i] = dirs[i]:match("^%.?[^.]") or dirs[i]
  end
  return prefix .. table.concat(dirs, "/")
end

-- "process - cwd" for a terminal block, or nil when neither is known.
function M.describe(api, session_id, block_id)
  local proc = block_call(api, "process", session_id, block_id)
  local fg = proc.foreground or {}
  local cwd = block_call(api, "pwd", session_id, block_id).pwd or fg.cwd
  local parts = {}
  local name = fg.argv0 or fg.name
  if name then
    parts[#parts + 1] = name:gsub("^%-", ""):match("[^/]+$")
  end
  if cwd then
    parts[#parts + 1] = shorten_cwd(cwd, proc.home)
  end
  return #parts > 0 and table.concat(parts, " - ") or nil
end

-- "n. process - cwd" for the window at 1-based position i.
function M.label(api, session_id, i, win)
  local desc = win.focused_block_id and M.describe(api, session_id, win.focused_block_id)
  return i .. ". " .. (desc or (win.label:gsub("^%d+%. ", "")))
end

-- Calls fn(api, session_id, i, win, view) for every window in every session
-- on the given server.
function M.each_window(api, fn)
  local list = api.call("session.list")
  if not list then
    return
  end
  for _, s in ipairs(list.sessions or {}) do
    -- Remote session methods fail with "not attached" until the stream attaches.
    if api ~= rex then
      api.call("session.attach", { session_id = s.session_id })
    end
    local view = api.call("session.view", { session_id = s.session_id })
    if view then
      for i, win in ipairs(view.windows) do
        fn(api, s.session_id, i, win, view)
      end
    end
  end
end

-- Remote tabs, {host, session_id, window_id, label, window_label} each, where
-- window_label is the label the host has now. CLI scripts only: server
-- actions can't reach remote hosts.
function M.remote_tabs()
  local out = {}
  for _, host in ipairs(rex.servers()) do
    local api = rex.server(host)
    M.each_window(api, function(_, session_id, i, win)
      out[#out + 1] = {
        host = host,
        session_id = session_id,
        window_id = win.window_id,
        label = M.label(api, session_id, i, win),
        window_label = win.label,
      }
    end)
  end
  return out
end

-- tab_labels.lua keeps this file current so the picker skips the slow
-- ssh round trip.
M.CACHE = os.getenv("HOME") .. "/.cache/rex/remote_tabs.json"
M.CACHE_MAX_AGE = 10 -- seconds

function M.write_cache(list)
  rex.exec({ "mkdir", "-p", (M.CACHE:match("^(.*)/")) })
  local tmp = M.CACHE .. ".tmp"
  local f = io.open(tmp, "w")
  if f then
    f:write(rex.json.encode({ updated = os.time(), tabs = list }))
    f:close()
    os.rename(tmp, M.CACHE)
  end
end

-- Cached remote tabs, or nil when missing or stale.
function M.read_cache()
  local f = io.open(M.CACHE)
  if not f then
    return nil
  end
  local ok, data = pcall(rex.json.decode, f:read("*a"))
  f:close()
  if ok and type(data) == "table" and os.time() - (data.updated or 0) <= M.CACHE_MAX_AGE then
    return data.tabs or {}
  end
end

return M
