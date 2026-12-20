-- IGS Control Suite | one dedicated Powah Energizing Orb
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/orb.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local store=dofile(fs.combine(root,"lib/state.lua"))
local statePath="/igs-control-data/orb-state.json"
local guard=dofile(fs.combine(root,"lib/write-guard.lua"))
local writer=guard.new(IGS_AUTOMATION_GROUP and "Supervised Orb" or "Standalone Orb",IGS_AUTOMATION_GROUP,"orb")
local observe=not IGS_SERVICE and os._igsServices and os._igsServices.orb
local nextPoll=0

local function validate(settings)
  local names={}
  for _,name in ipairs({"source","orb","output"}) do
    local value=settings[name]
    if type(value)~="string" or value=="" or names[value] then return nil,"Set three distinct inventory names" end
    names[value]=true
  end
  if type(settings.jobs)~="table" or #settings.jobs==0 or #settings.jobs>32 then return nil,"Configure 1 to 32 jobs" end
  local jobs={}
  for _,job in ipairs(settings.jobs) do
    if type(job)~="table" or type(job.id)~="string" or not job.id:match("^[%w_-]+$") or jobs[job.id]
        or not config.item(job.result) or not config.amount(job.resultCount) or job.resultCount<1 or job.resultCount>64
        or not config.amount(job.batches) or job.batches<1 or job.batches>64 or type(job.ingredients)~="table" then
      return nil,"Invalid job ID, ingredients, result, or batch count"
    end
    local parts,total={},0
    for id,quantity in pairs(job.ingredients) do
      if not config.item(id) or id==job.result or not config.amount(quantity) or quantity<1 or quantity>64 then
        return nil,"Invalid ingredient in "..job.id
      end
      total=total+quantity
      parts[#parts+1]=id.."="..quantity
    end
    if total==0 or total>64 then return nil,"Recipe requires 1 to 64 total items" end
    table.sort(parts)
    job.signature=table.concat({settings.source,settings.orb,settings.output,
      table.concat(parts,","),job.result,tostring(job.resultCount)},"|")
    jobs[job.id]=job
  end
  return jobs
end

local function inventory(name)
  local slots=UI.call(name,"list")
  if type(slots)~="table" then return nil end
  local counts={}
  for slot,item in pairs(slots) do
    if not config.amount(slot) or slot<1 or type(item)~="table" or not config.item(item.name)
        or not config.amount(item.count) or item.count<1 then return nil end
    counts[item.name]=(counts[item.name] or 0)+item.count
  end
  return slots,counts
end

local function step(settings,jobs,state)
  local orbSlots,orbCounts=inventory(settings.orb)
  if not orbSlots or not inventory(settings.output) then return "Orb or output inventory unavailable" end
  local active=state.active
  local job
  if active then
    job=jobs[active.id]
    if not job or job.signature~=active.signature then return "Active job changed; restore the original wiring and recipe" end
  else
    if next(orbSlots) then return "Orb occupied; empty it before starting a job" end
    for _,candidate in ipairs(settings.jobs) do
      if (state.completed[candidate.id] or 0)<candidate.batches then job=candidate;break end
    end
    if not job then return "Queue complete" end
  end

  local result=orbCounts[job.result]
  if result or (active and active.draining) then
    if not active or (result and result>job.resultCount) then return "Unexpected Orb result" end
    for id in pairs(orbCounts) do if id~=job.result then return "Mixed result and ingredients; inspect Orb" end end
    if not active.draining then
      if result~=job.resultCount then return "Unexpected output count" end
      active.draining=true
      store.write(statePath,state)
    end
    if result then
      for slot,item in pairs(orbSlots) do
        guard.check(writer)
        local moved,err=UI.call(settings.orb,"pushItems",settings.output,slot,item.count)
        guard.interrupted(writer,err)
        if not config.amount(moved) or moved>item.count then return "Output transfer uncertain; check inventories" end
        if moved<item.count then return "Waiting for output space" end
      end
    end
    state.completed[job.id]=(state.completed[job.id] or 0)+1
    state.active=nil
    store.write(statePath,state)
    return "Delivered "..job.result
  end

  for id,amount in pairs(orbCounts) do
    if not job.ingredients[id] or amount>job.ingredients[id] then return "Unexpected Orb contents; inspect ingredients" end
  end
  if active and active.finishing then return "Final transfer needs reconciliation; check Orb" end
  if active and active.loaded then return "Waiting for the energized result" end
  local needed={}
  local remaining=0
  for id,amount in pairs(job.ingredients) do
    local need=amount-(orbCounts[id] or 0)
    if need>0 then needed[id]=need;remaining=remaining+need end
  end
  if not next(needed) then
    active.loaded=true
    store.write(statePath,state)
    return "Energizing "..job.id
  end
  local input,counts=inventory(settings.source)
  if not input then return "Ingredient inventory unavailable" end
  for id,need in pairs(needed) do
    if (counts[id] or 0)<need then return "Waiting for "..id end
  end
  if not active then
    active={id=job.id,signature=job.signature}
    state.active=active
    store.write(statePath,state)
  end
  for slot,item in pairs(input) do
    local need=needed[item.name] or 0
    if need>0 then
      local requested=math.min(need,item.count)
      local final=requested==remaining
      if final then
        active.finishing=true
        store.write(statePath,state)
      end
      guard.check(writer)
        local moved,err=UI.call(settings.source,"pushItems",settings.orb,slot,requested)
      guard.interrupted(writer,err)
      if not config.amount(moved) or moved>requested then return "Ingredient transfer uncertain; checking next scan" end
      if final then
        active.finishing=nil
        active.loaded=moved==requested
        store.write(statePath,state)
      end
      if moved<requested then return "Waiting for Orb space" end
      needed[item.name]=need-moved
      remaining=remaining-moved
    end
  end
  return "Loaded "..job.id
end

local function collect()
  local settings,problem=config.read(path)
  if not settings then return {UI.heading("Orb setup"),{problem,colors.orange}},problem end
  local jobs,err=validate(settings)
  if not jobs then return {{err,colors.orange}},err end
  local enabled=settings.enabled==true
  if enabled then
    local claimed,reason=guard.claim(writer,"ledger:orb",
      guard.equipment("inventory",settings.source),guard.equipment("inventory",settings.orb),
      guard.equipment("inventory",settings.output))
    if not claimed then return {UI.heading(settings.orb),UI.row("Write safety",reason,colors.orange)},reason end
  else guard.release(writer) end
  local state,stateError=store.read(statePath)
  if not state then return {{stateError,colors.orange}},stateError end
  state.completed=state.completed or {}
  if type(state.completed)~="table" or (state.active~=nil and type(state.active)~="table") then
    return {{"Invalid Orb state",colors.orange}},"Invalid Orb state"
  end
  for id,amount in pairs(state.completed) do
    if type(id)~="string" or not config.amount(amount) then return {{"Invalid completed counts",colors.orange}},"Invalid completed counts" end
  end
  local status,fault="Preview",nil
  local now=os.epoch("utc")
  if enabled then
    if now>=nextPoll then
      nextPoll=now+5000
      local ok,result=guard.run(writer,step,settings,jobs,state)
      status=ok and result or tostring(result)
      if not ok then fault=status end
    else status="Waiting for next cycle" end
  end
  local rows={UI.heading(settings.orb),UI.row("Queue",status)}
  for _,job in ipairs(settings.jobs) do
    rows[#rows+1]=UI.row(job.id,(state.completed[job.id] or 0).."/"..job.batches.." batches")
  end
  return rows,fault
end

local ok,err=pcall(UI.loop,"Powah Orb Automation",monitor,collect,5,{
  status="Recipe queue",service=observe and "orb" or nil,observe=observe~=nil and observe~=false,serviceConfig=path,
})
guard.finish(writer)
if not ok then error(err,0) end
