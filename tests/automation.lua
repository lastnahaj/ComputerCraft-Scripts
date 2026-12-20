local realDofile = dofile
local now = 100000
os.epoch = function() return now end
local present, devices, types, settings, collect
local alertJournal,controls
local UI = {}
colors={orange=2,lightGray=256,red=16384,cyan=512}

function UI.loop(title,_,poll)
  collect=poll
  if title=="Stockpile Restock" or title=="Powah Orb Automation" then
    coroutine.yield() -- keep the writer alive while the fixture calls its poll callback
  end
end
function UI.row(label,value) return {label,tostring(value)} end
function UI.heading(label) return {label} end
UI.metric=UI.row
UI.value=tostring
function UI.call(name,method,...)
  local fn=devices[name] and devices[name][method]
  if not fn then return nil,"Unsupported" end
  local ok,value,err=pcall(fn,...)
  if ok then return value,err end
  return nil,value
end
function UI.first(name,methods)
  for _,method in ipairs(methods) do
    local value=UI.call(name,method)
    if value~=nil then return value end
  end
end
function UI.methods(name) return devices[name] or {} end

fs = {exists=function()return false end,getDir=function(path) return path:match("^(.*)/[^/]+$") end,combine=function(a,b) return a.."/"..b end}
peripheral = {
  isPresent=function(name) return present[name]==true end,
  hasType=function(name,kind) return present[name]==true and types[name]==kind end,
}
dofile=function(path)
  if path=="atm10/lib/panel.lua" then return UI end
  if path=="atm10/lib/state.lua" then
    return {
      read=function(file)
        if file:find('notifications.json',1,true) then return controls or {} end
        return alertJournal or {}
      end,
      write=function(_,value) alertJournal=value end,
    }
  end
  if path=="atm10/lib/config.lua" then
    local config=realDofile(path)
    config.read=function() return settings end
    return config
  end
  return realDofile(path)
end
local app
local function loadApp(path,...)
  if app and coroutine.status(app)=="suspended" then
    local closed,problem=coroutine.resume(app)
    assert(closed,problem)
    assert(coroutine.status(app)=="dead")
  end
  shell={getRunningProgram=function() return path end}
  app=coroutine.create(assert(loadfile(path)))
  local opened,problem=coroutine.resume(app,...)
  assert(opened,problem)
  assert(collect)
end

local stock, calls, jobs, busy = 0,0,{},false
present={bridge=true}
types={bridge="me_bridge"}
devices={bridge={
  getItems=function()
    return stock>0 and {{name="minecraft:glass",amount=stock}} or {}
  end,
  isOnline=function() return true end,
  getCraftingTasks=function() return jobs end,
  isCraftable=function(filter) assert(filter.name=="minecraft:glass");return true end,
  isCrafting=function() return busy end,
  craftItem=function(filter)
    assert(filter.name=="minecraft:glass" and filter.count==32)
    calls=calls+1
    return {id=calls}
  end,
}}
settings={enabled=false,targets={["minecraft:glass"]=80},batch=32}
loadApp("atm10/stockpile/restock.lua","bridge")
collect()
assert(calls==0,"Preview attempted crafting")
settings.enabled=true
jobs={{resource={name="minecraft:stone"}}}
settings.targets["minecraft:glass"]={minimum=16,maximum=80,cooldown=60,priority=2}
collect()
jobs={}
collect()
assert(calls==1,"Expected one capped request with duplicate scan suppression")
loadApp("atm10/stockpile/restock.lua","bridge")
now=now+60000
collect()
assert(calls==1,"Restart replayed a request without evidence")
jobs={{id=1}}
collect()
assert(calls==1,"Expected active job to block submission")
jobs={}
busy=true
collect()
assert(calls==1,"Expected item crafting check to block submission")
busy=false
stock=100
collect()
assert(calls==1,"Expected fulfilled target to skip crafting")
stock=0
devices.bridge.getItems=function() return {{name="minecraft:glass",amount=-1}} end
collect()
assert(calls==1,"Invalid list must not be treated as empty storage")

-- Modern jobs can remain in calculation after the request cooldown expires.
local slowDone=false
devices.bridge.getItems=function() return {} end
devices.bridge.craftItem=function(filter)
  assert(filter.count==32)
  calls=calls+1
  return {isDone=function() return slowDone end}
end
loadApp("atm10/stockpile/restock.lua","bridge")
collect()
now=now+120000
collect()
assert(calls==2,"A calculating job must block another request")
slowDone=true
stock=80
devices.bridge.getItems=function() return {{name="minecraft:glass",amount=stock}} end
collect()
assert(calls==2,"Completed request already fulfilled the target")
-- A legacy bridge with the documented item-only status methods and boolean result.
types.bridge="rsBridge"
devices.bridge.listItems=function() return {} end
devices.bridge.getItems=nil
devices.bridge.getCraftingTasks=nil
devices.bridge.isItemCraftable=devices.bridge.isCraftable
devices.bridge.isItemCrafting=devices.bridge.isCrafting
devices.bridge.isCraftable,devices.bridge.isCrafting=nil,nil
devices.bridge.craftItem=function(filter) assert(filter.count==32);calls=calls+1;return true end
loadApp("atm10/stockpile/restock.lua","bridge")
collect()
assert(calls==3,"Legacy request was not submitted")

alertJournal=nil
local alarm, messages = true,0
present={relay=true,chat=true,detector=true}
types={relay="redstone_relay",chat="chat_box",detector="energy_detector"}
devices={
  relay={getInput=function(side) assert(side=="front");return alarm end},
  detector={getTransferRate=function() return 500 end},
  chat={sendMessageToPlayer=function(message,player)
    assert(message=="Active: SCADA" and player=="Operator")
    messages=messages+1
    return true
  end},
}
settings={chat={enabled=true,peripheral="chat",player="Operator"},rules={
  {kind="scada",label="SCADA",peripheral="relay",side="front"},
  {kind="power",label="Power",peripheral="detector",minimum=1},
}}
loadApp("atm10/alerts.lua")
collect()
collect()
assert(messages==1,"An unchanged alert should not be repeated")
alarm=false;collect()
alarm=true;collect()
assert(messages==1,"Cooldown should suppress a second notification")
now=now+30000;collect()
assert(messages==2,"Queued alert should send after cooldown")
devices.chat.sendMessageToPlayer=nil
devices.chat.sendMessage=function(message,options)
  assert(message=="Active: SCADA" and options.player=="Operator")
  messages=messages+1
  return true
end
alarm=false;collect()
alarm=true;now=now+30000;collect()
assert(messages==2,"Unknown chat API must not broadcast")
assert(alertJournal.pending.SCADA,"Unsent chat was not recorded")
loadApp("atm10/alerts.lua")
settings.chat.api="options"
now=now+30000;collect()
assert(messages==3,"Expected targeted modern chat notification")
assert(alertJournal and #alertJournal.events==5 and alertJournal.states.SCADA==true)
now=now+30000
loadApp("atm10/alerts.lua")
collect()
assert(messages==3 and #alertJournal.events==5,"Restart duplicated an existing alert")
settings.chat.recovery=true
devices.chat.sendMessage=function(message,opts)
  assert(opts.player=="Operator" and message=="Cleared: SCADA")
  messages=messages+1
  return true
end
controls={muteUntil=now+60000}
alarm=false;collect()
assert(messages==3 and alertJournal.pending.SCADA=="clear")
now=now+60000
loadApp("atm10/alerts.lua");collect()
assert(messages==4 and not alertJournal.pending.SCADA,"Recovery chat missing after restart")
alarm=true;collect()
controls.ack={SCADA=alertJournal.since.SCADA}
now=now+30000;collect()
assert(messages==4 and not alertJournal.pending.SCADA,"Acknowledged alert was sent")
controls=nil

alertJournal=nil
local water={}
present={tank=true}
types={tank="fluid_storage"}
devices={tank={tanks=function() return water end}}
settings={rules={{kind="fluid",label="Coolant",peripheral="tank",slot=2,minimum=4000}}}
loadApp("atm10/alerts.lua")
collect()
assert(alertJournal.states.Coolant==true,"A configured empty tank must trigger")
water[2]={name="minecraft:water",amount=5000}
collect()
assert(alertJournal.states.Coolant==false and #alertJournal.events==2,"A refilled tank must clear")
alertJournal=nil
settings.rules[1].warnUnknown=true
settings.rules[1].delay=15
settings.rules[1].escalate=30
present.tank=false
loadApp("atm10/alerts.lua")
collect()
assert(not alertJournal or not alertJournal.states.Coolant)
now=now+15000;collect()
assert(alertJournal.states.Coolant and not alertJournal.critical.Coolant)
now=now+30000;collect()
assert(alertJournal.critical.Coolant,"Sensor warning did not escalate")
present.tank=true;collect()
assert(not alertJournal.states.Coolant and not alertJournal.critical.Coolant)
local loadWithConfig=dofile
local saved={}
local function clone(value)
  if type(value)~="table" then return value end
  local copy={}
  for key,entry in pairs(value) do copy[key]=clone(entry) end
  return copy
end
dofile=function(path)
  if path=="atm10/lib/state.lua" then
    return {read=function(file) return clone(saved[file] or {}) end,
      write=function(file,data) saved[file]=clone(data) end}
  end
  return loadWithConfig(path)
end

local input={
  [1]={name="minecraft:iron_ingot",count=2},
  [2]={name="minecraft:gold_ingot",count=2},
}
local orb={}
local transfers=0
local full=false
present={input=true,orb=true,output=true}
types={}
devices={
  input={list=function() return input end,pushItems=function(target,slot,count)
    assert(target=="orb" and count==1)
    transfers=transfers+1
    orb[slot]={name=input[slot].name,count=count}
    input[slot].count=input[slot].count-count
    if input[slot].count==0 then input[slot]=nil end
    return count
  end},
  orb={list=function() return orb end,pushItems=function(target,slot,count)
    assert(target=="output" and count==2)
    if full then return 0 end
    transfers=transfers+1
    orb[slot]=nil
    return count
  end},
  output={list=function() return {} end},
}
settings={source="input",orb="orb",output="output",enabled=false,jobs={{
  id="steel",ingredients={["minecraft:iron_ingot"]=1,["minecraft:gold_ingot"]=1},
  result="powah:steel_energized",resultCount=2,batches=1,
}}}
loadApp("atm10/orb-automation.lua")
collect()
assert(transfers==0,"Preview moved items")
settings.enabled=true
now=now+5000;collect()
assert(transfers==2,"Expected one recipe of ingredients")
orb={}
now=now+5000;collect()
assert(transfers==2,"Waiting for a result must not reload ingredients")
orb={{name="powah:steel_energized",count=2}}
full=true
now=now+5000;collect()
assert(transfers==2,"Full output must not complete recipe")
assert(saved["/igs-control-data/orb-state.json"].active.draining)
full=false
loadApp("atm10/orb-automation.lua")
now=now+5000;collect()
assert(transfers==3,"Expected result transfer after restart")
now=now+5000;collect()
assert(transfers==3 and saved["/igs-control-data/orb-state.json"].completed.steel==1)

settings={channels={{id="feed",kind="transfer",peripheral="meter"}}}
local rate=800
present={meter=true}
types={meter="energy_detector"}
devices={meter={getTransferRate=function() return rate end}}
loadApp("atm10/history.lua")
collect()
rate=1200
now=now+30000;collect()
local path="/igs-control-data/history-state.json"
assert(#saved[path].feed.samples==2)
loadApp("atm10/history.lua")
now=now+30000;collect()
assert(#saved[path].feed.samples==3 and saved[path].feed.samples[1].value==800)
for _=1,122 do now=now+30000;collect() end
assert(#saved[path].feed.samples==120 and saved[path].feed.samples[1].value==1200)

local fleet=realDofile("atm10/fleet/protocol.lua")
assert(not fleet.decode({version=3,slots=4,fuel=10}))
assert(not fleet.decode({version=1,slots=17,fuel="unlimited"}))
local accepted=fleet.decode({version=1,slots=4,fuel="unlimited",job="Dig\nEast",progress=35})
assert(accepted.job=="DigEast" and accepted.progress==35 and accepted.fuel=="unlimited")
assert(fleet.decode({version=1,slots=4,fuel=10,progress=110}).progress==nil)

local function hasRow(rows,label,status)
  for _,row in ipairs(rows) do
    if row[1]==label and row[2]==status then return true end
  end
  return false
end
present={modem=true}
types={modem="modem"}
local isOpen,received=false,0
rednet={
  open=function() isOpen=true end,
  isOpen=function() return isOpen end,
  close=function() isOpen=false end,
  receive=function(protocol)
    assert(protocol==fleet.protocol)
    received=received+1
    if received<=2 then
      return received==1 and 99 or 12,{version=1,slots=5,fuel=300,job="Mining",progress=40}
    end
    coroutine.yield()
  end,
}
UI.gauge=UI.row
parallel={waitForAny=function(listen,display)
  assert(coroutine.resume(coroutine.create(listen)))
  display()
  local rows=collect()
  assert(hasRow(rows,"Link","Online") and hasRow(rows,"Job","Mining"))
  assert(#rows==7 and rows[7][1]:find("#12",1,true),"Reports from unlisted turtles must be ignored")
  now=now+36000
  assert(hasRow(collect(),"Link","Offline"))
end}
settings={modem="modem",turtles={["12"]="Quarry"}}
loadApp("atm10/fleet/monitor.lua")
assert(not isOpen,"Monitor did not close its modem")

print("Restocking, alerts, Orb recovery, retained history, and fleet checks passed")
