-- IGS Control Suite | Worksite telemetry
-- Copyright © 2026 Infinite Gaming Servers
-- Usage: worksite.lua [monitor or ""] [miner|flow|sensors]
local monitor,profile=...
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))
local titles={miner="Digital Miner", flow="Flow Meters", sensors="Site Sensors"}
assert(not profile or titles[profile], "Use miner, flow or sensors")

local function text(value)
  if type(value)=="string" and #value>0 then return (value:sub(1,128):gsub("%c","?")) end
end
local function count(value,minimum,maximum)
  if type(value)=="number" and value%1==0 and value>=(minimum or 0)
    and value<=(maximum or 9007199254740991) then return value end
end
local function flag(value)
  if type(value)=="boolean" then return value end
end

-- Each refresh samples just the selected device. Do not scan inventories, read block
-- entity data, track players, change limits, or alter a miner's controls.
local function read(device,method)
  if device.methods[method] then
    local value=UI.call(device.name,method)
    return value
  end
  return nil
end

local function miner(rows,d)
  local states={IDLE="Idle", SEARCHING="Searching", PAUSED="Paused", FINISHED="Search complete"}
  local before=read(d,"getState")
  local amount=count(read(d,"getToMine"))
  local after=read(d,"getState")
  local stable=before==after and states[after]
  local building=after=="SEARCHING"
  rows[#rows+1]=UI.row("Stage",stable or "Check next scan",not stable and colors.orange)
  -- FINISHED means the search completed, not that mining has stopped.
  rows[#rows+1]=UI.metric(building and "Found so far" or "Blocks left",
    stable and (building or after=="FINISHED") and amount or nil)
  rows[#rows+1]=UI.row("Running",flag(read(d,"isRunning")))
  rows[#rows+1]=UI.row("Radius",count(read(d,"getRadius")))
  local low=count(read(d,"getMinY"),-2147483648,2147483647)
  local high=count(read(d,"getMaxY"),-2147483648,2147483647)
  rows[#rows+1]=UI.row("Y range",low and high and low<=high and (low.." to "..high) or nil)
  rows[#rows+1]=UI.row("Silk touch",flag(read(d,"getSilkTouch")))
  rows[#rows+1]=UI.row("Auto eject",flag(read(d,"getAutoEject")))
  rows[#rows+1]=UI.row("Auto pull",flag(read(d,"getAutoPull")))
end

local function flow(rows,d,kind)
  local labels={energy="Energy (FE/t)",fluid="Fluid (mB/t)",chemical="Chemical (units/t)"}
  local rate=registry.flowCount(read(d,"getTransferRate"))
  rows[#rows+1]=UI.metric(labels[kind],rate,rate==nil and colors.orange)
  rows[#rows+1]=UI.row("Configured limit",count(read(d,"getTransferRateLimit")))
  rows[#rows+1]=UI.row("Device maximum",count(read(d,"getMaxTransferRate")))
  if kind~="energy" then
    -- AP 0.8.2a spells Transfered with one r. Last ID can outlive a flow.
    rows[#rows+1]=UI.row("Last ID",text(read(d,"getLastTransferedId")))
    rows[#rows+1]=UI.row("Offered ID",text(read(d,"getReadyTransferId")))
  end
  rows[#rows+1]={"Last tick, not an average",colors.lightGray}
end

local function block(rows,d)
  local snapshot=read(d,"getBlockState")
  if type(snapshot)~="table" or not text(snapshot.name) then
    rows[#rows+1]={"Air or no reading",colors.orange}
    return
  end
  rows[#rows+1]=UI.row("Block",text(snapshot.name))
  local fields={}
  if type(snapshot.state)=="table" then
    for key,value in pairs(snapshot.state) do
      if text(key) and (text(value) or type(value)=="boolean" or count(value,-2147483648)) then
        fields[#fields+1]=key
      end
    end
  end
  table.sort(fields)
  for _,key in ipairs(fields) do
    local value=snapshot.state[key]
    rows[#rows+1]=UI.row(text(key),text(value) or value)
  end
  if #fields==0 then rows[#rows+1]={"No state properties",colors.lightGray} end
end

local function environment(rows,d)
  rows[#rows+1]=UI.row("Dimension",text(read(d,"getDimension")))
  rows[#rows+1]=UI.row("Biome",text(read(d,"getBiome")))
  rows[#rows+1]=UI.row("Rain",flag(read(d,"isRaining")))
  rows[#rows+1]=UI.row("Thunder",flag(read(d,"isThunder")))
  rows[#rows+1]=UI.row("Block light",count(read(d,"getBlockLightLevel"),0,15))
  rows[#rows+1]=UI.row("Sky light",count(read(d,"getSkyLightLevel"),0,15))
  rows[#rows+1]=UI.row("Daylight",count(read(d,"getDayLightLevel"),0,15))
end

local readers={miner=miner,energy=flow,fluid=flow,chemical=flow,block=block,environment=environment}
local devices,selected,selectedKind,index={},nil,nil,1
local function discover()
  devices={}
  index=selected and 0 or 1
  for _,device in ipairs(registry.scan()) do
    local group,kind=registry.worksite(device)
    if group and (not profile or group==profile) then
      device.kind=kind
      devices[#devices+1]=device
      if device.name==selected and kind==selectedKind then index=#devices end
    end
  end
end

local function view()
  -- Never substitute another line when the selected device disconnects.
  if index==0 then
    local rows={UI.heading(selected),{"Offline or API changed",colors.orange}}
    if #devices>0 then rows[#rows+1]={"DEVICE: switch line",colors.lightGray} end
    return rows
  end
  local d=devices[index]
  if not d then return {{"No matching peripherals",colors.orange},{"Check wired modem access."}} end
  selected,selectedKind=d.name,d.kind
  local rows={UI.heading(("%d/%d  %s"):format(index,#devices,d.name))}
  readers[d.kind](rows,d,d.kind)
  return rows
end

UI.loop(titles[profile] or "Worksite",monitor,discover,10,{
  view=view,
  toggleLabel=function() return "DEVICE" end,
  toggle=function() if #devices>0 then index=index%#devices+1 end end,
})
