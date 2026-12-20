local monitor = (...)
if monitor == "" then monitor = nil end
local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root, "lib/panel.lua"))
local registry = dofile(fs.combine(root, "lib/registry.lua"))

registry.installed(root)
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
    if device.types.modem and device.methods.getNamesRemote then
      local connected=UI.call(device.name,"getNamesRemote")
      if type(connected)=="table" then
        table.sort(connected)
        for _,name in ipairs(connected) do rows[#rows+1]=UI.row("Wired",name) end
      end
    end
    if showMethods then
      for _, method in ipairs(methods) do rows[#rows+1] = {"  "..method} end
    end
  end
  if #devices == 0 then rows[#rows+1] = {"Attach a device or enable its wired modem.", colors.orange} end
  for _,recent in ipairs(os._igsRecentDevices or {}) do
    rows[#rows+1]=UI.row("Recently seen",recent)
  end
  return rows
end

local devices,notice
UI.loop("Diagnostics", monitor, function() devices=registry.scan() end, 30, {
  view=function()
    local rows=collect(devices)
    if notice then table.insert(rows,1,{notice,colors.orange}) end
    for _,app in ipairs(registry.apps) do
      local reason=registry.unavailable(app,root,devices)
      if reason then rows[#rows+1]=UI.row(app.name,reason,colors.orange) end
    end
    return rows
  end,
  searchLabel="SAVE",
  search=function()
    local report={version=registry.version,devices=devices,unavailable={}}
    for _,app in ipairs(registry.apps) do report.unavailable[app.id]=registry.unavailable(app,root,devices) end
    local path="/igs-control-data/diagnostics-"..os.epoch("utc")..".json"
    local ok=not fs.exists(path) and pcall(dofile(fs.combine(root,"lib/state.lua")).write,path,report)
    notice=ok and path or "Export failed. Check space"
  end,
  toggle=function() showMethods=not showMethods end,
  toggleLabel=function() return showMethods and "SUMMARY" or "METHODS" end,
  toggleActive=function() return showMethods end,
})
