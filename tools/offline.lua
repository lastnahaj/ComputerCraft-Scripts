-- The builder prepends the space requirement and an ordered list of payload files.
local target = "/igs-control"
local stage = target .. ".offline-stage"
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

local checksumTable = {}
local function checksum(path, body)
  local crc = 0xffffffff
  local bytes = path .. "\0" .. body
  for i = 1, #bytes do
    local index = bit32.band(bit32.bxor(crc, bytes:byte(i)), 255)
    crc = bit32.bxor(bit32.rshift(crc, 8), checksumTable[index])
  end
  return bit32.bnot(crc)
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
  for i = 0, 255 do
    local value = i
    for _ = 1, 8 do
      local mask = bit32.btest(value, 1) and 0xedb88320 or 0
      value = bit32.bxor(bit32.rshift(value, 1), mask)
    end
    checksumTable[i] = value
  end
  fs.makeDir(stage)
  for i, file in ipairs(files) do
    stageFile(table.unpack(file))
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
  assert(fs.isDir(backup), "Missing backup: " .. backup)
  switch(backup, displaced)
  print("Restored previous installation.")
elseif action == nil then
  install()
else
  error("Run without arguments to install, or use rollback", 0)
end
