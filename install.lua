-- IGS Control Suite | pinned installer, no executable remote manifest
local revision="c7ee2f65259df1b89bdb47dc3c4b7985d10789f5"
local base="https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/"..revision.."/atm10/"
local target="/igs-control"
local stage="/igs-control.stage"
local backup="/igs-control.backup"
local files={
  "CHANGELOG.md",
  "README.md",
  "UPSTREAM-AUDIT.md",
  "ae2-monitor/LICENSE",
  "ae2-monitor/UPSTREAM.md",
  "ae2-monitor/monitor.lua",
  "alert-settings.lua",
  "alerts.example.json",
  "alerts.lua",
  "colony-exporter/LICENSE",
  "colony-exporter/UPSTREAM.md",
  "colony-exporter/delivery.example.json",
  "colony-exporter/exporter.lua",
  "control-center.lua",
  "coverage.lua",
  "create-monitor.lua",
  "diagnostics.lua",
  "draconic-monitor/LICENSE",
  "draconic-monitor/monitor.lua",
  "extreme-reactors/LICENSE",
  "extreme-reactors/monitor.lua",
  "fleet/agent.lua",
  "fleet/example.json",
  "fleet/job.example.json",
  "fleet/monitor.lua",
  "fleet/protocol.lua",
  "fluids.example.json",
  "fluids.lua",
  "history.example.json",
  "history.lua",
  "inventory-monitor.lua",
  "launcher.lua",
  "lib/config.lua",
  "lib/panel.lua",
  "lib/preferences.lua",
  "lib/registry.lua",
  "lib/state.lua",
  "lib/storage.lua",
  "lib/write-guard.lua",
  "media.lua",
  "orb-automation.lua",
  "orb.example.json",
  "power-monitor.lua",
  "scada/example.json",
  "scada/monitor.lua",
  "services.example.json",
  "services.lua",
  "setup.lua",
  "stockpile/LICENSE",
  "stockpile/preview.lua",
  "stockpile/restock.example.json",
  "stockpile/restock.lua",
  "stockpile/targets.example.json",
  "storage-browser.lua",
  "worksite.lua",
}
local action = (...)
if action == "rollback" then
  assert(not fs.exists(stage), "Move the staging folder before rolling back: "..stage)
  assert(fs.isDir(backup), "Previous installation not found: "..backup)
  if not fs.exists(target) then
    fs.move(backup, target)
  else
    assert(fs.isDir(target), "Install path is not a directory")
    local displaced = target..".rollback"
    assert(not fs.exists(displaced), "Move the previous rollback folder first: "..displaced)
    fs.move(target, displaced)
    local restored, reason = pcall(fs.move, backup, target)
    if not restored then
      local recovered, recoveryError = pcall(fs.move, displaced, target)
      if not recovered then
        error("Restore failed: "..tostring(reason)..". Installation retained at "..displaced
          ..": "..tostring(recoveryError), 0)
      end
      error("Restore failed: "..tostring(reason), 0)
    end
    print("Displaced installation retained at "..displaced)
  end
  print("Restored previous installation. Run: igs-control/launcher.lua")
  return
end
assert(action == nil, "Usage: run the installer without arguments, or use rollback")
assert(http and http.get,"Enable HTTP in CC:Tweaked")
if fs.exists(stage) then error("Existing staging folder: "..stage.."; inspect and remove it before retrying.",0) end
if fs.exists(backup) then error("Existing backup: "..backup.."; inspect and move it before updating.",0) end
if fs.exists(target) and not fs.isDir(target) then error("Install path is not a directory",0) end
fs.makeDir(stage)
local function fetch(path)
  local response,err=http.get(base..path)
  if not response then error("Download failed for "..path..": "..tostring(err),0) end
  local status=response.getResponseCode()
  local body=response.readAll()
  response.close()
  assert(status==200 and type(body)=="string" and #body>0,"Empty or failed download: "..path)
  if path:sub(-4)==".lua" then
    local fn,syntaxErr=load(body,"@"..path,"t",{})
    assert(fn,"Syntax error: "..tostring(syntaxErr))
  end
  local output=fs.combine(stage,path)
  fs.makeDir(fs.getDir(output))
  local f=assert(fs.open(output,"w"),"Unable to write "..output)
  f.write(body);f.close()
end
print("IGS Control Suite / Setup")
print("Revision: "..revision:sub(1,12))
local ok,err=pcall(function()
  for i,path in ipairs(files) do
    fetch(path)
    if i%5==0 or i==#files then print(("  %d/%d files staged"):format(i,#files)) end
  end
end)
if not ok then
  printError(err)
  print("Existing installation unchanged. Staging retained for inspection.")
  return
end
if fs.exists(target) then fs.move(target,backup) end
local moved,moveErr=pcall(fs.move,stage,target)
if not moved then
  if fs.exists(backup) and not fs.exists(target) then
    local restored,restoreErr=pcall(fs.move,backup,target)
    if not restored then printError("Restore failed: "..tostring(restoreErr)) end
  end
  printError("Install failed: "..tostring(moveErr))
  return
end
print("Installed to "..target)
print("Open the launcher: igs-control/launcher.lua")
if fs.exists(backup) then print("Previous install retained at "..backup) end
print("No startup or machine changes made.")
