-- Required Lua files for each optional profile. All profiles carry notices and templates.
local common={
  ["launcher.lua"]=true,["operations.lua"]=true,["diagnostics.lua"]=true,
  ["setup.lua"]=true,["control-center.lua"]=true,["coverage.lua"]=true,
  ["alert-settings.lua"]=true,["services.lua"]=true,
}
local groups={
  minimal={},
  pocket={"connected.lua","network.lua"},
  connected={"connected.lua","network.lua","observer.lua","history.lua","alerts.lua","intelligence.lua","stockpile/restock.lua"},
  media={"media.lua"},
  monitoring={"connected.lua","observer.lua","network.lua","alerts.lua","history.lua","fluids.lua","power-monitor.lua","ae2-monitor/monitor.lua",
    "storage-browser.lua","scada/monitor.lua","extreme-reactors/monitor.lua","draconic-monitor/monitor.lua",
    "inventory-monitor.lua","create-monitor.lua","worksite.lua","fleet/monitor.lua","fleet/protocol.lua",
    "fleet/agent.lua","intelligence.lua"},
  automation={"connected.lua","observer.lua","network.lua","alerts.lua","history.lua","stockpile/restock.lua","stockpile/preview.lua","orb-automation.lua",
    "storage-browser.lua","inventory-monitor.lua","intelligence.lua"},
  colony={"colony-exporter/exporter.lua","storage-browser.lua","alerts.lua","intelligence.lua"},
}
local catalog={
  oritech="connected.lua",
  center="control-center.lua",
  diagnostics="diagnostics.lua",
  energy="power-monitor.lua",
  powah="power-monitor.lua",
  mekanism="power-monitor.lua",
  storage="storage-browser.lua",
  ae2="ae2-monitor/monitor.lua",
  stockpile="stockpile/preview.lua",
  colony="colony-exporter/exporter.lua",
  scada="scada/monitor.lua",
  reactor="extreme-reactors/monitor.lua",
  draconic="draconic-monitor/monitor.lua",
  orb="inventory-monitor.lua",
  apiary="inventory-monitor.lua",
  inventory="inventory-monitor.lua",
  restock="stockpile/restock.lua",
  fluids="fluids.lua",
  alerts="alerts.lua",
  coverage="coverage.lua",
  miner="worksite.lua",
  flow="worksite.lua",
  sensors="worksite.lua",
  create="create-monitor.lua",
  orbAutomation="orb-automation.lua",
  history="history.lua",
  fleet="fleet/monitor.lua",
  media="media.lua",
  town="intelligence.lua",
  craft="intelligence.lua",
  chemicals="intelligence.lua",
  grid="intelligence.lua",
  analytics="intelligence.lua",
  maintenance="intelligence.lua",
  logistics="intelligence.lua",
  geo="intelligence.lua",
  environment="intelligence.lua",
  planner="intelligence.lua",
  network="connected.lua",
  command="connected.lua",
  scheduler="connected.lua",
  production="connected.lua",
  forecast="connected.lua",
  redstone="connected.lua",
  security="connected.lua",
  backup="connected.lua",
  machines="connected.lua",
  pocket="connected.lua",
  warehouse="connected.lua",
  room="connected.lua",
}
local deps={
  oritech={"observer.lua"},
  fleet={"fleet/protocol.lua","fleet/agent.lua"},
  scheduler={"observer.lua","stockpile/restock.lua"},
  production={"stockpile/restock.lua"},machines={"observer.lua"},
  maintenance={"observer.lua"},forecast={"history.lua"},analytics={"history.lua"},
  network={"network.lua"},command={"network.lua"},pocket={"network.lua"},
}
local function custom(profile)
  local wanted={center=true,diagnostics=true,coverage=true}
  local paths={}
  local ids=profile:match("^custom:([%w,]+)$")
  assert(ids and #ids<=480,"Use custom:app,app")
  for id in ids:gmatch("%w+") do
    paths[assert(catalog[id],"Unknown app "..id)]=true
    wanted[id]=true
    for _,p in ipairs(deps[id] or {}) do paths[p]=true end
  end
  if paths["network.lua"] then paths["connected.lua"]=true;wanted.security=true end
  if paths["stockpile/restock.lua"] then wanted.restock=true end
  if paths["history.lua"] then wanted.history=true end
  return wanted,paths
end
local function includes(profile,file)
  if profile:match("^custom:") then
    local _,paths=custom(profile)
    return common[file] or file:match("^lib/") or not file:match("%.lua$") or paths[file]
  end
  if profile=="complete" or common[file] or file:match("^lib/") or not file:match("%.lua$") then return true end
  for _,name in ipairs(assert(groups[profile],"Unknown profile")) do if name==file then return true end end
  return false
end
return {groups=groups,includes=includes,catalog=catalog,custom=custom}
