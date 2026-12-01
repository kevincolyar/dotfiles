-- Labels each tab "n. process - cwd" from its focused terminal, on the local
-- server and every remote host, and caches remote tabs for the tab picker.
-- Run: rex do ~/.config/rex/tab_labels.lua --all
-- init.lua can't host rex.on handlers yet, so this runs as its own script.

local tabs = dofile(os.getenv("HOME") .. "/.config/rex/tabs.lua")

local INTERVAL = 2 -- seconds; zsh doesn't report cwd changes, so poll too

local function set_label(api, session_id, win, label)
  if label ~= win.label then
    api.call("session.set_window_label", {
      session_id = session_id,
      window_id = win.window_id,
      label = label,
    })
  end
end

local function relabel_local(_, session_id, i, win)
  set_label(rex, session_id, win, tabs.label(rex, session_id, i, win))
end

local function relabel(session_id)
  local view = rex.call("session.view", { session_id = session_id })
  if view then
    for i, win in ipairs(view.windows) do
      relabel_local(rex, session_id, i, win)
    end
  end
end

local function relabel_all()
  tabs.each_window(rex, relabel_local)
  local remote = tabs.remote_tabs()
  for _, tab in ipairs(remote) do
    local win = { window_id = tab.window_id, label = tab.window_label }
    set_label(rex.server(tab.host), tab.session_id, win, tab.label)
  end
  tabs.write_cache(remote)
end

-- Local events give instant updates; remote hosts rely on polling.
local function on_session_event(ev)
  relabel(ev.session_id)
end

for _, name in ipairs{
  "com.superlogical.terminal.process_changed",
  "com.superlogical.terminal.pwd_changed",
  "window_created",
  "window_closed",
  "block_closed",
} do
  rex.on(name, on_session_event)
end

rex.every(INTERVAL, relabel_all)
relabel_all()
