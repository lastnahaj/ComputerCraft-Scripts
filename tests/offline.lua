-- Fresh CraftOS-PC drive, HTTP disabled. Mount the installer at /package and
-- the extracted release's atm10 directory at /expected, both read-only.
local filename = (...)
local target = "/igs-control"
local backup = target .. ".backup"
local stage = target .. ".offline-stage"
local displaced = target .. ".rollback"

local function write(path, data)
  local file = assert(fs.open(path, "wb"))
  file.write(data)
  file.close()
end

local function readFile(path)
  local file = assert(fs.open(path, "rb"))
  local data = file.readAll() or ""
  file.close()
  return data
end

local function compareTree(expected, actual)
  local names = fs.list(expected)
  assert(#names == #fs.list(actual), "File count differs in " .. actual)
  for _, name in ipairs(names) do
    local source = fs.combine(expected, name)
    local copy = fs.combine(actual, name)
    if fs.isDir(source) then
      compareTree(source, copy)
    else
      assert(readFile(source) == readFile(copy), "Changed bytes: " .. copy)
    end
  end
end

local function verify()
  assert(http == nil, "Disable HTTP in the emulator config")
  assert(filename and filename:match("^[%w_.-]+%.lua$"), "Pass the installer filename")
  shell.setDir("/")
  for _, path in ipairs({filename, target, backup, stage, displaced, "/igs-control-data",
                         "/startup", "/startup.lua", "/interrupted", "/fill"}) do
    assert(not fs.exists(path), "Use a fresh computer: " .. path)
  end

  -- Exercise the real import program with a simulated file_transfer event.
  local source = fs.combine("/package", filename)
  local file = assert(fs.open(source, "rb"))
  local transfer = {getName = function() return filename end, read = file.read}
  local pullEvent = os.pullEvent
  os.pullEvent = function()
    os.pullEvent = pullEvent
    return "file_transfer", {getFiles = function() return {transfer} end}
  end
  local imported = shell.run("import")
  os.pullEvent = pullEvent
  file.close()
  assert(imported)
  assert(readFile(filename) == readFile(source), "Import changed installer bytes")

  local sentinels = {
    ["/startup.lua"] = "-- existing boot file",
    ["/startup/igs-services.lua"] = "-- existing service entry",
    ["/igs-control-data/operations.json"] = '{"displays":{},"devices":{}}',
    ["/igs-control-data/notifications.json"] = '{"ack":{"Coolant":1}}',
    ["/igs-control-data/restock/bridge.json"] = '{"id":"minecraft:glass","count":32,"before":0}',
    ["/igs-control-data/services.json"] = '{"enabled":false}',
    ["/igs-control-data/orb-state.json"] = '{"pending":7}',
    ["/igs-control-data/colony/deliveries.json"] = '{"requests":{"42":{"sent":3}}}',
    ["/igs-control-data/alert-history.json"] = '{"events":[]}',
  }
  for path, value in pairs(sentinels) do write(path, value) end
  local function run(success, ...)
    assert(shell.run(filename, ...) == success, "Unexpected installer result")
    assert(not os._igsServices, "Started a worker")
    for path, value in pairs(sentinels) do assert(readFile(path) == value, path) end
  end

  run(false,"unknown")
  run(true,"space","minimal")
  assert(not fs.exists(target) and not fs.exists(stage))
  for _,profile in ipairs({"minimal","monitoring","automation","colony","media","pocket","connected","custom:machines,forecast,fleet,energy"}) do
    run(true,profile)
    local profiles=dofile(target.."/lib/profiles.lua")
    local function compare(dir)
      for _,file in ipairs(fs.list(fs.combine("/expected",dir))) do
        local path=fs.combine(dir,file)
        local source=fs.combine("/expected",path)
        local installed=fs.combine(target,path)
        if fs.isDir(source) then compare(path)
        elseif profiles.includes(profile,path) then assert(readFile(installed)==readFile(source),path)
        else assert(not fs.exists(installed),path) end
      end
    end
    compare("")
    local registry=dofile(target.."/lib/registry.lua")
    registry.installed(target)
    assert(#registry.apps>=3 and #registry.apps<50)
    for _,app in ipairs(registry.apps) do assert(fs.exists(fs.combine(target,app.path))) end
    os.queueEvent("key",keys.q)
    assert(shell.run(target.."/launcher.lua"))
    fs.delete(target)
  end
  run(true)
  compareTree("/expected", target)
  assert(not fs.exists(stage) and not fs.exists(backup))
  local registry = dofile(target .. "/lib/registry.lua")
  for _, app in ipairs(registry.apps) do
    assert(fs.exists(fs.combine(target, app.path)), "Missing launcher path: " .. app.path)
  end
  os.queueEvent("key", keys.q)
  assert(shell.run(target .. "/launcher.lua"))

  local marker = "/previous.txt"
  write(target .. marker, "old version")
  os._igsAutomationOwners = {test = {}}
  run(false)
  os._igsAutomationOwners = nil
  assert(not fs.exists(stage) and not fs.exists(backup))
  local free = fs.getFreeSpace("/")
  assert(free > 1024 and free <= 1000000, "Use a 1 MB standards mode drive")
  write("/fill", string.rep("x", free - 1024))
  assert(fs.getFreeSpace("/") <= 1024, "Drive quota not enforced")
  run(false)
  fs.delete("/fill")
  assert(not fs.exists(stage) and not fs.exists(backup))
  assert(readFile(target .. marker) == "old version")

  -- A complete upgrade needs two trees. Check refusal before running the
  -- identical verified installer from the read-only drive to free space.
  run(false)
  assert(not fs.exists(stage) and readFile(target..marker)=="old version")
  assert(readFile(filename)==readFile(source))
  fs.delete(filename)
  filename="/"..source
  local open = fs.open
  local corrupted = false
  fs.open = function(path, mode)
    local handle, reason = open(path, mode)
    if path == fs.combine(stage, "launcher.lua") and mode == "wb" then
      local original = handle.write
      handle.write = function(body)
        corrupted = true
        original(body:sub(1, -2))
      end
    end
    return handle, reason
  end
  run(false)
  fs.open = open
  assert(corrupted and readFile(target .. marker) == "old version")
  assert(not fs.exists(backup))
  fs.delete(stage)

  write(stage .. "/partial", "interrupted")
  run(false)
  assert(readFile(stage .. "/partial") == "interrupted")
  assert(readFile(target .. marker) == "old version")
  fs.move(target, backup)
  run(false)
  assert(not fs.exists(target))
  run(true, "rollback")
  assert(readFile(target .. marker) == "old version")
  fs.move(stage, "/interrupted")

  local move = fs.move
  local failed = false
  fs.move = function(from, to)
    if from == stage and to == target then
      failed = true
      error("Injected promotion failure")
    end
    move(from, to)
  end
  run(false)
  fs.move = move
  assert(failed and readFile(target .. marker) == "old version")
  assert(not fs.exists(backup))
  compareTree("/expected", stage)
  fs.delete(stage)

  run(true)
  compareTree("/expected", target)
  assert(readFile(backup .. marker) == "old version")
  run(false)
  assert(readFile(backup .. marker) == "old version")
  write(displaced .. "/keep", "reserved")
  run(false, "rollback")
  assert(readFile(displaced .. "/keep") == "reserved")
  fs.move(displaced, "/interrupted/reserved")
  run(true, "rollback")
  assert(readFile(target .. marker) == "old version")
  compareTree("/expected", displaced)
  assert(not fs.exists(backup))
  print("IGS_OFFLINE_PASS apps=" .. #registry.apps)
end

local ok, err = pcall(verify)
if not ok then printError("IGS_OFFLINE_FAIL " .. tostring(err)) end
os.shutdown()
