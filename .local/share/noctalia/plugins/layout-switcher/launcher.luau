--!nonstrict
local SCRIPT = "/home/rodwell/.local/bin/layout-switch"

function onQuery(query)
  local current = "macos"
  local runtime = noctalia.getenv("XDG_RUNTIME_DIR") or "/run/user/1000"
  local state = noctalia.readFile(runtime .. "/noctalia_layout.state") or ""
  if state:find("windows11") then
    current = "windows11"
  end

  local mac_sub = "Top bar (26px), pill capsules, Spotlight launcher"
  local win_sub = "Bottom taskbar (42px), centered start & app icons"

  if current == "macos" then
    mac_sub = "[Active] " .. mac_sub
  else
    win_sub = "[Active] " .. win_sub
  end

  launcher.setResults(query, {
    {
      id = "macos",
      title = "macOS Style",
      subtitle = mac_sub,
      glyph = "device-desktop",
    },
    {
      id = "windows11",
      title = "Windows 11 Style",
      subtitle = win_sub,
      glyph = "brand-windows",
    },
  })
end

function onActivate(id)
  noctalia.runAsync({SCRIPT, id})
end
