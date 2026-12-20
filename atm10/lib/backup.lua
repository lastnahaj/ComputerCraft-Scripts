-- Export local snapshots. Current permissions and transaction ledgers always win on restore.
local M={}
local data="/igs-control-data"
local function idle()
  assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop workers and writers first")
end
local function files(base,fn,dir)
  for _,key in ipairs(fs.list(fs.combine(base,dir or ""))) do
    local name=dir and dir.."/"..key or key
    local path=fs.combine(base,name)
    if fs.isDir(path) then files(base,fn,name) else fn(name,path) end
  end
end
local function read(path)
  local f=assert(fs.open(path,"rb"))
  local body=f.readAll() or ""
  f.close()
  return body
end
function M.verify(base,S,crc)
  local meta=assert(S.read(fs.combine(base,"index.json")))
  assert(meta.format==1 and meta.computer==os.getComputerID() and type(meta.files)=="table","Wrong backup identity")
  local count=0
  files(fs.combine(base,"data"),function(name,path)
    assert(meta.files[name]==crc(name,read(path)),"Invalid file "..name)
    count=count+1
  end)
  for _ in pairs(meta.files) do count=count-1 end
  assert(count==0 and next(meta.files),"Incomplete backup")
  return meta
end
function M.create(dir,S,crc)
  idle()
  local base=fs.combine(dir,"igs-backup-"..os.epoch("utc"))
  assert(not fs.exists(base) and fs.isDir(data),"Missing data or existing snapshot")
  local meta={format=1,computer=os.getComputerID(),files={}}
  files(data,function(name,path)
    if name:match("^pairings%.") or name:match("%.new$") then return end
    local dest=fs.combine(base,"data/"..name)
    fs.makeDir(fs.getDir(dest))
    local sum=crc(name,read(path))
    fs.copy(path,dest)
    assert(crc(name,read(dest))==sum,"Backup copy failed")
    meta.files[name]=sum
  end)
  S.write(fs.combine(base,"index.json"),meta)
  M.verify(base,S,crc)
  return base
end
function M.restore(base,S,crc,templates)
  idle()
  local meta=M.verify(base,S,crc)
  local stage=data..".restore"
  local old=data..".before-"..os.epoch("utc")
  assert(fs.isDir(data) and not fs.exists(stage) and not fs.exists(old),"Inspect restore folders")
  fs.copy(data,stage)
  files(data,function(name,path) assert(read(path)==read(fs.combine(stage,name)),"Incomplete save copy") end)
  fs.makeDir(stage.."/safe-mode")
  local allowed={["operations.json"]=true,["history-state.json"]=true,["maintenance.json"]=true,
    ["machine-state.json"]=true,["playlists.json"]=true}
  for _,t in ipairs(templates) do
    if t[1]~="network" and t[1]~="services" then allowed[t[3]]=true end
  end
  for name in pairs(meta.files) do
    if allowed[name] or name:match("^history%-blocks/igs%-%d+%-%d+%.json$") then
      local path=fs.combine(stage,name)
      local body=read(fs.combine(base,"data/"..name))
      assert(crc(name,body)==meta.files[name],"Backup changed")
      local value=assert(textutils.unserializeJSON(body))
      if name=="operations.json" then
        local current=assert(S.read(data.."/operations.json"))
        value.devices=current.devices or {}
      end
      if name=="connected.json" then
        for _,list in ipairs({value.switches or {},value.tasks or {}}) do for _,v in ipairs(list) do v.enabled=false end end
      end
      if value.enabled~=nil then value.enabled=false end
      if value.chat then value.chat.enabled=false end
      if name=="factory.json" then for _,route in ipairs(value.routes or {}) do route.enabled=false end end
      S.write(path,value)
    end
  end
  idle()
  fs.move(data,old)
  local ok,err=pcall(fs.move,stage,data)
  if not ok then fs.move(old,data);error(err,0) end
  return old
end
return M
