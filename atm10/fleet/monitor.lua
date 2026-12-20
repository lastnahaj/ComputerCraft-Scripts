-- IGS Control Suite | status dashboard for reporting turtles
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/fleet.json"
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local fleet=dofile(fs.combine(root,"fleet/protocol.lua"))

local function setup(message)
  UI.loop("Turtle Fleet",monitor,function()
    return {UI.heading("Fleet setup"),{message,colors.orange}}
  end,5,{status="Status monitor"})
end

local settings,err=config.read(path)
if not settings then setup(err);return end
if type(settings.turtles)~="table" then setup("Set a map of turtle IDs to labels");return end
local labels,order={},{}
for key,value in pairs(settings.turtles) do
  local id=tonumber(key)
  local label=fleet.text(value,32)
  if not fleet.whole(id,2147483647) or tostring(id)~=key or not label or label=="" then
    setup("Each turtle needs a computer ID and a label");return
  end
  labels[id]=label
  order[#order+1]=id
end
if #order<1 or #order>64 then setup("Configure 1 to 64 turtles");return end
table.sort(order)

local opened,close=pcall(fleet.open,settings.modem)
if not opened then setup(tostring(close));return end
local reports={}
local history={}
local store=dofile(fs.combine(root,"lib/state.lua"))
local file="/igs-control-data/missions.json"
if fs.exists and fs.exists(file) then history=assert(store.read(file)) end

local function receive()
  while true do
    local sender,body=rednet.receive(fleet.protocol)
    if labels[sender] then
      local message=fleet.decode(body)
      if message then
        local prev,now=reports[sender],os.epoch("utc")
        local report={time=now,message=message}
        if prev and now>prev.time and now-prev.time<=35000 and type(message.fuel)=="number" and type(prev.message.fuel)=="number" and prev.message.fuel>message.fuel then
          report.minutes=(now-prev.time)*message.fuel/(prev.message.fuel-message.fuel)/60000
        end
        if message.job and (not prev or prev.message.job~=message.job or message.progress==100 and prev.message.progress~=100) then
          table.insert(history,1,{id=sender,time=now,job=message.job,progress=message.progress})
          history[33]=nil
          pcall(store.write,file,history)
        end
        reports[sender]=report
      end
    end
  end
end

local function collect()
  local rows={}
  local now=os.epoch("utc")
  for _,id in ipairs(order) do
    local report=reports[id]
    rows[#rows+1]=UI.heading(labels[id].." | #"..id)
    if not report then rows[#rows+1]=UI.row("Link","No reports",colors.orange)
    elseif now-report.time>fleet.stale*1000 then rows[#rows+1]=UI.row("Link","Offline",colors.orange)
    else
      local data=report.message
      rows[#rows+1]=UI.row("Link","Online",colors.lime)
      local low=type(data.fuel)=="number" and data.fuel<(tonumber(settings.lowFuel) or 200)
      rows[#rows+1]=UI.row("Fuel",low and data.fuel.." LOW" or data.fuel,low and colors.orange)
      rows[#rows+1]=UI.row("Inventory slots",data.slots.."/16")
      if data.items then rows[#rows+1]=UI.row("Item count",data.items) end
      if report.minutes then rows[#rows+1]=UI.row("Fuel minutes (est)",("%.1f"):format(report.minutes)) end
      if data.job and data.job~="" then rows[#rows+1]=UI.row("Job",data.progress==100 and data.job.." DONE" or data.job) end
      if data.progress then rows[#rows+1]=UI.gauge("Progress",data.progress,100) end
    end
    if report and report.message.location and report.message.location~="" then
      rows[#rows+1]=UI.row("Last location",report.message.location)
    end
  end
  for _,e in ipairs(history) do
    rows[#rows+1]=UI.row(os.date("!%H:%M",e.time/1000).." #"..e.id,e.job..(e.progress==100 and " DONE" or ""))
  end
  return rows
end

local ok,reason=pcall(function()
  parallel.waitForAny(receive,function()
    UI.loop("Turtle Fleet",monitor,collect,5,{status="Status monitor"})
  end)
end)
pcall(close)
if not ok then error(reason,0) end
