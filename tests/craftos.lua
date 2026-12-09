-- Run only on a fresh CraftOS computer with this repository mounted at /igs-src.
-- Pass "download" for real HTTP, or omit it to use a read-only local mount.
local mode=(...)
local function write(path,contents)
  local file=assert(fs.open(path,"w"))
  file.write(contents)
  file.close()
end
local function read(path)
  local file=assert(fs.open(path,"r"))
  local contents=file.readAll()
  file.close()
  return contents
end

local function smoke()
  for _,path in ipairs({"/startup.lua","/igs-control","/igs-control.stage","/igs-control.backup","/igs-control.rollback","/igs-control-data"}) do
    assert(not fs.exists(path),"Smoke test requires a fresh filesystem: "..path)
  end
  assert(fs.exists("/igs-src/install.lua"),"Mount the repository read-only at /igs-src")
  local function installer(...)
    assert(shell.run("/igs-src/install.lua",...),"Installer command failed")
  end
  if mode~="download" then
    assert(http,"The emulator must expose the HTTP API")
    http.get=function(url)
      local relative=url:match("/atm10/(.+)$")
      if not relative then return nil,"Unexpected installer URL" end
      local source=fs.combine("/igs-src/atm10",relative)
      return {readAll=function() return read(source) end,getResponseCode=function() return 200 end,close=function() end}
    end
  end
  write("/startup.lua","-- smoke test sentinel")
  installer()
  for _,file in ipairs({"launcher.lua","setup.lua","orb-automation.lua","history.lua","fleet/agent.lua","fleet/monitor.lua"}) do
    assert(fs.exists("/igs-control/"..file),"Missing installed file "..file)
  end

  assert(shell.run("/igs-control/setup.lua","restock"))
  local path="/igs-control-data/restock.json"
  local fresh=textutils.unserializeJSON(read(path))
  assert(fresh and fresh.enabled==false,"Restocking example must default to preview")
  write(path,'{"enabled":false,"targets":{"minecraft:stone":32}}')
  assert(shell.run("/igs-control/setup.lua","restock"))
  assert(textutils.unserializeJSON(read(path)).targets["minecraft:stone"]==32,"Setup overwrote settings")

  assert(shell.run("/igs-control/setup.lua","boot"))
  assert(fs.exists("/startup/igs-services.lua"),"Missing opt-in startup entry")
  write("/igs-control-data/alerts.json",'{"rules":[{"label":"Power","kind":"power","peripheral":"meter","minimum":1}]}')
  local answers={"1","","","5","s"}
  local editor=assert(loadfile("/igs-control/alert-settings.lua","t",setmetatable({
    shell={getRunningProgram=function() return "/igs-control/alert-settings.lua" end},
    read=function() return assert(table.remove(answers,1),"Too many editor prompts") end,
  },{__index=_ENV})))
  editor()
  assert(textutils.unserializeJSON(read("/igs-control-data/alerts.json")).rules[1].minimum==5,"Editor did not save threshold")
  write("/igs-control-data/services.json",'{"enabled":true,"services":{"alerts":{"enabled":true},"history":{"enabled":true}}}')
  write("/igs-control-data/alerts.json",'{"rules":[{"label":"Test device","kind":"disconnect","peripheral":"test_absent"}]}')
  write("/igs-control-data/history.json",'{"channels":[{"id":"test","kind":"energy","peripheral":"test_absent"}]}')
  parallel.waitForAll(function()
    assert(shell.run("/igs-control/services.lua","headless"),"Service runner failed")
  end,function()
    sleep(1)
    assert(os._igsServices and os._igsServices.alerts.updated and os._igsServices.history.updated,"Services did not poll")
    local log=textutils.unserializeJSON(read("/igs-control-data/alert-history.json"))
    assert(log.states["Test device"]==true and #log.events==1,"Alert transition was not saved")
    assert(shell.run("/igs-control/services.lua","stop"))
  end)
  assert(not os._igsServices,"Service state remained after stop")
  parallel.waitForAll(function()
    assert(shell.run("/startup/igs-services.lua"),"Startup entry failed")
  end,function()
    sleep(1)
    assert(os._igsServices and os._igsServices.alerts.updated,"Startup did not start configured services")
    local log=textutils.unserializeJSON(read("/igs-control-data/alert-history.json"))
    assert(#log.events==1,"Startup repeated an active alert")
    assert(shell.run("/igs-control/services.lua","stop"))
  end)
  os.queueEvent("key",keys.q)
  assert(shell.run("/igs-control/launcher.lua"),"Launcher failed")
  write("/igs-control/previous.txt","previous")
  installer()
  assert(not fs.exists("/igs-control/previous.txt"),"Update did not replace the suite")
  assert(read("/igs-control.backup/previous.txt")=="previous","Update did not keep previous copy")
  installer("rollback")
  assert(read("/igs-control/previous.txt")=="previous","Rollback did not restore previous copy")
  assert(read("/startup.lua")=="-- smoke test sentinel","Setup or installer modified startup")
  assert(textutils.unserializeJSON(read(path)).targets["minecraft:stone"]==32,"User data changed")
end

local ok,err=pcall(smoke)
if ok then print("IGS_SMOKE_PASS") else printError("IGS_SMOKE_FAIL "..tostring(err)) end
os.shutdown()
