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

local function receive()
  while true do
    local sender,body=rednet.receive(fleet.protocol)
    if labels[sender] then
      local message=fleet.decode(body)
      if message then reports[sender]={time=os.epoch("utc"),message=message} end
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
      if data.job and data.job~="" then rows[#rows+1]=UI.row("Job",data.progress==100 and data.job.." DONE" or data.job) end
      if data.progress then rows[#rows+1]=UI.gauge("Progress",data.progress,100) end
    end
    if report and report.message.location and report.message.location~="" then
      rows[#rows+1]=UI.row("Last location",report.message.location)
    end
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
