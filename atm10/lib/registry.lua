local R = {version = "0.8.0"}

local function hasType(device, ...)
  for _, kind in ipairs({...}) do
    if device.types[kind] then return true end
  end
  return false
end

local function storage(device)
  return device.methods.getItems or device.methods.listItems
end

local function meBridge(device)
  return hasType(device, "me_bridge", "meBridge")
end

function R.energyMeter(device)
  return device.types.energy_detector and device.methods.getTransferRate
end

function R.power(device, profile)
  local key, m = device.key, device.methods
  local powah = key:find("powah", 1, true) or key:find("uraninite_reactor", 1, true)
  local fission = m.getDamagePercent and m.getActualBurnRate
  local fusion = key:find("fusion", 1, true)
  local induction = key:find("induction", 1, true)
  local turbine = key:find("turbine", 1, true)
  local process = m.getBoilRate or m.getProcessRate and m.getCoils or m.getActiveSolars and m.getProductionAmount
  if profile == "powah" then return powah end
  if profile == "mekanism" then
    return process or fission or fusion or induction or turbine or key:find("mekanism", 1, true)
  end
  return process or m.getPressure or powah or fission or fusion or induction or turbine
    or R.energyMeter(device) or (m.getEnergy and (m.getEnergyCapacity or m.getMaxEnergy))
end

-- AP detectors share a getter name, but represent three different quantities.
function R.flowKind(device)
  if not device.methods.getTransferRate then return nil end
  local t=device.types
  local fluid,chemical,energy=t.fluid_detector,t.gas_detector,t.energy_detector
  if fluid then return not chemical and not energy and "fluid" or nil end
  if chemical then return not energy and "chemical" or nil end
  if energy then return "energy" end
end

function R.flowCount(value)
  if type(value)=="number" and value>=0 and value<=9007199254740991 and value%1==0 then return value end
end

-- Match the peripheral type, not the modem name. Never probe by calling a machine.
function R.worksite(device)
  local t, m = device.types, device.methods
  if t.digitalMiner and m.getState and m.getToMine and m.isRunning then return "miner", "miner" end
  local flow=R.flowKind(device)
  if flow then return "flow",flow end
  if t.block_reader and m.getBlockState then return "sensors", "block" end
  if t.environment_detector and m.getDimension and m.getBiome then return "sensors", "environment" end
end

function R.createDevice(device)
  local m=device.methods
  if m.getStationName and m.isTrainPresent then return "station" end
  for kind in pairs(device.types) do
    local lower=kind:lower()
    if lower=="create_speedometer" and m.getSpeed then return "speed" end
    if lower=="create_stressometer" and m.getStress and m.getStressCapacity then return "stress" end
  end
end

local function requirement(message, matches)
  return {message = message, matches = matches}
end

local inventory = requirement("Connect an exposed inventory", function(d) return d.methods.list end)
local bridge = requirement("Connect a bridge with getItems or listItems", storage)

-- Worker paths and configuration are shared by the supervisor and readiness panel.
R.services = {
  {"alerts","alerts.lua","/igs-control-data/alerts.json"},
  {"history","history.lua","/igs-control-data/history.json"},
  {"restock","stockpile/restock.lua","/igs-control-data/restock.json"},
  {"orb","orb-automation.lua","/igs-control-data/orb.json"},
  {"colony","colony-exporter/exporter.lua","/igs-control-data/colony.json"},
  {"network","network.lua","/igs-control-data/network.json"},
  {"operations","observer.lua","/igs-control-data/connected.json"},
}

R.apps = {
  {id="center", name="IGS Control Center", category="System Tools", path="control-center.lua"},
  {id="diagnostics", name="IGS Diagnostics", category="System Tools", path="diagnostics.lua"},
  {id="energy", name="IGS Energy", category="Energy", path="power-monitor.lua", mode="power", profile="all"},
  {id="powah", name="IGS Powah", category="Energy", path="power-monitor.lua", mode="power", profile="powah"},
  {id="mekanism", name="IGS Mekanism", category="Energy", path="power-monitor.lua", mode="power", profile="mekanism"},
  {id="storage", name="IGS Storage", category="Storage", path="storage-browser.lua", mode="storage", requirements={bridge}},
  {id="ae2", name="IGS Storage | AE2", category="Storage", path="ae2-monitor/monitor.lua", mode="ae2",
    requirements={requirement("Connect an AE2 ME Bridge", meBridge)}},
  {id="stockpile", name="IGS Stockpile", category="Automation", path="stockpile/preview.lua", mode="stock", requirements={bridge}},
  {id="colony", name="IGS Colony", category="Automation", path="colony-exporter/exporter.lua", mode="colony",
    requirements={
      requirement("Connect a readable ME Bridge", function(d)
        return meBridge(d) and (d.methods.getItems or d.methods.listItems)
      end),
      requirement("Connect a Colony Integrator with getRequests", function(d)
        return hasType(d, "colony_integrator", "colonyIntegrator") and d.methods.getRequests
      end)
    }},
  {id="scada", name="IGS Mekanism SCADA", category="Reactors", path="scada/monitor.lua"},
  {id="reactor", name="IGS Reactor", category="Reactors", path="extreme-reactors/monitor.lua",
    requirements={requirement("Connect an Extreme Reactors computer port", function(d)
      local m = d.methods
      return (m.getNumberOfControlRods and m.getFuelAmount)
        or (m.getRotorSpeed and m.getEnergyProducedLastTick)
    end)}},
  {id="draconic", name="IGS Draconic", category="Reactors", path="draconic-monitor/monitor.lua",
    requirements={requirement("Connect a device with getReactorInfo", function(d) return d.methods.getReactorInfo end)}},
  {id="orb", name="IGS Powah | Orb Inventory", category="Resource Production", path="inventory-monitor.lua", mode="inventory", requirements={inventory}},
  {id="apiary", name="IGS Apiary | Output", category="Resource Production", path="inventory-monitor.lua", mode="inventory", requirements={inventory}},
  {id="inventory", name="IGS Inventory", category="Resource Production", path="inventory-monitor.lua", mode="inventory", requirements={inventory}},
  {id="restock", name="IGS Stockpile Restock", category="Automation", path="stockpile/restock.lua", mode="restock", requirements={bridge}},
  {id="fluids", name="IGS Fluid Inventory", category="Storage", path="fluids.lua"},
  {id="alerts", name="IGS Factory Alerts", category="System Tools", path="alerts.lua"},
  {id="coverage", name="IGS Coverage", category="System Tools", path="coverage.lua"},
  {id="miner", name="IGS Digital Miner", category="Resource Production", path="worksite.lua", mode="worksite",
    requirements={requirement("Connect a Mekanism Digital Miner", function(d) return R.worksite(d)=="miner" end)}},
  {id="flow", name="IGS Flow Meters", category="Resource Production", path="worksite.lua", mode="worksite",
    requirements={requirement("Connect an AP Fluid, Gas or Energy Detector", function(d) return R.worksite(d)=="flow" end)}},
  {id="sensors", name="IGS Site Sensors", category="System Tools", path="worksite.lua", mode="worksite",
    requirements={requirement("Connect a Block Reader or Environment Detector", function(d) return R.worksite(d)=="sensors" end)}},
  {id="create", name="IGS Create", category="Resource Production", path="create-monitor.lua",
    requirements={requirement("Connect a Create station or gauge", R.createDevice)}},
  {id="orbAutomation", name="IGS Powah Orb Automation", category="Automation", path="orb-automation.lua"},
  {id="history", name="IGS Factory History", category="Energy", path="history.lua"},
  {id="fleet", name="IGS Turtle Fleet", category="System Tools", path="fleet/monitor.lua"},
  {id="media", name="IGS Media Room", category="Media", path="media.lua"},
}

local function add(id,name,category,method)
  local requirements
  if method then
    requirements={requirement("Connect a device with "..method,function(d) return d.methods[method] end)}
  end
  R.apps[#R.apps+1]={id=id,name="IGS "..name,category=category,path="intelligence.lua",
    mode="intelligence",requirements=requirements}
end
add("town","Colony Manager","System Tools","getCitizenCount")
add("craft","Crafting Center","Automation","getCraftableItems")
add("chemicals","Chemical Inventory","Storage","getChemicals")
add("grid","Power Grid","Energy")
add("analytics","Production Analytics","Resource Production")
add("maintenance","Maintenance Center","System Tools")
add("logistics","Logistics Center","Automation","pushItems")
add("geo","Geo Scanner","Resource Production","chunkAnalyze")
add("environment","Environment Station","System Tools","getDimension")
add("planner","Factory Planner","Resource Production")

for _,entry in ipairs({
  {"oritech","Oritech Observatory","Energy"},
  {"network","Network Center","System Tools"},{"command","Factory Command Center","System Tools"},
  {"scheduler","Task Scheduler","Automation"},{"production","Production Manager","Resource Production"},
  {"forecast","Resource Forecasting","Resource Production"},{"redstone","Redstone Controller","Automation"},
  {"security","Security Center","System Tools"},{"backup","Backup Manager","System Tools"},
  {"machines","Machine Monitor","Resource Production"},{"pocket","Pocket Companion","System Tools"},
  {"warehouse","Warehouse Manager","Storage"},{"room","Reactor Control Room","Reactors"},
}) do
  R.apps[#R.apps+1]={id=entry[1],name="IGS "..entry[2],category=entry[3],path="connected.lua",mode="connected"}
end

function R.installed(root)
  local path=fs.combine(root,".profile")
  if not fs.exists(path) then return end
  local f=assert(fs.open(path,"r"))
  local profile=f.readAll();f.close()
  local wanted=profile:match("^custom:") and dofile(fs.combine(root,"lib/profiles.lua")).custom(profile)
  local skip=profile=="monitoring" and {craft=true,logistics=true,scheduler=true,redstone=true,production=true}
    or profile=="colony" and {craft=true,logistics=true,grid=true,chemicals=true,analytics=true,geo=true,environment=true}
    or {}
  for i=#R.apps,1,-1 do
    local app=R.apps[i]
    local hidden=profile=="pocket" and app.mode=="connected" and app.id~="network" and app.id~="security" and app.id~="pocket"
    if hidden or wanted and not wanted[app.id] or skip[R.apps[i].id] or not fs.exists(fs.combine(root,R.apps[i].path)) then table.remove(R.apps,i) end
  end
end

function R.describe(name)
  local kinds={peripheral.getType(name)}
  if not kinds[1] then return nil end
  local device={name=name,types={},methods={},key=(name.." "..table.concat(kinds," ")):lower()}
  for _,kind in ipairs(kinds) do device.types[kind]=true end
  for _,method in ipairs(peripheral.getMethods(name) or {}) do device.methods[method]=true end
  return device
end

function R.scan()
  local devices = {}
  for _, name in ipairs(peripheral.getNames()) do
    local device=R.describe(name)
    if device then devices[#devices+1]=device end
  end
  table.sort(devices, function(a, b) return a.name < b.name end)
  return devices
end

function R.candidates(devices, matches)
  local names = {}
  for _, device in ipairs(devices) do
    if matches(device) then names[#names+1] = device.name end
  end
  return names
end

function R.unavailable(app, root, devices)
  local path = fs.combine(root, app.path)
  if not fs.exists(path) or fs.isDir(path) then return "Missing file: "..app.path end
  for _, rule in ipairs(app.requirements or {}) do
    if #R.candidates(devices, rule.matches) == 0 then return rule.message end
  end
  if app.profile and #R.candidates(devices, function(d) return R.power(d, app.profile) end) == 0 then
    return "Connect a matching energy peripheral"
  end
end

return R
