-- IGS Connected Factory | Infinite Gaming Servers / LastNahaj
local monitor,id=...
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local function lib(name) return dofile(fs.combine(root,"lib/"..name..".lua")) end
local U,R,S,P=lib("panel"),lib("registry"),lib("state"),lib("plant")
local ctx={ui=U,store=S,config=lib("config"),guard=lib("write-guard"),storage=lib("storage")}
local data="/igs-control-data/"
local safe=data.."safe-mode"
local function loadData(name) return assert(S.read(data..name..".json")) end
local function sorted(t)
  local keys={}
  for k in pairs(t) do keys[#keys+1]=k end
  table.sort(keys)
  return keys
end
local function stamp(n) return os.date("!%m-%d %H:%M",n/1000) end
local function idle()
  assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop workers first")
end
R.installed(root)
local app
for _,a in ipairs(R.apps) do if a.id==id and a.mode=="connected" then app=a end end
assert(app,"Usage: connected <monitor or empty string> <installed app ID>")
local screen=U.open(monitor)
local C=lib("console")(U,screen,monitor)
local rows,cfg,now,refresh,query
local pages={}
local function row(label,action,tone) rows[#rows+1]={label,action,tone} end
local function warn(label) row(label,nil,colors.orange) end
local function confirm(label,action)
  C.confirm(label,function()
    local message=action()
    refresh()
    C.message=message or "Saved"
  end)
end
local function config()
  row("Edit settings in OPS  /  connected",function()
    shell.execute(fs.combine(root,"operations.lua"),monitor or "")
    refresh()
  end)
end
local function peers(compact)
  local net=os._igsNetwork
  if not net then warn("Network service stopped");return end
  for _,n in ipairs(sorted(net.peers)) do
    local p=net.peers[n]
    local stale=now<p.time or now-p.time>25000
    row("#"..n.." "..p.group.." / "..p.name,nil,stale and colors.orange or colors.cyan)
    if stale then warn("Last seen "..stamp(p.time))
    else
      row(p.summary)
      if p.alarm then warn(p.alarm) end
      if p.version~=R.version then warn("Version mismatch "..p.version)
      elseif not compact then row("v"..p.version.." / "..math.floor((now-p.time)/1000).."s ago") end
    end
  end
  if not compact then
    for _,n in ipairs(sorted(net.seen)) do if not net.peers[n] then row("Unverified hint #"..n) end end
    row("Rejected signatures "..net.rejected)
    for _,key in ipairs(sorted(net.bindings)) do
      local ok=ctx.guard.allowed({key})
      row(key.." / "..net.bindings[key]..(ok and " permitted" or " blocked"))
    end
  end
end
function pages.network()
  local settings=loadData("network")
  row((settings.name or "Computer").." #"..os.getComputerID().." / v"..R.version)
  row("Group "..(settings.group or "-").." / hub "..(settings.hub or "-"))
  peers(false)
  row("Configure network + services in OPS")
  row("Recent peer changes",function()
    local events=loadData("operations-log")
    C.push("Incidents",function(line)
      for i=#events,1,-1 do
        local e=events[i]
        if e.source:match("^Peer ") then line(stamp(e.time).." "..e.source.." "..e.message) end
      end
    end)
  end)
end
function pages.command()
  local journal=loadData("alert-history")
  if fs.exists(safe) then warn("SAFE MODE") end
  row("#"..os.getComputerID().." / "..#R.scan().." devices")
  for label,active in pairs(journal.states or {}) do if active then warn(label) end end
  for name in pairs(os._igsServices or {}) do row(name.." / "..U.serviceHealth(name).label) end
  for _,v in ipairs(ctx.guard.status()) do row(v) end
  row("Disk "..fs.getFreeSpace("/").." B free")
  peers(true)
end
pages.pocket=pages.command
function pages.security()
  local paused=fs.exists(safe)
  row(paused and "Safe Mode ON / Resume" or "Enable Factory Safe Mode",function()
    confirm(paused and "Resume writes" or "Block new writes",function()
      if paused then
        idle()
        assert(fs.isDir(safe) and #fs.list(safe)==0,"Inspect Safe Mode marker")
        fs.delete(safe)
      else fs.makeDir(safe) end
      S.log("Security",paused and "Safe Mode off" or "Safe Mode on")
    end)
  end)
  for key,owner in pairs(os._igsAutomationOwners or {}) do
    if owner.uncertain then
      row("Review "..key,function()
        confirm("Reconciled all "..owner.label,function() ctx.guard.reconcile(key) end)
      end)
    end
  end
  local peers=loadData("pairings")
  row("Pair computer",function()
    idle()
    assert(not monitor,"Pair on the computer terminal")
    C.edit("Peer ID",0,function(n)
      assert(n~=os.getComputerID() and #sorted(peers)<16 and not peers[tostring(n)],"Check peer")
      U.clear(screen)
      print("Paste 64 random hex digits")
      local key=read("*")
      assert(#key==64 and key:match("^%x+$"),"Invalid key")
      for _,v in pairs(peers) do assert(v.key~=key,"Use a unique key") end
      idle()
      peers[tostring(n)]={key=key,share=false,grant=false}
      S.write(data.."pairings.json",peers)
      S.log("Security","Paired #"..n)
      refresh()
    end,0,2147483647)
  end)
  for _,n in ipairs(sorted(peers)) do
    local p=peers[n]
    for _,kind in ipairs({"share","grant","remove"}) do
      local title="#"..n.." "..kind..(kind=="remove" and "" or p[kind] and " ON" or " OFF")
      row(title,function()
        confirm("Change "..title,function()
          idle()
          local current=loadData("pairings")
          assert(current[n] and current[n].key==p.key,"Pairing changed")
          if kind=="remove" then current[n]=nil else current[n][kind]=not p[kind] end
          S.write(data.."pairings.json",current)
          S.log("Security","Changed "..title)
        end)
      end)
    end
  end
  for _,e in ipairs(loadData("operations-log")) do
    if e.source=="Security" then row(stamp(e.time).." "..e.message) end
  end
end
function pages.backup()
  local B,crc=lib("backup"),lib("checksum")()
  for _,drive in ipairs(fs.list("/")) do
    if drive:match("^disk%d*$") and fs.isDir(drive) and fs.getDrive(drive)~="hdd" then
      row("Export to "..drive,function()
        confirm("Snapshot "..drive,function() return B.create(drive,S,crc) end)
      end)
    end
  end
  row("Create local snapshot",function()
    confirm("Snapshot user data",function() return B.create("/",S,crc) end)
  end)
  local function list(dir)
    for _,name in ipairs(fs.list(dir)) do
      if name:match("^igs%-backup%-%d+$") then
        local base=fs.combine(dir,name)
        row("Verify "..base,function()
          B.verify(base,S,crc)
          C.push("Verified",function(line)
            line("Keep current ledgers and permissions")
            line("Restore settings and history",function()
              confirm("Restore in Safe Mode",function() return "Prior "..B.restore(base,S,crc,lib("templates")) end)
            end)
          end)
        end)
      end
    end
  end
  list("/")
  for _,d in ipairs(fs.list("/")) do if d:match("^disk%d*$") and fs.isDir(d) then list(d) end end
  row("Free "..fs.getFreeSpace("/").." B")
  if fs.isDir(data) then
    for _,name in ipairs(fs.list(data)) do
      if name:match("^production%-%d+%.csv$") or name:match("^ores%-%d+%.csv$") then
        row("Remove export "..name,function()
          confirm("Delete "..name,function()
            local path=data..name
            assert(not fs.isDir(path))
            fs.delete(path)
          end)
        end)
      end
    end
  end
end
function pages.forecast()
  local history=assert(S.history())
  for _,name in ipairs(sorted(history)) do
    local rate,estimate=P.forecast(history[name],now)
    row(name.." / "..estimate,nil,rate and rate<0 and colors.orange or colors.cyan)
    if rate then row(("%+.2f per min"):format(rate)) end
  end
  if not next(history) then warn("Collect History first") end
end
local function inventory(name)
  if U.methods(name).list then
    local list=U.call(name,"list")
    if type(list)~="table" then return end
    local counts,used={},0
    for _,s in pairs(list) do counts[s.name]=(counts[s.name] or 0)+s.count;used=used+1 end
    return counts,used,U.call(name,"size")
  end
  local source=ctx.storage.snapshot(U,name,true)
  if not source then return end
  local copy={}
  for key,n in pairs(source) do copy[key]=n end
  return copy,U.call(name,"getUsedItemStorage"),U.call(name,"getMaxItemStorage")
end
function pages.warehouse()
  row("Search  /  "..(query or "All"),function() C.edit("Item or location",query,function(q) query=q:lower();refresh() end) end)
  local shown=0
  for _,d in ipairs(R.scan()) do
    if d.methods.list or d.methods.getItems or d.methods.listItems then
      local counts,used,limit=inventory(d.name)
      row(d.name.."  "..(used and limit and used.."/"..limit or ""),nil,colors.cyan)
      if counts then
        for _,item in ipairs(sorted(counts)) do
          if shown<128 and (not query or (item.." "..d.name):lower():find(query,1,true)) then
            row(counts[item].."  "..item)
            shown=shown+1
          end
        end
      else warn("Unavailable") end
    end
  end
  if shown>=128 then row("Narrow the search") end
end
function pages.production()
  for _,r in ipairs(P.plan(cfg,inventory)) do
    local o=r.order
    row(o.label.." / "..o.item,nil,colors.cyan)
    row(r.have and r.have.."/"..o.target or "Offline")
    for _,pair in ipairs({{"Reserved",r.used},{"Batches",r.batches},{"Missing",r.short}}) do
      for _,item in ipairs(sorted(pair[2])) do row(pair[1].." "..pair[2][item].." "..item) end
    end
    if r.have and r.have<o.target and (U.methods(o.peripheral).getItems or U.methods(o.peripheral).listItems) then
      local amount=math.min(1024,o.target-r.have)
      row("Queue "..amount.." / "..o.peripheral,function()
        confirm(o.item.." x"..amount,function() P.queue(ctx,o.peripheral,o.item,amount) end)
      end)
    end
  end
  row("Queue requires Restock / acceptOrders")
  for _,o in ipairs(loadData("orders")) do
    row(o.item.." / "..o.remaining.." left",function()
      confirm("Clear "..o.item,function()
        idle()
        local orders=loadData("orders")
        for i,v in ipairs(orders) do
          if v.item==o.item and v.bridge==o.bridge and v.target==o.target then table.remove(orders,i);break end
        end
        S.write(data.."orders.json",orders)
      end)
    end)
  end
  config()
end
function pages.scheduler()
  local saved=loadData("schedule-state")
  row(P.window(cfg.window,now) and "UTC window open" or "Outside UTC window")
  row("Worker / "..U.serviceHealth("operations").label)
  for _,t in ipairs(cfg.tasks or {}) do
    row(t.id.." / "..t.kind.." every "..t.minutes.." min")
    row(t.enabled and "Enabled" or "Disabled",function()
      confirm("Toggle "..t.id,function()
        idle()
        local current=loadData("connected")
        for _,entry in ipairs(current.tasks) do
          if entry.id==t.id then
            for key,v in pairs(t) do assert(entry[key]==v,"Task changed") end
            for key,v in pairs(entry) do assert(t[key]==v,"Task changed") end
            entry.enabled=not t.enabled
            S.write(data.."connected.json",current)
            return
          end
        end
        error("Refresh tasks")
      end)
    end)
    local s=saved[t.id]
    if s then
      row(stamp(s.time).." "..s.status)
      if s.status=="Review" then
        warn(s.error or "Verify last action")
        row("Mark reconciled",function()
          confirm("Allow later slots",function()
            idle()
            local current=loadData("schedule-state")
            assert(current[t.id].time==s.time,"Task changed")
            current[t.id].status="Reviewed"
            S.write(data.."schedule-state.json",current)
          end)
        end)
      end
    end
  end
  config()
end
function pages.redstone()
  for _,s in ipairs(cfg.switches or {}) do
    local target=s.peripheral=="local" and redstone or peripheral.hasType(s.peripheral,"redstone_relay") and peripheral.wrap(s.peripheral)
    row(s.label.." / "..s.peripheral.." "..s.side)
    if target and ctx.config.side(s.side) then
      local on=target.getOutput(s.side)
      row("Input "..tostring(target.getInput(s.side)).." / Output "..tostring(on))
      if s.enabled==true then
        local title=on and "Turn off " or "Turn on "
        row(title..s.label,function()
          confirm(title..s.side,function()
            assert(target.getOutput(s.side)==on,"Output changed")
            return P.switch(ctx,s,not on)
          end)
        end)
      else row("Monitor only") end
    else warn("No relay") end
  end
  config()
end
function pages.machines()
  local state=loadData("machine-state")
  for _,m in ipairs(cfg.machines or {}) do
    local s=state[m.peripheral]
    row(m.label.." / "..m.peripheral,nil,colors.cyan)
    if not s or now<s.time or now-s.time>45000 then warn("Start Operations worker")
    else
      row(not s.online and "Disconnected" or s.blocked and "Check "..m.dependsOn or s.stalled and "Stalled"
        or s.active and "Running" or s.active==false and "Idle" or "Online")
      row(("Down %.1f min"):format(s.down/60000))
      if s.known>0 then row(("Utilization %.0f%%"):format(100*s.running/s.known)) end
      if s.rate then row(("Inventory %+.1f/min"):format(s.rate)) end
    end
  end
  config()
end
function pages.oritech()
  local o=cfg.oritech
  if not o then warn("Set up connected first");config();return end
  local p=P.power(U,o,now)
  local function val(v) return v and U.value(v).." FE/t" or "Unavailable" end
  row("Tachyon output  "..val(p.output),nil,colors.cyan)
  row("Accelerator feed  "..val(p.feed))
  row("Net  "..val(p.net))
  if p.output and p.output<(o.minimumOutput or 0) then warn("Low export / check buffer") end
  if type(p.capacity)=="number" and p.capacity>0 and type(p.stored)=="number" then
    row(("Buffer %.1f%% / %s native"):format(100*p.stored/p.capacity,U.value(p.stored)))
  end
  row("Scan radius "..o.radius.." / "..o.scanner,function()
    confirm("Scan may cost fuel",function()
      S.write(data.."oritech-scan.json",P.survey(U,o,os.epoch("utc")))
    end)
  end)
  local scan=loadData("oritech-scan")
  if not scan.time or scan.scanner~=o.scanner or scan.radius~=o.radius then warn("No matching scan")
  else
    row("Last survey "..stamp(scan.time).." UTC")
    if now<scan.time or now-scan.time>math.max(60,o.interval or 120)*1500 then warn("Stale survey") end
    if scan.error then warn(scan.error)
    else
      row("Black hole cores seen  "..#scan.cores)
      for _,pos in ipairs(scan.cores) do row("Relative XYZ  "..pos) end
      row("Shell blocks seen  "..scan.shells)
      row("Collectors seen  "..scan.collectors)
      if #scan.cores==0 then warn("No core seen in scan range") end
    end
  end
  row("Output history / UTC",function()
    local list=loadData("oritech-power")
    C.push("Power history",function(line)
      local total,n,peak=0,0,0
      for _,v in ipairs(list) do
        if v.outputName==o.output and v.output then n=n+1;total=total+v.output;peak=math.max(peak,v.output) end
      end
      if n>0 then line("Mean "..val(total/n).." / peak "..val(peak)) else line("Enable monitorPower + operations") end
      for i=#list,1,-1 do
        local v=list[i]
        if v.outputName==o.output and v.feedName==o.feed then line(stamp(v.time).." "..val(v.output).." net "..val(v.net)) end
      end
    end)
  end)
  config()
end
local trends=lib("reactor")(U,root)
function pages.room()
  for _,d in ipairs(R.scan()) do
    if lib("dashboard").matches.Reactor(d) then
      local readings,info={},nil
      row(d.name,nil,colors.cyan)
      for _,m in ipairs({"getFuelAmount","getFuelTemperature","getEnergyProducedLastTick","getDamagePercent",
        "getActualBurnRate","getTemperature","getCoolant","getReactorInfo"}) do
        if d.methods[m] then
          local v=U.call(d.name,m)
          if m=="getReactorInfo" and type(v)=="table" then
            info=v
            row("Status "..tostring(v.status))
            row("Field "..U.value(v.fieldStrength).." / "..U.value(v.maxFieldStrength))
            row("Temperature "..U.value(v.temperature))
          else row(m:sub(4).." "..U.value(type(v)=="table" and v.amount or v)) end
        end
      end
      trends(readings,d.name,d.methods,info)
      for _,v in ipairs(readings) do
        if v.label then row(v.label.." "..U.value(v.value or v.display))
        elseif v[1] then row(v[1],nil,v[2]) end
      end
    end
  end
  if #rows==0 then warn("No reactor ports") end
  local journal=loadData("alert-history")
  for label,active in pairs(journal.states or {}) do if active then warn(label) end end
  for _,e in ipairs(journal.events or {}) do row(stamp(e.time).." "..e.label..(e.active and " ON" or " clear")) end
end

refresh=function()
  now=os.epoch("utc")
  rows={}
  local ok,err=pcall(function()
    cfg=loadData("connected")
    pages[id]()
  end)
  if not ok then warn(tostring(err):sub(1,180)) end
end
local restore=U.applyPalette(screen)
local timer
local ok,err=pcall(function()
  C.push(app.name:sub(5),function(line)
    for _,r in ipairs(rows) do line(table.unpack(r,1,3)) end
    line("Refresh",refresh)
  end)
  refresh()
  local redraw=true
  timer=os.startTimer(10)
  while not C.done do
    if redraw then C.draw() end
    local ev,a,x,y=os.pullEvent()
    if ev=="peripheral_detach" and a==monitor then break end
    if ev=="timer" and a==timer then refresh();timer=os.startTimer(10);redraw=true
    elseif ev=="monitor_resize" or ev=="term_resize" then redraw=true
    else
      local worked,reason=pcall(C.event,ev,a,x,y)
      redraw=not worked or reason
      if not worked then C.message=tostring(reason):gsub("^.*:%d+: ","") end
    end
  end
end)
if timer then os.cancelTimer(timer) end
pcall(U.clear,screen)
restore()
if not ok then error(err,0) end
