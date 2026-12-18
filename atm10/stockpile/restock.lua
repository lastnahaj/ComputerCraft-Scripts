-- IGS Control Suite | AE2 and Refined Storage restocking
local bridge,monitor,path=...
assert(bridge,"Usage: restock <bridge> [monitor] [config]")
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/restock.json"
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local storage=dofile(fs.combine(root,"lib/storage.lua"))
local guard=dofile(fs.combine(root,"lib/write-guard.lua"))
local writer=guard.new(IGS_AUTOMATION_GROUP and "Supervised restock" or "Standalone restock",IGS_AUTOMATION_GROUP,"restock")
-- A standalone worker must not start observing a later supervisor while it
-- still owns the bridge. Open a fresh viewer after starting the supervisor.
local observe=not IGS_SERVICE and os._igsServices and os._igsServices.restock
local nextAttempt,position=0,1
local outcomes={}
local activeJob,activeId
local store=dofile(fs.combine(root,"lib/state.lua"))
-- One durable intent per bridge, shared across config paths. Never infer that
-- an idle bridge means a previous submission was rejected.
local ledger="/igs-control-data/restock/"..bridge:gsub("[^%w_-]",function(c)
  return ("%%%02x"):format(c:byte())
end)..".json"

local function pending(counts)
  local job=assert(store.read(ledger))
  if not next(job) then return end
  assert(job.bridge==bridge and config.item(job.id) and config.amount(job.before)
    and config.amount(job.count) and job.count>0,"Invalid restock ledger")
  if (counts[job.id] or 0)>=job.before+job.count then
    store.write(ledger,{})
  else
    return "Review pending "..job.id.." x"..job.count.." in Operations"
  end
end

local cooldowns={}
local function targets(settings)
  if type(settings.targets)~="table" then return nil,"Add an item-to-quantity targets object" end
  local ids={}
  settings.policy={}
  for id,amount in pairs(settings.targets) do
    if type(amount)=="table" then
      if not config.amount(amount.minimum) or not config.amount(amount.maximum) or amount.minimum>amount.maximum
          or not config.amount(amount.priority or 0) or not config.amount(amount.cooldown or 60) then
        return nil,"Invalid minimum, maximum, priority or cooldown"
      end
      settings.policy[id]=amount
      amount=amount.maximum
      settings.targets[id]=amount
    end
    if not config.item(id) or not config.amount(amount) or amount>1000000000 then
      return nil,"Targets require item IDs and whole amounts"
    end
    ids[#ids+1]=id
  end
  if #ids==0 or #ids>128 then return nil,"Configure between 1 and 128 targets" end
  table.sort(ids,function(a,b)
    local x,y=(settings.policy[a] or {}).priority or 0,(settings.policy[b] or {}).priority or 0
    return x>y or x==y and a<b
  end)
  return ids
end

local function jobState(job)
  for _,method in ipairs({"hasErrorOccurred","isCalculationNotSuccessful","isCanceled","isDone"}) do
    if type(job[method])=="function" then
      local ok,value=pcall(job[method])
      if not ok then return "Job status unavailable" end
      if value==true then return method=="isDone" and "Craft completed" or "Craft did not complete",true end
    end
  end
  return "Waiting for submitted craft"
end

local function manage(ids,settings,counts,now)
  if settings.enabled~=true then return "Preview" end
  if activeJob then
    local status,finished=jobState(activeJob)
    if not finished then return status end
    store.write(ledger,{})
    outcomes[activeId]=status
    activeJob,activeId=nil,nil
  end
  local review=pending(counts)
  if review then return review end
  local manual=assert(store.read("/igs-control-data/dispatch.json"))
  if manual.pending and manual.pending.source==bridge then return "Review manual craft" end
  local methods=UI.methods(bridge)
  local craftable=methods.isCraftable and "isCraftable" or methods.isItemCraftable and "isItemCraftable"
  local crafting=methods.isCrafting and "isCrafting" or methods.isItemCrafting and "isItemCrafting"
  if not methods.craftItem or not craftable or not crafting then return "Bridge cannot verify crafting status" end
  if now<nextAttempt then return "Waiting for the next request window" end
  local running={}
  if methods.getCraftingTasks then
    local active=UI.call(bridge,"getCraftingTasks")
    if type(active)~="table" then return "Crafting task list unavailable" end
    for _,task in pairs(active) do
      local item=type(task)=="table" and type(task.resource)=="table" and task.resource.name
      if not config.item(item) then return "Waiting for unidentified bridge job" end
      running[item]=true
    end
  end
  for offset=0,#ids-1 do
    local index=next(settings.policy) and offset+1 or (position+offset-1)%#ids+1
    local id=ids[index]
    local deficit=settings.targets[id]-(counts[id] or 0)
    local policy=settings.policy[id] or {}
    if deficit>0 and not running[id] and (counts[id] or 0)<(policy.minimum or settings.targets[id])
        and now>=(cooldowns[id] or 0) then
      local filter={name=id}
      local busy=UI.call(bridge,crafting,filter)
      local known=UI.call(bridge,craftable,filter)
      if busy==false and known==true then
        os._igsStock=nil
        filter.count=math.min(deficit,settings.batch or 64)
        nextAttempt=now+60000
        cooldowns[id]=now+1000*math.max(60,policy.cooldown or 60)
        position=index%#ids+1
        store.write(ledger,{bridge=bridge,id=id,before=counts[id] or 0,count=filter.count,time=now})
        local result,err=UI.call(bridge,"craftItem",filter)
        guard.interrupted(writer,err)
        if result==false then store.write(ledger,{}) end
        local accepted=result==true or type(result)=="table"
        outcomes[id]=accepted and ("Requested "..filter.count) or tostring(err or "Request rejected")
        if type(result)=="table" and type(result.isDone)=="function" then
          activeJob,activeId=result,id
        end
        return accepted and "Craft requested" or "Craft rejected"
      elseif busy==true then outcomes[id]="Crafting"
      elseif known==false then outcomes[id]="No crafting pattern"
      else outcomes[id]="Crafting status unavailable" end
    end
  end
  return "Monitoring targets"
end

local function collect()
  local settings,err=config.read(path)
  if not settings then return {UI.heading("Restocking setup"),{err,colors.orange}},err end
  if type(settings.targets)=="table" then
    local copy={}
    for k,v in pairs(settings.targets) do copy[k]=v end
    settings={enabled=settings.enabled,batch=settings.batch,targets=copy}
  end
  if settings.targets==nil and settings.enabled==nil then settings={targets=settings} end
  local ids,problem=targets(settings)
  if not ids then return {{problem,colors.orange}},problem end
  if settings.batch~=nil and (not config.amount(settings.batch) or settings.batch<1 or settings.batch>1024) then
    local detail="Batch size must be a whole number from 1 to 1024"
    return {{detail,colors.orange}},detail
  end
  local enabled=settings.enabled==true
  if enabled then
    local claimed,reason=guard.claim(writer,guard.equipment("craft",bridge))
    if not claimed then return {UI.heading(bridge),UI.row("Write safety",reason,colors.orange)},reason end
  else guard.release(writer) end
  local counts,scanError=storage.snapshot(UI,bridge)
  if not counts then return {{scanError,colors.orange}},scanError end
  local state,fault="Preview",nil
  if enabled then
    local ok,result=guard.run(writer,manage,ids,settings,counts,os.epoch("utc"))
    state=result
    if not ok then fault=result end
  end
  local rows={UI.heading(bridge),UI.row("Restocking",state)}
  for _,id in ipairs(ids) do
    local have,want=counts[id] or 0,settings.targets[id]
    local suffix=have<want and (" | "..(outcomes[id] or "Low")) or ""
    rows[#rows+1]=UI.row(id,UI.value(have).."/"..UI.value(want)..suffix,have<want and colors.orange)
  end
  return rows,fault
end

local ok,err=pcall(UI.loop,"Stockpile Restock",monitor,collect,30,{
  status="Stock targets",service=observe and "restock" or nil,observe=observe~=nil and observe~=false,binding=bridge,serviceConfig=path,
})
guard.finish(writer)
if not ok then error(err,0) end
