-- IGS Control Suite | Create station and kinetic telemetry
local monitor=(...)
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))

local stalled={}
local function collect()
  local prefs=dofile(fs.combine(root,"lib/config.lua")).read("/igs-control-data/factory.json") or {}
  local lines={}
  for _,line in ipairs(prefs.lines or {}) do lines[line.peripheral]=line end
  local rows={}
  for _,device in ipairs(registry.scan()) do
    local kind=registry.createDevice(device)
    local name=device.name
    local line=lines[name]
    if line then rows[#rows+1]=UI.heading(line.label) end
    if kind=="station" then
      local station=UI.call(name,"getStationName")
      rows[#rows+1]=UI.heading(type(station)=="string" and station.." | "..name or name)
      local present=UI.call(name,"isTrainPresent")
      local status
      if present==true then
        status="At station"
        if device.methods.hasSchedule and UI.call(name,"hasSchedule") then
          local schedule=UI.call(name,"getSchedule")
          if type(schedule)=="table" and type(schedule.entries)=="table" then
            rows[#rows+1]=UI.row("Schedule entries",#schedule.entries)
            for i,e in ipairs(schedule.entries) do
              local instruction=e.instruction or {}
              rows[#rows+1]=UI.row("Step "..i,(instruction.data or {}).text or instruction.id or "Instruction")
            end
          else rows[#rows+1]=UI.row("Schedule","Assigned") end
        end
        rows[#rows+1]=UI.row("Train",UI.call(name,"getTrainName"))
      elseif present==false then
        if UI.call(name,"isTrainImminent")==true then status="Arriving"
        elseif UI.call(name,"isTrainEnroute")==true then status="En route"
        else status="No train present" end
      end
      rows[#rows+1]=UI.row("Station status",status)
    elseif kind=="speed" then
      rows[#rows+1]=UI.heading(name)
      local rpm=UI.call(name,"getSpeed")
      rows[#rows+1]=UI.row("Rotation (RPM)",rpm)
      if line and type(rpm)=="number" and line.rpm>0 then
        stalled[name]=rpm==0 and (stalled[name] or 0)+1 or 0
        rows[#rows+1]=UI.row("Target RPM",line.rpm,math.abs(rpm)<line.rpm and colors.orange)
        if stalled[name]>=2 then rows[#rows+1]={"STALLED",colors.orange} end
      else stalled[name]=nil end
    elseif kind=="stress" then
      rows[#rows+1]=UI.heading(name)
      local used,capacity=UI.call(name,"getStress"),UI.call(name,"getStressCapacity")
      local load=UI.gauge("Stress (SU)",used,capacity)
      if type(used)=="number" and type(capacity)=="number" then
        rows[#rows+1]=UI.row("Headroom SU",capacity-used,used>=capacity and colors.orange)
      end
      load.cardLabel=name
      rows[#rows+1]=load
    end
  end
  if #rows==0 then rows[1]={"Connect a Create station, speedometer, or stressometer",colors.orange} end
  return rows
end

UI.loop("Create Monitoring",monitor,collect,5)
