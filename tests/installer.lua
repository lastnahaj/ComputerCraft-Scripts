local originalPrint = print
local root, stage, backup = "/igs-control", "/igs-control.stage", "/igs-control.backup"
local entries, failedDownload, failedMove, downloads
local free=1000000
local function parent(path) return path:match("^(.*)/[^/]+$") end

fs = {
  getFreeSpace=function() return free end,
  combine=function(dir, name) return dir=="" and name or dir.."/"..name end,
  getDir=parent,
  exists=function(path) return entries[path]~=nil end,
  isDir=function(path) return entries[path]==true end,
  makeDir=function(path)
    while path and path~="" do
      entries[path]=true
      path=parent(path)
    end
  end,
  open=function(path, mode)
    if mode=="rb" then return {readAll=function() return entries[path] end,close=function()end} end
    assert(mode=="wb" and entries[parent(path)]==true)
    return {write=function(value) entries[path]=value end,close=function() end}
  end,
  move=function(from,to)
    assert(entries[from] and not entries[to])
    if from==stage and failedMove==true or from==backup and failedMove=="rollback" then
      error("Mock promotion failure")
    end
    local moved={}
    for path, value in pairs(entries) do
      if path==from or path:sub(1,#from+1)==from.."/" then moved[path]=value end
    end
    for path, value in pairs(moved) do
      entries[path]=nil
      entries[to..path:sub(#from+1)]=value
    end
  end,
}

textutils={unserializeJSON=function(data) return data:match("^%s*{") or data:match("^%s*%[") end}
http = {get=function(url,_,binary)
  assert(binary)
  local revision,relative=url:match("^https://raw%.githubusercontent%.com/lastnahaj/ComputerCraft%-Scripts/([0-9a-f]+)/atm10/(.+)$")
  assert(revision and #revision==40 and relative)
  downloads=downloads+1
  if failedDownload and relative=="launcher.lua" then return nil,"Mock download failure" end
  local file=assert(io.open("atm10/"..relative,"rb"))
  local content=file:read("*a")
  file:close()
  content=content:gsub("\r\n","\n")
  if failedDownload=="corrupt" then content=content.." " end
  return {getResponseCode=function() return 200 end,readAll=function() return content end,close=function() end}
end}

print=function() end
printError=function() end
local install=assert(loadfile("install.lua"))
local function run(previous, downloadFailure, promotionFailure)
  entries, failedDownload, failedMove, downloads={},downloadFailure,promotionFailure,0
  entries["/startup.lua"]="existing startup"
  entries["/igs-control-data/settings"]="existing settings"
  if previous then entries[root]=true;entries[root.."/launcher.lua"]="previous launcher" end
  local ok=pcall(install)
  assert(ok==(not downloadFailure and not promotionFailure and free>0 and not os._igsServices and not os._igsAutomationOwners))
  assert(entries["/startup.lua"]=="existing startup")
  assert(entries["/igs-control-data/settings"]=="existing settings")
end

run(false)
assert(entries[root.."/launcher.lua"] and entries[root.."/diagnostics.lua"] and entries[root.."/lib/registry.lua"])
assert(entries[root.."/lib/preferences.lua"])
assert(entries[root.."/setup.lua"])
assert(entries[root.."/services.lua"] and entries[root.."/alert-settings.lua"])
for _,path in ipairs({"stockpile/restock.lua","fluids.lua","alerts.lua","create-monitor.lua","lib/config.lua","lib/storage.lua",
  "orb-automation.lua","history.lua","fleet/monitor.lua","fleet/agent.lua","lib/state.lua","lib/write-guard.lua","colony-exporter/delivery.example.json",
  "coverage.lua","worksite.lua","media.lua","intelligence.lua","lib/profiles.lua","lib/dispatch.lua","lib/reactor.lua","factory.example.json"}) do
  assert(entries[root.."/"..path],"Missing installed file: "..path)
end
assert(not entries[stage] and not entries[backup] and downloads==68,"Expected exactly 68 pinned runtime files")
run(true)
assert(entries[root.."/launcher.lua"]~="previous launcher")
assert(entries[backup.."/launcher.lua"]=="previous launcher")
local updated=entries[root.."/launcher.lua"]
failedMove="rollback"
local ok=pcall(install,"rollback")
assert(not ok and entries[root.."/launcher.lua"]==updated and entries[backup.."/launcher.lua"]=="previous launcher")
failedMove=nil
local updateDownloads=downloads
install("rollback")
assert(entries[root.."/launcher.lua"]=="previous launcher")
assert(entries[root..".rollback/launcher.lua"]==updated and not entries[backup])
assert(downloads==updateDownloads)
free=0
run(true)
assert(downloads==0 and not entries[stage])
free=1000000
os._igsServices={}
run(true)
assert(downloads==0 and not entries[stage])
os._igsServices=nil
os._igsAutomationOwners={active=true}
run(true)
assert(downloads==0 and not entries[stage])
os._igsAutomationOwners=nil
run(true,"corrupt")
assert(downloads==1 and entries[root.."/launcher.lua"]=="previous launcher" and not entries[backup])
run(true,true)
assert(entries[root.."/launcher.lua"]=="previous launcher" and not entries[backup])
run(true,false,true)
assert(entries[root.."/launcher.lua"]=="previous launcher" and not entries[backup])
print=originalPrint
print("Installer clean install, update, and recovery checks passed")
