-- Use the same isolated --directory in two CraftOS-PC invocations: seed, then resume.
-- Copyright © 2026 Infinite Gaming Servers.
local mode=(...)
local base="/igs-control-data"
local saved=base.."/history-state.json"
local revision=assert((... and select(2,...)),"An expected immutable revision is required")
local function read(path)
  local f=assert(fs.open(path,"r"))
  local content=f.readAll()
  f.close()
  return content
end
local function write(path,data)
  local f=assert(fs.open(path,"w"))
  f.write(data)
  f.close()
end
local function test()
  assert(mode=="seed" or mode=="resume")
  local seed=mode=="seed"
  if seed then
    assert(not fs.exists("/igs-control") and not fs.exists(base),"Use a new computer directory")
    local downloads=0
    http.get=function(url)
      local expected="https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/"..revision.."/atm10/"
      assert(url:sub(1,#expected)==expected,"Unexpected installer origin")
      local bytes=read(fs.combine("/igs-src/atm10",url:sub(#expected+1)))
      downloads=downloads+1
      return {getResponseCode=function()return 200 end,readAll=function()return bytes end,close=function()end}
    end
    assert(shell.run("/igs-src/install.lua") and downloads==54)
    assert(read("/igs-control/history.lua")==read("/igs-src/atm10/history.lua"))
    fs.makeDir(base)
    write(base.."/launcher.json",'{"version":1,"favorites":{"history":true}}')
    write(base.."/history.json",'{"channels":[{"id":"old","kind":"transfer","peripheral":"energy_0"},{"id":"water","kind":"fluid-flow","peripheral":"fluid_0"},{"id":"steam","kind":"chemical-flow","peripheral":"gas_0"}]}')
    write(saved,'{"old":{"signature":"transfer|energy_0|","samples":[{"time":10000,"value":9}]}}')
  else
    local original=assert(textutils.unserializeJSON(read(saved)))
    assert(original.old.samples[1].value==9 and original.water.samples[1].value==0 and original.steam.samples[1].value==15)
  end
  local realEpoch=os.epoch
  os.epoch=function(kind) if kind=="utc" then return seed and 100000 or 190000 end;return realEpoch(kind) end
  local devices={energy_0="energy_detector",fluid_0="fluid_detector",gas_0="gas_detector"}
  local received={}
  peripheral.getNames=function()return {"energy_0","fluid_0","gas_0"} end
  peripheral.getType=function(n)return devices[n] end
  peripheral.hasType=function(n,t)return devices[n]==t end
  peripheral.isPresent=function(n)return devices[n]~=nil end
  peripheral.getMethods=function(n)if devices[n] then return {"getTransferRate","setTransferRateLimit"} end end
  peripheral.call=function(n,m)
    assert(devices[n] and m=="getTransferRate","Unexpected peripheral call")
    received[n]=(received[n] or 0)+1
    if n=="fluid_0" and not seed then error("Synthetic disconnected bridge",0) end
    if n=="fluid_0" then return 0 elseif n=="gas_0" then return seed and 15 or 22 end
    return 6
  end
  local default, lines = term.current(),{}
  local capture=setmetatable({}, {__index=default})
  capture.getSize=function() return 74,21 end
  capture.write=function(t) lines[#lines+1]=t;default.write(t) end
  capture.blit=function(t,f,b) lines[#lines+1]=t;default.blit(t,f,b) end
  term.redirect(capture)
  -- Exercise the real Launcher, nested shell and Factory History terminal entry points.
  for _,key in ipairs({keys.tab,keys.enter,keys.q,keys.q}) do os.queueEvent("key",key) end
  local ran=shell.run("/igs-control/launcher.lua")
  term.redirect(default)
  assert(ran,"Launcher failed")
  local screen=table.concat(lines,"\n")
  assert(screen:find("Factory History",1,true) and screen:find("Measured native units/t",1,true),"History did not render through the launcher")
  if seed then
    assert(screen:find("Measured mB/t",1,true) and not screen:find("Detector read failed",1,true))
  else
    assert(not screen:find("Measured mB/t",1,true) and screen:find("Detector read failed",1,true))
    assert(screen:find("Last valid mB/t",1,true) and screen:find("stale, 90s ago",1,true))
  end
  assert(received.energy_0==1 and received.fluid_0==1 and received.gas_0==1)
  local state=assert(textutils.unserializeJSON(read(saved)))
  assert(#state.water.samples==1 and state.water.samples[1].time==100000 and state.water.samples[1].value==0)
  assert(#state.steam.samples==(seed and 1 or 2) and state.steam.samples[#state.steam.samples].value==(seed and 15 or 22))
  assert(#state.old.samples==(seed and 2 or 3) and state.old.samples[1].value==9)
  assert(not fs.exists("/startup/igs-services.lua"),"History must not start a service")
end
local ok,why=pcall(test)
if ok then print("IGS_FLOW_"..mode:upper().."_PASS") else printError("IGS_FLOW_FAIL "..tostring(why)) end
os.shutdown()
