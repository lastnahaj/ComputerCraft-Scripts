-- IGS Control Suite | inventory telemetry
-- Original generic CC:Tweaked inventory reader. No third-party bee or Powah automation code.
-- Select a single wired output inventory or an exposed orb inventory.
local args={...}
local name=assert(args[1],"Usage: inventory-monitor <inventory name> [monitor]")
local root=fs.getDir(shell.getRunningProgram())
local P=dofile(fs.combine(root,"lib/panel.lua"))
local prev,prevTime
local function collect()
  local items=P.call(name,"list")
  if type(items)~="table" then prev,prevTime=nil,nil;return {{"Inventory unavailable: "..name,colors.red}} end
  local totals={}
  for _,item in pairs(items) do
    if type(item)=="table" and type(item.name)=="string" and type(item.count)=="number" then
      totals[item.name]=(totals[item.name] or 0)+item.count
    end
  end
  local now=os.epoch("utc")/1000
  local rows={{name,colors.cyan},{"Snapshot changes, not gross throughput",colors.lightGray}}
  local ids={}
  for id in pairs(totals) do ids[#ids+1]=id end
  if prev then for id in pairs(prev) do if not totals[id] then ids[#ids+1]=id end end end
  table.sort(ids)
  for _,id in ipairs(ids) do
    local n=totals[id] or 0
    rows[#rows+1]={id,colors.cyan}
    local detail="Count: "..P.value(n)
    if prev and now>prevTime then detail=detail.." | Net/s: "..P.value((n-(prev[id] or 0))/(now-prevTime)) end
    rows[#rows+1]={detail}
  end
  if #ids==0 then rows[#rows+1]={"Inventory empty"} end
  prev,prevTime=totals,now
  return rows
end
P.loop("Inventory Monitor",args[2]~="" and args[2] or nil,collect,10)
