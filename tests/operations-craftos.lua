-- Fresh CraftOS-PC drive with read-only source mounted under /igs-src.
local function test()
  assert(not fs.exists("/igs-control") and not fs.exists("/igs-control-data"))
  fs.copy("/igs-src/atm10","/igs-control")
  local store=dofile("/igs-control/lib/state.lua")
  local ops="/igs-control/operations.lua"
  local data="/igs-control-data/"
  local function read(name) return assert(store.read(data..name..".json")) end
  local function click(row) os.queueEvent("mouse_click",1,4,row+2) end
  local function key(k) os.queueEvent("key",k) end
  local function quit() key(keys.q) end
  local function run(...)
    quit()
    assert(shell.execute(...))
  end
  local original=term.current()
  local windowA=window.create(original,1,1,51,19,false)
  local wall=window.create(original,1,1,21,10,false)
  local frames={}
  local function record(display)
    local write=display.write
    display.write=function(str) frames[#frames+1]=str;write(str) end
  end
  record(wall)
  record(windowA)
  term.redirect(windowA)
  local calls=0
  peripheral.getNames=function()return {"meter","wall"} end
  peripheral.getType=function(n) return n=="meter" and "energy_detector" or "monitor" end
  peripheral.getMethods=function(n) return n=="meter" and {"getTransferRate"} or {} end
  peripheral.hasType=function(n,t) return peripheral.getType(n)==t end
  peripheral.wrap=function(n) assert(n=="wall");return wall end
  peripheral.call=function(n,m)
    assert(n=="meter" and m=="getTransferRate","Unexpected peripheral call")
    calls=calls+1
    return 125
  end
  -- Route through Launcher to the real settings panel, then persist Ready.
  key(keys.o);click(6);click(1);click(3);click(4);quit();key(keys.r)
  run("/igs-control/launcher.lua")
  local saved=read("operations")
  assert(saved.remember and saved.theme=="Contrast" and saved.readyOnly,"Launcher preferences")
  -- Configure wall and pin its source. The terminal and monitor share a sample.
  click(2);click(2);click(1);click(3);click(3);click(2)
  run(ops)
  local profile=read("operations").displays.wall
  assert(profile.enabled and profile.sources.Power=="meter","Monitor source")
  frames={}
  os.queueEvent("monitor_touch","wall",17,10)
  os.queueEvent("monitor_resize","wall")
  run(ops,"","kiosk")
  local output=table.concat(frames)
  assert(output:find("125 FE/t",1,true) and output:find("2/4",1,true),"Monitor paging")
  assert(calls==1,"Unexpected repeated device polls: "..calls)
  click(2);click(2);click(3);click(4);click(5)
  click(12);click(13);os.queueEvent("paste","Night");key(keys.enter)
  run(ops)
  saved=read("operations")
  profile=saved.displays.wall
  assert(profile.widgets[2]=="Power#2" and profile.sizes.Power==2 and profile.rotate)
  assert(saved.profiles.Night.sources["Power#2"]=="meter","Duplicate widget source")
  -- Name a device and reserve it for a different computer.
  click(4);click(1);click(2);os.queueEvent("paste","Main feed");key(keys.enter)
  click(4);os.queueEvent("paste",tostring(os.getComputerID()+1));key(keys.enter)
  run(ops)
  assert(read("operations").devices.meter.alias=="Main feed")
  local guard=dofile("/igs-control/lib/write-guard.lua")
  local ok,reason=guard.claim(guard.new("Fixture"),"craft:meter")
  assert(not ok and reason:find("assigned",1,true))
  -- Wizard -> module settings -> History -> retain -> +1 -> save draft.
  click(4);click(5);click(3);click(3);click(1);click(1);click(2)
  run("/igs-control/setup.lua","wizard")
  assert(read("history").retain==121,"History settings")
  store.write(data.."alert-history.json",{states={Coolant=true},since={Coolant=19}})
  click(5);click(2);click(1)
  run(ops)
  local prefs=read("notifications")
  assert(prefs.ack.Coolant==19 and prefs.muteUntil>os.epoch("utc"),"Acknowledgement and mute")
  local jobPath=data.."restock/bridge.json"
  store.write(jobPath,{id="minecraft:glass",bridge="bridge",count=5,before=3,time=19})
  click(7);click(4);click(1);click(4);click(2)
  run(ops)
  assert(not next(assert(store.read(jobPath))),"Pending job review")
  frames={}
  click(7);click(2)
  run(ops)
  assert(table.concat(frames):find("76 checked  /  0 issues",1,true),"Installed file checks")
  assert(not os._igsServices and not next(os._igsAutomationOwners or {}))
  term.redirect(original)
end
local termBefore=term.current()
local ok,err=pcall(test)
term.redirect(termBefore)
if ok then print("IGS_OPERATIONS_PASS") else printError("IGS_OPERATIONS_FAIL "..tostring(err)) end
os.shutdown()
