-- IGS Control Suite | application launcher
local root=fs.getDir(shell.getRunningProgram())
local apps={
  {"Control Center","control-center.lua","monitor"},
  {"AE2 Resource Monitor","ae2-monitor/monitor.lua","none"},
  {"MineColonies Export Preview","colony-exporter/exporter.lua","none"},
  {"Extreme Reactors Monitor","extreme-reactors/monitor.lua","monitor"},
  {"Draconic Reactor Monitor","draconic-monitor/monitor.lua","monitor"},
  {"ME Stockpile Preview","stockpile/preview.lua","stock"},
  {"Powah / Farm Inventory Monitor","inventory-monitor.lua","inventory"}
}
local function ask(label)
  write(label);return read()
end
while true do
  term.setBackgroundColor(colors.black);term.clear();term.setCursorPos(1,1)
  term.setTextColor(colors.cyan)
  print("IGS CONTROL SUITE | ATM10")
  term.setTextColor(colors.white)
  print("Development edition | read-only / preview")
  for i,a in ipairs(apps) do print(i..". "..a[1]) end
  print("Q. Exit")
  local sel=ask("> ")
  if sel:lower()=="q" then break end
  local app=apps[tonumber(sel) or 0]
  if app then
    local args={}
    if app[3]=="stock" then
      args[1]=ask("ME bridge peripheral: ")
      local target=ask("Targets JSON path (blank = example): ")
      args[2]=target~="" and target or fs.combine(root,"stockpile/targets.example.json")
      local mon=ask("Monitor peripheral (blank = terminal): ")
      if mon~="" then args[3]=mon end
    elseif app[3]=="inventory" then
      args[1]=ask("Inventory peripheral: ")
      local mon=ask("Monitor peripheral (blank = terminal): ")
      if mon~="" then args[2]=mon end
    elseif app[3]=="monitor" then
      local mon=ask("Monitor peripheral (blank = terminal): ")
      if mon~="" then args[1]=mon end
    elseif app[2]=="ae2-monitor/monitor.lua" then
      print("AE2 uses attached monitors. Use a dedicated computer.")
    end
    if app[2]=="colony-exporter/exporter.lua" then
      print("Colony export remains dry-run by default. Check configuration.")
    end
    local original=term.current()
    local ok,result=pcall(shell.run,fs.combine(root,app[2]),table.unpack(args))
    term.redirect(original)
    if not ok then printError(result) elseif not result then printError("Program exited with error") end
    print("Press Enter to return to menu");read()
  end
end
term.setTextColor(colors.white)
