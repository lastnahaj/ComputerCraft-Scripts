-- IGS Control Suite | power and Mekanism telemetry
-- Read-only; generic FE and documented native APIs. Units follow device API.
local args={...};local monitor=args[1];if monitor=="" then monitor=nil end
local filter=args[2] or "all"
local root=fs.getDir(shell.getRunningProgram())
local P=dofile(fs.combine(root,"lib/panel.lua"))
local function collect()
  local rows={}
  local function add(label,v,c) rows[#rows+1]=P.row(label,v,c) end
  for _,n in ipairs(peripheral.getNames()) do
    local m=P.methods(n);local typ=table.concat({peripheral.getType(n)},", ")
    local key=(n.." "..typ):lower()
    local fission=m.getDamagePercent and m.getActualBurnRate
    local fusion=key:find("fusion",1,true)~=nil
    local induction=key:find("induction",1,true)~=nil
    local turbine=key:find("turbine",1,true)~=nil
    local powah=key:find("powah",1,true) or key:find("uraninite_reactor",1,true)
    local energy=m.getEnergy and (m.getEnergyCapacity or m.getMaxEnergy)
    local relevant=filter=="all" and (energy or fission or fusion or turbine or induction or powah)
      or filter=="powah" and powah
      or filter=="mekanism" and (fission or fusion or induction or turbine or key:find("mekanism",1,true))
    if relevant then
      rows[#rows+1]={n,colors.cyan}
      add("Type",typ,colors.lightGray)
      if energy then rows[#rows+1]=P.gauge("Energy",P.call(n,"getEnergy"),P.first(n,{"getEnergyCapacity","getMaxEnergy"})) end
      if fission then
        add("Running",P.call(n,"getStatus"));add("Temperature K",P.call(n,"getTemperature"))
        local damage=P.call(n,"getDamagePercent");add("Damage %",damage,type(damage)=="number" and damage>0 and colors.red or colors.white)
        add("Burn mB/t",P.call(n,"getActualBurnRate"))
        for _,f in ipairs({{"Fuel","getFuel"},{"Coolant","getCoolant"},{"Waste","getWaste"}}) do
          local t=P.call(n,f[2]);add(f[1].." mB",type(t)=="table" and t.amount or nil)
        end
      elseif fusion then
        add("Plasma temperature K",P.call(n,"getPlasmaTemperature"))
        add("Case temperature K",P.call(n,"getCaseTemperature"))
        add("Injection rate",P.call(n,"getInjectionRate"))
      elseif turbine then
        add("Production (native)",P.first(n,{"getProductionRate","getEnergyProducedLastTick"}))
        add("Flow (native)",P.first(n,{"getFlowRate","getFluidFlowRate"}))
      elseif induction then
        add("Last input (native)",P.call(n,"getLastInput"));add("Last output (native)",P.call(n,"getLastOutput"))
      elseif powah then
        for _,f in ipairs({{"Running","isRunning"},{"Fuel (native)","getFuel"},{"Carbon (native)","getCarbon"},{"Redstone (native)","getRedstone"},{"Temperature (native)","getTemperature"}}) do
          if m[f[2]] then add(f[1],P.call(n,f[2])) end
        end
      end
      rows[#rows+1]={""}
    end
  end
  if #rows==0 then rows={{"No matching peripherals",colors.orange},{"Connect devices via wired modems."}} end
  table.insert(rows,1,{"Telemetry only; no reactor control",colors.orange})
  return rows
end
P.loop(filter=="powah" and "Powah" or filter=="mekanism" and "Mekanism" or "Power network",monitor,collect,5)
