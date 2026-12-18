-- IGS Control Suite | Draconic reactor telemetry
-- Adapted from gmiz42/ATM10-cc-tweaked-Draconic-Evolition-Reactor-Monitoring-System
-- Upstream inside/startup.lua blob f3e7e07253cd107dcf84a9329f49c8437182e84d;
-- outside/monitor.lua blob 910abff6f1f40e9315d474576b739ed8e243d70d; MIT.
-- Local wired telemetry only; no unauthenticated packets, recommendations, or command computer broadcasts.
local monitor=(...); if monitor=="" then monitor=nil end
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local P=dofile(fs.combine(root,"lib/panel.lua"))
local trend=dofile(fs.combine(root,"lib/reactor.lua"))(P,root)
local function collect()
  local rows={}
  local function add(label,v) rows[#rows+1]=P.row(label,v) end
  local function ratio(label,x,y)
    rows[#rows+1]=P.gauge(label,x,y)
  end
  local names=P.find({"getReactorInfo"})
  if #names==0 then rows[#rows+1]={"No reactor peripheral found",colors.orange} end
  for _,n in ipairs(names) do
    rows[#rows+1]=P.heading(n)
    local d=P.call(n,"getReactorInfo")
    if type(d)=="table" then
      add("Status",d.status);add("Temperature (native)",d.temperature)
      ratio("Field strength",d.fieldStrength,d.maxFieldStrength)
      ratio("Energy saturation",d.energySaturation,d.maxEnergySaturation)
      ratio("Fuel converted",d.fuelConversion,d.maxFuelConversion)
      add("Generation (native)",d.generationRate)
      add("Field drain (native)",d.fieldDrainRate)
      trend(rows,n,{},d)
      add("Fuel conversion rate",d.fuelConversionRate)
    else rows[#rows+1]={"Telemetry unavailable",colors.red} end
  end
  return rows
end
P.loop("Draconic",monitor,collect,3)
