-- IGS Control Suite | AE2 / RS searchable storage browser
-- Selected bridge, optional filter. Snapshot reads only; no crafting or transfers.
local args={...};local bridge=assert(args[1],"Usage: storage-browser <bridge> [monitor] [search]")
local monitor=args[2];if monitor=="" then monitor=nil end
local search=(args[3] or ""):lower()
local root=fs.getDir(shell.getRunningProgram())
local P=dofile(fs.combine(root,"lib/panel.lua"))
local function collect()
  if not peripheral.isPresent(bridge) then return {{"Bridge disconnected: "..bridge,colors.red}} end
  if P.call(bridge,"isOnline")==false or P.call(bridge,"isConnected")==false then return {{"Storage network offline",colors.red}} end
  local items,err=P.first(bridge,{"getItems","listItems"})
  if type(items)~="table" then return {{"Item scan failed: "..tostring(err or "API unavailable"),colors.red}} end
  local result,total={},0
  for _,it in pairs(items) do
    if type(it)=="table" and type(it.name)=="string" then
      local n=tonumber(it.amount or it.count)
      if n and n>=0 then
        local label=type(it.displayName)=="string" and it.displayName or it.name
        total=total+n
        if search=="" or (label.." "..it.name):lower():find(search,1,true) then
          result[#result+1]={label=label,id=it.name,n=n}
        end
      end
    end
  end
  table.sort(result,function(a,b) if a.n==b.n then return a.id<b.id end return a.n>b.n end)
  local rows={{bridge,colors.cyan},{"Matches: "..#result.." | Total items: "..P.value(total),colors.lightGray}}
  if search~="" then rows[#rows+1]={"Search: "..search,colors.cyan} end
  for i=1,math.min(#result,500) do local it=result[i];rows[#rows+1]={it.label.." | "..P.value(it.n),colors.white} end
  if #result>500 then rows[#rows+1]={"Showing top 500 matches; narrow search.",colors.orange} end
  return rows
end
P.loop("Storage Browser",monitor,collect,10)
