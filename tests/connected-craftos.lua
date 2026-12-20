-- Exercise the shipped clients and services on a disposable CraftOS computer.
local old=term.current()
local function test()
  local root,data="/igs-control/","/igs-control-data/"
  assert(not fs.exists(root) and not fs.exists(data))
  fs.copy("/igs-src/atm10",root)
  local function lib(s) return dofile(root.."lib/"..s..".lua") end
  local S,N,P,U,G=lib("state"),lib("network"),lib("plant"),lib("panel"),lib("write-guard")
  local mac=lib("auth")
  assert(mac(string.rep(string.char(11),20),"Hi There")==
    "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7","RFC 4231")
  local cfg=assert(S.read(root.."network.example.json"))
  cfg.enabled,cfg.coordinate=true,true
  S.write(data.."network.json",cfg)
  local key=string.rep("a",64)
  local function pair() return {key=key,grant=true,share=true} end
  local hub=N.create(1,cfg,{["2"]=pair()},mac,"10")
  local node=N.create(2,cfg,{["1"]=pair()},mac,"11")
  local summary={line="4 devices",alarm="Low power"}
  local q,a
  local function send(n,m) if n==1 then q=m else a=m end end
  local now=os.epoch("utc")
  local res={"craft:me_bridge_0"}
  os._igsNetwork=node
  assert(not G.allowed(res))
  for step=1,60 do
    local t=now-300000+5000*step
    node.poll(t,send)
    assert(not hub.receive(7,q,t,summary,send))
    assert(hub.receive(2,q,t,summary,send))
    assert(not node.receive(1,{body=a.body.."x",tag=a.tag},t,summary,send))
    assert(node.receive(1,a,t,summary,send))
    assert(not node.receive(1,a,t,summary,send),"Replayed reply")
    if step%10==0 then sleep(0) end
  end
  assert(node.peers[1].alarm=="Low power" and node.rejected==60)
  assert(G.allowed(res))
  assert(not G.allowed({"inventory:other"}))
  node.peers[1].time=now-26000
  assert(not G.allowed(res),"Stale grant")
  node.peers[1].time=now
  assert(G.allowed(res))
  os._igsNetwork=hub
  hub.tick=now
  assert(not G.allowed(res),"Wrong owner")
  os._igsNetwork=nil
  assert(not G.allowed(res))
  cfg.coordinate=false
  S.write(data.."network.json",cfg)
  local c=assert(S.read(root.."connected.example.json"))
  S.write(data.."connected.json",c)
  local f=assert(S.read(root.."factory.example.json"))
  S.write(data.."factory.json",f)
  local calls=0
  local hw={geo_scanner_0={scanBlocks={{name="oritech:black_hole_block",x=2,y=0,z=-3},
      {name="oritech:particle_collector_block"},{name="oritech:black_hole_inner"}}},
    energy_detector_0={getTransferRate=4800},energy_detector_1={getTransferRate=1800},
    speedometer_0={getSpeed=64},chest_0={list={{name="minecraft:glass",count=5}},size=27}}
  peripheral.isPresent=function(n)return hw[n]~=nil end
  peripheral.hasType=function(n,k)return n:find(k,1,true)==1 end
  peripheral.getType=function(n)return hw[n] and n:match("^(.*)_%d+") end
  peripheral.getNames=function() local t={} for n in pairs(hw) do t[#t+1]=n end return t end
  peripheral.getMethods=function(n)
    local t={} for k in pairs(hw[n] or {}) do t[#t+1]=k end return t
  end
  peripheral.call=function(n,m,arg)
    if m=="scanBlocks" then calls=calls+1;assert(arg==8) end
    return hw[n] and hw[n][m]
  end
  local v=P.power(U,c.oritech,now)
  assert(v.output==4800 and v.net==3000)
  hw.energy_detector_1=nil
  assert(P.power(U,c.oritech,now).net==nil)
  hw.energy_detector_1={getTransferRate=1800}
  P.observatory(S,U,c.oritech,now)
  assert(calls==0)
  c.oritech.autoScan,c.oritech.monitorPower=true,true
  P.observatory(S,U,c.oritech,now)
  P.observatory(S,U,c.oritech,now+15000)
  local scan=assert(S.read(data.."oritech-scan.json"))
  assert(#scan.cores==1 and scan.shells==1 and scan.collectors==1 and calls==1)
  hw.geo_scanner_0.scanBlocks=nil
  assert(P.survey(U,c.oritech,now).error)
  local state=P.observe(S,U,c,f,now)
  assert(state.speedometer_0.active)
  hw.speedometer_0.getSpeed=0
  P.observe(S,U,c,f,now+15000)
  assert(P.observe(S,U,c,f,now+76000).speedometer_0.stalled)
  local plans=P.plan(c,function() return {["minecraft:glass"]=4} end)
  assert(plans[1].short["minecraft:sand"]==20)
  local line={signature="fluid-stock|tank|water",samples={{time=now-60000,value=120},{time=now-30000,value=100},{time=now,value=80}}}
  assert(P.forecast(line,now)==-40 and not P.forecast(line,now+80000))
  local ctx={ui=U,config=lib("config"),guard=G,store=S,storage=lib("storage")}
  local outputs=0
  local on=false
  local original={redstone.getInput,redstone.getOutput,redstone.setOutput}
  redstone.getInput=function()return false end
  redstone.getOutput=function()return on end
  redstone.setOutput=function(side,value)assert(side=="back");outputs=outputs+1;on=value end
  c.tasks[3].enabled=true
  c.switches[1].enabled=true
  S.write(data.."connected.json",c)
  fs.makeDir(data.."safe-mode")
  P.schedule(ctx,c,now)
  assert(outputs==0 and not pcall(P.switch,ctx,c.switches[1],true))
  fs.delete(data.."safe-mode")
  P.schedule(ctx,c,now)
  P.schedule(ctx,c,now)
  assert(outputs==1 and on)
  redstone.getInput,redstone.getOutput,redstone.setOutput=table.unpack(original)
  c.tasks[3].enabled,c.switches[1].enabled=false,false
  S.write(data.."connected.json",c)
  local total=0
  local w=window.create(old,1,1,26,15,false)
  local frames,write={},w.write
  w.write=function(str) frames[#frames+1]=str;write(str) end
  term.redirect(w)
  for _,app in ipairs(lib("registry").apps) do
    if app.mode=="connected" then
      frames={}
      os.queueEvent("key",keys.q)
      assert(shell.execute(root..app.path,"",app.id))
      local text=table.concat(frames)
      assert(text:find("Refresh",1,true) or #text>200,app.id)
      assert(not text:find("attempt to",1,true) and not text:find(".lua:",1,true),app.id.." "..text:sub(1,220))
      if app.id=="oritech" then assert(text:find("4.80k",1,true) and text:find("3.00k",1,true)) end
      total=total+1
    end
  end
  assert(total==13)
  term.redirect(old)
  local B,crc=lib("backup"),lib("checksum")()
  S.write(data.."pairings.json",{["1"]=pair()})
  S.write(data.."dispatch.json",{pending={item="glass",count=1}})
  local snapshot=B.create("/",S,crc)
  assert(not fs.exists(snapshot.."/data/pairings.json"))
  S.write(data.."dispatch.json",{pending={item="iron",count=7}})
  S.write(data.."factory.json",{test=true})
  B.restore(snapshot,S,crc,lib("templates"))
  assert(fs.isDir(data.."safe-mode") and S.read(data.."factory.json").grid)
  assert(S.read(data.."dispatch.json").pending.count==7)
  local file=assert(fs.open(snapshot.."/data/factory.json","w"));file.write("bad");file.close()
  assert(not pcall(B.verify,snapshot,S,crc))
  assert(not os._igsServices and not next(os._igsAutomationOwners or {}))
end
local ok,why=pcall(test)
term.redirect(old)
if ok then print("IGS_CONNECTED_PASS") else printError("IGS_CONNECTED_FAIL "..tostring(why)) end
os.shutdown()
