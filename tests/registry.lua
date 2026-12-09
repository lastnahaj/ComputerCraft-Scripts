local function exists(path)
  local file = io.open(path, "r")
  if not file then return false end
  file:close()
  return true
end

local devices = {
  buffer = {types={"energy_storage"}, methods={"getEnergy", "getEnergyCapacity"}},
  bridge = {types={"me_bridge"}, methods={"listItems"}},
  chest = {types={"inventory"}, methods={"list"}},
  display = {types={"monitor"}, methods={}},
  forgotten = {},
}
peripheral = {
  getNames=function()
    local names = {}
    for name in pairs(devices) do names[#names+1] = name end
    return names
  end,
  getType=function(name) return table.unpack(devices[name].types or {}) end,
  getMethods=function(name) return devices[name].methods end,
}
fs = {combine=function(a,b) return a.."/"..b end, exists=exists, isDir=function() return false end}
local registry = dofile("atm10/lib/registry.lua")
local apps = {}
local found = registry.scan()
assert(#found == 4 and found[1].name == "bridge", "Skip detached devices and sort names")
for _, app in ipairs(registry.apps) do
  assert(not apps[app.id], "Duplicate ID "..app.id)
  assert(exists("atm10/"..app.path), "Missing module "..app.path)
  apps[app.id] = app
end
local function reason(id, snapshot)
  return registry.unavailable(apps[id], "atm10", snapshot or found)
end
assert(reason("center") == nil)
assert(reason("diagnostics") == nil)
assert(reason("energy") == nil)
assert(reason("powah"))
assert(reason("storage") == nil)
assert(reason("stockpile") == nil)
assert(reason("ae2") == nil)
assert(reason("colony"), "Legacy colony adapter requires getItems and exportItem")
assert(reason("inventory") == nil)
devices.chest = nil
assert(reason("inventory", registry.scan()))
assert(registry.unavailable(apps.center, "missing", found):find("Missing file", 1, true))
print("Registry capability and launch path checks passed")
