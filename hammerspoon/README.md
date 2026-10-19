# Hammerspoon

[Hammerspoon](https://www.hammerspoon.org/) config. `init.lua` is the entry point and loads
every module in `modules/`.

| Module                  | Hotkey       | What it does                                                         |
| ----------------------- | ------------ | -------------------------------------------------------------------- |
| `modules/via_reload.lua` | `⌃⌥⌘R`       | Runs `keyboard_mappings/via/via_load.py` to push the layout to the pad |
| `modules/via_help.lua`   | `⌃⌥⌘1`..`4`  | Popup with the keys of VIA layer 1-4                                 |

Details for both modules are in [`keyboard_mappings/via/README.md`](../keyboard_mappings/via/README.md).

## Setup

```bash
brew install --cask hammerspoon
ln -s ~/Projects/config/hammerspoon/init.lua ~/.hammerspoon/init.lua
open -a Hammerspoon   # grant Accessibility permission in System Settings when asked
```

`init.lua` resolves the symlink to find this directory, so the repo can live anywhere.

## Adding a module

1. Create `modules/<name>.lua`. Use underscores in the name, because `require` treats `.` as
   a path separator.
2. Add `require("modules.<name>")` to `init.lua`.
3. Save. The config reloads by itself.

To find files elsewhere in the repo, derive the repo root from the module's own path:

```lua
local repo = debug.getinfo(1, "S").source:sub(2):match("(.*)/hammerspoon/modules/[^/]+$")
```

## Auto-reload

`init.lua` watches this directory and reloads the config when a `.lua` file changes. The
alert "Hammerspoon config loaded" confirms each reload. If the alert does not appear, open the
Hammerspoon Console and look for Lua errors.
