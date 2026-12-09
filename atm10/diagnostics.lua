local monitor = (...)
if monitor == "" then monitor = nil end
local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root, "lib/panel.lua"))
local registry = dofile(fs.combine(root, "lib/registry.lua"))

local showMethods=false

local function collect(devices)
  local rows = {UI.metric("Connected devices", #devices)}
  for _, device in ipairs(devices) do
    local types, methods = {}, {}
    for kind in pairs(device.types) do types[#types+1] = kind end
    for method in pairs(device.methods) do methods[#methods+1] = method end
    table.sort(types)
    table.sort(methods)
    rows[#rows+1] = UI.heading(device.name)
    rows[#rows+1] = UI.row("Types",table.concat(types, ", "))
    rows[#rows+1] = UI.row("Methods",#methods)
    if showMethods then
      for _, method in ipairs(methods) do rows[#rows+1] = {"  "..method} end
    end
  end
  if #devices == 0 then rows[#rows+1] = {"Attach a device or enable its wired modem.", colors.orange} end
  return rows
end

local devices
UI.loop("Diagnostics", monitor, function() devices=registry.scan() end, 30, {
  view=function() return collect(devices) end,
  toggle=function() showMethods=not showMethods end,
  toggleLabel=function() return showMethods and "SUMMARY" or "METHODS" end,
  toggleActive=function() return showMethods end,
})
