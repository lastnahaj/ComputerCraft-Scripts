local monitor = (...)
if monitor == "" then monitor = nil end
local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root, "lib/panel.lua"))
local registry = dofile(fs.combine(root, "lib/registry.lua"))

local function collect()
  local devices = registry.scan()
  local rows = {UI.row("Connected devices", #devices)}
  for _, device in ipairs(devices) do
    local types, methods = {}, {}
    for kind in pairs(device.types) do types[#types+1] = kind end
    for method in pairs(device.methods) do methods[#methods+1] = method end
    table.sort(types)
    table.sort(methods)
    rows[#rows+1] = {device.name.." | "..table.concat(types, ", "), colors.cyan}
    for _, method in ipairs(methods) do rows[#rows+1] = {"  "..method} end
  end
  if #devices == 0 then rows[#rows+1] = {"Attach a device or enable its wired modem.", colors.orange} end
  return rows
end

UI.loop("Diagnostics", monitor, collect, 30)
