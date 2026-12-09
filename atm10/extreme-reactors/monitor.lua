-- IGS Control Suite | Extreme Reactors telemetry
-- Derived from the telemetry design/API reads in snehpatel937-lab/atm10-extreme-reactors-controller
-- Upstream erc.lua blob 5303f632ada657f0c2f17b1976e698b2e2d8d6c0; MIT; see LICENSE.
-- This adaptation deliberately excludes all upstream automation and shutdown writes.
local monitor=(...); if monitor=="" then monitor=nil end
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local P=dofile(fs.combine(root,"lib/panel.lua"))
local function first(n,ms,...)
  for _,m in ipairs(ms) do
    local v=P.call(n,m,...)
    if v~=nil then return v end
  end
end
local function collect()
  local rows={}
  local function add(label,v) rows[#rows+1]={label..": "..P.value(v)} end
  local function group(title,devices,fields)
    for _,n in ipairs(devices) do
      rows[#rows+1]={title.." | "..n,colors.cyan}
      for _,f in ipairs(fields) do add(f[1],first(n,f[2])) end
      rows[#rows+1]=P.gauge("Buffer",first(n,{"getEnergyStored"}),first(n,{"getEnergyCapacity","getEnergyStoredMax"}))
      rows[#rows+1]={""}
    end
  end
  group("REACTOR",P.find({"getNumberOfControlRods","getFuelAmount"}),{
    {"Active",{"getActive"}},{"Fuel",{"getFuelAmount"}},{"Fuel capacity",{"getFuelAmountMax","getFuelCapacity"}},
    {"Waste",{"getWasteAmount"}},{"Fuel temp (native)",{"getFuelTemperature"}},
    {"Casing temp (native)",{"getCasingTemperature"}},{"Stored energy",{"getEnergyStored"}},
    {"Energy capacity",{"getEnergyCapacity","getEnergyStoredMax"}},{"FE/t",{"getEnergyProducedLastTick"}},
    {"Hot fluid/t",{"getHotFluidProducedLastTick"}},{"Coolant",{"getCoolantAmount"}}
  })
  group("TURBINE",P.find({"getRotorSpeed","getEnergyProducedLastTick"}),{
    {"Active",{"getActive"}},{"RPM",{"getRotorSpeed"}},{"FE/t",{"getEnergyProducedLastTick"}},
    {"Stored energy",{"getEnergyStored"}},{"Energy capacity",{"getEnergyCapacity","getEnergyStoredMax"}},
    {"Inductor",{"getInductorEngaged"}},{"Fluid flow (native)",{"getFluidFlowRate"}}
  })
  if #rows==0 then rows={{"No compatible computer ports found",colors.orange}} end
  table.insert(rows,1,{"READ ONLY | N/A = unavailable",colors.orange})
  return rows
end
P.loop("Extreme Reactors",monitor,collect,5)
