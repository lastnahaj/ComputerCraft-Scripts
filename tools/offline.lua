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
