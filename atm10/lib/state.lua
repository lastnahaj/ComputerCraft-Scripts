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
  local check=assert(fs.open(stage,"r"),"Cannot verify saved data")
  local readOk,saved=pcall(check.readAll)
  check.close()
  assert(readOk and saved==contents,"Incomplete saved data")
  if fs.exists(path) then
    if fs.exists(backup) then fs.delete(backup) end
    fs.move(path,backup)
  end
  fs.move(stage,path)
end

function M.log(source,message)
  local path="/igs-control-data/operations-log.json"
  local log=assert(M.read(path))
  local last=log[#log]
  message=tostring(message):sub(1,120)
  if last and last.source==source and last.message==message then return end
  log[#log+1]={source=source,time=os.epoch("utc"),message=message}
  while #log>32 do table.remove(log,1) end
  M.write(path,log)
end

return M
