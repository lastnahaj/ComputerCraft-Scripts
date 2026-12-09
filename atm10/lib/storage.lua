local M={}

function M.snapshot(ui,name)
  if not peripheral.isPresent(name) then return nil,"Bridge disconnected" end
  if ui.call(name,"isOnline")==false or ui.call(name,"isConnected")==false then
    return nil,"Storage network offline"
  end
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
  return counts
end

return M
