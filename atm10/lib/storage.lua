local M={}

function M.snapshot(ui,name,cached)
  local now=cached and os.epoch("utc")
  local cache=os._igsStock or {}
  local entry=cache[name]
  if not peripheral.isPresent(name) then cache[name]=nil;return nil,"Bridge disconnected" end
  if ui.call(name,"isOnline")==false or ui.call(name,"isConnected")==false then
    cache[name]=nil
    return nil,"Storage network offline"
  end
  if cached and entry and now>=entry.time and now<entry.untilTime then return entry.counts end
  local items=ui.first(name,{"getItems","listItems"})
  if type(items)~="table" then return nil,"Item scan unavailable" end
  local counts={}
  for _,item in pairs(items) do
    if type(item)~="table" or type(item.name)~="string" then return nil,"Invalid item scan" end
    local amount=item.amount or item.count
    if type(amount)~="number" or amount<0 or amount>=math.huge or amount%1~=0 then
      return nil,"Invalid item amount"
    end
    counts[item.name]=(counts[item.name] or 0)+amount
  end
  if cached then
    local ttl=5
    if fs.exists("/igs-control-data/factory.json") then
      local f=fs.open("/igs-control-data/factory.json","r")
      if f then
        local body=f.readAll();f.close()
        local prefs=textutils.unserializeJSON(body)
        if type(prefs)=="table" then ttl=tonumber(prefs.cacheSeconds) or 5 end
      end
    end
    local size=0
    for k,v in pairs(cache) do
      if now>=v.untilTime or size>=4 then cache[k]=nil else size=size+1 end
    end
    cache[name]={time=now,untilTime=now+1000*math.min(30,math.max(0,ttl)),counts=counts}
    os._igsStock=cache
  end
  return counts
end

return M
