-- Bounded application state. A previous copy survives interrupted promotion.
local M={}

function M.read(path)
  local backup=path..".previous"
  local source=fs.exists(path) and path or backup
  if not fs.exists(source) then return {} end
  local file=fs.open(source,"r")
  if not file then return nil,"Cannot open "..source end
  local ok,text=pcall(file.readAll)
  file.close()
  if not ok then return nil,"Cannot read "..source end
  local parsed,data=pcall(textutils.unserializeJSON,text)
  if not parsed or type(data)~="table" then return nil,"Invalid saved data: "..source end
  return data
end

function M.write(path,data)
  local stage,backup=path..".new",path..".previous"
  assert(not fs.isDir(stage) and not fs.isDir(backup) and not fs.isDir(path),"State path is a directory")
  local contents=textutils.serializeJSON(data)
  fs.makeDir(fs.getDir(path))
  local file=assert(fs.open(stage,"w"),"Cannot stage saved data")
  local ok,err=pcall(file.write,contents)
  file.close()
  if not ok then error(err,0) end
  if fs.exists(path) then
    if fs.exists(backup) then fs.delete(backup) end
    fs.move(path,backup)
  end
  fs.move(stage,path)
end

return M
