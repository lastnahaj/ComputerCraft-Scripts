-- IGS Control Suite | Create station and kinetic telemetry
local monitor=(...)
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))

local function collect()
  local rows={}
  for _,device in ipairs(registry.scan()) do
    local kind=registry.createDevice(device)
    local name=device.name
    if kind=="station" then
      local station=UI.call(name,"getStationName")
      rows[#rows+1]=UI.heading(type(station)=="string" and station.." | "..name or name)
      local present=UI.call(name,"isTrainPresent")
      local status
      if present==true then
        status="At station"
        rows[#rows+1]=UI.row("Train",UI.call(name,"getTrainName"))
      elseif present==false then
        if UI.call(name,"isTrainImminent")==true then status="Arriving"
        elseif UI.call(name,"isTrainEnroute")==true then status="En route"
        else status="No train present" end
      end
      rows[#rows+1]=UI.row("Station status",status)
    elseif kind=="speed" then
      rows[#rows+1]=UI.heading(name)
      rows[#rows+1]=UI.row("Rotation (RPM)",UI.call(name,"getSpeed"))
    elseif kind=="stress" then
      rows[#rows+1]=UI.heading(name)
      local load=UI.gauge("Stress (SU)",UI.call(name,"getStress"),UI.call(name,"getStressCapacity"))
      load.cardLabel=name
      rows[#rows+1]=load
    end
  end
  if #rows==0 then rows[1]={"Connect a Create station, speedometer, or stressometer",colors.orange} end
  return rows
end

UI.loop("Create Monitoring",monitor,collect,5)
