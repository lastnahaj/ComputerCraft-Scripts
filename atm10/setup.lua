-- Copy a module's example settings into its persistent data path.
local module=(...)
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
  {"turtle-job","fleet/job.example.json","turtle-job.json"},
}

if not module then
  print("Run setup with a module name:")
  for _,entry in ipairs(templates) do print("  "..entry[1]) end
  print("Example: igs-control/setup.lua restock")
  return
end

for _,entry in ipairs(templates) do
  if entry[1]==module then
    local directory="/igs-control-data"
    local target=fs.combine(directory,entry[3])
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
