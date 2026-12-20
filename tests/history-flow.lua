-- Factory History data and sampling checks. Copyright © 2026 Infinite Gaming Servers.
local realDofile=dofile
local now,poll,writes,serviceView=100000,nil,0,nil
local path="/igs-control-data/history-state.json"
local channels={
  {id="feed",kind="transfer",peripheral="energy"},
  {id="water",kind="fluid-flow",peripheral="water"},
  {id="chemical",kind="chemical-flow",peripheral="gas"},
  {id="wrong",kind="fluid-flow",peripheral="generic"},
  {id="ambiguous",kind="chemical-flow",peripheral="dual"},
  {id="no_method",kind="fluid-flow",peripheral="no_method"},
  {id="absent",kind="chemical-flow",peripheral="absent"},
}
local state={feed={signature="transfer|energy|",samples={{time=90000,value=21}}}}
local devices={
  energy={types={"energy_detector"},value=14},
  water={types={"fluid_detector","fluid_storage"},value=0},
  gas={types={"gas_detector"},value=83},
  generic={types={"fluid_storage"},value=999},
  dual={types={"fluid_detector","gas_detector"},value=999},
  no_method={types={"fluid_detector"},noMethod=true},
}
local calls={}
local function copy(data)
  if type(data)~="table" then return data end
  local result={}
  for k,v in pairs(data) do result[k]=copy(v) end
  return result
end
colors={orange=2,lightGray=256,cyan=512}
os.epoch=function(mode) assert(mode=="utc");return now end
fs={exists=function()return false end,getDir=function(s)return s:match("^(.*)/") end,combine=function(a,b)return a.."/"..b end}
shell={getRunningProgram=function()return "atm10/history.lua" end}
peripheral={
  getNames=function()error("History must not probe the network") end,
  isPresent=function(n)return devices[n]~=nil end,
  getType=function(n)if devices[n] then return table.unpack(devices[n].types) end end,
  getMethods=function(n)if devices[n] then return devices[n].noMethod and {"tanks"} or {"getTransferRate","setTransferRateLimit"} end end,
  hasType=function(n,t)return devices[n] and devices[n].types[1]==t end,
}
local function row(label,value)return {label,tostring(value),display=tostring(value)} end
local UI={loop=function(title,monitor,collect,interval,opts)
  assert(title=="Factory History" and interval==30 and opts.service=="history")
  poll,serviceView=collect,opts.serviceView
end,heading=function(t)return {t} end,row=row,value=tostring}
function UI.call(n,method)
  assert(method=="getTransferRate" and (n=="energy" or n=="water" or n=="gas"),"Unexpected read or write: "..tostring(method))
  calls[n]=(calls[n] or 0)+1
  local d=assert(devices[n])
  if d.detach then devices[n]=nil;return nil,"Unavailable" end
  if d.throw then return nil,"Peripheral raised an error" end
  return d.value
end
dofile=function(file)
  if file=="atm10/lib/panel.lua" then return UI end
  if file=="atm10/lib/state.lua" then return {
    read=function(target)assert(target==path);return copy(state) end,
    write=function(target,data)assert(target==path);writes=writes+1;state=copy(data) end,
  } end
  if file=="atm10/lib/config.lua" then
    local mod=realDofile(file);mod.read=function()return {channels=channels} end
    return mod
  end
  return realDofile(file)
end
local function load() assert(loadfile("atm10/history.lua"))();assert(poll) end
local function find(rows,a,b)
  for _,r in ipairs(rows) do if r[1]==a and (b==nil or r[2]==b) then return true end end
end
local function hasGap(rows)
  for _,r in ipairs(rows) do if r[2]==colors.cyan and r[1]:find("|",1,true) then return true end end
end

load()
local first=poll()
assert(find(first,"Measured mB/t","0") and find(first,"Measured native units/t","83"))
assert(find(first,"Wrong detector or API") and find(first,"Detector offline"))
assert(not find(first,"Last valid mB/t") and state.water.samples[1].value==0)
assert(state.feed.signature=="transfer|energy|" and state.feed.samples[1].value==21)
assert(#state.wrong.samples==0 and #state.no_method.samples==0 and #state.ambiguous.samples==0 and #state.absent.samples==0)
assert(calls.water==1 and calls.gas==1 and writes==1)
local active=serviceView(copy(first),{label="Running"})
assert(find(active,"Measured mB/t","0") and find(active,"Sample age","0s ago"))
for _,label in ipairs({"Fault","Stale"}) do
  now=170000
  local retained=serviceView(copy(first),{label=label})
  assert(not find(retained,"Measured mB/t") and find(retained,"Last valid mB/t","0"))
  assert(find(retained,"Sample age","stale, 70s ago") and find(first,"Measured mB/t","0"))
end
now=100000

now=now+1000
local water=devices.water
devices.water=nil
local unplugged=poll()
assert(find(unplugged,"Detector offline") and find(unplugged,"Last valid mB/t","0"))
assert(find(unplugged,"Sample age","1s ago") and not find(unplugged,"Measured mB/t"))
assert(calls.water==1 and writes==1)
devices.water=water
assert(find(poll(),"Waiting for next sample"),"Reconnect before cadence reused an old observation")
assert(calls.water==1 and writes==1)
devices.water.throw=true
now=130000
local failed=poll()
assert(find(failed,"Detector read failed") and not find(failed,"Measured mB/t"))
assert(#state.water.samples==1 and #state.chemical.samples==2)
now=167000
load()
local restart=poll()
assert(find(restart,"Sample age","stale, 67s ago") and find(restart,"Last valid mB/t","0"))
assert(not find(restart,"Measured mB/t") and #state.water.samples==1 and state.water.samples[1].time==100000)
assert(state.feed.samples[1].value==21 and #state.feed.samples==4)

devices.water.throw=false
devices.water.value=48
now=197000
local recovered=poll()
assert(find(recovered,"Measured mB/t","48") and hasGap(recovered))
assert(state.water.samples[2].value==48 and state.water.samples[2].time==197000)
for _,value in ipairs({-1,0.5,math.huge,0/0,9007199254740992,"7",{},false}) do
  now=now+30000
  devices.water.value=value
  local invalid=poll()
  assert(find(invalid,"Invalid or missing reading") and not find(invalid,"Measured mB/t"))
  assert(#state.water.samples==2)
end
now=now+30000
devices.water.value=nil
assert(find(poll(),"Invalid or missing reading") and #state.water.samples==2)
now=now+30000
devices.water.detach=true
assert(find(poll(),"Detector offline") and #state.water.samples==2)
devices.water=water
devices.water.detach=false
devices.water.value=0
for _=1,121 do now=now+30000;poll() end
assert(#state.water.samples==120 and state.water.samples[1].value==0 and #state.chemical.samples==120)
local oldWrites=writes
local oldWaterCalls=calls.water
channels[2].id="feed"
now=now+30000
assert(find(poll(),"Invalid history channel") and writes==oldWrites and calls.water==oldWaterCalls)
channels[2].id="water"
for i=#channels+1,13 do channels[i]={id="test"..i,peripheral="unused",kind="fluid-flow"} end
assert(find(poll(),"Configure 1 to 12 channels") and writes==oldWrites)
print("Flow History passed: exact types, zero vs missing/stale, elapsed gaps, restart, legacy IDs, bounds, no setters")
