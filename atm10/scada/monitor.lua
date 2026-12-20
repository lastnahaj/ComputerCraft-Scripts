-- IGS Control Suite | viewer for cc-mek-scada annunciator outputs
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/scada.json"
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local UI=dofile(fs.combine(root,"lib/panel.lua"))

local signals={
  {"F_ALARM","Facility alarm"},
  {"F_MATRIX_CHG","Induction matrix (signal level)",true},
  {"U_ALARM","Unit alarm"},
  {"R_PLC_FAULT","PLC access fault"},
  {"R_PLC_TIMEOUT","PLC timeout"},
  {"R_ACTIVE","Reactor active"},
}
local sides={top=true,bottom=true,left=true,right=true,front=true,back=true}

local function readBindings()
  if not fs.exists(path) then return nil,"Copy scada/example.json to "..path end
  local file=fs.open(path,"r")
  if not file then return nil,"Cannot open "..path end
  local ok,contents=pcall(file.readAll)
  file.close()
  if not ok then return nil,"Cannot read "..path end
  local parsed,data=pcall(textutils.unserializeJSON,contents)
  if not parsed or type(data)~="table" then return nil,"Expected a JSON object in "..path end
  return data
end

local function read(binding,analog)
  if type(binding)~="table" or type(binding.relay)~="string" or not sides[binding.side] then
    return "Invalid binding",colors.orange
  end
  if not peripheral.hasType(binding.relay,"redstone_relay") then
    return "Relay unavailable",colors.orange
  end
  local value=UI.call(binding.relay,analog and "getAnalogInput" or "getInput",binding.side)
  if analog and type(value)=="number" and value>=0 and value<=15 and value%1==0 then
    return value.."/15",colors.cyan
  end
  if not analog and type(value)=="boolean" then
    if value then return "ASSERTED",colors.red end
    return "Not asserted",colors.lightGray
  end
  return "Input unavailable",colors.orange
end

local store=dofile(fs.combine(root,"lib/state.lua"))
local logPath="/igs-control-data/scada-log.json"
local previous,timeline={},{}
if fs.exists and fs.exists(logPath) then timeline=assert(store.read(logPath)) end
local page=1
local latest,diagram
local function view()
  if page==1 then return latest end
  if page==2 then return diagram end
  local rows={UI.heading("Observed changes / UTC")}
  for _,event in ipairs(timeline) do rows[#rows+1]=event end
  if #rows==1 then rows[2]={"No changes observed"} end
  return rows
end
local function collect()
  local bindings,err=readBindings()
  diagram={UI.heading("Signal paths")}
  if not bindings then latest={UI.heading("Setup"),{err,colors.orange}};return latest end
  local rows={UI.heading("Annunciator outputs")}
  local configured,failed,changed=0,0,false
  local layout={}
  for i,signal in ipairs(signals) do
    local binding=bindings[signal[1]]
    layout[i]={signal=signal,rank=type(binding)=="table" and tonumber(binding.order) or i}
  end
  table.sort(layout,function(a,b) return a.rank<b.rank end)
  for _,entry in ipairs(layout) do
    local signal=entry.signal
    local binding=bindings[signal[1]]
    if binding~=nil then
      local value,color=read(binding,signal[3])
      if signal[1]=="R_ACTIVE" and value=="ASSERTED" then value,color="Active",colors.cyan end
      local key=signal[1]
      local spec=type(binding)=="table" and binding or {}
      local label=spec.label or signal[2]
      if spec.group and spec.group~="" then label=spec.group.." / "..label end
      if color==colors.orange then failed=failed+1;value="LINK / "..value end
      rows[#rows+1]=UI.row(label,value,color)
      diagram[#diagram+1]={tostring(spec.relay).." ["..tostring(spec.side).."]",colors.cyan}
      diagram[#diagram+1]=UI.row(" +-> "..key,value,color)
      if previous[key]~=value then
        changed=true
        table.insert(timeline,1,UI.row(os.date("!%H:%M:%S",os.epoch("utc")/1000).." "..key,value,color))
        timeline[65]=nil
        previous[key]=value
      end
      configured=configured+1
    end
  end
  if configured==0 then rows[#rows+1]={"No supported outputs configured",colors.orange} end
  rows[#rows+1]={"Use the SCADA Coordinator to confirm alarms.",colors.lightGray}
  if configured>0 then rows[#rows+1]=UI.row("Signals reachable",(configured-failed).."/"..configured) end
  if changed then pcall(store.write,logPath,timeline) end
  latest=rows
  return rows
end

UI.loop("Mekanism SCADA",monitor,collect,2,{status="Output monitor",view=view,
  toggle=function() page=page%3+1 end,toggleLabel=function() return ({"MAP","LOG","LIVE"})[page] end})
