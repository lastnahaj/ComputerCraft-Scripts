-- Actual CraftOS Launcher/multishell and supervisor lifecycle, controlled bridge.
-- Copyright © 2026 Infinite Gaming Servers. Use a fresh emulator computer.
local function write(path,data)
  local f=assert(fs.open(path,"w"))
  f.write(data)
  f.close()
end
local function test()
  assert(multishell and shell.openTab,"An Advanced Computer multishell is required")
  assert(not fs.exists("/igs-control") and not fs.exists("/igs-control-data"),"Use a new data directory")
  local downloads=0
  http.get=function(url)
    local path=assert(url:match("/atm10/(.+)$"))
    local f=assert(fs.open(fs.combine("/igs-src/atm10",path),"r"))
    local data=f.readAll();f.close()
    downloads=downloads+1
    return {readAll=function()return data end,close=function()end,getResponseCode=function()return 200 end}
  end
  assert(shell.run("/igs-src/install.lua") and downloads==68)
  assert(fs.exists("/igs-control/lib/write-guard.lua"))
  fs.makeDir("/igs-control-data")
  write("/igs-control-data/launcher.json",'{"version":1,"favorites":{"restock":true}}')
  write("/igs-control-data/restock.json",'{"enabled":true,"targets":{"minecraft:iron_ingot":3}}')
  write("/preview.json",'{"enabled":false,"targets":{"minecraft:iron_ingot":3}}')
  local guard=dofile("/igs-control/lib/write-guard.lua")
  local home=multishell.getCurrent()
  local calls={a_bridge=0,b_bridge=0}
  local hang
  local realTimer=os.startTimer
  os.startTimer=function(seconds)
    -- Only shorten the five-second drain deadline in this synthetic fixture.
    return realTimer(seconds==5 and 0.25 or seconds)
  end
  peripheral.getNames=function()return {"b_bridge","a_bridge"} end
  peripheral.isPresent=function(n)return calls[n]~=nil end
  peripheral.hasType=function(n,t)return calls[n]~=nil and t=="me_bridge" end
  peripheral.getType=function(n)if calls[n]~=nil then return "me_bridge" end end
  peripheral.getMethods=function(n)
    if calls[n]~=nil then return {"getItems","isCraftable","isCrafting","craftItem"} end
  end
  peripheral.call=function(n,m,args)
    assert(calls[n]~=nil)
    if m=="getItems" then return {} end
    if m=="isCraftable" then return true end
    if m=="isCrafting" then return false end
    assert(m=="craftItem" and args.name=="minecraft:iron_ingot" and args.count==3)
    calls[n]=calls[n]+1
    if n==hang then os.pullEvent("igs_test_never_returns") end
    return true
  end
  local function waitFor(check,message)
    for _=1,80 do if check() then return end;sleep(0.05) end
    error(message,0)
  end
  local function status()
    return table.concat(guard.status(),"\n")
  end
  local function worker()
    return os._igsServices and os._igsServices.restock
  end
  local function start(bridge)
    write("/igs-control-data/services.json",textutils.serializeJSON({
      enabled=true,services={restock={enabled=true,bridge=bridge}},
    }))
    assert(shell.openTab("/igs-control/services.lua","headless"))
    waitFor(worker,"Supervisor did not start")
  end
  local function stop()
    assert(shell.run("/igs-control/services.lua","stop"))
    waitFor(function()return not os._igsServices end,"Supervisor did not stop")
  end
  local function key(tab,value)
    assert(multishell.setFocus(tab))
    os.queueEvent("key",value)
    sleep(0.05)
  end

  local launcher=assert(shell.openTab("/igs-control/launcher.lua"))
  key(launcher,keys.tab)
  key(launcher,keys.enter)
  key(launcher,keys.enter)
  assert(multishell.setFocus(home))
  waitFor(function()return calls.a_bridge==1 end,"Launcher did not activate standalone Restock")
  assert(status():find("craft:a_bridge | Standalone restock",1,true))

  local previewEnv=setmetatable({
    shell={getRunningProgram=function()return "/igs-control/stockpile/restock.lua" end},
    os=setmetatable({pullEvent=function()return "key",keys.q end},{__index=os}),
  },{__index=_ENV})
  previewEnv.dofile=function(path)return assert(loadfile(path,"t",previewEnv))() end
  assert(loadfile("/igs-control/stockpile/restock.lua","t",previewEnv))("a_bridge","","/preview.json")
  assert(calls.a_bridge==1 and #guard.status()==1,"Preview displaced or acquired a live writer")

  start("a_bridge")
  waitFor(function()return worker() and worker().phase=="fault" end,"Duplicate supervisor was not blocked")
  assert(worker().status:find("Standalone restock",1,true) and calls.a_bridge==1)
  stop()
  assert(status():find("craft:a_bridge | Standalone restock",1,true),"Stopping supervisor released another app's claim")

  start("b_bridge")
  waitFor(function()return calls.b_bridge==1 end,"Separate bridge was blocked")
  assert(#guard.status()==2 and status():find("craft:b_bridge | Supervised restock",1,true))
  stop()
  assert(#guard.status()==1)
  start("b_bridge")
  waitFor(function()return worker() and worker().updated end,"Restart did not poll")
  assert(calls.b_bridge==1 and worker().rows[2].display:find("Review pending",1,true),"Restart duplicated an unresolved craft")
  stop()
  local store=dofile("/igs-control/lib/state.lua")
  store.write("/igs-control-data/restock/b_bridge.json",{}) -- simulated reconciliation
  start("b_bridge")
  waitFor(function()return calls.b_bridge==2 end,"Clean supervisor stop prevented restart")
  stop()
  assert(#guard.status()==1)
  key(launcher,keys.q)
  key(launcher,keys.q)
  assert(multishell.setFocus(home))
  waitFor(function()return #guard.status()==0 end,"Exiting standalone through Launcher did not release ownership")

  store.write("/igs-control-data/restock/a_bridge.json",{})
  hang="a_bridge"
  start("a_bridge")
  waitFor(function()return calls.a_bridge==2 end,"Expected the synthetic suspended write")
  stop()
  assert(status():find("Review before reboot: craft:a_bridge | Supervised restock",1,true))
  assert(shell.run("/igs-control/services.lua","status"))
  start("a_bridge")
  waitFor(function()return worker() and worker().phase=="fault" end,"Interrupted resource was reopened")
  assert(worker().status:find("Reconcile before reboot",1,true) and calls.a_bridge==2)
  stop()
  assert(status():find("Review before reboot: craft:a_bridge",1,true))

  local moves,exports,orbLoaded=0,0,false
  local types={item_input="inventory",orb_machine="inventory",shared_out="inventory",
    me_bridge_0="me_bridge",colony_integrator_0="colony_integrator"}
  local fixtures={
    item_input={list=function()return {[1]={name="minecraft:iron_ingot",count=2}} end,
      pushItems=function(target,slot,quantity)
        assert(target=="orb_machine" and slot==1 and quantity==1 and not orbLoaded)
        moves,orbLoaded=moves+1,true
        return quantity
      end},
    orb_machine={list=function()
      if orbLoaded then return {[1]={name="minecraft:iron_ingot",count=1}} end
      return {}
    end},
    shared_out={size=function()return 9 end,list=function()return {} end},
    me_bridge_0={getItems=function()return {{name="minecraft:oak_planks",count=64}} end,
      isOnline=function()return true end,isConnected=function()return true end,
      exportItem=function(target,filter)
        assert(target=="shared_out" and filter.name=="minecraft:oak_planks" and filter.count==16)
        exports=exports+1
        return {amount=16}
      end},
    colony_integrator_0={getRequests=function()
      return {{id="delivery-request",name="Oak planks",target="Builder",count=16,
               items={{name="minecraft:oak_planks"}}}}
    end},
  }
  peripheral.getNames=function()local names={};for n in pairs(fixtures) do names[#names+1]=n end;return names end
  peripheral.isPresent=function(n)return fixtures[n]~=nil end
  peripheral.hasType=function(n,t)return types[n]==t end
  peripheral.getType=function(n)return types[n] end
  peripheral.getMethods=function(n)
    if not fixtures[n] then return end
    local methods={};for method in pairs(fixtures[n]) do methods[#methods+1]=method end
    return methods
  end
  peripheral.call=function(n,m,...)return assert(fixtures[n][m])(...) end
  peripheral.wrap=function(n)return fixtures[n] end
  local base="/igs-control-data"
  fs.makeDir(base.."/colony")
  write(base.."/colony/deliveries.json",'{"audit":"preserve"}')
  write(base.."/orb.json",[[{"enabled":true,"source":"item_input","orb":"orb_machine","output":"shared_out","jobs":[
    {"id":"test","result":"minecraft:gold_ingot","resultCount":1,"batches":1,"ingredients":{"minecraft:iron_ingot":1}}]}]])
  write(base.."/colony.json",[[{"enabled":true,"bridge":"me_bridge_0","colony":"colony_integrator_0","output":"shared_out",
    "api":"target-first","limit":16,"allowed":{"minecraft:oak_planks":true}}]])
  local function read(path)
    local f=assert(fs.open(path,"r"))
    local data=f.readAll();f.close()
    return data
  end
  local orbTab=assert(shell.openTab("/igs-control/orb-automation.lua"))
  waitFor(function()return moves==1 end,"Orb never wrote to its fixture")
  assert(status():find("inventory:shared_out | Standalone Orb",1,true))
  local function colonyStart()
    write(base.."/services.json",'{"enabled":true,"services":{"colony":{"enabled":true}}}')
    assert(shell.openTab("/igs-control/services.lua","headless"))
    waitFor(function()return os._igsServices and os._igsServices.colony end,"Colony worker never started")
  end
  -- Unrestricted CraftOS-PC drives can report more than a signed 32-bit integer.
  local freeSpace=fs.getFreeSpace
  fs.getFreeSpace=function() return 300000000000 end
  colonyStart()
  waitFor(function()return os._igsServices.colony.phase=="fault" end,"Colony ignored the Orb inventory claim")
  fs.getFreeSpace=freeSpace
  assert(read(base.."/colony/colony_export.log"):find("Computer free space: 300000000000 bytes",1,true),
    "Colony logged the wrong large-drive capacity")
  assert(os._igsServices.colony.status:find("Standalone Orb",1,true))
  assert(exports==0 and read(base.."/colony/deliveries.json")=='{"audit":"preserve"}')
  stop()
  local orbState=read(base.."/orb-state.json")
  key(orbTab,keys.q)
  assert(multishell.setFocus(home))
  waitFor(function()return not status():find("Standalone Orb",1,true) end,"Orb exit kept its ledger claim")
  colonyStart()
  waitFor(function()return exports==1 end,"Colony restart on a released inventory did not export")
  assert(status():find("inventory:shared_out | Supervised Colony",1,true))
  assert(read(base.."/orb-state.json")==orbState)
  local delivered=textutils.unserializeJSON(read(base.."/colony/deliveries.json"))
  assert(delivered.audit=="preserve" and not delivered.pending,"Existing delivery ledger did not survive")
  stop()
  assert(not status():find("Supervised Colony",1,true))
end

local ok,problem=pcall(test)
if ok then print("IGS_AUTOMATION_OWNERSHIP_PASS") else printError("IGS_AUTOMATION_OWNERSHIP_FAIL "..tostring(problem)) end
os.shutdown()
