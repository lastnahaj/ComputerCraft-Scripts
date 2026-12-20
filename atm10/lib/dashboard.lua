-- Read-only dashboard. Share expensive readings across all visible displays.
local M={}
M.kinds={"Power","Storage","Reactor","Fluids","Alerts","History","Services"}
M.links={Power="energy",Storage="storage",Reactor="room",Fluids="fluids",Alerts="alerts",History="history",
  Services="coverage",Peers="network",Machines="machines",Orders="production",Disk="backup",Safety="security",
  Forecast="forecast",Schedule="scheduler",Colony="town",Speed="create",Pressure="energy",Weather="environment",
  Chemicals="chemicals",Crafts="craft"}
M.presets={Factory={"Power","Alerts","Machines","Peers","Services","Orders"},
  Storage={"Storage","Orders","Crafts","Chemicals","Fluids","Forecast"},
  Reactor={"Reactor","Power","Pressure","Fluids","History","Alerts"},
  Colony={"Colony","Weather","Crafts","Storage","Alerts","Peers"}}
local getters={Colony="getCitizenCount",Speed="getSpeed",Pressure="getPressure",Weather="getBiome",
  Chemicals="getChemicals",Crafts="getCraftingTasks"}
M.matches={
  Power=function(d,r) return d.methods.getEnergy or r.energyMeter(d) end,
  Storage=function(d) return d.methods.getItems or d.methods.listItems end,
  Reactor=function(d) return d.methods.getFuelAmount and d.methods.getNumberOfControlRods
    or d.methods.getActualBurnRate and d.methods.getDamagePercent or d.methods.getReactorInfo end,
  Fluids=function(d) return d.methods.tanks end,
}

local additions={"Peers","Machines","Orders","Disk","Safety","Forecast","Schedule","Colony","Speed","Pressure","Weather","Chemicals","Crafts"}
for _,kind in ipairs(additions) do
  if getters[kind] then M.matches[kind]=function(d) return d.methods[getters[kind]] end end
end
M.additions=additions
function M.layout(displays,name)
  local profile=displays[name]
  if profile then return profile end
  profile={widgets={},sources={},columns=0}
  for _,kind in ipairs(M.kinds) do profile.widgets[#profile.widgets+1]=kind end
  return profile
end

local function history(UI,store,channel)
  local saved=assert(store.history())
  local names={}
  for id in pairs(saved) do names[#names+1]=id end
  table.sort(names)
  channel=channel or names[1]
  local points=saved[channel] and saved[channel].samples
  if not points or #points==0 then return "No history",channel or "Start History" end
  local last=points[#points]
  local low,high=last.value,last.value
  local first=math.max(1,#points-19)
  for i=first,#points do low=math.min(low,points[i].value);high=math.max(high,points[i].value) end
  local glyphs,graph="._-=+*#@",""
  for i=first,#points do
    local index=high==low and 4 or 1+math.floor(7*(points[i].value-low)/(high-low))
    graph=graph..glyphs:sub(index,index)
  end
  local age=os.epoch("utc")-last.time
  return (age<0 or age>65000) and "Stale "..channel or channel.."  "..UI.value(last.value),graph
end

function M.reader(UI,registry,store,storage,devices,labels)
  local cache={}
  local function find(kind,name)
    for _,device in ipairs(devices) do
      if (not name or device.name==name) and M.matches[kind](device,registry) then return device end
    end
  end
  local function measure(kind,name,source)
    local path="/igs-control-data/"
    if kind=="Disk" then return UI.value(fs.getFreeSpace("/")),"Free bytes" end
    if kind=="Safety" then return fs.exists(path.."safe-mode") and "Paused" or "Normal","Local writes" end
    if kind=="Peers" then
      local n=0
      for _,p in pairs(os._igsNetwork and os._igsNetwork.peers or {}) do
        local age=os.epoch("utc")-p.time
        if age>=0 and age<=25000 then n=n+1 end
      end
      return n.." connected","Paired computers"
    end
    if kind=="Forecast" then
      local eta,label
      for id,entry in pairs(assert(store.history())) do
        local rate=store.forecast and store.forecast(entry,os.epoch("utc"))
        if rate and rate<0 then
          local t=entry.samples[#entry.samples].value/-rate
          if not eta or t<eta then eta,label=t,id end
        end
      end
      return eta and ("~%.1f min"):format(eta) or "No depletion",label or "Check History"
    end
    local file=({Machines="machine-state",Orders="orders",Schedule="schedule-state"})[kind]
    if file then
      local n,fault=0,0
      for _,v in pairs(assert(store.read(path..file..".json"))) do
        n=n+1
        if v.stalled or v.online==false or v.status=="Review" or kind=="Machines" and os.epoch("utc")-v.time>45000 then fault=fault+1 end
      end
      return n.." records",fault.." need review",fault>0 and colors.orange or colors.cyan
    end
    if kind=="History" then return history(UI,store,name) end
    if kind=="Alerts" then
      local data=assert(store.read("/igs-control-data/alert-history.json"))
      local total,first=0
      for label,active in pairs(data.states or {}) do
        if active then total=total+1;first=first or label end
      end
      if not data.states then return "No journal","Run Factory Alerts" end
      return total.." recorded active",first or "Last saved state",total>0 and colors.orange or colors.lime
    end
    if kind=="Services" then
      local total,fault=0,0
      for id in pairs(os._igsServices or {}) do
        total=total+1
        if UI.serviceHealth(id).label~="Running" then fault=fault+1 end
      end
      return total.." workers",fault.." need attention",fault>0 and colors.orange or colors.cyan
    end
    if not source then return name and "Offline / wrong API" or "No source",name or "Check devices",colors.orange end
    name=source.name
    local alias=labels[name] and labels[name].alias or name
    local function read(method) return UI.call(name,method) end
    local function ratio(value,max,unit)
      if type(value)~="number" or value<0 then return "Unavailable",alias,colors.orange end
      local pct=type(max)=="number" and max>0 and value/max or nil
      return UI.value(value)..unit..(pct and ("  %.0f%%"):format(pct*100) or ""),alias,colors.cyan,pct
    end
    if getters[kind] then
      local value=kind=="Chemicals" and UI.call(name,getters[kind],{}) or read(getters[kind])
      if type(value)=="table" then
        local count=0
        for _ in pairs(value) do count=count+1 end
        value=count..(kind=="Crafts" and " tasks" or " types")
      end
      return UI.value(value),alias
    end
    if kind=="Power" then
      if registry.energyMeter(source) then return ratio(read("getTransferRate"),nil," FE/t") end
      return ratio(read("getEnergy"),UI.first(name,{"getEnergyCapacity","getMaxEnergy"})," native")
    elseif kind=="Storage" then
      local counts,problem=storage.snapshot(UI,name,true)
      if not counts then return problem,alias,colors.orange end
      local total=0
      for _,count in pairs(counts) do total=total+count end
      return UI.value(total).." items",alias
    elseif kind=="Fluids" then
      local tanks=read("tanks")
      if type(tanks)~="table" then return "Unavailable",alias,colors.orange end
      local total=0
      for _,tank in pairs(tanks) do total=total+assert(tonumber(tank.amount)) end
      return UI.value(total).." mB",alias
    elseif source.methods.getActualBurnRate then
      return ratio(read("getActualBurnRate"),nil," burn/t")
    elseif source.methods.getReactorInfo then
      local info=read("getReactorInfo")
      return type(info)=="table" and tostring(info.status or "Unknown") or "Unavailable",alias
    end
    return ratio(read("getFuelAmount"),UI.first(name,{"getFuelAmountMax","getFuelCapacity"})," fuel")
  end
  return function(kind,name)
    local source=M.matches[kind] and find(kind,name)
    if source then name=source.name end
    local key=kind.."|"..(name or "")
    if not cache[key] then
      local ok,value,note,color,fraction=pcall(measure,kind,name,source)
      cache[key]=ok and {value,note,color,fraction} or {"Unavailable",name or "Check source",colors.orange}
    end
    return table.unpack(cache[key],1,4)
  end
end

function M.draw(UI,screen,profile,page,read,name,interactive)
  local w,h=screen.getSize()
  UI.clear(screen)
  local hits={}
  if w<15 or h<6 then UI.line(screen,1,"Resize display");return hits,1 end
  local alert,detail,tone=read("Alerts")
  if tone==colors.orange then name="! "..detail end
  local max=math.max(1,math.floor(w/22))
  local cols=math.min(max,profile.columns>0 and profile.columns or 3)
  local pages,used={{}},0
  local capacity=cols*math.floor((h-2)/4)
  for _,key in ipairs(profile.widgets) do
    local span=math.min(cols,(profile.sizes or {})[key] or 1)
    if used%cols+span>cols then used=used+cols-used%cols end
    if used+span>capacity then pages[#pages+1]={};used=0 end
    table.insert(pages[#pages],{key,used,span})
    used=used+span
  end
  page=(page-1)%#pages+1
  UI.band(screen,1,(" IGS  %d/%d   %s"):format(page,#pages,name),colors.cyan,colors.blue)
  for _,item in ipairs(pages[page]) do
    local key,slot,span=table.unpack(item)
    local kind=key:match("^[^#]+")
    local x,y=math.floor(slot%cols*w/cols)+1,2+4*math.floor(slot/cols)
    local width=math.floor(w/cols*span)-1
    local value,note,tone,fraction=read(kind,profile.sources[key])
    UI.card(screen,x,y,width,kind,value,note,tone==colors.cyan and profile.accent or tone or colors.cyan,profile.background)
    for line=y,y+2 do hits[#hits+1]={x=x,y=line,w=width,action={kind=kind,value=value,note=note,open=line==y}} end
    if fraction then
      UI.strip(screen,x,y+3,width,"",colors.white,colors.brown)
      UI.strip(screen,x,y+3,math.floor(width*math.min(1,fraction)),"",colors.white,colors.cyan)
    end
  end
  UI.footer(screen,hits,interactive and {{"<",-1},{">",1},{"BACK","back"}} or {{"<",-1},{">",1}})
  return hits,page
end

return M
