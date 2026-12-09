local realPull = os.pullEvent
local colorsByName = {"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
colors = {}
for index, name in ipairs(colorsByName) do colors[name] = 2^(index-1) end
keys = {q=1, enter=2, up=3, down=4}
local device = {}
peripheral = {
  getNames=function() return {"display"} end,
  getType=function() return "monitor" end,
  getMethods=function() return {} end,
  hasType=function(name, kind) return name == "display" and kind == "monitor" end,
  wrap=function() return device end,
}
fs = {
  combine=function(a,b) return a.."/"..b end,
  getDir=function(path) return path:match("^(.+)/") end,
  exists=function(path)
    local file = io.open(path, "r")
    if not file then return false end
    file:close()
    return true
  end,
  isDir=function() return false end,
}
local width, height, launches, displayText
device.getSize=function() return width, height end
device.isColor=function() return false end
device.setTextColor=function() end
device.setBackgroundColor=function() end
device.setCursorPos=function(x,y) assert(x>=1 and x<=width and y>=1 and y<=height) end
device.write=function(message) displayText=displayText..message.."\n" end
device.clear=function() end
term = {current=function() return device end, redirect=function() end}
for _, method in ipairs({"setTextColor","setBackgroundColor","setCursorPos","clear"}) do
  term[method]=device[method]
end
shell = {
  getRunningProgram=function() return "atm10/launcher.lua" end,
  run=function(...) launches[#launches+1]={...};return true end,
}
local function run(events, monitor)
  launches, displayText = {}, ""
  local consumed=0
  os.pullEvent=function()
    consumed=consumed+1
    local event=assert(events[consumed], "Launcher failed to exit")
    if event.width then width, height=event.width,event.height end
    return table.unpack(event)
  end
  assert(loadfile("atm10/launcher.lua"))(monitor)
  assert(consumed==#events)
end
width,height=52,19
run({
  {"monitor_touch","other",1,3},
  {"monitor_touch","display",1,4},
  {"monitor_touch","display",1,5},
  {"monitor_resize","display",width=24,height=8},
  {"monitor_touch","display",24,8},
}, "display")
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua" and launches[1][2]=="display")
assert(displayText:find("Connect a matching energy peripheral",1,true))
width,height=24,8
run({{"key",keys.down},{"key",keys.enter},{"key",keys.q}})
assert(#launches==1 and launches[1][1]=="atm10/diagnostics.lua" and launches[1][2]==nil)
os.pullEvent=realPull
print("Launcher touch, keyboard, resize, and availability checks passed")
