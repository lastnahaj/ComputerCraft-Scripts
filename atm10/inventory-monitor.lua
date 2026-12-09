-- IGS Control Suite | generic wired inventory telemetry
local name,monitor,preset=...
assert(name,"Usage: inventory-monitor <inventory name> [monitor]")
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local titles={orb="Orb Inventory",apiary="Apiary Output"}
local previous, previousTime, slots, occupied
local rowsByItem
local changesOnly=false

local function scan()
  local items=UI.call(name,"list")
  if type(items)~="table" then
    previous, previousTime, rowsByItem=nil,nil,nil
    return
  end
  slots=UI.call(name,"size")
  local totals={}
  occupied=0
  for _,item in pairs(items) do
    if type(item)=="table" and type(item.name)=="string" and type(item.count)=="number"
        and item.count>=0 and item.count<math.huge then
      totals[item.name]=(totals[item.name] or 0)+item.count
      occupied=occupied+1
    end
  end
  local now=os.epoch("utc")/1000
  local ids={}
  for id in pairs(totals) do ids[#ids+1]=id end
  if previous then
    for id in pairs(previous) do
      if not totals[id] then ids[#ids+1]=id end
    end
  end
  table.sort(ids)
  rowsByItem={}
  for _,id in ipairs(ids) do
    local amount=totals[id] or 0
    local delta=previous and now>previousTime and (amount-(previous[id] or 0))/(now-previousTime)
    rowsByItem[#rowsByItem+1]={id=id,amount=amount,delta=delta}
  end
  previous,previousTime=totals,now
end

local function view()
  local rows={UI.heading(name)}
  if not rowsByItem then rows[#rows+1]={"Inventory unavailable",colors.red};return rows end
  rows[#rows+1]=UI.gauge("Slots in use",occupied,slots)
  rows[#rows+1]=UI.heading(changesOnly and "Net change per second" or "Contents")
  local start=#rows
  for _,item in ipairs(rowsByItem) do
    if not changesOnly or (item.delta and item.delta~=0) then
      local value=item.amount
      if item.delta and item.delta~=0 then
        value=UI.value(value).." | "..(item.delta>0 and "+" or "")..UI.value(item.delta).."/s"
      end
      rows[#rows+1]=UI.row(item.id,value)
    end
  end
  if #rows==start then rows[#rows+1]={changesOnly and "No changes in the last sample" or "Inventory empty"} end
  return rows
end

UI.loop(titles[preset] or "Inventory",monitor,scan,10,{
  view=view,
  toggle=function() changesOnly=not changesOnly end,
  toggleLabel=function() return changesOnly and "ALL" or "DELTA" end,
  toggleActive=function() return changesOnly end,
})
