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
