-- IGS Control Suite | opt-in background services
local action=(...) or "status"
local program=shell.getRunningProgram()
local root=fs.getDir(program)
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local guard=dofile(fs.combine(root,"lib/write-guard.lua"))
local station="/igs-control-data/services.json"
local store=dofile(fs.combine(root,"lib/state.lua"))
local protocol="igs_services_stop"
local modules=dofile(fs.combine(root,"lib/registry.lua")).services

if action=="stop" then
  if os._igsServices then os.queueEvent(protocol);print("Stopping IGS services")
  else print("IGS services are stopped") end
  return
elseif action=="status" then
  if not os._igsServices then print("IGS services are stopped") end
  for _,module in ipairs(modules) do
    local entry=UI.serviceHealth(module[1])
    if entry.present then
      local stamp=entry.age and (entry.age.."s ago") or "no sample"
      local detail=entry.detail and entry.detail~="Running" and (" | "..entry.detail) or ""
      local binding=entry.binding and (" | "..entry.binding) or ""
      print(module[1]..": "..entry.label.." | "..stamp..binding..detail)
    end
  end
  for _,line in ipairs(guard.status()) do print(line) end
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
    assert(fs.exists(fs.combine(root,module[2])),"Worker missing from profile: "..id)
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
local group=guard.group()
local function worker(module)
  local id,relative=module[1],module[2]
  local spec=settings.services[id]
  local status=running[id]
  local path=fs.combine(root,relative)
  local panel=fs.combine(root,"lib/panel.lua")
  local headless=setmetatable({}, {__index=UI})
  local function report(message) status.status=tostring(message):sub(1,120) end
  local failures=0
  local function delay()
    failures=math.min(6,failures+1)
    return math.min(600,math.max(5,tonumber(settings.retrySeconds) or 30)*2^(failures-1))
  end
  local function publish(rows,interval,fault)
    status.interval=interval or 10
    if type(rows)~="table" or fault then
      local problem=fault or "Worker did not return rows"
      if status.phase~="fault" or status.status~=problem then pcall(store.log,id,problem) end
      status.phase="fault"
      report(problem)
      return
    end
    failures=0
    status.rows,status.updated=rows,os.epoch("utc")
    status.phase="running"
    report("Running")
  end
  function headless.loop(_,_,collect,interval)
    while true do
      local ok,rows,fault=pcall(collect)
      publish(ok and rows or nil,interval,not ok and tostring(rows) or fault)
      sleep(status.phase=="fault" and delay() or interval or 10)
    end
  end
  local env=setmetatable({
    shell=setmetatable({getRunningProgram=function() return path end},{__index=shell}),
    dofile=function(file)
      if file==panel then return headless end
      return dofile(file)
    end,
    IGS_SERVICE=true,
    IGS_AUTOMATION_GROUP=group,
    IGS_SERVICE_SAMPLE=publish,
    print=report,
    printError=report,
  },{__index=_ENV})
  while true do
    status.phase="starting"
    report("Starting")
    local ok,err=pcall(function()
      local run=assert(loadfile(path,"t",env))
      if id=="restock" then run(spec.bridge,"")
      elseif id=="colony" then run("","--service")
      else run("") end
    end)
    guard.finishGroup(group,id)
    status.phase="fault"
    local wait=delay()
    report(ok and "Exited. Retrying in "..wait.."s" or err)
    sleep(wait)
  end
end

local function waitForStop()
  while true do
    local event=os.pullEventRaw()
    if event==protocol or event=="terminate" then
      group.closing=true
      if event==protocol and guard.inFlight(group) then
        -- Allow an already-started write to finish. No new cycle can acquire.
        local deadline=os.startTimer(5)
        while guard.inFlight(group) do
          local nextEvent,id=os.pullEventRaw()
          if nextEvent=="terminate" or (nextEvent=="timer" and id==deadline) then break end
        end
        os.cancelTimer(deadline)
      end
      return
    end
  end
end

local tasks={waitForStop}
for _,module in ipairs(selected) do
  local entry=module
  local spec=settings.services[entry[1]]
  running[entry[1]]={status="Starting",phase="starting",config=entry[3],
    binding=entry[1]=="restock" and spec.bridge or nil}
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
-- An interrupted, still-running Lua write is not known to have failed safely.
guard.finishGroup(group)
os._igsServices=nil
os._igsNetwork=nil
os._igsAlarm=nil
if os._igsOpenedModem then
  pcall(rednet.close,os._igsOpenedModem)
  os._igsOpenedModem=nil
end
if not ok then error(err,0) end
