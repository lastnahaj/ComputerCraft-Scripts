-- IGS Control Suite | opt-in background services
local action=(...) or "status"
local program=shell.getRunningProgram()
local root=fs.getDir(program)
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local station="/igs-control-data/services.json"
local protocol="igs_services_stop"
local modules={
  {"alerts","alerts.lua"},
  {"history","history.lua"},
  {"restock","stockpile/restock.lua"},
  {"orb","orb-automation.lua"},
  {"colony","colony-exporter/exporter.lua"},
}

if action=="stop" then
  if os._igsServices then os.queueEvent(protocol);print("Stopping IGS services")
  else print("IGS services are stopped") end
  return
elseif action=="status" then
  if not os._igsServices then print("IGS services are stopped");return end
  for _,module in ipairs(modules) do
    local entry=os._igsServices[module[1]]
    if entry then print(module[1]..": "..entry.status) end
  end
  return
end

assert(action=="start" or action=="worker" or action=="headless","Usage: services <start|stop|status|headless>")
if os._igsServices then print("IGS services are already running");return end
local settings,problem=config.read(station)
assert(settings,problem)
assert(type(settings.services)=="table","Configure a services map")
if settings.enabled~=true then print("IGS services are disabled in "..station);return end
local selected={}
for _,module in ipairs(modules) do
  local id=module[1]
  local spec=settings.services[id]
  if type(spec)=="table" and spec.enabled==true then
    if id=="restock" then assert(type(spec.bridge)=="string" and spec.bridge~="","Set the restock bridge name") end
    selected[#selected+1]=module
  end
end
assert(#selected>0,"Enable at least one service")

if action=="start" and shell.openTab then
  local tab=shell.openTab(program,"worker")
  if multishell and tab then multishell.setTitle(tab,"IGS Services") end
  return
end

local running={}
local function worker(module)
  local id,relative=module[1],module[2]
  local spec=settings.services[id]
  local status=running[id]
  local path=fs.combine(root,relative)
  local panel=fs.combine(root,"lib/panel.lua")
  local headless=setmetatable({}, {__index=UI})
  local function report(message) status.status=tostring(message):sub(1,120) end
  function headless.loop(_,_,collect,interval)
    while true do
      local ok,rows=pcall(collect)
      if ok then
        status.rows=rows
        status.updated=os.epoch("utc")
        report("Running")
      else
        report(rows)
      end
      sleep(interval or 10)
    end
  end
  local env=setmetatable({
    shell=setmetatable({getRunningProgram=function() return path end},{__index=shell}),
    dofile=function(file)
      if file==panel then return headless end
      return dofile(file)
    end,
    IGS_SERVICE=true,
    print=report,
    printError=report,
  },{__index=_ENV})
  while true do
    report("Starting")
    local ok,err=pcall(function()
      local run=assert(loadfile(path,"t",env))
      if id=="restock" then run(spec.bridge,"")
      elseif id=="colony" then run("","--service")
      else run("") end
    end)
    report(ok and "Exited. Retrying in 30s" or err)
    sleep(30)
  end
end

local function waitForStop()
  while true do
    local event=os.pullEventRaw()
    if event==protocol or event=="terminate" then return end
  end
end

local tasks={waitForStop}
for _,module in ipairs(selected) do
  local entry=module
  running[entry[1]]={status="Starting"}
  tasks[#tasks+1]=function() worker(entry) end
end
if action=="start" then
  tasks[#tasks+1]=function()
    local display=type(settings.monitor)=="string" and settings.monitor or ""
    shell.run(fs.combine(root,"launcher.lua"),display)
  end
end

os._igsServices=running
print("IGS services running")
local ok,err=pcall(parallel.waitForAny,table.unpack(tasks))
os._igsServices=nil
if not ok then error(err,0) end
