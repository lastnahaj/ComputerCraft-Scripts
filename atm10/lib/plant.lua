-- Factory calculations operate on snapshots and never issue device commands.
local M={}
function M.window(w,time)
  if not w or w.enabled~=true then return true end
  local a,b=w.start,w.finish
  assert(type(a)=="number" and type(b)=="number" and a>=0 and a<24 and b>=0 and b<=24 and a~=b,"Invalid UTC hours")
  local h=math.floor(time/3600000)%24
  if a<b then return h>=a and h<b end
  return h>=a or h<b
end

function M.forecast(entry,now)
  local points=entry.samples or {}
  local last=points[#points]
  local kind=(entry.signature or ""):match("^[^|]+")
  if kind~="energy" and kind~="item" and kind~="chemical-stock" and kind~="fluid-stock" then return nil,"Rate channel" end
  if #points<3 then return nil,"Need 3 samples" end
  if now-last.time>65000 or now<last.time then return nil,"Stale" end
  local start=math.max(1,#points-9)
  for i=start+1,#points do
    local dt=points[i].time-points[i-1].time
    if dt<=0 or dt>35000 then return nil,"Sample gap" end
  end
  local rate=(last.value-points[start].value)*60000/(last.time-points[start].time)
  local eta=rate<0 and last.value/-rate or nil
  return rate,eta and ("~%.1f min left"):format(eta) or rate>0 and "Refilling" or "Stable"
end

-- Reserve each ingredient only once within a plan. Stop on cycles or excessive expansion.
function M.plan(cfg,scan)
  local results,recipes,available={},{},{}
  for _,r in ipairs(cfg.recipes or {}) do
    assert(not recipes[r.item] and r.yield>=1 and r.yield%1==0,"Check duplicate recipes or yield")
    recipes[r.item]=r
  end
  for _,o in ipairs(cfg.orders or {}) do
    local name=o.peripheral
    if not available[name] then available[name]=scan(name) end
    local stock=available[name]
    local result={order=o,short={},used={},batches={}}
    results[#results+1]=result
    if stock then
      result.have=math.min(stock[o.item] or 0,o.target)
      local steps,path=0,{}
      local function need(item,count,depth)
        steps=steps+1
        assert(steps<=512 and depth<=12 and not path[item],"Recipe cycle or too many stages")
        assert(count>=0 and count<=1e9 and count%1==0,"Invalid material quantity")
        local used=math.min(stock[item] or 0,count)
        stock[item]=(stock[item] or 0)-used
        if used>0 then result.used[item]=(result.used[item] or 0)+used end
        count=count-used
        if count==0 then return end
        local r=recipes[item]
        if not r then result.short[item]=(result.short[item] or 0)+count;return end
        path[item]=true
        local batches=math.ceil(count/r.yield)
        result.batches[item]=(result.batches[item] or 0)+batches
        assert(next(r.materials),"Missing recipe inputs")
        for ingredient,n in pairs(r.materials) do
          assert(n>=1 and n%1==0,"Invalid recipe cost")
          need(ingredient,n*batches,depth+1)
        end
        path[item]=nil
      end
      need(o.item,o.target,0)
    end
  end
  return results
end

function M.survey(ui,cfg,now)
  local r=cfg.radius
  assert(type(r)=="number" and r%1==0 and r>=1 and r<=16,"Radius 1 to 16")
  local blocks,why=ui.call(cfg.scanner,"scanBlocks",r)
  local scan={time=now,scanner=cfg.scanner,radius=r,cores={},shells=0,collectors=0}
  if type(blocks)~="table" then
     scan.error=tostring(why or "Scanner unavailable"):sub(1,100);return scan end
  local valid=0
  for _,b in pairs(blocks) do
    if type(b)=="table" and type(b.name)=="string" then
      valid=valid+1
      if b.name=="oritech:black_hole_block" then
        local xyz="Position unavailable"
        if tonumber(b.x) and tonumber(b.y) and tonumber(b.z) then xyz=("%.1f / %.1f / %.1f"):format(b.x,b.y,b.z) end
        table.insert(scan.cores,xyz)
      elseif b.name=="oritech:black_hole_inner" or b.name=="oritech:black_hole_middle" or b.name=="oritech:black_hole_outer" then
        scan.shells=scan.shells+1
      elseif b.name=="oritech:particle_collector_block" then scan.collectors=scan.collectors+1 end
    end
  end
  if valid==0 then scan.error="No readable scan data" end
  return scan
end
function M.power(ui,cfg,now)
  local function meter(name)
    if not name or not peripheral.hasType(name,"energy_detector") then return end
    local n=ui.call(name,"getTransferRate")
    if type(n)=="number" and n>=0 then return n end
  end
  local v={time=now,output=meter(cfg.output),feed=meter(cfg.feed)}
  if cfg.output==cfg.feed then v.feed=nil end
  if v.output and v.feed then v.net=v.output-v.feed end
  if cfg.buffer and peripheral.isPresent(cfg.buffer) then
    v.stored=ui.call(cfg.buffer,"getEnergy")
    v.capacity=ui.first(cfg.buffer,{"getEnergyCapacity","getMaxEnergy"})
  end
  return v
end
function M.observatory(S,ui,cfg,now)
  local base="/igs-control-data/oritech-"
  if cfg.autoScan==true then
    local path=base.."scan.json"
    local last=assert(S.read(path))
    if not last.time or now-last.time>=1000*math.max(60,cfg.interval or 120) then
      local scan=M.survey(ui,cfg,now)
      S.write(path,scan)
      if scan.error or #scan.cores==0 then S.log("Oritech",scan.error or "No core seen within range") end
    end
  end
  if cfg.monitorPower==true then
    local path=base.."power.json"
    local list=assert(S.read(path))
    local v=M.power(ui,cfg,now)
    v.outputName,v.feedName=cfg.output,cfg.feed
    list[#list+1]=v
    while #list>60 do table.remove(list,1) end
    S.write(path,list)
    if not v.output or v.output<(cfg.minimumOutput or 0) then S.log("Oritech",v.output and "Low output" or "Output unavailable") end
  end
end
function M.observe(S,ui,cfg,settings,now)
  local path="/igs-control-data/"
  local state=assert(S.read(path.."machine-state.json"))
  local current={}
  for _,m in ipairs(cfg.machines or {}) do
    local name=m.peripheral
    local s=state[name] or {up=0,down=0,running=0,known=0}
    local dt=s.time and math.min(30000,math.max(0,now-s.time)) or 0
    local online=peripheral.isPresent(name)
    local active,output
    if online then
      local methods=ui.methods(name)
      for _,key in ipairs({"isRunning","getActive","isActive","getSpeed","getProductionRate"}) do
        if methods[key] then
          local value=ui.call(name,key)
          if type(value)=="number" then active=value~=0
          elseif type(value)=="boolean" then active=value end
          if active~=nil then break end
        end
      end
      if methods.list then
        local list=ui.call(name,"list")
        if type(list)=="table" then
          output=0
          for _,item in pairs(list) do output=output+item.count end
        end
      end
      s.up=s.up+dt
    else s.down=s.down+dt end
    if active~=nil then
      s.known=s.known+dt
      if active then s.running=s.running+dt end
    end
    s.rate=output and s.output and s.time and now>s.time and now-s.time<=30000 and (output-s.output)*60000/(now-s.time) or nil
    s.stop=active==false and (s.stop or now) or nil
    s.stalled=s.stop and now-s.stop>=1000*(m.stallSeconds or 60) or false
    s.output,s.time,s.online,s.active=output,now,online,active
    current[name]=s
  end
  for _,m in ipairs(cfg.machines or {}) do
    local d=current[m.dependsOn]
    current[m.peripheral].blocked=m.dependsOn and m.dependsOn~="" and (not d or not d.online or d.stalled) or false
  end
  if next(current) then S.write(path.."machine-state.json",current) end
  local file=path.."maintenance.json"
  local records=assert(S.read(file))
  local changed=false
  for _,m in ipairs(settings.maintenance or {}) do
    local name=m.peripheral
    local r=records[name] or {checked=now,losses=0,down=0}
    local online=peripheral.isPresent(name)
    if online~=r.online then
      changed=true
      if online then r.down=r.down+math.max(0,now-(r.since or now));r.since=nil
      else r.losses=r.losses+1;r.since=now end
      r.online=online
      records[name]=r
    end
  end
  if changed then S.write(file,records) end
  return current
end

function M.switch(ctx,request,on)
  local name,side=request.peripheral,request.side
  local cfg=assert(ctx.store.read("/igs-control-data/connected.json"))
  local found=false
  for _,entry in ipairs(cfg.switches or {}) do
    if entry.enabled==true and entry.peripheral==name and entry.side==side then found=true end
  end
  assert(found and ctx.config.side(side) and type(on)=="boolean","Disabled or changed switch")
  local guard=ctx.guard
  local owner=guard.new("Redstone",ctx.group)
  assert(guard.claim(owner,guard.equipment("redstone",name..":"..side)))
  local ok,why=guard.run(owner,function()
    local target=name=="local" and redstone or peripheral.hasType(name,"redstone_relay") and peripheral.wrap(name)
    assert(target and target.setOutput,"Relay unavailable")
    guard.check(owner)
    target.setOutput(side,on)
    assert(target.getOutput(side)==on,"Verify actual output")
  end)
  guard.finish(owner)
  assert(ok,why)
  return on and "On" or "Off"
end

-- Queue a target stock level. Only an explicitly enabled Restock worker can consume it.
function M.queue(ctx,bridge,item,amount,token,expires)
  assert(ctx.config.item(item) and ctx.config.amount(amount) and amount>=1 and amount<=1024,"Invalid batch")
  assert(not fs.exists("/igs-control-data/safe-mode"),"Factory Safe Mode")
  local counts=assert(ctx.storage.snapshot(ctx.ui,bridge))
  local path="/igs-control-data/orders.json"
  local orders=assert(ctx.store.read(path))
  for i=#orders,1,-1 do
    local o=orders[i]
    if token and o.token==token and o.expires and o.expires<=os.epoch("utc") then table.remove(orders,i) end
  end
  assert(#orders<32,"Clear finished orders")
  for _,o in ipairs(orders) do
    assert(o.bridge~=bridge or o.item~=item,"Order already queued")
  end
  orders[#orders+1]={bridge=bridge,item=item,remaining=amount,target=(counts[item] or 0)+amount,token=token,expires=expires}
  ctx.store.write(path,orders)
end

function M.schedule(ctx,cfg,now)
  local path="/igs-control-data/schedule-state.json"
  local saved=assert(ctx.store.read(path))
  local seen={}
  for i,t in ipairs(cfg.tasks or {}) do
    assert(i<=32 and type(t.id)=="string" and t.id:match("^[%w_-]+$") and not seen[t.id],"Choose unique task IDs")
    seen[t.id]=true
    if t.enabled==true then
      assert(ctx.config.amount(t.minutes) and t.minutes>=1 and t.minutes<=525600,"Invalid task interval")
      local slot=math.floor(now/(60000*t.minutes))
      local last=saved[t.id]
      if (not last or last.slot<slot and last.status~="Review") and M.window(cfg.window,now) then
        if t.kind=="inspection" or not fs.exists("/igs-control-data/safe-mode") then
          local entry={slot=slot,time=now,status="Review"}
          saved[t.id]=entry
          ctx.store.write(path,saved)
          local ok,status=pcall(function()
            if t.kind=="inspection" then return peripheral.isPresent(t.peripheral) and "Online" or "Offline" end
            if t.kind=="craft" then
              M.queue(ctx,t.bridge,t.item,t.count,t.id,(slot+1)*t.minutes*60000)
              return "Queued"
            end
            assert(t.kind=="switch","Unknown task")
            return M.switch(ctx,t,t.on)
          end)
          if ok then entry.status=status else entry.error=tostring(status):sub(1,96) end
          ctx.store.write(path,saved)
          ctx.store.log("Task "..t.id,entry.error or entry.status)
        end
      end
    end
  end
end
return M
