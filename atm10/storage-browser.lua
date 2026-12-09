-- IGS Control Suite | read-only AE2 / RS browser
local bridge,monitor,search=...
assert(bridge,"Usage: storage-browser <bridge> [monitor] [search]")
if monitor=="" then monitor=nil end
search=(search or ""):lower()
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local snapshot, problem, total = {}, nil, 0
local byName = false

local function scan()
  snapshot, problem, total = {}, nil, 0
  if not peripheral.isPresent(bridge) then problem="Bridge disconnected";return end
  if UI.call(bridge,"isOnline")==false or UI.call(bridge,"isConnected")==false then
    problem="Storage network offline";return
  end
  local items=UI.first(bridge,{"getItems","listItems"})
  if type(items)~="table" then problem="Item scan failed";return end
  for _,item in pairs(items) do
    if type(item)=="table" and type(item.name)=="string" then
      local amount=tonumber(item.amount or item.count)
      if amount and amount>=0 and amount<math.huge then
        local label=type(item.displayName)=="string" and item.displayName or item.name
        snapshot[#snapshot+1]={label=label,id=item.name,amount=amount}
        total=total+amount
      end
    end
  end
end

local function view()
  local rows={UI.heading(bridge)}
  if problem then rows[#rows+1]={problem,colors.red};return rows end
  rows[#rows+1]=UI.metric("Total items",total)
  local matches={}
  for _,item in ipairs(snapshot) do
    if search=="" or (item.label.." "..item.id):lower():find(search,1,true) then
      matches[#matches+1]=item
    end
  end
  table.sort(matches,function(a,b)
    if byName then
      local first,second=a.label:lower(),b.label:lower()
      if first~=second then return first<second end
    end
    if not byName and a.amount~=b.amount then return a.amount>b.amount end
    return a.id<b.id
  end)
  local scope=search~="" and (' matching "'..search..'"') or ""
  rows[#rows+1]=UI.heading(("%d resources%s"):format(#matches,scope))
  if #matches==0 then rows[#rows+1]={"No matching resources",colors.lightGray} end
  for i=1,math.min(#matches,500) do
    local item=matches[i]
    rows[#rows+1]=UI.row(item.label,item.amount)
  end
  if #matches>500 then rows[#rows+1]={"First 500 shown. Refine the search to see more.",colors.orange} end
  return rows
end

UI.loop("Storage",monitor,scan,10,{
  view=view,
  toggle=function() byName=not byName end,
  toggleLabel=function() return byName and "A-Z" or "QTY" end,
  toggleActive=function() return byName end,
  search=function() write("Search (blank clears): ");search=read():lower() end,
})
