-- IGS Control Suite | stockpile preview
-- Based on abesto/meautocraft's target/threshold design (Unlicense).
-- Upstream main blob 988f6b2a13ff10423e48d348304372476aee9dc6.
-- New modern AP read adapter; no crafting calls. Configure exact registry IDs in a local data file.
local args={...}
local bridge=assert(args[1],"Usage: preview <bridge name> <targets file> [monitor]")
local targetsPath=assert(args[2],"Provide a target file")
local monitor=args[3]; if monitor=="" then monitor=nil end
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local P=dofile(fs.combine(root,"lib/panel.lua"))
local f=assert(fs.open(targetsPath,"r"),"Cannot open target file")
local text=f.readAll();f.close()
local targets=assert(textutils.unserializeJSON(text),"Invalid JSON")
assert(type(targets)=="table","Targets must be a JSON object")
local keysList={}
for id,count in pairs(targets) do
  assert(type(id)=="string" and id:match("^[%w_.-]+:[%w_./-]+$"),"Invalid registry ID")
  assert(type(count)=="number" and count>=0 and count<=1e9 and count%1==0,"Invalid target")
  keysList[#keysList+1]=id
end
table.sort(keysList)
local function collect()
  local rows={{"PREVIEW | crafting disabled",colors.orange}}
  if P.call(bridge,"isOnline")==false or P.call(bridge,"isConnected")==false then return {{"Storage network offline",colors.red}} end
  local items=P.first(bridge,{"getItems","listItems"})
  if type(items)~="table" then return {{"Bridge item query failed",colors.red}} end
  local counts={}
  for _,it in pairs(items) do
    if type(it)=="table" and type(it.name)=="string" then
      local count=tonumber(it.amount or it.count)
      if count and count>=0 then counts[it.name]=(counts[it.name] or 0)+count end
    end
  end
  for _,id in ipairs(keysList) do
    local have,want=counts[id] or 0,targets[id]
    local low=have<want*0.95
    rows[#rows+1]={id,colors.cyan}
    local row=P.gauge("Stock",have,want)
    if want==0 then row={"Target disabled",colors.lightGray} end
    row[1]=row[1]..(low and " | LOW" or " | OK");row[2]=low and colors.orange or colors.lime
    rows[#rows+1]=row
  end
  return rows
end
P.loop("IGS | Stockpile",monitor,collect,30)
