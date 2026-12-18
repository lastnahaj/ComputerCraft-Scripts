-- Factory Intelligence integration checks on a fresh disposable emulator.
local old=term.current()
local function test()
  local root="/igs-control/"
  local data="/igs-control-data/"
  assert(not fs.exists(root) and not fs.exists(data))
  fs.copy("/igs-src/atm10",root)
  local S=dofile(root.."lib/state.lua")
  local prefs=assert(S.read(root.."factory.example.json"))
  S.write(data.."factory.json",prefs)
  local glass="minecraft:glass"
  local scans,crafts,moves=0,0,0
  local items={{name=glass,count=12}}
  local devices={
    bridge={getCraftableItems=items,getItems=items,getChemicals={{name="mekanism:oxygen",amount=300}},
      isCraftable=true,isCrafting=false,getCraftingTasks={},craftItem=true},
    colony={getCitizenCount=12,getColonyName="Foundry",getHappiness=8,isUnderRaid=true,
      getCitizens={{needsBetterFood=true}},getWorkOrders={{displayName="Barracks",isClaimed=false}}},
    environment={getDimension="minecraft:overworld",getDayLightLevel=15,getBiome="minecraft:plains"},
    energy_detector_0={getTransferRate=105},energy_detector_1={getTransferRate=120},
    battery_0={getEnergy=6000,getEnergyCapacity=10000},
    chest_0={list=items,pushItems=true,getItemDetail=items[1]},chest_1={list={{name=glass,count=252}}},
    scanner={chunkAnalyze={["minecraft:iron_ore"]=7}},
  }
  peripheral.getNames=function()
    local names={}
    for n in pairs(devices) do names[#names+1]=n end
    return names
  end
  peripheral.getType=function(n)
    if devices[n] then return n:match("^energy") and "energy_detector" or n end
  end
  peripheral.hasType=function(n,t) return peripheral.getType(n)==t end
  peripheral.isPresent=function(n)return devices[n]~=nil end
  peripheral.getMethods=function(n)
    local keys={}
    for key in pairs(devices[n]) do keys[#keys+1]=key end
    return keys
  end
  peripheral.call=function(n,m,arg,slot,count)
    if m=="chunkAnalyze" then scans=scans+1 end
    if m=="craftItem" then
      assert(arg.name==glass and arg.count==2)
      crafts=crafts+1
    elseif m=="pushItems" then
      assert(n=="chest_0" and arg=="chest_1" and slot==1 and count==4)
      moves=moves+1
      if moves==2 then error("Disconnected mid-transfer") end
      return count
    end
    return devices[n][m]
  end
  local w=window.create(old,1,1,51,19,false)
  local frames={}
  local write=w.write
  w.write=function(str) frames[#frames+1]=str;write(str) end
  term.redirect(w)
  local function run(id,expect,actions)
    frames={}
    for _,step in ipairs(actions or {}) do
      if type(step)=="number" then os.queueEvent("mouse_click",1,3,step+2)
      else os.queueEvent("paste",step) end
    end
    os.queueEvent("key",keys.q)
    assert(shell.execute(root.."intelligence.lua","",id))
    local text=table.concat(frames,"\n")
    assert(text:find(expect,1,true),id.." missing "..expect.." "..text:sub(-180))
  end
  run("town","Barracks")
  run("environment","minecraft:plains")
  run("chemicals","LOW mekanism:oxygen")
  run("grid","Net / t  -15")
  run("planner","minecraft:sand")
  run("maintenance","Observed downtime")
  run("geo","Survey current chunk")
  assert(scans==0)
  run("geo","iron_ore",{2,2})
  assert(scans==1)
  run("craft","Review craft",{2,"glass",1})
  assert(crafts==0)
  run("craft","Submitted",{2,"glass",1,1,3,1,2,3,2})
  assert(crafts==1)
  run("logistics","Preview only")
  assert(moves==0)
  prefs.routes[1].enabled=true
  S.write(data.."factory.json",prefs)
  run("logistics","Moved 4",{3,4,2})
  assert(moves==1)
  run("logistics","Unknown result",{3,4,2})
  run("logistics","Review previous dispatch",{3,4,2})
  assert(moves==2 and S.read(data.."dispatch.json").pending.count==4)
  local dispatch=dofile(root.."lib/dispatch.lua")
  local ctx={ui=dofile(root.."lib/panel.lua"),guard=dofile(root.."lib/write-guard.lua"),store=S,
    config=dofile(root.."lib/config.lua")}
  dispatch.review(ctx,dispatch.pending(S).pending.time)
  local route=prefs.routes[1]
  route.count=4
  route.maximum=1000
  assert(not pcall(dispatch.send,ctx,route) and moves==2,"Stale request bypassed live cap")
  local when=os.epoch("utc")
  local sig="item|chest_0|minecraft:glass"
  for i=1,98 do
    local history=assert(S.history())
    local points=history.line and history.line.samples or {}
    points[#points+1]={time=when-(98-i)*30000,value=i}
    if #points>65 then table.remove(points,1) end
    S.saveHistory({line={signature=sig,samples=points,appended=true}})
  end
  local points=assert(S.history()).line.samples
  assert(#points==65 and points[1].value==34 and points[65].value==98,"History rotation")
  run("analytics","Net / min  2",{2})
  assert(#fs.find(data.."production-*.csv")==1)
  assert(not os._igsServices and not next(os._igsAutomationOwners or {}))
end
local ok,err=pcall(test)
term.redirect(old)
if ok then print("IGS_INTELLIGENCE_PASS") else printError("IGS_INTELLIGENCE_FAIL "..tostring(err)) end
os.shutdown()
