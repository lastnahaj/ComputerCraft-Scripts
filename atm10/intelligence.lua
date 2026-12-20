-- Factory Intelligence | Infinite Gaming Servers / LastNahaj
local monitor,id=...
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local function lib(name) return dofile(fs.combine(root,"lib/"..name..".lua")) end
local U,R,S,config=lib("panel"),lib("registry"),lib("state"),lib("config")
local dispatch=lib("dispatch")
local ctx={ui=U,store=S,config=config,guard=lib("write-guard")}
local data="/igs-control-data/"
R.installed(root)
local app
for _,a in ipairs(R.apps) do if a.id==id and a.mode=="intelligence" then app=a end end
assert(app,"Usage: intelligence <monitor or empty string> <app ID>")
local screen=U.open(monitor)
local C=lib("console")(U,screen,monitor)
local function sorted(t)
  local keys={}
  for key in pairs(t) do keys[#keys+1]=key end
  table.sort(keys)
  return keys
end
local function number(x) return type(x)=="number" and x==x and math.abs(x)<math.huge end
local function bar(x,max)
  if not number(max) or max<=0 then return "" end
  local n=math.max(0,math.min(10,math.floor(10*x/max)))
  return "["..("#"):rep(n)..("-"):rep(10-n).."] "
end
local selected,rows,settings,now,geo,window
local function row(label,action,tone) rows[#rows+1]={label,action,tone} end
local function metric(label,value,warning)
  row(label.."  "..U.value(value),nil,(value==nil or warning) and colors.orange or colors.cyan)
end
local function field(name,method) return (U.call(name,method)) end
local function get(method) return field(selected,method) end
local function stamp(t) return os.date("!%m-%d %H:%M",t/1000) end
local function export(prefix,lines)
  local file=data..prefix.."-"..os.epoch("utc")..".csv"
  assert(not fs.exists(file),"Export exists")
  fs.makeDir(data)
  local handle=assert(fs.open(file,"w"))
  local ok,err=pcall(handle.write,table.concat(lines,"\n").."\n")
  handle.close()
  assert(ok,err)
  C.message=file
end
local function help(text) row("?  "..text,function() C.message=text end) end
local guidance={
  grid="Assign meters in factory settings",town="Attach a Colony Integrator",
  environment="Connect an Environment Detector",chemicals="Set limits in factory settings",
  geo="Survey once per request",craft="Choose a recipe and review quantity",
  logistics="Set routes and caps in factory",planner="Set per-unit materials in factory",
  analytics="Collect samples in History",maintenance="Monitor while this app is open",
}
local pages={}
function pages.town()
  metric("Colony",get("getColonyName"))
  local raid,attack=get("isUnderRaid"),get("isUnderAttack")
  metric("Raid",raid,raid);metric("Attack",attack,attack)
  metric("Citizens",get("getCitizenCount"));metric("Capacity",get("getCitizenLimit"))
  metric("Happiness",get("getHappiness"));metric("Building sites",get("amountOfConstructionSites"))
  local citizens=get("getCitizens")
  if type(citizens)=="table" then
    local homeless,hungry,idle=0,0,0
    for _,c in pairs(citizens) do
      if not c.homeBuilding then homeless=homeless+1 end
      if c.needsBetterFood then hungry=hungry+1 end
      if c.isIdle then idle=idle+1 end
      if c.needsBetterFood or not c.homeBuilding or c.isIdle then
        row(tostring(c.name or c.id or "Citizen")..(c.needsBetterFood and " / Food" or "")..
          (not c.homeBuilding and " / Housing" or "")..(c.isIdle and " / Idle" or ""))
      end
    end
    metric("Without home",homeless,homeless>0);metric("Need better food",hungry,hungry>0);metric("Idle",idle)
  else row("Citizen data unavailable") end
  local count=get("getCitizenCount")
  if number(count) then
    local file=data.."population.json"
    local history=assert(S.read(file))
    if not history[1] or history[1].count~=count or history[1].source~=selected then
      table.insert(history,1,{source=selected,count=count,time=now});history[33]=nil
      pcall(S.write,file,history)
    end
    row("Population history",function()
      C.push("Population",function(line)
        for _,v in ipairs(history) do if v.source==selected then line(stamp(v.time).." / "..v.count) end end
      end)
    end)
  end
  for _,r in pairs(get("getRequests") or {}) do
    row(tostring(r.target or "Request").." / "..tostring(r.name or r.id or "?").." x"..tostring(r.count or "?"))
  end
  row("Recent deliveries / this computer",function()
    local ledger=assert(S.read(data.."colony/deliveries.json"))
    C.push("Deliveries",function(line)
      for _,v in ipairs(ledger.history or {}) do line(stamp(v.time).." "..v.item.." x"..v.count.." / "..v.target) end
    end)
  end)
  local orders=get("getWorkOrders")
  if type(orders)~="table" then row("Work orders unavailable");return end
  for _,o in pairs(orders) do
    metric(o.displayName or o.type or "Order",o.isClaimed and o.stage or "Unclaimed",not o.isClaimed)
  end
end
function pages.environment()
  for _,pair in ipairs({{"Dimension","getDimension"},{"Biome","getBiome"},{"Time","getTime"},
      {"Daylight","getDayLightLevel"},{"Sky light","getSkyLightLevel"},{"Block light","getBlockLightLevel"},
      {"Rain","isRaining"},{"Thunder","isThunder"},{"Sunny","isSunny"},{"Moon","getMoon"}}) do
    metric(pair[1],get(pair[2]))
  end
end
local refresh
function pages.geo()
  row("Survey current chunk",function()
    C.confirm("Scan (may consume fuel)",function()
      local result,err=U.call(selected,"chunkAnalyze")
      assert(type(result)=="table",err or "Scanner unavailable")
      geo={name=selected,time=os.epoch("utc"),counts=result}
      refresh()
    end)
  end)
  if not geo or geo.name~=selected then help("Scan manually near the mine");return end
  row("Survey UTC  "..stamp(geo.time))
  local report={"block,count"}
  row("Export ore report",function() export("ores",report) end)
  for _,name in ipairs(sorted(geo.counts)) do
    local value=geo.counts[name]
    if config.item(name) and config.amount(value) then
      metric(name,value);report[#report+1]=name..","..value
    end
  end
end
function pages.chemicals()
  local chemicals=U.call(selected,"getChemicals",{})
  assert(type(chemicals)=="table","Chemical network unavailable")
  local amounts={}
  for _,entry in pairs(chemicals) do
    assert(config.item(entry.name) and number(entry.amount) and entry.amount>=0,"Bad chemical sample")
    amounts[entry.name]=(amounts[entry.name] or 0)+entry.amount
  end
  local minimum=settings.chemicalMinimum or {}
  for name in pairs(minimum) do amounts[name]=amounts[name] or 0 end
  row("Native units  /  Set limits in factory")
  for _,name in ipairs(sorted(amounts)) do
    local count=amounts[name]
    local low=count<(minimum[name] or 0)
    metric((low and "LOW " or "")..name,count,low)
  end
  help("Use chemical-stock in History for trends")
end
function pages.grid()
  local groups,meters={},{}
  for _,meter in ipairs(settings.grid or {}) do
    local n,role,unit=meter.peripheral,meter.role,meter.unit
    assert(not meters[n],"Duplicate meter "..n)
    meters[n]=true
    local g=groups[unit] or {seen={},supply=0,demand=0,stored=0,capacity=0}
    groups[unit]=g
    local buffer=role=="stored"
    assert(g[role] and role~="capacity" and number(meter.factor) and meter.factor>0,"Check grid settings")
    local value
    if buffer or peripheral.hasType(n,"energy_detector") then value=field(n,buffer and "getEnergy" or "getTransferRate") end
    local cap=buffer and U.first(n,{"getEnergyCapacity","getMaxEnergy"})

    if number(value) and value>=0 and (not buffer or number(cap)) then
      g.seen[role]=true
      g[role]=g[role]+value*meter.factor
      if buffer then g.capacity=g.capacity+cap*meter.factor end
      metric(role.." / "..n,value*meter.factor)
    else g.missing=true;metric(n,nil) end
  end
  if not next(groups) then help("Configure meters in Settings / factory") end
  local history=assert(S.history())
  for unit,g in pairs(groups) do
    row("Grid / "..unit)
    if g.missing or not g.seen.demand or not g.seen.supply then row("Incomplete grid. Check sensors",nil,colors.orange)
    else
      local net=g.supply-g.demand
      for channel,e in pairs(history) do
        local name=(e.signature or ""):match("^transfer|([^|]+)")
        if name and meters[name] then
          for _,meter in ipairs(settings.grid) do
            if meter.peripheral==name and meter.unit==unit and #e.samples>0 then
              local peak,graph=0,""
              for _,v in ipairs(e.samples) do peak=math.max(peak,v.value) end
              for i=math.max(1,#e.samples-20),#e.samples do
                local idx=1+math.floor(7*e.samples[i].value/math.max(1,peak))
                graph=graph..("._-=+*#@"):sub(idx,idx)
              end
              row(channel.." / "..meter.role.." peak "..U.value(peak*meter.factor))
              row(graph)
            end
          end
        end
      end
      metric("Supply / t",g.supply);metric("Demand / t",g.demand);metric("Net / t",net,net<0)
      if g.capacity>0 then
        metric(bar(g.stored,g.capacity).."Stored",g.stored)
        if net<0 then metric("Empty in ticks",-g.stored/net) end
      end
    end
  end
end
function pages.planner()
  local devices={}
  for _,plan in ipairs(settings.plans or {}) do
    local name=plan.peripheral
    local stock=devices[name]
    if not stock then
      local list=field(name,"list")
      if type(list)=="table" then
        stock={}
        for _,v in pairs(list) do stock[v.name]=(stock[v.name] or 0)+v.count end
      else stock=lib("storage").snapshot(U,name,true) end
      devices[name]=stock
    end
    row(plan.label.."  /  "..name)
    if stock then
      local have=stock[plan.item] or 0
      metric(bar(have,plan.target)..plan.item,have.."/"..plan.target)
      for material,cost in pairs(plan.materials) do
        local need=math.max(0,plan.target-have)*cost
        local short=math.max(0,need-(stock[material] or 0))
        metric(material,need.." need / "..short.." short",short>0)
      end
    else row("Stock unavailable") end
  end
  help("Set target and inputs per unit in factory")
end
function pages.analytics()
  local history=assert(S.history())
  local csv={"channel,time_ms,value"}
  row("Range  /  "..(window and window.." min" or "All"),function()
    window=not window and 5 or window==5 and 30 or window==30 and 60 or nil
    refresh()
  end)
  row("Export displayed samples",function() export("production",csv) end)
  for _,name in ipairs(sorted(history)) do
    local entry=history[name]
    local sum,peak,count,first,last,gaps=0,-math.huge,0,nil,nil,false
    assert(name:match("^[%w_][%w_-]*$"),"Invalid channel")
    for _,p in ipairs(entry.samples) do
      if number(p.value) and number(p.time) and (not window or now-p.time<=window*60000) then
        if last and (p.time<=last.time or p.time-last.time>35000) then gaps=true end
        first=first or p
        last=p
        sum,peak,count=sum+p.value,math.max(peak,p.value),count+1
        csv[#csv+1]=name..","..p.time..","..p.value
      end
    end
    if last then
      row(name.."  /  "..count.." samples")
      metric("Mean / peak",U.value(sum/count).." / "..U.value(peak))
      local graph=""
      for _,p in ipairs(entry.samples) do
        if number(p.time) and number(p.value) and p.time>=first.time then
          local i=math.max(1,math.min(8,1+math.floor(p.value/math.max(1,peak)*7)))
          graph=(graph..("._:-=*#@"):sub(i,i)):sub(-32)
        end
      end
      row(graph,nil,colors.cyan)
      if gaps or now-last.time>65000 or now<last.time then row("Gap or stale data",nil,colors.orange)
      elseif count>1 and not entry.signature:find("flow|",1,true) and not entry.signature:match("^transfer") then
        local rate=(last.value-first.value)*60000/(last.time-first.time)
        metric("Net / min",rate,rate<0)
        if rate<0 then metric("Minutes remaining",-last.value/rate) end
        if rate==0 then row("Flat stock / check output") end
      end
    end
  end
  help("Collect channels with Factory History")
end
function pages.maintenance()
  local path=data.."maintenance.json"
  local state=assert(S.read(path))
  local changed=false
  local log=assert(S.read(data.."operations-log.json"))
  local failures={}
  for _,e in ipairs(log) do failures[e.source]=(failures[e.source] or 0)+1 end
  for _,device in ipairs(settings.maintenance or {}) do
    local n=device.peripheral
    local record=state[n]
    local online=peripheral.isPresent(n)
    if not record then
      record={checked=now,losses=0,down=0}
      state[n]=record
      changed=true
    end

    if online~=record.online then
      record.online=online
      if online then
        if record.since then record.down=record.down+math.max(0,now-record.since) end
        record.since=nil
      else record.since=now;record.losses=record.losses+1 end
      changed=true
    end
    metric(n,online and "Online" or "Offline",not online)
    metric("Losses",record.losses)
    metric("Observed downtime (min)",(record.down+math.max(0,now-(record.since or now)))/60000)
    local due=record.checked+device.hours*3600000
    row((due<=now and "DUE " or "Check by ")..stamp(due).." UTC",function()
      C.confirm("Mark checked "..n,function() local latest=assert(S.read(path));latest[n]=latest[n] or record;latest[n].checked=os.epoch("utc");S.write(path,latest);refresh() end)
    end,due<=now and colors.orange)
  end
  if changed and not (os._igsServices and os._igsServices.operations) then S.write(path,state) end
  for source,n in pairs(failures) do metric(source.." logged faults",n,n>1) end
  help("Set inspection hours in factory")
end
local function confirm(request)
  local label=request.item.." x"..request.count
  C.push("Review",function(line)
    line(label)
    line("From  "..(request.bridge or request.source))
    if request.destination then line("To  "..request.destination) end
    line("Submit once",function()
      C.confirm(label,function()
        C.back()
        local result=dispatch.send(ctx,request)
        refresh()
        C.message=result
      end)
    end)
  end)
end
local function ledger()
  local state=dispatch.pending(S)
  if state.pending then
    local p=state.pending
    row("Uncertain / "..p.item.." x"..p.count,nil,colors.orange)
    row("Check "..p.source.." before retry")
    row("Mark reconciled",function()
      C.confirm("Allow new requests",function() dispatch.review(ctx,p.time);refresh() end)
    end)
  end
  for _,e in ipairs(state.history or {}) do
    row(stamp(e.time).." "..e.status.." "..e.item.." x"..e.count,function()
      C.message=e.source.." > "..(e.destination or "craft")
    end)
  end
end
function pages.craft()
  row("Find recipe",function()
    local recipes=U.call(selected,"getCraftableItems",{})
    assert(type(recipes)=="table","Recipe list unavailable")
    local names={}
    for _,v in pairs(recipes) do if config.item(v.name) then names[v.name]=true end end
    C.search("Recipe",sorted(names),function(item)
      local request={bridge=selected,item=item,count=1}
      C.push(item,function(line)
        line("Quantity  "..request.count,function()
          C.edit("Quantity",request.count,function(n) request.count=n end,1,1024)
        end)
        line("Review craft",function() C.back();confirm(request) end)
      end)
    end)
  end)
  for _,p in ipairs(assert(S.read(data.."connected.json")).presets or {}) do
    row("Preset "..p.item.." x"..p.count,function()
      confirm({bridge=selected,item=p.item,count=p.count})
    end)
  end
  if ctx.job then
    for _,method in ipairs({"hasErrorOccurred","isCalculationNotSuccessful","isCanceled","isDone"}) do
      if ctx.job[method] and ctx.job[method]() then
        metric("Latest craft",method=="isDone" and "Done" or "Failed / cancelled",method~="isDone");break
      end
    end
  end
  local tasks=get("getCraftingTasks")
  if type(tasks)=="table" then
    for _,job in pairs(tasks) do
      metric((job.resource or {}).name or "Task",U.value(job.crafted).."/"..U.value(job.quantity))
    end
    if not next(tasks) then row("No active tasks") end
  else row("Task list unavailable") end
  for _,cpu in pairs(get("getCraftingCPUs") or {}) do metric(cpu.name or "CPU",cpu.isBusy and "Busy" or "Idle") end
  ledger()
end
function pages.logistics()
  for _,route in ipairs(settings.routes or {}) do
    local ok,n,_,have,stored=pcall(dispatch.available,U,route)
    row(route.source.." > "..route.destination)
    if ok then
      metric(route.item,have.." / "..stored.." stored")
      if route.enabled==true and n>0 then
        row("Review move x"..n,function()
          local request={}
          for k,v in pairs(route) do request[k]=v end
          request.count=n
          confirm(request)
        end)
      else row(route.enabled and "No transfer needed" or "Preview only") end
    else row("Inventory or route unavailable") end
  end
  ledger()
  help("Set one-stack routes in factory")
end

refresh=function()
  rows={}
  now=os.epoch("utc")
  local ok,err=pcall(function()
    settings=assert(S.read(data.."factory.json"))
    if app.requirements then
      local names=R.candidates(R.scan(),app.requirements[1].matches)
      selected=selected or names[1]
      if id~="logistics" then
        row("Device  /  "..(selected or "None"),function()
          C.search("Device",names,function(value) selected=value;ctx.job=nil;refresh() end)
        end)
        assert(selected and peripheral.isPresent(selected),"Source offline")
      end
    end
    pages[id]()
  end)
  if not ok then row(tostring(err),nil,colors.orange) end
end
local restore=U.applyPalette(screen)
local timer
local ok,err=pcall(function()
  C.push(app.name:sub(5),function(line)
    for _,entry in ipairs(rows) do line(table.unpack(entry,1,3)) end
    line("Refresh",refresh)
    line("?  "..guidance[id])
  end)
  refresh()
  timer=os.startTimer(15)
  local draw=true
  while not C.done do
    if draw then C.draw() end
    local event,a,x,y=os.pullEvent()
    draw=false
    if event=="peripheral_detach" and a==monitor then break end
    if event=="timer" and a==timer then
      refresh();timer=os.startTimer(15);draw=true
    elseif event=="peripheral" or event=="peripheral_detach" then refresh();draw=true
    elseif event=="term_resize" or event=="monitor_resize" then draw=true
    elseif event~="timer" then
      local worked,reason=pcall(C.event,event,a,x,y)
      draw=not worked or reason
      if not worked then C.message=tostring(reason):gsub("^.*:%d+: ","") end
    end
  end
end)
if timer then os.cancelTimer(timer) end
pcall(U.clear,screen)
restore()
if not ok then error(err,0) end
