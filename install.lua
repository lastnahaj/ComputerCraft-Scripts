-- Infinite Gaming Servers | IGS Control Suite
local revision="0fe80171f8c6e385286e00cf7bad9f5ac3dccdd9"
local required = 469221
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
  "connected.example.json",
  "connected.lua",
  "control-center.lua",
  "coverage.lua",
  "create-monitor.lua",
  "diagnostics.lua",
  "draconic-monitor/LICENSE",
  "draconic-monitor/monitor.lua",
  "extreme-reactors/LICENSE",
  "extreme-reactors/monitor.lua",
  "factory.example.json",
  "fleet/agent.lua",
  "fleet/example.json",
  "fleet/job.example.json",
  "fleet/monitor.lua",
  "fleet/protocol.lua",
  "fluids.example.json",
  "fluids.lua",
  "history.example.json",
  "history.lua",
  "intelligence.lua",
  "inventory-monitor.lua",
  "launcher.lua",
  "lib/auth.lua",
  "lib/backup.lua",
  "lib/checksum.lua",
  "lib/config.lua",
  "lib/console.lua",
  "lib/dashboard.lua",
  "lib/dispatch.lua",
  "lib/maintenance.lua",
  "lib/manifest.json",
  "lib/network.lua",
  "lib/panel.lua",
  "lib/plant.lua",
  "lib/preferences.lua",
  "lib/profiles.lua",
  "lib/reactor.lua",
  "lib/registry.lua",
  "lib/settings.lua",
  "lib/state.lua",
  "lib/storage.lua",
  "lib/templates.lua",
  "lib/write-guard.lua",
  "media.lua",
  "network.example.json",
  "network.lua",
  "observer.lua",
  "operations.lua",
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
local checks={
  798228806,
  3263223691,
  2633470021,
  2182799552,
  273643496,
  2334566399,
  89809698,
  2430506192,
  4226716933,
  2832263007,
  2151848606,
  401804622,
  2334055820,
  1330622151,
  3164602258,
  4191184398,
  4277674852,
  614242932,
  1133600261,
  3642159700,
  3783169310,
  4268640895,
  3557641574,
  2752024856,
  475916131,
  3690748118,
  787246296,
  2201640272,
  1223643001,
  2099447174,
  350221160,
  3596113093,
  1918928276,
  533173349,
  1239743588,
  3788286424,
  3432876886,
  183207478,
  1006650356,
  331877553,
  2663023875,
  1574422633,
  1860906829,
  1191734940,
  195220278,
  173075611,
  1607396373,
  1277984214,
  3364686428,
  1669986941,
  2990112960,
  3144485953,
  1626185787,
  2454567451,
  2401259449,
  769966574,
  4207779478,
  259186028,
  1118831348,
  1977544977,
  2682895051,
  2705293641,
  2187481692,
  142752512,
  2458885708,
  2836262222,
  2143871544,
  3150738100,
  1859707110,
  2842788678,
  569435241,
  1149442335,
  1890286743,
  3963972114,
  2623246204,
  2947431276,
  1543305425,
}
for i,name in ipairs(files) do files[i]={name,checks[i]} end
local online = true
local sizes = {6412,6045,4416,1061,500,39580,4636,794,12198,1061,500,500,62621,1312,17823,6036,5767,3046,2500,1064,1642,1056,2186,817,1390,500,500,4055,1077,500,2700,500,10557,18471,2454,25194,2348,3572,647,802,7006,9622,4656,6126,2694,4123,18185,11304,1748,4270,2042,11706,11063,5212,1620,712,7558,25382,500,2407,793,17233,8231,500,4041,500,4425,500,5922,1989,1211,3058,500,10314,500,2575,5653}
local profiles = (function()
-- Required Lua files for each optional profile. All profiles carry notices and templates.
local common={
  ["launcher.lua"]=true,["operations.lua"]=true,["diagnostics.lua"]=true,
  ["setup.lua"]=true,["control-center.lua"]=true,["coverage.lua"]=true,
  ["alert-settings.lua"]=true,["services.lua"]=true,
}
local groups={
  minimal={},
  pocket={"connected.lua","network.lua"},
  connected={"connected.lua","network.lua","observer.lua","history.lua","alerts.lua","intelligence.lua","stockpile/restock.lua"},
  media={"media.lua"},
  monitoring={"connected.lua","observer.lua","network.lua","alerts.lua","history.lua","fluids.lua","power-monitor.lua","ae2-monitor/monitor.lua",
    "storage-browser.lua","scada/monitor.lua","extreme-reactors/monitor.lua","draconic-monitor/monitor.lua",
    "inventory-monitor.lua","create-monitor.lua","worksite.lua","fleet/monitor.lua","fleet/protocol.lua",
    "fleet/agent.lua","intelligence.lua"},
  automation={"connected.lua","observer.lua","network.lua","alerts.lua","history.lua","stockpile/restock.lua","stockpile/preview.lua","orb-automation.lua",
    "storage-browser.lua","inventory-monitor.lua","intelligence.lua"},
  colony={"colony-exporter/exporter.lua","storage-browser.lua","alerts.lua","intelligence.lua"},
}
local catalog={
  oritech="connected.lua",
  center="control-center.lua",
  diagnostics="diagnostics.lua",
  energy="power-monitor.lua",
  powah="power-monitor.lua",
  mekanism="power-monitor.lua",
  storage="storage-browser.lua",
  ae2="ae2-monitor/monitor.lua",
  stockpile="stockpile/preview.lua",
  colony="colony-exporter/exporter.lua",
  scada="scada/monitor.lua",
  reactor="extreme-reactors/monitor.lua",
  draconic="draconic-monitor/monitor.lua",
  orb="inventory-monitor.lua",
  apiary="inventory-monitor.lua",
  inventory="inventory-monitor.lua",
  restock="stockpile/restock.lua",
  fluids="fluids.lua",
  alerts="alerts.lua",
  coverage="coverage.lua",
  miner="worksite.lua",
  flow="worksite.lua",
  sensors="worksite.lua",
  create="create-monitor.lua",
  orbAutomation="orb-automation.lua",
  history="history.lua",
  fleet="fleet/monitor.lua",
  media="media.lua",
  town="intelligence.lua",
  craft="intelligence.lua",
  chemicals="intelligence.lua",
  grid="intelligence.lua",
  analytics="intelligence.lua",
  maintenance="intelligence.lua",
  logistics="intelligence.lua",
  geo="intelligence.lua",
  environment="intelligence.lua",
  planner="intelligence.lua",
  network="connected.lua",
  command="connected.lua",
  scheduler="connected.lua",
  production="connected.lua",
  forecast="connected.lua",
  redstone="connected.lua",
  security="connected.lua",
  backup="connected.lua",
  machines="connected.lua",
  pocket="connected.lua",
  warehouse="connected.lua",
  room="connected.lua",
}
local deps={
  oritech={"observer.lua"},
  fleet={"fleet/protocol.lua","fleet/agent.lua"},
  scheduler={"observer.lua","stockpile/restock.lua"},
  production={"stockpile/restock.lua"},machines={"observer.lua"},
  maintenance={"observer.lua"},forecast={"history.lua"},analytics={"history.lua"},
  network={"network.lua"},command={"network.lua"},pocket={"network.lua"},
}
local function custom(profile)
  local wanted={center=true,diagnostics=true,coverage=true}
  local paths={}
  local ids=profile:match("^custom:([%w,]+)$")
  assert(ids and #ids<=480,"Use custom:app,app")
  for id in ids:gmatch("%w+") do
    paths[assert(catalog[id],"Unknown app "..id)]=true
    wanted[id]=true
    for _,p in ipairs(deps[id] or {}) do paths[p]=true end
  end
  if paths["network.lua"] then paths["connected.lua"]=true;wanted.security=true end
  if paths["stockpile/restock.lua"] then wanted.restock=true end
  if paths["history.lua"] then wanted.history=true end
  return wanted,paths
end
local function includes(profile,file)
  if profile:match("^custom:") then
    local _,paths=custom(profile)
    return common[file] or file:match("^lib/") or not file:match("%.lua$") or paths[file]
  end
  if profile=="complete" or common[file] or file:match("^lib/") or not file:match("%.lua$") then return true end
  for _,name in ipairs(assert(groups[profile],"Unknown profile")) do if name==file then return true end end
  return false
end
return {groups=groups,includes=includes,catalog=catalog,custom=custom}

end)()
local checksum = (function()
-- CRC32 of path, a NUL separator and exact file bytes.
return function()
  local checksumTable = {}
  for i = 0, 255 do
    local value = i
    for _ = 1, 8 do
      local mask = bit32.btest(value, 1) and 0xedb88320 or 0
      value = bit32.bxor(bit32.rshift(value, 1), mask)
    end
    checksumTable[i] = value
  end
  local function checksum(path, body)
    local crc = 0xffffffff
    local bytes = path .. "\0" .. body
    for i = 1, #bytes do
      local index = bit32.band(bit32.bxor(crc, bytes:byte(i)), 255)
      crc = bit32.bxor(bit32.rshift(crc, 8), checksumTable[index])
    end
    return bit32.bnot(crc)
  end
  return checksum
end

end)()()
local base="https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/"..revision.."/atm10/"
local function readEntry(file)
  local response,err=http.get(base..file[1],nil,true)
  if not response then error("Download failed for "..file[1]..": "..tostring(err),0) end
  local status=response.getResponseCode()
  local ok,body=pcall(response.readAll)
  response.close()
  assert(status==200 and ok and type(body)=="string","Download failed: "..file[1])
  return body
end
-- The builder prepends the space requirement and an ordered list of payload files.
local action,name,extra=...
local drive="/"
if action and action:match("^disk%d*$") then
  drive="/"..action.."/"
  assert(fs.isDir(drive) and fs.getDrive(drive)~="hdd" and not fs.isReadOnly(drive),"Use a mounted writable disk")
  action,name=name,extra
end
local target = drive.."igs-control"
local stage = target .. (online and ".stage" or ".offline-stage")
local backup = target .. ".backup"
local displaced = target .. ".rollback"

local function requireUnused(path)
  assert(not fs.exists(path), "Move this path aside before retrying: " .. path)
end

local function checkIdle()
  assert(not os._igsServices, "Stop IGS services before changing programs")
  assert(not next(os._igsAutomationOwners or {}), "Stop IGS writers and reconcile pending jobs first")
end

-- Keep the old copy if recovery fails so rollback can finish after a restart.
local function switch(source, previous)
  checkIdle()
  local replacing = fs.exists(target)
  if replacing then
    requireUnused(previous)
    fs.move(target, previous)
  end
  local ok, reason = pcall(fs.move, source, target)
  if not ok then
    if replacing and not fs.exists(target) then
      local restored, err = pcall(fs.move, previous, target)
      if not restored then
        error("Restore failed. Previous copy at " .. previous .. ": " .. tostring(err), 0)
      end
    end
    error(reason, 0)
  end
  if replacing then print("Previous copy: " .. previous) end
end

local function stageFile(path, expected, body)
  assert(checksum(path, body) == expected, "Damaged installer entry: " .. path)
  local output = fs.combine(stage, path)
  assert(output == fs.combine("", stage) .. "/" .. path, "Invalid file path")
  requireUnused(output)
  fs.makeDir(fs.getDir(output))
  local file = assert(fs.open(output, "wb"))
  local ok, reason = pcall(file.write, body)
  file.close()
  if not ok then error(reason, 0) end
  local saved = assert(fs.open(output, "rb"))
  local contents = saved.readAll() or ""
  saved.close()
  assert(contents == body, "Incomplete write: " .. path)
  if path:sub(-4) == ".lua" then
    assert(load(contents, "@" .. path, "t", {}))
  elseif path:sub(-5) == ".json" then
    assert(textutils.unserializeJSON(contents) ~= nil, "Invalid JSON: " .. path)
  end
end

local profile
local function selectProfile(name)
  profile=name or bundle or "complete"
  assert(not bundle or profile==bundle,"This file only contains "..tostring(bundle))
  assert(profile=="complete" or profiles.groups[profile] or profiles.custom(profile),"Check profile name")
  if profile=="complete" then return end
  local selected={}
  required=required+500
  for i,file in ipairs(files) do
    if profiles.includes(profile,file[1]) then table.insert(selected,file)
    else required=required-sizes[i] end
  end
  files=selected
end

local function materialize(file)
  local body=readEntry(file)
  local plan=file[5]
  if not plan then return body end
  local f=assert(fs.open(fs.combine(target,file[1]),"rb"),"Need a complete v0.7.0 installation")
  local original=f.readAll() or ""
  f.close()
  assert(checksum(file[1],original)==plan[1],"Different base file: "..file[1])
  local i,offset,parts=2,1,{}
  while i<=#plan do
    local n=plan[i]
    if n<0 then
      parts[#parts+1]=body:sub(offset,offset-n-1)
      offset=offset-n
      i=i+1
    else
      parts[#parts+1]=original:sub(n,plan[i+1])
      i=i+2
    end
  end
  return table.concat(parts)
end

local function install()
  if not fs.exists(target) and fs.exists(backup) then
    error("Previous installation found. Run this installer with rollback first.", 0)
  end
  requireUnused(backup)
  requireUnused(stage)
  local free = fs.getFreeSpace(drive)
  if type(free) == "number" and free < required then
    error(("Need %d free bytes for staging. Available: %d."):format(required, free), 0)
  end
  if online then assert(http and http.get,"HTTP disabled. Use the offline installer.") end
  fs.makeDir(stage)
  for i, file in ipairs(files) do
    stageFile(file[1],file[2],materialize(file))
    if sleep and i%8==0 then sleep(0) end
    if i % 10 == 0 then print(("Verified %d/%d files"):format(i, #files)) end
  end
  if profile~="complete" then
    stageFile(".profile",checksum(".profile",profile),profile)
  end
  requireUnused(backup)
  switch(stage, backup)
  print("Installed. Run "..target.."/launcher.lua")
end

local function installed()
  local path=target.."/.profile"
  if not fs.exists(path) then return "complete" end
  local f=assert(fs.open(path,"r"));local value=f.readAll();f.close()
  return value
end
local function report()
  print(profile.." needs "..required.." bytes. Free: "..tostring(fs.getFreeSpace(drive)))
  if fs.isDir(target) then
    print("Current profile: "..installed())
    print("Previous programs move to "..backup)
    print("Data stays in /igs-control-data")
    print("Keep History blocks with their index.")
  end
end
local function wizard()
  print("IGS Connected Factory / v0.8.0")
  print("Enter for default, or a profile:")
  if bundle then print(bundle)
  else
    print("complete minimal monitoring automation")
    print("media colony connected pocket custom")
  end
  local choice=read()
  if choice=="custom" then
    local ids={}
    for id in pairs(profiles.catalog) do ids[#ids+1]=id end
    table.sort(ids)
    textutils.pagedPrint(table.concat(ids," "))
    print("App IDs separated by commas")
    choice="custom:"..read():gsub(" ","")
  end
  selectProfile(choice~="" and choice or nil)
  report()
  print("Review workers before restart.")
  print("Type INSTALL to proceed")
  if read()=="INSTALL" then install() end
end
checkIdle()
assert(not fs.exists(target) or fs.isDir(target), "Invalid program folder: " .. target)
if action == "rollback" then
  if online then requireUnused(stage) end
  assert(fs.isDir(backup), "Missing backup: " .. backup)
  switch(backup, displaced)
  print("Restored previous installation.")
elseif action=="wizard" then wizard()
elseif action=="repair" then
  assert(fs.isDir(target),"No existing install")
  selectProfile(installed())
  report()
  install()
elseif action=="space" then
  selectProfile(name)
  report()
else
  selectProfile(action)
  install()
end
