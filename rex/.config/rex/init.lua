-- tmux (~/.tmux.conf), prefix ctrl+f
rex.bind("ctrl+f>ctrl+f", "pane.send_key", { key = "ctrl+f" })
rex.bind("ctrl+f>ctrl+h", "client.tab.previous")
rex.bind("ctrl+f>ctrl+l", "client.tab.next")
rex.bind("ctrl+f>p", "client.tab.previous")
rex.bind("ctrl+f>n", "client.tab.next")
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
rex.bind("ctrl+f>r", "client.config.reload")
rex.bind("ctrl+f>c", "client.tab.new")
rex.bind("ctrl+f>,", "client.tab.rename")
for i = 1, 9 do
  rex.bind("ctrl+f>" .. i, "client.tab.goto", { index = i })
end

-- WezTerm (~/.wezterm.lua)
rex.bind("ctrl+shift+f", "client.window.fullscreen.toggle")

-- Ghostty (~/.config/ghostty/config:50)
rex.bind("ctrl+[", "pane.send_key", { key = "esc" })
