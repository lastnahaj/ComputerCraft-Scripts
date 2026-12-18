-- IGS Control Suite | stockpile preview
-- Based on abesto/meautocraft's target/threshold design (Unlicense).
-- Upstream main blob 988f6b2a13ff10423e48d348304372476aee9dc6.
-- New modern AP read adapter; no crafting calls. Configure exact registry IDs in a local data file.
local args={...}
local bridge=assert(args[1],"Usage: preview <bridge name> <targets file> [monitor]")
local targetsPath=args[2] or "/igs-control-data/restock.json"
local monitor=args[3]; if monitor=="" then monitor=nil end
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local P=dofile(fs.combine(root,"lib/panel.lua"))
local f=assert(fs.open(targetsPath,"r"),"Cannot open target file")
local text=f.readAll();f.close()
local targets=assert(textutils.unserializeJSON(text),"Invalid JSON")
assert(type(targets)=="table","Targets must be a JSON object")
if targets.targets~=nil then targets=assert(type(targets.targets)=="table" and targets.targets,"Invalid targets object") end
local keysList={}
for id,count in pairs(targets) do
  if type(count)=="table" then count=count.maximum;targets[id]=count end
  assert(type(id)=="string" and id:match("^[%w_.-]+:[%w_./-]+$"),"Invalid registry ID")
  assert(type(count)=="number" and count>=0 and count<=1e9 and count%1==0,"Invalid target")
  keysList[#keysList+1]=id
end
table.sort(keysList)
local counts, problem
local lowOnly=false
local function scan()
  counts={}
  problem=nil
  if P.call(bridge,"isOnline")==false or P.call(bridge,"isConnected")==false then
    problem="Storage network offline";return
  end
  local items=P.first(bridge,{"getItems","listItems"})
  if type(items)~="table" then problem="Bridge item query failed";return end
  for _,item in pairs(items) do
    if type(item)=="table" and type(item.name)=="string" then
      local count=tonumber(item.amount or item.count)
      if count and count>=0 and count<math.huge then counts[item.name]=(counts[item.name] or 0)+count end
    end
  end
end

local function view()
  local rows={P.heading(bridge)}
  if problem then rows[#rows+1]={problem,colors.red};return rows end
  local lowCount=0
  for _,id in ipairs(keysList) do
    if (counts[id] or 0)<targets[id]*0.95 then lowCount=lowCount+1 end
  end
  rows[#rows+1]=P.metric("Below 95% of target",lowCount,lowCount>0 and colors.orange or colors.lime)
  rows[#rows+1]=P.heading(lowOnly and "Low stock" or "All targets")
  for _,id in ipairs(keysList) do
    local have,want=counts[id] or 0,targets[id]
    local low=have<want*0.95
    if not lowOnly or low then
      local row=want>0 and P.gauge(id,have,want) or P.row(id,"Disabled",colors.lightGray)
      row.featured=false
      if low then row[2]=colors.orange end
      rows[#rows+1]=row
    end
  end
  if #rows==3 then rows[#rows+1]={lowOnly and "No low stock targets" or "No targets configured"} end
  return rows
end

P.loop("Stockpile",monitor,scan,30,{
  status="Preview",
  view=view,
  toggle=function() lowOnly=not lowOnly end,
  toggleLabel=function() return lowOnly and "ALL" or "LOW" end,
  toggleActive=function() return lowOnly end,
})
