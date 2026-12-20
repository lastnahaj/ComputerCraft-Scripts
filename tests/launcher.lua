local realPull = os.pullEvent
local colorsByName = {"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
colors = {}
for index, name in ipairs(colorsByName) do colors[name] = 2^(index-1) end
keys = {q=1, enter=2, up=3, down=4, tab=5, f=6, left=7, right=8}
local device = {}
peripheral = {
  getNames=function() return {"display"} end,
  getType=function() return "monitor" end,
  getMethods=function() return {} end,
  hasType=function(name, kind) return name == "display" and kind == "monitor" end,
  wrap=function() return device end,
  isPresent=function(name) return name=="display" end,
}
local files, payloads, failPromotion = {}, {}, false
local settingsPath = "/igs-control-data/launcher.json"
local function copy(data)
  local favorites = {}
  for id, marked in pairs(data.favorites) do favorites[id] = marked end
  return {version=data.version,favorites=favorites}
end
textutils = {
  serializeJSON=function(data)
    payloads[#payloads+1]=copy(data)
    return #payloads
  end,
  unserializeJSON=function(id) return copy(payloads[id]) end,
}
fs = {
  delete=function(path) files[path]=nil end,
  makeDir=function() end,
  move=function(from,to)
    assert(files[from] and not files[to])
    if failPromotion and to==settingsPath then error("Mock write failure") end
    files[to], files[from] = files[from], nil
  end,
  open=function(path,mode)
    return {
      close=function() end,
      readAll=function() return files[path] end,
      write=function(data) assert(mode=="w"); files[path]=data end,
    }
  end,
  combine=function(a,b) return a.."/"..b end,
  getDir=function(path) return path:match("^(.+)/") end,
  exists=function(path)
    if files[path] then return true end
    local file = io.open(path, "r")
    if not file then return false end
    file:close()
    return true
  end,
  isDir=function() return false end,
}
local width, height, launches, displayText, errors
printError=function(message) errors[#errors+1]=message end
device.getSize=function() return width, height end
device.isColor=function() return false end
device.setTextColor=function() end
device.setBackgroundColor=function() end
device.setCursorPos=function(x,y) assert(x>=1 and x<=width and y>=1 and y<=height) end
device.write=function(message) displayText=displayText..message.."\n" end
device.clear=function() end
term = {current=function() return device end, redirect=function() end}
for _, method in ipairs({"setTextColor","setBackgroundColor","setCursorPos","clear"}) do
  term[method]=device[method]
end
shell = {
  getRunningProgram=function() return "atm10/launcher.lua" end,
  run=function(...) launches[#launches+1]={...};return true end,
}
local function run(events, monitor)
  launches, displayText, errors = {}, "", {}
  local consumed=0
  os.pullEvent=function()
    consumed=consumed+1
    local event=assert(events[consumed], "Launcher failed to exit")
    if event.width then width, height=event.width,event.height end
    return table.unpack(event)
  end
  assert(loadfile("atm10/launcher.lua"))(monitor)
  assert(consumed==#events)
end
width,height=52,19
run({
  {"monitor_touch","other",1,3},
  {"monitor_touch","display",1,4},
  {"monitor_touch","display",1,5},
  {"monitor_resize","display",width=24,height=8},
  {"monitor_touch","display",24,8},
}, "display")
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua" and launches[1][2]=="display")
assert(displayText:find("Connect a matching energy peripheral",1,true))
width,height=24,8
run({{"key",keys.down},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua" and launches[1][2]==nil)
-- Mark Diagnostics by touch, then relaunch and open it from Favorites.
run({{"monitor_touch","display",24,4},{"monitor_touch","display",24,8}}, "display")
assert(#launches==0 and files[settingsPath])
run({{"key",keys.tab},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua")
assert(displayText:find("Favorites",1,true))

-- Removing the only favorite leaves an empty view across restarts.
run({{"key",keys.tab},{"key",keys.f},{"key",keys.enter},{"key",keys.q}})
assert(#launches==0 and displayText:find("No favorites",1,true))
run({{"key",keys.tab},{"key",keys.enter},{"key",keys.q}})
assert(#launches==0 and displayText:find("No favorites",1,true))

-- System Tools and Energy can each be selected independently.
run({{"key",keys.tab},{"key",keys.tab},{"key",keys.enter},{"key",keys.tab},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/control-center.lua")
assert(displayText:find("Energy",1,true))

-- A failed update leaves the prior preference readable and recoverable.
run({{"key",keys.down},{"key",keys.f},{"key",keys.q}})
failPromotion=true
run({{"key",keys.tab},{"key",keys.f},{"key",keys.q}})
assert(#errors==1 and not files[settingsPath] and files[settingsPath..".previous"])
failPromotion=false
run({{"key",keys.tab},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua")

-- An older launcher leaves a future settings version intact.
files[settingsPath]=textutils.serializeJSON({version=2,favorites={}})
local future=files[settingsPath]
run({{"key",keys.f},{"key",keys.q}})
assert(#errors==1 and files[settingsPath]==future)
width,height=72,17
run({
  {"monitor_touch","display",3,8},
  {"monitor_touch","display",26,4},
  {"monitor_touch","display",3,7},
  {"monitor_touch","display",52,5},
  {"monitor_touch","display",72,17},
}, "display")
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua")
assert(displayText:find("Energy",1,true))
assert(displayText:find("Connect a matching energy peripheral",1,true))
run({{"key",keys.right},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua")
-- Exercise the complete registry on the terminal and an attached monitor.
read=function()return "" end
write=function()end
local apps=dofile("atm10/lib/registry.lua").apps
assert(#apps==50)
peripheral.getNames=function() return {"display","test","sensor","energy","miner"} end
peripheral.getType=function(name)
    if name=="test" then return "me_bridge","colony_integrator","powah","mekanism" end
    return ({display="monitor",sensor="block_reader",energy="energy_detector",miner="digitalMiner"})[name]
end
peripheral.getMethods=function()return {"getState","isRunning","getToMine","getTransferRate","getBlockState","getCraftableItems","getCitizenCount","getChemicals","pushItems","chunkAnalyze","getDimension","getItems","getNumberOfControlRods","getFuelAmount","getReactorInfo","getRequests","list","getStationName","isTrainPresent"} end
for i,app in ipairs(apps) do
  for _,attached in ipairs({true,false}) do
    local events={}
    for j=2,i do events[#events+1]={"key",keys.right} end
    events[#events+1]={"key",keys.enter}
    if app.mode=="storage" or app.mode=="stock" or app.mode=="restock" or app.mode=="inventory" then events[#events+1]={"key",keys.enter} end
    events[#events+1]={"key",keys.q}
    local ok,err=pcall(run,events,attached and "display" or nil)
    assert(ok,app.id.." "..tostring(err))
    assert(#launches==1 and launches[1][1]=="atm10/"..app.path,app.id.." "..displayText:sub(-120))
    if app.mode=="worksite" or app.mode=="intelligence" or app.mode=="connected" then
      assert(launches[1][2]==(attached and "display" or "") and launches[1][3]==app.id)
    end
  end
end
os.pullEvent=realPull
print("Launcher navigation, availability, and preference recovery checks passed")
