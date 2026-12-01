-- Lists tabs on every remote host as JSON for the tab picker in init.lua.
-- Server actions can't reach remote hosts, so the picker runs this through
-- the CLI when tab_labels.lua isn't keeping the cache fresh:
--   rex do ~/.config/rex/tabs_remote.lua --json
local tabs = dofile(os.getenv("HOME") .. "/.config/rex/tabs.lua")
return tabs.remote_tabs()
