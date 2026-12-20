local function check()
  assert(not http)
  local old, new = "/previous/atm10", "/current/atm10"
  local function contents(path)
    local file = assert(fs.open(path, "rb"))
    local data = file.readAll()
    file.close()
    return data
  end
  local function compare(a, b)
    assert(#fs.list(a) == #fs.list(b), b)
    for _, name in ipairs(fs.list(a)) do
      local left, right = fs.combine(a,name), fs.combine(b,name)
      if fs.isDir(left) then compare(left,right)
      else assert(contents(left) == contents(right), right) end
    end
  end
  local entry = "igs-upgrade-v0.7.0-v0.8.0.lua"
  local ledger = "/igs-control-data/colony/deliveries.json"
  local data = '{"requests":{"42":{"sentAtObservedCount":12}},"pending":{"name":"minecraft:stone"}}'
  assert(not fs.exists("/igs-control") and not fs.exists(ledger))
  fs.copy(old, "/igs-control")
  local file = assert(fs.open(ledger,"w"))
  file.write(data)
  file.close()
  fs.copy("/current/tools/"..entry,"/"..entry)
  -- Changed bases must fail before activation.
  local program="/igs-control/launcher.lua"
  local original=contents(program)
  local bad=assert(fs.open(program,"w"));bad.write("-- modified");bad.close()
  assert(not shell.run("/"..entry))
  assert(contents(program)=="-- modified" and not fs.exists("/igs-control.backup") and contents(ledger)==data)
  fs.delete("/igs-control.offline-stage")
  local repaired=assert(fs.open(program,"wb"));repaired.write(original);repaired.close()
  assert(shell.run("/"..entry))
  compare(new,"/igs-control")
  compare(old,"/igs-control.backup")
  assert(contents(ledger)==data)
  assert(shell.run("/"..entry,"rollback"))
  compare(old,"/igs-control")
  compare(new,"/igs-control.rollback")
  assert(contents(ledger)==data)
  print("IGS_V070_UPGRADE_AND_ROLLBACK_PASS")
end
local ok, why = pcall(check)
if not ok then printError("UPGRADE_FAIL "..tostring(why)) end
os.shutdown()
