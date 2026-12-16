-- IGS Control Suite | retained power and production inventory trends
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/history.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local store=dofile(fs.combine(root,"lib/state.lua"))
local statePath="/igs-control-data/history-state.json"
local nextSample=0

local function finite(value)
  return type(value)=="number" and value==value and math.abs(value)<math.huge
end

local function sample(channel)
  local name=channel.peripheral
  if channel.kind=="transfer" then
    if not peripheral.hasType(name,"energy_detector") then return nil end
    return UI.call(name,"getTransferRate")
  elseif channel.kind=="energy" then
    return UI.call(name,"getEnergy")
  end
  local items=UI.call(name,"list")
  if type(items)~="table" then return nil end
  local total=0
  for _,item in pairs(items) do
    if type(item)~="table" or not config.item(item.name) or not config.amount(item.count) then return nil end
    if item.name==channel.item then total=total+item.count end
  end
  return total
end

local function summarize(points)
  local low,high=math.huge,-math.huge
  for _,point in ipairs(points) do low=math.min(low,point.value);high=math.max(high,point.value) end
  local glyphs="._:-=+*#%@"
  local graph={}
  local spread=high-low
  for i=math.max(1,#points-29),#points do
    local value=points[i].value
    local index=spread>0 and math.floor((value-low)/spread*(#glyphs-1))+1 or 5
    graph[#graph+1]=glyphs:sub(index,index)
  end
  return table.concat(graph),low,high
end

local function collect()
  local settings,err=config.read(path)
  if not settings then return {UI.heading("History setup"),{err,colors.orange}},err end
  if type(settings.channels)~="table" or #settings.channels<1 or #settings.channels>12 then
    return {{"Configure 1 to 12 channels",colors.orange}},"Configure 1 to 12 channels"
  end
  local ids={}
  for _,channel in ipairs(settings.channels) do
    if type(channel)~="table" or type(channel.id)~="string" or not channel.id:match("^[%w_-]+$") or ids[channel.id]
        or type(channel.peripheral)~="string" or channel.peripheral==""
        or (channel.kind~="energy" and channel.kind~="transfer" and channel.kind~="item")
        or (channel.kind=="item" and not config.item(channel.item)) then return {{"Invalid history channel",colors.orange}},"Invalid history channel" end
    ids[channel.id]=true
  end
  local now=os.epoch("utc")
  local state,stateError=store.read(statePath)
  if not state then return {{stateError,colors.orange}},stateError end
  local rows,updated={},{}
  local shouldSample=now>=nextSample
  local anyReading=false
  if shouldSample then nextSample=now+30000 end
  for _,channel in ipairs(settings.channels) do
    local id=channel.id
    local signature=table.concat({channel.kind,channel.peripheral,channel.item or ""},"|")
    local saved=state[id]
    if type(saved)~="table" or saved.signature~=signature or type(saved.samples)~="table" then
      saved={signature=signature,samples={}}
    end
    local points={}
    for _,point in ipairs(saved.samples) do
      if type(point)=="table" and finite(point.time) and finite(point.value) then points[#points+1]=point end
    end
    local reading
    if shouldSample then
      reading=sample(channel)
      if finite(reading) and reading>=0 then
        points[#points+1]={time=now,value=reading}
        anyReading=true
      end
    end
    while #points>120 do table.remove(points,1) end
    saved.samples=points
    updated[id]=saved
    rows[#rows+1]=UI.heading(id)
    if shouldSample and (not finite(reading) or reading<0) then rows[#rows+1]={"Current sample unavailable",colors.orange} end
    if #points>0 then
      local latest=points[#points]
      local unit=channel.kind=="transfer" and " FE/t" or channel.kind=="energy" and " native" or " items"
      rows[#rows+1]=UI.row("Last sample",UI.value(latest.value)..unit)
      if #points>=2 then
        local graph,low,high=summarize(points)
        rows[#rows+1]={graph,colors.cyan}
        rows[#rows+1]=UI.row("Retention range",UI.value(low).." to "..UI.value(high))
        local previous=points[#points-1]
        if channel.kind=="item" and latest.time>previous.time then
          rows[#rows+1]=UI.row("Net inventory change/s",(latest.value-previous.value)*1000/(latest.time-previous.time))
        end
      end
    else rows[#rows+1]={"Waiting for a valid sample",colors.lightGray} end
  end
  if shouldSample then store.write(statePath,updated) end
  return rows,shouldSample and not anyReading and "All trend channels unavailable" or nil
end

UI.loop("Factory History",monitor,collect,30,{status="Saved trends",service="history",serviceConfig=path})
