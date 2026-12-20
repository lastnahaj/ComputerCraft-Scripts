local M={protocol="igs.turtle.status.v1",interval=10,stale=35}

function M.whole(value,maximum)
  return type(value)=="number" and value>=0 and value<=maximum and value%1==0
end

function M.text(value,limit)
  return type(value)=="string" and value:gsub("%c",""):sub(1,limit) or nil
end

function M.decode(message)
  if type(message)~="table" or message.version~=1 or not M.whole(message.slots,16)
      or (message.fuel~="unlimited" and not M.whole(message.fuel,1000000000)) then return nil end
  local job=M.text(message.job,48)
  local progress=M.whole(message.progress,100) and message.progress or nil
  return {items=M.whole(message.items,1000000) and message.items or nil,location=M.text(message.location,48),slots=message.slots,fuel=message.fuel,job=job,progress=progress}
end

function M.open(name)
  assert(type(name)=="string" and peripheral.hasType(name,"modem"),"Configured modem unavailable")
  if rednet.isOpen(name) then return function() end end
  rednet.open(name)
  return function()
    if rednet.isOpen(name) then rednet.close(name) end
  end
end

return M
