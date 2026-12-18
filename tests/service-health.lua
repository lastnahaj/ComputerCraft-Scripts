-- Copyright © 2026 Infinite Gaming Servers
-- Exercises the actual Restock panel entrypoint with a service already running.
local names={"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
colors={};for i,name in ipairs(names) do colors[name]=2^(i-1) end
keys={q=1,up=2,down=3,r=4,tab=5,s=6,f=7}
local lines,captured,calls,errors
local screen={
  getSize=function()return 76,17 end,isColor=function()return true end,
  setTextColor=function()end,setBackgroundColor=function()end,setCursorPos=function()end,
  clear=function()lines={} end,write=function(text)lines[#lines+1]=text end,
}
term={current=function()return screen end}
peripheral={call=function()calls=calls+1;error("Observed services must not call machine methods")end}
shell={getRunningProgram=function()return "atm10/stockpile/restock.lua" end}
fs={
  combine=function(a,b)return a.."/"..b end,
  getDir=function(p)return p:match("^(.*)/[^/]+$")end,
  exists=function()calls=calls+1;error("Observed service must not independently read restock config")end,
}
os.epoch=function()return 100000 end
local timerId
os.startTimer=function()timerId=timerId+1;return timerId end
os.cancelTimer=function()end
printError=function(problem)errors[#errors+1]=tostring(problem) end
local function run(target,entry,stops)
  lines,captured,calls,errors,timerId={},{},0,{},0
  os._igsServices={restock=entry}
  local first=true
  os.pullEvent=function()
    captured[#captured+1]=table.concat(lines,"\n")
    if first and stops then first=false;os._igsServices=nil;return "timer",timerId end
    return "key",keys.q
  end
  assert(loadfile("atm10/stockpile/restock.lua"))(target,"")
  assert(calls==0 and #errors==0,table.concat(errors,"\n"))
  os._igsServices=nil
  return table.unpack(captured)
end
local rows={{"KNOWN LAST SAMPLE"}}
local function contains(text,value) assert(text:find(value,1,true),value.." missing from:\n"..text) end

local function testStale()
  local panel=run("me_1",{rows=rows,updated=1000,status="Running",phase="running",interval=30,binding="me_1",config="/igs-control-data/restock.json"})
  contains(panel,"Stale");contains(panel,"99s ago");contains(panel,"KNOWN LAST SAMPLE")
end
local function testWrongBridge()
  local panel=run("me_2",{rows=rows,updated=99000,status="Running",phase="running",interval=30,binding="me_1",config="/igs-control-data/restock.json"})
  contains(panel,"Binding mismatch");contains(panel,"me_1");contains(panel,"me_2")
  assert(not panel:find("KNOWN LAST SAMPLE",1,true),"Do not show measurements from the wrong bridge")
end
if arg[1]=="--stale" then testStale();return end
if arg[1]=="--bridge" then testWrongBridge();return end
testStale();testWrongBridge()

local panel=run("me_1",{rows=rows,updated=99000,status="Running",phase="running",binding="me_1",config="/igs-control-data/restock.json"})
contains(panel,"1s ago");contains(panel,"KNOWN LAST SAMPLE")
panel=run("me_1",{rows=rows,updated=95000,status="Disconnected",phase="fault",binding="me_1",config="/igs-control-data/restock.json"})
contains(panel,"Fault");contains(panel,"Disconnected");contains(panel,"5s ago")
panel=run("me_1",{status="Starting",phase="starting",binding="me_1",config="/igs-control-data/restock.json"})
contains(panel,"No sample")
local before,after=run("me_1",{rows=rows,updated=99000,status="Running",phase="running",binding="me_1",config="/igs-control-data/restock.json"},true)
contains(before,"KNOWN LAST SAMPLE");contains(after,"Stopped")
assert(not after:find("KNOWN LAST SAMPLE",1,true))
print("Service sample freshness, binding and observer safety passed")

-- Run the actual supervisor and preview Restock worker with deterministic coroutine
-- wakeups. A failed scan must retain the last real snapshot and its original time.
do
  local now=100000
  local connected=true
  local stock=1
  local fileData={
    ["/igs-control-data/services.json"]={enabled=true,services={restock={enabled=true,bridge="me_1"}}},
    ["/igs-control-data/restock.json"]={enabled=false,targets={["minecraft:iron_ingot"]=16}},
  }
  fs.exists=function(path) return path=="atm10/stockpile/restock.lua" or fileData[path]~=nil end
  fs.open=function(path,mode)
    assert(mode=="r")
    return {readAll=function()return path end,close=function()end}
  end
  textutils={unserializeJSON=function(path)return fileData[path] end}
  os.epoch=function()return now end
  shell.getRunningProgram=function()return "atm10/services.lua" end
  peripheral.isPresent=function(name)return connected and name=="me_1" end
  peripheral.call=function(name,method)
    assert(name=="me_1")
    if method=="isOnline" or method=="isConnected" then return true end
    if method=="getItems" then return {{name="minecraft:iron_ingot",amount=stock}} end
    error("Supervisor preview attempted "..method)
  end
  sleep=coroutine.yield
  local printed={}
  local originalPrint=print
  print=function(line)printed[#printed+1]=line end
  parallel={waitForAny=function(stop,worker)
    assert(type(stop)=="function")
    local task=coroutine.create(worker)
    local function nextSample(expected)
      local ok,value=coroutine.resume(task)
      assert(ok,value)
      assert(value==30)
      local record=os._igsServices.restock
      assert(record.phase==expected and record.binding=="me_1" and record.interval==30)
      return record
    end
    local first=nextSample("running")
    assert(first.updated==100000 and first.rows[2].display=="Preview")
    local last=first.rows
    now=130000
    connected=false
    local failed=nextSample("fault")
    assert(failed.updated==100000 and failed.rows==last and failed.status=="Bridge disconnected")
    assert(loadfile("atm10/services.lua"))("status")
    assert(printed[#printed]=="restock: Fault | 30s ago | me_1 | Bridge disconnected")
    now=160000
    connected=true
    stock=12
    local new=nextSample("running")
    assert(new.updated==160000 and new.rows~=last and new.rows[3].display=="12/16 | Low")
  end}
  assert(loadfile("atm10/services.lua"))("headless")
  assert(os._igsServices==nil,"Supervisor must free its coordination state at shutdown")
  print=originalPrint
end
print("Service supervisor faults preserve the actual sample timestamp and recover on a fresh sample")
