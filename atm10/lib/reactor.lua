-- Session-only readings. Never send control signals.
return function(ui,root)
  local cfg=dofile(fs.combine(root,"lib/config.lua")).read("/igs-control-data/factory.json") or {}
  local minimum,history={},{}
  for _,r in ipairs(cfg.reactors or {}) do minimum[r.peripheral]=tonumber(r.minCoolant) end
  return function(rows,n,m,d)
    local function get(...)
      for _,method in ipairs({...}) do
        if m[method] then
          local v=ui.call(n,method)
          if type(v)=="table" then v=v.amount end
          if type(v)=="number" then return v end
        end
      end
    end
    local temp=d and d.temperature or get("getFuelTemperature","getTemperature","getCaseTemperature")
    local fuel=get("getFuelAmount","getFuel")
    if d and type(d.maxFuelConversion)=="number" and type(d.fuelConversion)=="number" then
      fuel=d.maxFuelConversion-d.fuelConversion
    end
    local coolant=get("getCoolant","getCoolantAmount")
    if minimum[n] and (not coolant or coolant<minimum[n]) then
      rows[#rows+1]={coolant and "LOW COOLANT" or "Coolant unavailable",colors.orange}
    end
    local points=history[n] or {}
    history[n]=points
    local now=os.epoch("utc")
    local last=points[#points]
    local state=d and d.status
    if not d then
      for _,key in ipairs({"getStatus","getActive","isRunning"}) do
        if m[key] then state=ui.call(n,key);break end
      end
    end
    if last and fuel and last.fuel and fuel<last.fuel and now>last.time and now-last.time<=65000 then
      rows[#rows+1]=ui.row("Fuel seconds at trend",fuel*(now-last.time)/1000/(last.fuel-fuel))
    end
    if temp and last and last.temp then rows[#rows+1]=ui.row("Temperature change",temp-last.temp) end
    if #points>=30 then table.remove(points,1) end
    points[#points+1]={time=now,fuel=fuel,temp=temp,state=state}
    local line={}
    for _,p in ipairs(points) do line[#line+1]=p.state==false and "-" or p.state==nil and "?" or tostring(p.state):sub(1,1) end
    rows[#rows+1]=ui.row("Recent states",table.concat(line))
  end
end
