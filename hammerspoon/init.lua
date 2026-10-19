-- Hammerspoon entry point. ~/.hammerspoon/init.lua is a symlink to this file.
-- Resolve the symlink to find the repo, so modules load from hammerspoon/modules/.

local dir = hs.fs.pathToAbsolute(hs.configdir .. "/init.lua"):match("(.*)/init%.lua$")
package.path = dir .. "/?.lua;" .. package.path

require("hs.ipc") -- enables the `hs` CLI, e.g. `hs -c 'hs.reload()'`

require("modules.via_reload")
require("modules.via_help")

-- Reload the config when a .lua file in this directory changes.
-- Global so the watcher is not garbage collected.
config_watcher = hs.pathwatcher.new(dir, function(paths)
  for _, path in ipairs(paths) do
    if path:match("%.lua$") then return hs.reload() end
  end
end):start()

hs.alert.show("Hammerspoon config loaded")
