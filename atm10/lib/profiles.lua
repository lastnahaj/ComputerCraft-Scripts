-- Required Lua files for each optional profile. All profiles carry notices and templates.
local common={
  ["launcher.lua"]=true,["operations.lua"]=true,["diagnostics.lua"]=true,
  ["setup.lua"]=true,["control-center.lua"]=true,["coverage.lua"]=true,
  ["alert-settings.lua"]=true,["services.lua"]=true,
}
local groups={
  minimal={},
  media={"media.lua"},
  monitoring={"alerts.lua","history.lua","fluids.lua","power-monitor.lua","ae2-monitor/monitor.lua",
    "storage-browser.lua","scada/monitor.lua","extreme-reactors/monitor.lua","draconic-monitor/monitor.lua",
    "inventory-monitor.lua","create-monitor.lua","worksite.lua","fleet/monitor.lua","fleet/protocol.lua",
    "fleet/agent.lua","intelligence.lua"},
  automation={"alerts.lua","history.lua","stockpile/restock.lua","stockpile/preview.lua","orb-automation.lua",
    "storage-browser.lua","inventory-monitor.lua","intelligence.lua"},
  colony={"colony-exporter/exporter.lua","storage-browser.lua","alerts.lua","intelligence.lua"},
}
local function includes(profile,file)
  if profile=="complete" or common[file] or file:match("^lib/") or not file:match("%.lua$") then return true end
  for _,name in ipairs(assert(groups[profile],"Unknown profile")) do if name==file then return true end end
  return false
end
return {groups=groups,includes=includes}
