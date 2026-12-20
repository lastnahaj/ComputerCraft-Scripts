local function exists(path)
  local file = io.open(path, "r")
  if not file then return false end
  file:close()
  return true
end

local devices = {
  buffer = {types={"energy_storage"}, methods={"getEnergy", "getEnergyCapacity"}},
  bridge = {types={"me_bridge"}, methods={"listItems"}},
  chest = {types={"inventory"}, methods={"list"}},
  display = {types={"monitor"}, methods={}},
  forgotten = {},
}
peripheral = {
  getNames=function()
    local names = {}
    for name in pairs(devices) do names[#names+1] = name end
    return names
  end,
  getType=function(name) return table.unpack(devices[name].types or {}) end,
  getMethods=function(name) return devices[name].methods end,
}
fs = {combine=function(a,b) return a.."/"..b end, exists=exists, isDir=function() return false end}
local registry = dofile("atm10/lib/registry.lua")
local apps = {}
local found = registry.scan()
assert(#found == 4 and found[1].name == "bridge", "Skip detached devices and sort names")
for _, app in ipairs(registry.apps) do
  assert(not apps[app.id], "Duplicate ID "..app.id)
  assert(exists("atm10/"..app.path), "Missing module "..app.path)
  apps[app.id] = app
end
local function reason(id, snapshot)
  return registry.unavailable(apps[id], "atm10", snapshot or found)
end
assert(#registry.apps==50 and apps.oritech and apps.security and apps.pocket and apps.room and apps.planner and apps.logistics and apps.chemicals)
assert(reason("town") and reason("environment") and reason("geo") and reason("craft"))
assert(not reason("geo",{{name="scanner",methods={chunkAnalyze=true}}}))
assert(reason("center") == nil)
assert(reason("diagnostics") == nil)
assert(reason("energy") == nil)
assert(reason("powah"))
assert(reason("storage") == nil)
assert(reason("stockpile") == nil)
assert(reason("ae2") == nil)
assert(reason("colony"), "Legacy colony adapter requires getItems and exportItem")
assert(reason("inventory") == nil)
devices.chest = nil
assert(reason("inventory", registry.scan()))
assert(registry.unavailable(apps.center, "missing", found):find("Missing file", 1, true))
print("Registry capability and launch path checks passed")

-- Worksite and coverage contract tests. Peripheral names deliberately disagree with types.
do
  local hw,calls={},{}
  local mock={
    getNames=function()
      local names={}
      for name in pairs(hw) do names[#names+1]=name end
      return names
    end,
    getType=function(name) return table.unpack(hw[name].types) end,
    getMethods=function(name)
      local names={}
      for method in pairs(hw[name].methods) do names[#names+1]=method end
      return names
    end,
    call=function(name,method,...)
      calls[#calls+1]={name,method,select("#",...)}
      local value=hw[name].methods[method]
      if type(value)=="function" then return value() end
      return value
    end,
  }
  local env=setmetatable({peripheral=mock,colors=setmetatable({},{__index=function(_,name) return name end})},
    {__index=_G})
  local panel=assert(loadfile("atm10/lib/panel.lua","t",env))()
  local reg=assert(loadfile("atm10/lib/registry.lua","t",env))()
  local function open(script,profile)
    local poll,toggle
    env.shell={getRunningProgram=function() return "atm10/"..script end}
    env.fs={getDir=function() return "atm10" end,combine=fs.combine,exists=function()return false end}
    env.dofile=function(path)
      if path=="atm10/lib/panel.lua" then return panel end
      if path=="atm10/lib/registry.lua" then return reg end
      if path=="atm10/lib/config.lua" then return assert(loadfile(path,"t",env))() end
      error("Unexpected dependency "..path)
    end
    panel.loop=function(_,_,discover,rate,opts)
      assert(rate>=10)
      poll=function() discover();return opts.view() end
      toggle=function() opts.toggle();return opts.view() end
    end
    assert(loadfile("atm10/"..script,"t",env))("",profile)
    return poll,toggle
  end
  local function value(rows,label)
    for _,row in ipairs(rows) do if row.label==label then return row.display end end
    error("Missing label: "..label)
  end

  local fake={getState="SEARCHING",getToMine=5,isRunning=true}
  hw.digitalMiner_0={types={"other"},methods=fake}
  hw.left={types={"digitalMiner"},methods={getState="FINISHED",getToMine=5}}
  assert(reason("miner",reg.scan()),"Reject near matches")
  assert(reason("sensors",reg.scan()))
  assert(reason("flow",reg.scan()))
  assert(not reason("coverage",reg.scan()))
  hw.top={types={"other","digitalMiner"},methods={getState="SEARCHING",isRunning=false,getToMine=3,
    getMinY=-64,getMaxY=319,getSilkTouch=false,start=true,stop=true,reset=true,setRadius=true}}
  assert(not reason("miner",reg.scan()))
  local poll=open("worksite.lua","miner")
  local rows=poll()
  assert(value(rows,"Found so far")=="3" and value(rows,"Running")=="NO")
  assert(value(rows,"Y range")=="-64 to 319" and value(rows,"Silk touch")=="NO")
  local m=hw.top.methods
  m.getState="FINISHED";m.getToMine=0
  assert(value(poll(),"Blocks left")=="0")
  m.getToMine=function() error("Disconnected") end
  assert(value(poll(),"Blocks left")=="N/A")
  m.getState="SEARCHING"
  m.getToMine=function() m.getState="FINISHED";return 29 end
  assert(value(poll(),"Blocks left")=="N/A","No stale counts across search transitions")
  hw.top=nil
  assert(poll()[2][1]:find("Offline",1,true))

  hw={a={types={"fluid_detector"},methods={getTransferRate=0,getLastTransferedId="minecraft:water",
        setTransferRateLimit=true,getReadyTransferId=function() error("offline") end}},
      b={types={"gas_detector"},methods={getTransferRate=32,getTransferRateLimit=64}},
      c={types={"energy_detector"},methods={getTransferRate=101}}}
  local flow,nextDevice=open("worksite.lua","flow")
  rows=flow()
  assert(value(rows,"Fluid (mB/t)")=="0" and value(rows,"Last ID")=="minecraft:water")
  assert(value(rows,"Offered ID")=="N/A")
  assert(value(nextDevice(),"Chemical (units/t)")=="32")
  hw.a=nil
  assert(value(flow(),"Chemical (units/t)")=="32","Preserve selection when names shift")
  for _,bad in ipairs({0/0,-1,math.huge,"ten",{},false}) do
    hw.b.methods.getTransferRate=bad
    assert(value(flow(),"Chemical (units/t)")=="N/A")
  end
  assert(value(nextDevice(),"Energy (FE/t)")=="101")
  local meter=hw.c
  hw.c=nil
  assert(flow()[2][1]:find("Offline",1,true),"Do not silently swap a disconnected meter")
  hw.c=hw.b
  assert(flow()[2][1]:find("Offline",1,true),"Reject a different kind at the old address")
  hw.c=meter
  assert(value(flow(),"Energy (FE/t)")=="101","Restore the original meter")
  hw.c=nil
  flow()
  assert(nextDevice()[1][1]:find("1/1  b",1,true),"Allow intentional switching after detach")
  local snapshot={name="minecraft:redstone_lamp",state={lit=false,level=0,bad={},extra="line"..string.char(10).."two"}}
  hw={top={types={"block_reader"},methods={getBlockState=snapshot,getBlockData=true}},
      weather={types={"environment_detector"},methods={getDimension="minecraft:overworld",getBiome="minecraft:forest",
        getBlockLightLevel=-3,getSkyLightLevel=15,isRaining=false,scanEntities=true,canPlayerSleep=true}}}
  local sensors,nextSensor=open("worksite.lua","sensors")
  rows=sensors()
  assert(value(rows,"lit")=="NO" and value(rows,"level")=="0" and value(rows,"extra")=="line?two")
  assert(#rows==5 and rows[3].label=="extra" and rows[5].label=="lit")
  hw.top.methods.getBlockState=function() return nil end
  assert(sensors()[2][1]=="Air or no reading")
  rows=nextSensor()
  assert(value(rows,"Rain")=="NO" and value(rows,"Thunder")=="N/A")
  assert(value(rows,"Block light")=="N/A" and value(rows,"Sky light")=="15")
  local allowed={getState=true,getToMine=true,isRunning=true,getMinY=true,getMaxY=true,getSilkTouch=true,
    getTransferRate=true,getTransferRateLimit=true,getLastTransferedId=true,getReadyTransferId=true,
    getBlockState=true,getDimension=true,getBiome=true,getBlockLightLevel=true,getSkyLightLevel=true,isRaining=true}
  for _,entry in ipairs(calls) do
    assert(allowed[entry[2]] and entry[3]==0,"Unexpected peripheral call: "..entry[2])
    assert(entry[1]~="digitalMiner_0" and entry[1]~="left")
  end
  hw.chest={types={"inventory"},methods={list=true}}
  hw.dead={types={"custom"},methods={start=true}}
  hw.modem={types={"modem"},methods={}}
  local survey,filter=open("coverage.lua")
  calls={}
  rows=survey()
  assert(value(rows,"Panel matches")=="2" and value(rows,"Generic only")=="1")
  assert(value(rows,"Review")=="1" and value(rows,"CC / support")=="1")
  assert(filter()[6][1]=="dead" and filter()[6][1]=="chest")
  rows=filter()
  assert(rows[1][1]=="Service readiness" and value(rows,"Worker")=="Stopped")
  assert(value(rows,"Supervisor")=="Config unavailable")
  assert(filter()[5][1]=="All | Advertised APIs")
  hw.dead=nil
  assert(value(survey(),"Review")=="0")
  assert(#calls==0,"Survey must not call machine methods")
  print("Read-only worksite telemetry, fault handling, selection and coverage checks passed")
end
