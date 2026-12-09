-- Copy a module's example settings into its persistent data path.
local module, targetModule=...
local root=fs.getDir(shell.getRunningProgram())
local templates={
  {"alerts","alerts.example.json","alerts.json"},
  {"colony","colony-exporter/delivery.example.json","colony.json"},
  {"fleet","fleet/example.json","fleet.json"},
  {"fluids","fluids.example.json","fluids.json"},
  {"history","history.example.json","history.json"},
  {"orb","orb.example.json","orb.json"},
  {"restock","stockpile/restock.example.json","restock.json"},
  {"scada","scada/example.json","scada.json"},
  {"services","services.example.json","services.json"},
  {"turtle-job","fleet/job.example.json","turtle-job.json"},
}

if module=="boot" then
  local path="/startup/igs-services.lua"
  assert(not fs.exists(path),"IGS startup entry already exists")
  fs.makeDir("/startup")
  local file=assert(fs.open(path,"w"),"Cannot create IGS startup entry")
  file.writeLine('shell.run("/igs-control/services.lua", "start")')
  file.close()
  print("Added "..path)
  return
end

if not module then
  print("Run setup with a module name:")
  for _,entry in ipairs(templates) do print("  "..entry[1]) end
  print("Example: igs-control/setup.lua restock")
  print("Use setup edit <module> to edit settings, or setup boot to add startup.")
  return
end

for _,entry in ipairs(templates) do
  if entry[1]==(module=="edit" and targetModule or module) then
    local directory="/igs-control-data"
    local target=fs.combine(directory,entry[3])
    if module=="edit" then
      if not fs.exists(target) then assert(shell.run(shell.getRunningProgram(),targetModule),"Could not create settings") end
      if targetModule=="alerts" then
        shell.run(fs.combine(root,"alert-settings.lua"))
      else
        shell.run("edit",target)
      end
      return
    end
    if fs.exists(target) then
      print("Settings already exist at "..target)
      return
    end
    local source=fs.combine(root,entry[2])
    assert(fs.exists(source) and not fs.isDir(source),"Missing installed template: "..entry[2])
    fs.makeDir(directory)
    fs.copy(source,target)
    print("Edit /"..target:gsub("^/+",""))
    return
  end
end

error("Unknown module. Run setup without arguments for the list.",0)
