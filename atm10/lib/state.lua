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
  local free=fs.getFreeSpace(path)
  assert(type(free)~="number" or free>=math.max(500,#contents),"Insufficient space for saved data")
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

-- Immutable blocks shared between consecutive history saves. Promote the
-- small index last and keep blocks referenced by either recoverable index.
local history="/igs-control-data/history-state.json"
local blocks="/igs-control-data/history-blocks"
function M.history()
  local index,err=M.read(history)
  if not index then return nil,err end
  for _,entry in pairs(index) do
    if type(entry)=="table" and entry.blocks then
      local points={}
      for _,key in ipairs(entry.blocks) do
        if not key:match("^igs%-%d+%-%d+%.json$") then return nil,"Invalid history block" end
        local part=M.read(fs.combine(blocks,key))
        if not part or #part~=30 then return nil,"Missing history block "..key end
        for _,p in ipairs(part) do points[#points+1]={time=p[1],value=p[2]} end
      end
      for _,p in ipairs(entry.samples) do points[#points+1]=p end
      entry.samples={}
      for i=1+(entry.skip or 0),#points do table.insert(entry.samples,points[i]) end
    end
  end
  return index
end

local function saveHistory(updated)
  local index,seq,used={},0,{}
  local function keep(key) used[key]=true end
  local previous=assert(M.read(history))
  for _,entry in pairs(previous) do
    if type(entry)=="table" then for _,key in ipairs(entry.blocks or {}) do keep(key) end end
  end
  for id,entry in pairs(updated) do
    local points=entry.samples
    local old=previous[id]
    local out={signature=entry.signature,samples={}}
    local first=1
    if old and old.signature==entry.signature and old.blocks and #points>=30 then
      local total=#old.blocks*30+#old.samples-(old.skip or 0)
      local added=entry.appended and 1 or 0
      local skip=(old.skip or 0)+total+added-#points
      if skip>=0 and skip<#old.blocks*30 then
        out.blocks={}
        for i=math.floor(skip/30)+1,#old.blocks do
          table.insert(out.blocks,old.blocks[i])
        end
        out.skip=skip%30
        first=#out.blocks*30-out.skip+1
      end
    end
    while #points-first+1>=30 do
      local key
      repeat
        seq=seq+1
        key=("igs-%.0f-%d.json"):format(os.epoch("utc"),seq)
      until not fs.exists(fs.combine(blocks,key))
      local part={}
      for i=first,first+29 do part[#part+1]={points[i].time,points[i].value} end
      M.write(fs.combine(blocks,key),part)
      out.blocks=out.blocks or {}
      table.insert(out.blocks,key)
      first=first+30
    end
    for _,key in ipairs(out.blocks or {}) do keep(key) end
    for i=first,#points do out.samples[#out.samples+1]=points[i] end
    index[id]=out
  end
  M.write(history,index)
  if fs.isDir(blocks) then
    for _,key in ipairs(fs.list(blocks)) do
      local file=fs.combine(blocks,key)
      if key:match("^igs%-%d+%-%d+%.json$") and not used[key] and not fs.isDir(file) then fs.delete(file) end
    end
  end
end

function M.saveHistory(updated)
  assert(not os._igsSavingHistory,"History already saving")
  os._igsSavingHistory=true
  local ok,err=pcall(saveHistory,updated)
  os._igsSavingHistory=nil
  if not ok then error(err,0) end
end

function M.limit(key,default,max)
  local prefs=M.read("/igs-control-data/factory.json") or {}
  local value=prefs[key]
  if type(value)=="number" and value%1==0 and value>0 and value<=max then return value end
  return default
end
function M.log(source,message)
  local path="/igs-control-data/operations-log.json"
  local log=assert(M.read(path))
  local last=log[#log]
  message=tostring(message):sub(1,120)
  if last and last.source==source and last.message==message then return end
  log[#log+1]={source=source,time=os.epoch("utc"),message=message}
  local limit=M.limit("logLimit",32,256)
  while #log>limit do table.remove(log,1) end
  M.write(path,log)
end

return M
