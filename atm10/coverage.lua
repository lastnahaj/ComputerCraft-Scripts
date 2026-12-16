-- IGS Control Suite | Read-only wiring survey
-- Copyright © 2026 Infinite Gaming Servers
-- Match advertised capabilities; never call a machine to decide what it is.
local monitor=(...)
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local registry=dofile(fs.combine(root,"lib/registry.lua"))
local modes={"All","Review","Generic","Services"}
local config=dofile(fs.combine(root,"lib/config.lua"))
local mode=1
local worksite={miner="Digital Miner",flow="Flow Meters",sensors="Site Sensors"}

local function classify(d)
  local m,t=d.methods,d.types
  local area=registry.worksite(d)
  if area then return "Panel",worksite[area] end
  if registry.createDevice(d) then return "Panel","Create" end
  if m.getDamagePercent and m.getActualBurnRate then return "Panel","Mekanism" end
  if m.getReactorInfo then return "Panel","Draconic" end
  if (m.getNumberOfControlRods and m.getFuelAmount) or (m.getRotorSpeed and m.getEnergyProducedLastTick) then
    return "Panel","Reactor"
  end
  if (t.colony_integrator or t.colonyIntegrator) and m.getRequests then return "Panel","Colony + ME" end
  if (t.me_bridge or t.meBridge or t.rs_bridge or t.rsBridge) and (m.getItems or m.listItems) then
    return "Panel","Storage"
  end
  if t.uraninite_reactor and m.getFuel then return "Panel","Powah" end
  if t.redstone_relay and m.getInput then return "Panel","SCADA / Alerts" end
  if (t.chat_box or t.chatBox) and (m.sendMessageToPlayer or m.sendMessage) then return "Support","Alerts" end
  if t.monitor or t.modem or t.speaker or t.drive then return "Support","CC hardware" end
  local paths={}
  if m.list then paths[#paths+1]="Inventory" end
  if m.tanks then paths[#paths+1]="Fluids" end
  if m.getEnergy and (m.getEnergyCapacity or m.getMaxEnergy) then paths[#paths+1]="Energy" end
  if m.getItems or m.listItems then paths[#paths+1]="Storage" end
  if #paths>0 then return "Generic",table.concat(paths,", ") end
  return "Review","See Diagnostics"
end

local devices,counts
local function discover()
  devices=registry.scan()
  counts={Panel=0,Generic=0,Support=0,Review=0}
  for _,d in ipairs(devices) do
    d.group,d.route=classify(d)
    counts[d.group]=counts[d.group]+1
  end
end

local function readiness()
  local rows={UI.heading("Service readiness"),{"Read only | No services started",colors.lightGray}}
  local settings,reason=config.read("/igs-control-data/services.json")
  local valid=settings and type(settings.services)=="table"
  if not valid then rows[#rows+1]={reason or "Expected a services map",colors.orange} end
  local jobs=valid and settings.services or {}
  for _,module in ipairs(registry.services) do
    local id,path=module[1],module[3]
    local spec=type(jobs[id])=="table" and jobs[id] or {}
    local configured=valid and settings.enabled==true and spec.enabled==true
    local binding=id=="restock" and type(spec.bridge)=="string" and spec.bridge~="" and spec.bridge or nil
    local health=UI.serviceHealth(id,binding,path)
    rows[#rows+1]=UI.heading(id)
    rows[#rows+1]=UI.row("Worker", health.label, health.color)
    local supervisor=valid and (configured and "Enabled in file" or "Disabled in file") or "Config unavailable"
    rows[#rows+1]=UI.row("Supervisor",supervisor,valid and colors.lightGray or colors.orange)
    if health.age then rows[#rows+1]=UI.row("Last sample",health.age.."s ago") end
    if health.binding then rows[#rows+1]=UI.row("Worker device",health.binding) end
    if health.requested then rows[#rows+1]=UI.row("Requested device",health.requested) end
    if health.detail and health.detail~="Running" then rows[#rows+1]=UI.row("Reported",health.detail) end
    local localCfg,err=config.read(path)
    if not localCfg then
      rows[#rows+1]=UI.row("Module config",err,colors.orange)
    elseif id=="restock" or id=="orb" or id=="colony" then
      rows[#rows+1]=UI.row("Module config",localCfg.enabled==true and "Writes requested" or "Preview",
        localCfg.enabled==true and colors.orange or colors.lightGray)
    else
      rows[#rows+1]=UI.row("Module config","JSON readable")
    end
    if id=="restock" and configured and not binding then
      rows[#rows+1]={"Set restock.bridge in services.json",colors.orange}
    end
  end
  return rows
end

local function view()
  local filter=modes[mode]
  if filter=="Services" then return readiness() end
  local rows={
    UI.metric("Review",counts.Review,counts.Review>0 and colors.orange or colors.cyan),
    UI.metric("Generic only",counts.Generic),
    UI.metric("Panel matches",counts.Panel),
    UI.row("CC / support",counts.Support),
    UI.heading(filter.." | Advertised APIs"),
  }
  local shown=0
  -- Unknown devices are always first. Each group's order is the registry's sorted order.
  for _,group in ipairs({"Review","Generic","Panel","Support"}) do
    if filter=="All" or filter==group then
      for _,d in ipairs(devices) do
        if d.group==group then
          shown=shown+1
          rows[#rows+1]=UI.heading(d.name)
          rows[#rows+1]=UI.row(group,d.route,group=="Review" and colors.orange)
          if group=="Review" then
            local types={}
            for kind in pairs(d.types) do types[#types+1]=kind end
            table.sort(types)
            rows[#rows+1]=UI.row("Types",table.concat(types,", "))
          end
        end
      end
    end
  end
  if shown==0 then rows[#rows+1]={filter=="All" and "No devices connected" or "No devices in filter"} end
  return rows
end

UI.loop("Coverage",monitor,discover,30,{
  view=view,
  status="API survey",
  toggle=function() mode=mode%#modes+1 end,
  toggleLabel=function() return modes[mode%#modes+1]:upper() end,
  toggleActive=function() return mode~=1 end,
})
