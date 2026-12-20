-- One explicitly confirmed request at a time. Never replay an uncertain write.
local M={}
local path="/igs-control-data/dispatch.json"
function M.pending(store)
  return assert(store.read(path))
end
local function count(items,id)
  assert(type(items)=="table","Inventory unavailable")
  local total,slot,stack=0
  for key,item in pairs(items) do
    assert(type(item)=="table" and type(item.name)=="string" and type(item.count)=="number"
      and item.count>=0 and item.count%1==0,"Invalid inventory")
    if item.name==id then
      total=total+item.count
      if not slot then slot,stack=key,item.count end
    end
  end
  return total,slot,stack
end
function M.available(ui,route)
  local have,slot,stack=count(ui.call(route.source,"list"),route.item)
  local stored=count(ui.call(route.destination,"list"),route.item)
  return math.max(0,math.min(stack or 0,route.limit,route.maximum-stored)),slot,have,stored
end

function M.send(ctx,request)
  local guard,ui,store=ctx.guard,ctx.ui,ctx.store
  local craft=request.bridge
  local owner=guard.new("Manual dispatch")
  local first=craft and guard.equipment("craft",craft) or guard.equipment("inventory",request.source)
  local last=craft and first or guard.equipment("inventory",request.destination)
  assert(first and last and (craft or first~=last),"Check device names")
  assert(ctx.config.item(request.item),"Invalid item ID")
  assert(guard.claim(owner,"ledger:dispatch",first,last))
  local ok,result=guard.run(owner,function()
    local ledger=M.pending(store)
    local waiting=ledger.pending
    local holds=ledger.holds or {}
    assert(#holds<31,"Review previous dispatches")
    if waiting then holds[#holds+1]=waiting end
    ledger.holds=holds
    local n,slot=request.count
    if craft then
      assert(ctx.config.amount(n) and n>=1 and n<=1024,"Invalid quantity")
      local filter={name=request.item}
      local key=craft:gsub("[^%w_-]",function(c)return ("%%%02x"):format(c:byte()) end)
      assert(not next(assert(store.read("/igs-control-data/restock/"..key..".json"))),"Review pending restock")
      assert(ui.call(craft,"isCraftable",filter)==true and ui.call(craft,"isCrafting",filter)==false,
        "Busy or recipe unavailable")
    else
      assert(request.enabled==true and ctx.config.amount(request.limit) and request.limit<=1024
        and ctx.config.amount(request.maximum),"Route disabled or invalid")
      local live=assert(ctx.config.read("/igs-control-data/factory.json"))
      local valid=false
      for _,r in ipairs(live.routes or {}) do
        if r.enabled==true and r.source==request.source and r.destination==request.destination
            and r.item==request.item and r.limit==request.limit and r.maximum==request.maximum then valid=true end
      end
      assert(valid,"Route changed. Refresh")
      n,slot=M.available(ui,request)
      assert(n>0 and n<=request.count,"Stock changed. Refresh route")
    end
    local record={time=os.epoch("utc"),item=request.item,count=n,source=craft or request.source,
      destination=request.destination}
    ledger.pending=record
    store.write(path,ledger)
    local value,err
    if craft then
      guard.check(owner)
      value,err=ui.call(craft,"craftItem",{name=request.item,count=n})
    else
      local detail=ui.call(request.source,"getItemDetail",slot)
      if type(detail)~="table" or detail.name~=request.item then value=0
      else guard.check(owner);value,err=ui.call(request.source,"pushItems",request.destination,slot,n) end
    end
    os._igsStock=nil
    guard.interrupted(owner,err)
    if value==nil then return "Unknown result. Review dispatch" end
    if craft then
      assert(value==true or value==false or type(value)=="table","Check craft")
      record.status=value and "Submitted" or "Rejected"
      if type(value)=="table" then ctx.job=value end
    else
      assert(ctx.config.amount(value) and value<=n,"Check transfer")
      record.status="Moved "..value
    end
    ledger.pending=table.remove(holds,1)
    ledger.history=ledger.history or {}
    table.insert(ledger.history,1,record)
    ledger.history[33]=nil
    store.write(path,ledger)
    return record.status
  end)
  guard.finish(owner)
  assert(ok,result)
  return result
end
function M.review(ctx,stamp)
  assert(not next(os._igsAutomationOwners or {}),"Stop writers")
  local data=M.pending(ctx.store)
  assert(data.pending and data.pending.time==stamp,"Dispatch changed")
  data.history=data.history or {}
  data.pending.status="Reviewed"
  table.insert(data.history,1,data.pending)
  data.history[33]=nil
  data.pending=table.remove(data.holds or {},1)
  ctx.store.write(path,data)
end
return M
