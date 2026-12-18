-- IGS Control Suite | power and Mekanism telemetry
-- Read-only; generic FE and documented native APIs. Units follow device API.
local args={...};local monitor=args[1];if monitor=="" then monitor=nil end
local filter=args[2] or "all"
local root=fs.getDir(shell.getRunningProgram())
local P=dofile(fs.combine(root,"lib/panel.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))
local trend=dofile(fs.combine(root,"lib/reactor.lua"))(P,root)
local function collect()
  local rows={}
  local function add(label,v,c) rows[#rows+1]=P.row(label,v,c) end
  for _,device in ipairs(registry.scan()) do
    if registry.power(device,filter) then
      local n,m,key=device.name,device.methods,device.key
      local types={}
      for kind in pairs(device.types) do types[#types+1]=kind end
      table.sort(types)
      local typ=table.concat(types,", ")
      local fission=m.getDamagePercent and m.getActualBurnRate
      local fusion=key:find("fusion",1,true)
      local induction=key:find("induction",1,true)
      local turbine=key:find("turbine",1,true)
      local powah=registry.power(device,"powah")
      local energy=m.getEnergy and (m.getEnergyCapacity or m.getMaxEnergy)
      rows[#rows+1]=P.heading(n)
      add("Type",typ,colors.lightGray)
      if energy then
        local buffer=P.gauge("Energy",P.call(n,"getEnergy"),P.first(n,{"getEnergyCapacity","getMaxEnergy"}))
        buffer.cardLabel=n
        rows[#rows+1]=buffer
      end
      if registry.energyMeter(device) then
        local rate=P.call(n,"getTransferRate")
        if type(rate)~="number" or rate~=rate or rate<0 or rate==math.huge then rate=nil end
        rows[#rows+1]=P.metric("Measured transfer (FE/t)",rate)
        if m.getTransferRateLimit then add("Transfer limit (FE/t)",P.call(n,"getTransferRateLimit")) end
      end
      if m.getPressure then add("Pressure (native)",P.call(n,"getPressure")) end
      if m.getBoilRate or m.getProcessRate or m.getActiveSolars then
        for _,method in ipairs({"getBoilRate","getMaxBoilRate","getProcessRate","getActiveSolars",
            "getProductionAmount","getTemperature","getInput","getOutput","getSteam","getWater"}) do
          if m[method] then
            local value=P.call(n,method)
            add(method:sub(4),type(value)=="table" and value.amount or value)
          end
        end
      end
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
      if fission or fusion or powah then trend(rows,n,m) end
      rows[#rows+1]={""}
    end
  end
  if #rows==0 then rows={{"No matching peripherals",colors.orange},{"Connect devices via wired modems."}} end
  return rows
end
P.loop(filter=="powah" and "Powah" or filter=="mekanism" and "Mekanism" or "Energy",monitor,collect,5)
