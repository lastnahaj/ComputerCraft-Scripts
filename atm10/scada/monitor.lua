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

local function collect()
  local bindings,err=readBindings()
  if not bindings then return {UI.heading("Setup"),{err,colors.orange}} end
  local rows={UI.heading("Annunciator outputs")}
  local configured=0
  for _,signal in ipairs(signals) do
    local binding=bindings[signal[1]]
    if binding~=nil then
      local value,color=read(binding,signal[3])
      if signal[1]=="R_ACTIVE" and value=="ASSERTED" then value,color="Active",colors.cyan end
      rows[#rows+1]=UI.row(signal[2],value,color)
      configured=configured+1
    end
  end
  if configured==0 then rows[#rows+1]={"No supported outputs configured",colors.orange} end
  rows[#rows+1]={"Use the SCADA Coordinator to confirm alarms.",colors.lightGray}
  return rows
end

UI.loop("Mekanism SCADA",monitor,collect,2,{status="Output monitor"})
