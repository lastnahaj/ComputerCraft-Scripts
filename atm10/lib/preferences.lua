local M = {}
local directory = "/igs-control-data"
local path = directory.."/launcher.json"
local staged = path..".new"
local backup = path..".previous"

local function read(filePath)
  local file = assert(fs.open(filePath, "r"), "Could not open launcher settings")
  local ok, contents = pcall(file.readAll)
  file.close()
  if not ok then error(contents, 0) end
  local data = textutils.unserializeJSON(contents)
  assert(type(data) == "table" and data.version == 1 and type(data.favorites) == "table",
    "Unsupported launcher settings")
  return data.favorites
end

function M.load()
  local source = fs.exists(path) and path or backup
  if not fs.exists(source) then return {} end
  local ok, favorites = pcall(read, source)
  if ok then return favorites end
  return {}, "Could not read launcher settings"
end

function M.setFavorite(id, enabled)
  -- Keep newer or damaged settings available for recovery.
  local favorites = {}
  if fs.exists(path) then favorites = read(path)
  elseif fs.exists(backup) then favorites = read(backup) end
  favorites[id] = enabled or nil
  assert(not fs.isDir(backup), "Launcher settings backup path is a directory")
  assert(not fs.isDir(staged), "Launcher settings staging path is a directory")
  fs.makeDir(directory)
  local contents = textutils.serializeJSON({version=1, favorites=favorites})
  local file = assert(fs.open(staged, "w"), "Could not stage launcher settings")
  local ok, err = pcall(file.write, contents)
  file.close()
  if not ok then error(err, 0) end
  if fs.exists(path) then
    if fs.exists(backup) then fs.delete(backup) end
    fs.move(path, backup)
  end
  -- load() can recover from the backup if the promotion fails.
  fs.move(staged, path)
  return favorites
end

return M
