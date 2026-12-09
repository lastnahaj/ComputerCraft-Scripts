-- IGS Control Suite | pinned installer, no executable remote manifest
local revision="2c724767ca7d4580ec8f87efdce338a2b507f1f4"
local base="https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/"..revision.."/atm10/"
local target="/igs-control"
local stage="/igs-control.stage"
local backup="/igs-control.backup"
local files={
  "launcher.lua",
  "control-center.lua",
  "lib/panel.lua",
  "inventory-monitor.lua",
  "ae2-monitor/monitor.lua",
  "ae2-monitor/LICENSE",
  "ae2-monitor/UPSTREAM.md",
  "colony-exporter/exporter.lua",
  "colony-exporter/LICENSE",
  "colony-exporter/UPSTREAM.md",
  "extreme-reactors/monitor.lua",
  "extreme-reactors/LICENSE",
  "draconic-monitor/monitor.lua",
  "draconic-monitor/LICENSE",
  "stockpile/preview.lua",
  "stockpile/LICENSE",
  "stockpile/targets.example.json",
  "UPSTREAM-AUDIT.md",
  "README.md",
}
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
print("IGS Control Suite | development build")
print("Revision: "..revision:sub(1,12))
local ok,err=pcall(function()
  for i,path in ipairs(files) do print(i.."/"..#files.." "..path);fetch(path) end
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
print("Installed. Run: igs-control/launcher.lua")
if fs.exists(backup) then print("Previous install retained at "..backup) end
print("No startup or machine changes made.")
