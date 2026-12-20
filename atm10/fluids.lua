-- IGS Control Suite | generic wired fluid inventory
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/fluids.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))

local function collect()
  local limits={}
  if fs.exists(path) then
    local err
    limits,err=config.read(path)
    if not limits then return {{err,colors.orange}} end
  end
  local tanksConfig=config.read("/igs-control-data/connected.json") or {}
  local capacities={}
  for _,v in ipairs(tanksConfig.tanks or {}) do
    if config.amount(v.capacity) and v.capacity>0 then capacities[v.peripheral..":"..v.slot]=v.capacity end
  end
  local names,seen={},{}
  for _,name in ipairs(UI.find({"tanks"})) do names[#names+1]=name;seen[name]=true end
  for name in pairs(limits) do
    if type(name)=="string" and not seen[name] then names[#names+1]=name end
  end
  table.sort(names)
  local rows={}
  if #names==0 then return {{"Connect a fluid storage peripheral",colors.orange}} end

  for _,name in ipairs(names) do
    rows[#rows+1]=UI.heading(name)
    local tanks=UI.call(name,"tanks")
    if type(tanks)~="table" then
      rows[#rows+1]={"Tank readings unavailable",colors.orange}
    else
      local minimums=type(limits[name])=="table" and limits[name] or {}
      local indexes={}
      for i in pairs(tanks) do if config.amount(i) and i>0 then indexes[i]=true end end
      for index in pairs(minimums) do
        local i=tonumber(index)
        if config.amount(i) and i>0 and tostring(i)==index then indexes[i]=true end
      end
      local ordered={}
      for i in pairs(indexes) do ordered[#ordered+1]=i end
      table.sort(ordered)
      for _,i in ipairs(ordered) do
        local tank=tanks[i]
        local minimum=minimums[tostring(i)]
        if tank and (type(tank)~="table" or type(tank.name)~="string" or not config.amount(tank.amount)) then
          rows[#rows+1]=UI.row("Tank "..i,"Unavailable",colors.orange)
        else
          local amount=tank and tank.amount or 0
          local low=config.amount(minimum) and amount<minimum
          local label="Tank "..i.." | "..(tank and tank.name or "Empty")
          local reading=UI.value(amount).." mB"..(low and " | LOW" or "")
          local cap=capacities[name..":"..i]
          if cap then reading=reading..(" (%.1f%%)"):format(100*amount/cap) end
          rows[#rows+1]=UI.row(label,reading,low and colors.orange)
        end
      end
      if #ordered==0 then rows[#rows+1]={"No fluid reported",colors.lightGray} end
    end
  end
  return rows
end

UI.loop("Fluid Inventory",monitor,collect,10)
