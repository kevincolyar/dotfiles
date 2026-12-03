-- tmux (~/.tmux.conf), prefix ctrl+f
rex.bind("ctrl+f>ctrl+f", "pane.send_key", { key = "ctrl+f" })
rex.bind("ctrl+f>ctrl+h", "tab_step", { delta = -1 })
rex.bind("ctrl+f>ctrl+l", "tab_step", { delta = 1 })
rex.bind("ctrl+f>p", "tab_step", { delta = -1 })
rex.bind("ctrl+f>n", "tab_step", { delta = 1 })
rex.bind("ctrl+f>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+f>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+f>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+f>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+f>a", "pane.send_key", { key = "ctrl+f" })
rex.bind("ctrl+f>-", "pane.resize", { amount = 2, direction = "down" })
rex.bind("ctrl+f>shift+=", "pane.resize", { amount = 2, direction = "up" })
rex.bind("ctrl+f>shift+,", "pane.resize", { amount = 2, direction = "left" })
rex.bind("ctrl+f>shift+.", "pane.resize", { amount = 2, direction = "right" })
rex.bind("ctrl+f>v", "pane.split", { direction = "right" })
rex.bind("ctrl+f>s", "pane.split", { direction = "down" })
rex.bind("ctrl+f>z", "pane.zoom")
rex.bind("ctrl+f>space", "client.palette.toggle")

-- Copy mode's own keys aren't configurable and the server can't see whether a
-- pane is in copy mode, so a "copy" key mode shadows it to give ctrl+[ a
-- copy-mode meaning. Leaving copy mode another way (q, yank, click) leaves the
-- key mode on until the next ctrl+[ or escape, which then sends nothing.
rex.mode("copy")
rex.action{
  name = "copy_enter",
  title = "Enter Copy Mode",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("client.mode.enter", { name = "copy" })
  end,
}
rex.action{
  name = "copy_exit",
  title = "Exit Copy Mode",
  run = function()
    rex.client.queue("pane.copy_mode.exit")
    rex.client.queue("client.mode.exit")
  end,
}
rex.bind("ctrl+f>[", "copy_enter")
rex.bind("copy/ctrl+[", "copy_exit")
rex.bind("copy/escape", "copy_exit")

rex.bind("ctrl+f>r", "client.config.reload")
rex.bind("ctrl+f>c", "client.tab.new")
rex.bind("ctrl+f>,", "client.tab.rename")
rex.bind("ctrl+f>w", "tab_picker")
rex.bind("ctrl+f>tab", "tab_last")
for i = 1, 9 do
  rex.bind("ctrl+f>" .. i, "tab_goto", { index = i })
end

-- Tabs, in sidebar order: local tabs, then each remote host's. The app owns
-- tab selection (session.focus_window doesn't move it, and session.select
-- can't find remote sessions: "no host lists it"), so every switch is
-- client.tab.goto by sidebar position.
local tabs = dofile(os.getenv("HOME") .. "/.config/rex/tabs.lua")

-- Server actions can't reach remote hosts. tab_labels.lua caches remote tabs;
-- without a fresh cache, ask the CLI (slow: a new ssh connection per host).
local REX_CLI = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
local CONFIG_DIR = os.getenv("HOME") .. "/.config/rex"

-- Starts tab_labels.lua unless it's already running; safe on every reload.
local function ensure_labeler()
  rex.exec.start({
    "/bin/sh", "-c",
    'pgrep -f "tab_labels.lua --all" >/dev/null && exit 0; exec "$0" "$@" >/dev/null 2>&1',
    REX_CLI, "do", CONFIG_DIR .. "/tab_labels.lua", "--all",
  }, { detach = true })
end
ensure_labeler()

local function remote_tabs()
  local cached = tabs.read_cache()
  if cached then
    return cached
  end
  ensure_labeler()
  local res = rex.exec({
    REX_CLI, "do", CONFIG_DIR .. "/tabs_remote.lua", "--json",
  })
  if not res.ok then
    rex.log("tabs: remote tabs: " .. res.stderr)
    return {}
  end
  local ok, list = pcall(rex.json.decode, res.stdout)
  return ok and type(list) == "table" and list or {}
end

-- {window_id, host?, tab?} for every tab; host is nil for local tabs.
local function all_tabs(view, with_remote)
  local list = {}
  for _, win in ipairs(view.windows) do
    list[#list + 1] = { window_id = win.window_id, win = win }
  end
  if with_remote then
    for _, tab in ipairs(remote_tabs()) do
      list[#list + 1] = { window_id = tab.window_id, host = tab.host, tab = tab }
    end
  end
  return list
end

local function index_of(list, window_id)
  for i, t in ipairs(list) do
    if t.window_id == window_id then
      return i
    end
  end
end

-- Which tab the app shows. Only keyed switches are seen, so a changed local
-- active window means a click in the sidebar; then trust the server.
local state = { current = nil, previous = nil, local_active = nil }

local function current_tab(view)
  if not state.current or view.active_window_id ~= state.local_active then
    return view.active_window_id
  end
  return state.current
end

local function switch_to(view, list, index)
  local target = list[index]
  local from = current_tab(view)
  if not target or target.window_id == from then
    return
  end
  state.previous = from
  state.current = target.window_id
  -- A local switch makes the target the server's active window too.
  state.local_active = target.host and view.active_window_id or target.window_id
  rex.client.queue("client.tab.goto", { index = index })
end

local function view_of(ctx)
  return rex.call("session.view", { session_id = ctx.session_id })
end

rex.action{
  name = "tab_goto",
  title = "Go to Tab N",
  args = { index = "integer" },
  run = function(ctx, args)
    local view = view_of(ctx)
    switch_to(view, all_tabs(view, args.index > #view.windows), args.index)
  end,
}

-- The app steps through its own sidebar, which this config can only guess
-- at: remote hosts come back in rex.servers() order, not sidebar order, and a
-- click between two remote tabs is invisible here. Guessing skipped tabs.
-- The app doesn't report which tab it lands on, so forget the tracked one;
-- tab_last then starts from the server's active window.
rex.action{
  name = "tab_step",
  title = "Next/Previous Tab",
  args = { delta = "integer" },
  run = function(ctx, args)
    state.previous = current_tab(view_of(ctx))
    state.current = nil
    rex.client.queue(args.delta < 0 and "client.tab.previous" or "client.tab.next")
  end,
}

rex.action{
  name = "tab_last",
  title = "Go to Last Tab",
  run = function(ctx)
    local view = view_of(ctx)
    local list = all_tabs(view, true)
    local i = state.previous and index_of(list, state.previous)
    if i then
      switch_to(view, list, i)
    end
  end,
}

rex.action{
  name = "tab_picker",
  title = "Go to Tab…",
  run = function(ctx)
    local view = view_of(ctx)
    local list = all_tabs(view, true)
    local current = current_tab(view)
    local items = {}
    for i, t in ipairs(list) do
      items[#items + 1] = {
        id = tostring(i),
        title = t.host and t.tab.label or tabs.label(rex, ctx.session_id, i, t.win),
        detail = t.window_id == current and "current" or t.host and t.host:gsub("^.*@", ""),
        icon = t.host and "server" or nil,
      }
    end
    local answer, err = rex.ui.pick{ title = "Go to Tab", items = items }
    local id = type(answer) == "table" and (answer.ids and answer.ids[1] or answer.id) or answer
    if tonumber(id) then
      switch_to(view, list, tonumber(id))
    elseif err then
      rex.log("tab_picker: " .. tostring(err))
    end
  end,
}

-- WezTerm (~/.wezterm.lua)
rex.bind("ctrl+shift+f", "client.window.fullscreen.toggle")

-- Ghostty (~/.config/ghostty/config:50)
rex.bind("ctrl+[", "pane.send_key", { key = "esc" })
