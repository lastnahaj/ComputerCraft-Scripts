-- Infinite Gaming Servers | IGS Control Suite
local revision="1c6844cea96fdaab62f5cf7b6f7e6e50b3a399ed"
local required = 391264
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
  "lib/checksum.lua",
  "lib/config.lua",
  "lib/console.lua",
  "lib/dashboard.lua",
  "lib/dispatch.lua",
  "lib/maintenance.lua",
  "lib/manifest.json",
  "lib/panel.lua",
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
  3786256507,
  593442904,
  2633470021,
  2182799552,
  273643496,
  3965535152,
  89809698,
  2430506192,
  3197541192,
  2832263007,
  2151848606,
  3089955254,
  1231049326,
  4191184398,
  4277674852,
  3129489343,
  139981912,
  3642159700,
  3783169310,
  4268640895,
  3557641574,
  2752024856,
  2635525028,
  3690748118,
  2973104880,
  2018132717,
  2347979379,
  2099447174,
  4117294377,
  3596113093,
  1861206116,
  2521278267,
  1239743588,
  1197153737,
  1006650356,
  331877553,
  1080974962,
  3256136211,
  1106607836,
  2668383115,
  3832731101,
  778278333,
  3364686428,
  1875478119,
  2990112960,
  3685803262,
  2065387842,
  2454567451,
  2401259449,
  278531359,
  3650884258,
  2485093934,
  2126603281,
  1921717739,
  142752512,
  2458885708,
  2836262222,
  2252743596,
  2962299526,
  4276942769,
  2724051195,
  569435241,
  1149442335,
  4165973646,
  2627308781,
  2623246204,
  2947431276,
  1543305425,
}
for i,name in ipairs(files) do files[i]={name,checks[i]} end
local online = true
local sizes = {5730,5676,4416,1061,500,39512,4636,794,11426,1061,500,500,61758,6036,5767,2463,2095,1064,1642,1056,2186,817,1158,500,500,2864,1015,500,2317,500,9371,16065,2454,21745,647,802,6024,6499,4433,6046,2407,17403,1748,1318,2042,10443,9598,5212,1620,600,4779,24386,14303,8175,500,4041,500,3938,500,5528,1896,1211,3058,500,8194,500,2575,5653}
local profiles = (function()
-- Required Lua files for each optional profile. All profiles carry notices and templates.
local common={
  ["launcher.lua"]=true,["operations.lua"]=true,["diagnostics.lua"]=true,
  ["setup.lua"]=true,["control-center.lua"]=true,["coverage.lua"]=true,
  ["alert-settings.lua"]=true,["services.lua"]=true,
}
local groups={
  minimal={},
  media={"media.lua"},
  monitoring={"alerts.lua","history.lua","fluids.lua","power-monitor.lua","ae2-monitor/monitor.lua",
    "storage-browser.lua","scada/monitor.lua","extreme-reactors/monitor.lua","draconic-monitor/monitor.lua",
    "inventory-monitor.lua","create-monitor.lua","worksite.lua","fleet/monitor.lua","fleet/protocol.lua",
    "fleet/agent.lua","intelligence.lua"},
  automation={"alerts.lua","history.lua","stockpile/restock.lua","stockpile/preview.lua","orb-automation.lua",
    "storage-browser.lua","inventory-monitor.lua","intelligence.lua"},
  colony={"colony-exporter/exporter.lua","storage-browser.lua","alerts.lua","intelligence.lua"},
}
local function includes(profile,file)
  if profile=="complete" or common[file] or file:match("^lib/") or not file:match("%.lua$") then return true end
  for _,name in ipairs(assert(groups[profile],"Unknown profile")) do if name==file then return true end end
  return false
end
return {groups=groups,includes=includes}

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
local target = "/igs-control"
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
  profile=name or "complete"
  assert(profile=="complete" or profiles.groups[profile],"Use minimal, monitoring, automation, colony, media or complete")
  if profile=="complete" then return end
  local selected={}
  required=required+500
  for i,file in ipairs(files) do
    if profiles.includes(profile,file[1]) then table.insert(selected,file)
    else required=required-sizes[i] end
  end
  files=selected
end

local function install()
  if not fs.exists(target) and fs.exists(backup) then
    error("Previous installation found. Run this installer with rollback first.", 0)
  end
  requireUnused(backup)
  requireUnused(stage)
  local free = fs.getFreeSpace("/")
  if type(free) == "number" and free < required then
    error(("Need %d free bytes for staging. Available: %d."):format(required, free), 0)
  end
  if online then assert(http and http.get,"HTTP disabled. Use the offline installer.") end
  fs.makeDir(stage)
  for i, file in ipairs(files) do
    stageFile(file[1],file[2],readEntry(file))
    if sleep and i%8==0 then sleep(0) end
    if i % 10 == 0 then print(("Verified %d/%d files"):format(i, #files)) end
  end
  if profile~="complete" then
    stageFile(".profile",checksum(".profile",profile),profile)
  end
  requireUnused(backup)
  switch(stage, backup)
  print("Installed. Run igs-control/launcher.lua")
end

local action,name = ...
checkIdle()
assert(not fs.exists(target) or fs.isDir(target), "Invalid program folder: " .. target)
if action == "rollback" then
  if online then requireUnused(stage) end
  assert(fs.isDir(backup), "Missing backup: " .. backup)
  switch(backup, displaced)
  print("Restored previous installation.")
elseif action=="space" then
  selectProfile(name)
  print(profile.." requires "..required.." free bytes. Free: "..tostring(fs.getFreeSpace("/")))
else
  selectProfile(action)
  install()
end
