-- Infinite Gaming Servers | IGS Control Suite
local revision="f935d644590cc40cfd97e0371c03de298291309c"
local required = 337847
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
  "lib/checksum.lua",
  "lib/config.lua",
  "lib/console.lua",
  "lib/dashboard.lua",
  "lib/maintenance.lua",
  "lib/manifest.json",
  "lib/panel.lua",
  "lib/preferences.lua",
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
  3728126073,
  3379048620,
  2633470021,
  2182799552,
  273643496,
  3965535152,
  89809698,
  2430506192,
  2545344641,
  2832263007,
  2151848606,
  3089955254,
  1231049326,
  4191184398,
  4277674852,
  2315261211,
  1096671797,
  3642159700,
  1896526138,
  4268640895,
  3943180495,
  1629074276,
  4105258262,
  3067305721,
  3845082343,
  2164231987,
  2099447174,
  4117294377,
  3596113093,
  2979556733,
  1239743588,
  3401658766,
  1006650356,
  331877553,
  2863054242,
  1072537877,
  4212322859,
  2729006723,
  3887417147,
  3364686428,
  711482113,
  219261911,
  339765120,
  1005945886,
  2374746560,
  3650884258,
  1145427572,
  3302306980,
  1921717739,
  142752512,
  1845216152,
  814668343,
  4223313966,
  2962299526,
  37601349,
  2724051195,
  569435241,
  2443858109,
  4165973646,
  1034232894,
  2623246204,
  2947431276,
  1543305425,
}
for i,name in ipairs(files) do files[i]={name,checks[i]} end
local online = true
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
    if i % 10 == 0 then print(("Verified %d/%d files"):format(i, #files)) end
  end
  requireUnused(backup)
  switch(stage, backup)
  print("Installed. Run igs-control/launcher.lua")
end

local action = (...)
checkIdle()
assert(not fs.exists(target) or fs.isDir(target), "Invalid program folder: " .. target)
if action == "rollback" then
  if online then requireUnused(stage) end
  assert(fs.isDir(backup), "Missing backup: " .. backup)
  switch(backup, displaced)
  print("Restored previous installation.")
elseif action == nil then
  install()
else
  error("Run without arguments to install, or use rollback", 0)
end
