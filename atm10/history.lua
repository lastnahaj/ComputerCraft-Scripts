-- IGS Control Suite | retained power and production inventory trends
-- Copyright © 2026 Infinite Gaming Servers
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/history.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local store=dofile(fs.combine(root,"lib/state.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))
local statePath="/igs-control-data/history-state.json"
local intervalMs,staleMs,retain=30000,65000,120
local nextSample=0
local observations={}
local flows={["fluid-flow"]={kind="fluid",unit="mB/t"},
             ["chemical-flow"]={kind="chemical",unit="native units/t"}}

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
  if channel.kind=="chemical-stock" then
    local list=UI.call(name,"getChemicals",{})
    if type(list)~="table" then return end
    local total=0
    for _,entry in pairs(list) do
      if not config.item(entry.name) or not config.amount(entry.amount) then return end
      if channel.item==entry.name then total=total+entry.amount end
    end
    return total
  end
  if channel.kind=="fluid-stock" then
    local tanks=UI.call(name,"tanks")
    if type(tanks)~="table" then return end
    local total=0
    for _,t in pairs(tanks) do
      if not config.amount(t.amount) then return end
      if t.name==channel.item then total=total+t.amount end
    end
    return total
  end
  local items=UI.call(name,"list")
  if items==nil and channel.kind=="item" then
    local counts=dofile(fs.combine(root,"lib/storage.lua")).snapshot(UI,name,true)
    if counts then return counts[channel.item] or 0 end
  end
  if type(items)~="table" then return nil end
  local total=0
  for _,item in pairs(items) do
    if type(item)~="table" or not config.item(item.name) or not config.amount(item.count) then return nil end
    if item.name==channel.item then total=total+item.count end
  end
  return total
end

local function flowObservation(channel,kind,now,poll,previous)
  local name=channel.peripheral
  local device=registry.describe(name)
  if not device then return {message="Detector offline"} end
  if registry.flowKind(device)~=kind then return {message="Wrong detector or API"} end
  if not poll then return previous or {message="Waiting for next sample"} end
  local raw,err=UI.call(name,"getTransferRate")
  local value=registry.flowCount(raw)
  if value~=nil then return {time=now,value=value} end
  if not peripheral.isPresent(name) then return {message="Detector offline"} end
  return {message=raw==nil and err and "Detector read failed" or "Invalid or missing reading"}
end

local function savedAge(point,now)
  local elapsed=now-point.time
  if elapsed<0 then return "clock changed" end
  return (elapsed>staleMs and "stale, " or "")..math.floor(elapsed/1000).."s ago"
end

local function ageRow(point,now)
  local row=UI.row("Sample age",savedAge(point,now))
  row.flowTime=point.time
  return row
end

-- Supervisors keep the last good rows after a fault. Never label an old sample
-- as current just because the foreground opened while the worker was failing.
local function serviceView(rows,health)
  local now=os.epoch("utc")
  for i,row in ipairs(rows) do
    if row.flowUnit and health.label~="Running" then
      rows[i]=UI.row("Last valid "..row.flowUnit,row.display)
    elseif row.flowTime then
      rows[i]=ageRow({time=row.flowTime},now)
    end
  end
  return rows
end

local function summarize(points,flow)
  local low,high=math.huge,-math.huge
  for _,point in ipairs(points) do low=math.min(low,point.value);high=math.max(high,point.value) end
  local glyphs="._:-=+*#%@"
  local graph={}
  local spread=high-low
  local first=math.max(1,#points-29)
  for i=first,#points do
    local point=points[i]
    if flow and i>first and (point.time<points[i-1].time or point.time-points[i-1].time>intervalMs+5000) then
      graph[#graph+1]="|"
    end
    local index=spread>0 and math.floor((point.value-low)/spread*(#glyphs-1))+1 or 5
    graph[#graph+1]=glyphs:sub(index,index)
  end
  return table.concat(graph):sub(-30),low,high
end

local function collect()
  local settings,err=config.read(path)
  if not settings then return {UI.heading("History setup"),{err,colors.orange}},err end
  if type(settings.channels)~="table" or #settings.channels<1 or #settings.channels>12 then
    return {{"Configure 1 to 12 channels",colors.orange}},"Configure 1 to 12 channels"
  end
  retain=settings.retain or 120
  if not config.amount(retain) or retain<2 or retain>720 then
    return {{"Keep 2 to 720 samples",colors.orange}},"Invalid retention"
  end
  local ids={}
  local budget=1000000
  if fs.exists("/igs-control-data/connected.json") then
    local cfg=assert(store.read("/igs-control-data/connected.json"))
    if config.amount(cfg.budgetBytes) then budget=cfg.budgetBytes end
    local free=fs.getFreeSpace("/")
    if type(free)=="number" and free<(cfg.reserveBytes or 16000) then
      return {{"Low space / History paused",colors.orange}},"Low space"
    end
  end
  retain=math.min(retain,math.max(2,math.floor(budget/(#settings.channels*48))))
  for _,channel in ipairs(settings.channels) do
    if type(channel)~="table" or type(channel.id)~="string" or not channel.id:match("^[%w_-]+$") or ids[channel.id]
        or type(channel.peripheral)~="string" or channel.peripheral==""
        or (channel.kind~="energy" and channel.kind~="transfer" and channel.kind~="item" and channel.kind~="chemical-stock" and channel.kind~="fluid-stock" and not flows[channel.kind])
        or ((channel.kind=="item" or channel.kind=="fluid-stock" or channel.kind=="chemical-stock") and not config.item(channel.item)) then return {{"Invalid history channel",colors.orange}},"Invalid history channel" end
    ids[channel.id]=true
  end
  local now=os.epoch("utc")
  local state,stateError=(store.history or store.read)(statePath)
  if not state then return {{stateError,colors.orange}},stateError end
  local rows,updated,observed={},{},{}
  local shouldSample=now>=nextSample or nextSample-now>intervalMs
  local anyReading=false
  if shouldSample then nextSample=now+intervalMs end
  for _,channel in ipairs(settings.channels) do
    local id=channel.id
    local flow=flows[channel.kind]
    local signature=table.concat({channel.kind,channel.peripheral,not flow and channel.item or ""},"|")
    local saved=state[id]
    if type(saved)~="table" or saved.signature~=signature or type(saved.samples)~="table" then
      saved={signature=signature,samples={}}
    end
    local points={}
    for i=math.max(1,#saved.samples-retain+1),#saved.samples do
      local point=saved.samples[i]
      if type(point)=="table" and finite(point.time) and finite(point.value)
          and (not flow or registry.flowCount(point.value)~=nil) then points[#points+1]=point end
    end
    local reading,observation
    if flow then
      local previous=observations[id]
      observation=flowObservation(channel,flow.kind,now,shouldSample,previous and previous.signature==signature and previous.sample)
      if observation.value~=nil then observed[id]={signature=signature,sample=observation} end
      if shouldSample then reading=observation.value end
    elseif shouldSample then reading=sample(channel) end
    if finite(reading) and reading>=0 then
      points[#points+1]={time=now,value=reading}
      anyReading=true
    end
    if #points>retain then table.remove(points,1) end
    saved.appended=finite(reading) and reading>=0
    saved.samples=points
    updated[id]=saved
    rows[#rows+1]=UI.heading(id)
    local latest=points[#points]
    if flow then
      if observation.value~=nil and now>=observation.time and now-observation.time<=staleMs then
        local measurement=UI.row("Measured "..flow.unit,UI.value(observation.value))
        measurement.flowUnit=flow.unit
        rows[#rows+1]=measurement
        rows[#rows+1]=ageRow(observation,now)
        rows[#rows+1]={"Last tick, not an average",colors.lightGray}
      else
        rows[#rows+1]={observation.message or "Current reading stale",colors.orange}
        if latest then
          rows[#rows+1]=UI.row("Last valid "..flow.unit,UI.value(latest.value))
          rows[#rows+1]=ageRow(latest,now)
        end
      end
    elseif shouldSample and (not finite(reading) or reading<0) then
      rows[#rows+1]={"Current sample unavailable",colors.orange}
    end
    if latest then
      if not flow then
        local unit=channel.kind=="transfer" and " FE/t" or channel.kind=="energy" and " native" or channel.kind=="chemical-stock" and " chemical units" or channel.kind=="fluid-stock" and " mB" or " items"
        rows[#rows+1]=UI.row("Last sample",UI.value(latest.value)..unit)
      end
      if #points>=2 then
        local graph,low,high=summarize(points,flow)
        rows[#rows+1]={graph,colors.cyan}
        rows[#rows+1]=UI.row("Retention range",UI.value(low).." to "..UI.value(high))
        local previous=points[#points-1]
        if (channel.kind=="chemical-stock" or channel.kind=="fluid-stock" or channel.kind=="item" or channel.kind=="energy") and latest.time>previous.time
            and latest.time-previous.time<=intervalMs+5000 and now-latest.time<=staleMs and now>=latest.time then
          local rate=(latest.value-previous.value)*1000/(latest.time-previous.time)
          rows[#rows+1]=UI.row(channel.kind=="item" and "Net inventory change/s" or channel.kind=="energy" and "Net energy change/s" or channel.kind=="fluid-stock" and "Net fluid change/s" or "Net chemical change/s",rate)
          if rate<0 then rows[#rows+1]=UI.row("Empty at this rate",UI.value(-latest.value/rate).." s") end
        end
      end
    else rows[#rows+1]={"Waiting for a valid sample",colors.lightGray} end
  end
  if shouldSample then
    if store.saveHistory then store.saveHistory(updated) else store.write(statePath,updated) end
  end
  observations=observed
  return rows,shouldSample and not anyReading and "All trend channels unavailable" or nil
end

UI.loop("Factory History",monitor,collect,intervalMs/1000,{status="Saved trends",service="history",serviceConfig=path,serviceView=serviceView})
