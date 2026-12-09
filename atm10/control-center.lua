-- IGS ATM10 Control Center v0.1.0
-- Usage: control-center [monitor peripheral name]
-- Read-only, standalone CC:Tweaked application.
local args = {...}
local screen = term.current()
local monitorName = args[1]; if monitorName=="" then monitorName=nil end
local UI=dofile(fs.combine(fs.getDir(shell.getRunningProgram()),"lib/panel.lua"))
local hits={};local interval=5
if monitorName then
  assert(peripheral.hasType(monitorName, "monitor"), "Not a monitor: "..monitorName)
  screen = assert(peripheral.wrap(monitorName))
end
local color = screen.isColor()
local function fg(c) screen.setTextColor(color and c or colors.white) end
local function bg(c) screen.setBackgroundColor(color and c or colors.black) end
local function line(y,s,c,x)
  local w,h=screen.getSize()
  x=x or 1
  if y<1 or y>h or x>w then return end
  screen.setCursorPos(x,y); fg(c or colors.white)
  screen.write(tostring(s):sub(1,w-x+1))
end
local function safe(n,m,...)
  local ok,v=pcall(peripheral.call,n,m,...)
  if ok then return v end
end
local function has(n,m)
  for _,v in ipairs(peripheral.getMethods(n) or {}) do
    if v==m then return true end
  end
  return false
end
local function fmt(v)
  if type(v)=="boolean" then return v and "YES" or "NO" end
  if type(v)~="number" then return v==nil and "N/A" or tostring(v) end
  local a=math.abs(v)
  for _,p in ipairs({{1e15,"P"},{1e12,"T"},{1e9,"G"},{1e6,"M"},{1e3,"k"}}) do
    if a>=p[1] then return ("%.2f%s"):format(v/p[1],p[2]) end
  end
  return ("%.2f"):format(v)
end
local tabs={"POWER","STORAGE","FISSION","DEVICES"}
local tab,index,offset=1,1,0
local names={}
local rows={}
local function add(label,v,c)
  rows[#rows+1]={label..": "..fmt(v),c}
end
local function fill(label,v,cap)
  if type(v)~="number" or type(cap)~="number" or cap<=0 then
    add(label,nil);return
  end
  local pct=100*v/cap
  add(label,("%.1f%%"):format(pct),pct<10 and colors.orange or colors.lime)
  rows[#rows+1]={fmt(v).." / "..fmt(cap),colors.lightGray}
end
local function discover()
  local found={}
  for _,n in ipairs(peripheral.getNames()) do
    local match=false
    if tab==1 then
      match=has(n,"getEnergy") and (has(n,"getEnergyCapacity") or has(n,"getMaxEnergy"))
    elseif tab==2 then
      match=has(n,"getItems") or has(n,"listItems")
    elseif tab==3 then
      match=has(n,"getDamagePercent") and has(n,"getActualBurnRate")
    else match=true end
    if match then found[#found+1]=n end
  end
  table.sort(found);names=found
  index=math.max(1,math.min(index,#names))
end
local function collect()
  rows={}; discover()
  local n=names[index]
  if not n then rows={{"No compatible peripheral found.",colors.orange},{"Connect a wired modem or device."}}; return end
  if tab==1 then
    local e=safe(n,"getEnergy")
    local cap=safe(n,"getEnergyCapacity") or safe(n,"getMaxEnergy")
    fill("Energy buffer",e,cap)
    if has(n,"isRunning") then add("Running",safe(n,"isRunning")) end
    if peripheral.hasType(n,"uraninite_reactor") then
      add("Fuel %",safe(n,"getFuel"))
      add("Carbon %",safe(n,"getCarbon"))
      add("Redstone %",safe(n,"getRedstone"))
      add("Temperature (native)",safe(n,"getTemperature"))
    end
    rows[#rows+1]={"Energy units follow device API.",colors.lightGray}
  elseif tab==2 then
    local online=safe(n,"isOnline")
    add("Online",online)
    add("Connected",safe(n,"isConnected"))
    if online==false then return end
    add("Stored energy",safe(n,"getStoredEnergy") or safe(n,"getEnergyStorage"))
    add("Energy usage (native)",safe(n,"getEnergyUsage"))
    fill("Internal item storage",safe(n,"getUsedItemStorage"),safe(n,"getTotalItemStorage"))
    -- Full inventory scan deliberately omitted from automatic refresh.
    rows[#rows+1]={"No full-network scans on timer.",colors.lightGray}
  elseif tab==3 then
    add("Running",safe(n,"getStatus"))
    local temp=safe(n,"getTemperature")
    add("Temperature K",temp)
    local damage=safe(n,"getDamagePercent")
    add("Damage (native)",damage,type(damage)=="number" and damage>0 and colors.red or colors.white)
    add("Actual burn mB/t",safe(n,"getActualBurnRate"))
    for _,pair in ipairs({{"Coolant","getCoolant"},{"Fuel","getFuel"},{"Waste","getWaste"}}) do
      local t=safe(n,pair[2])
      add(pair[1].." mB",type(t)=="table" and t.amount or nil)
    end
    rows[#rows+1]={"Telemetry only; not a safety system.",colors.orange}
  else
    local types={peripheral.getType(n)}
    add("Type",table.concat(types,", "))
    local methods=peripheral.getMethods(n) or {}
    table.sort(methods)
    for _,m in ipairs(methods) do rows[#rows+1]={m,colors.lightGray} end
  end
end
local function draw()
  local w,h=screen.getSize()
  UI.clear(screen)
  UI.band(screen,1," IGS / "..tabs[tab],colors.white,colors.blue)
  if h<7 or w<20 then UI.line(screen,2,"Use a larger display",colors.orange);hits={};return end
  hits={}
  for i,t in ipairs(tabs) do
    local x=math.floor((i-1)*w/#tabs)+1
    UI.button(screen,hits,x,2,math.floor(i*w/#tabs)+1-x,t,"tab"..i,i==tab)
  end
  UI.line(screen,3,("Device %d/%d | %s"):format(#names==0 and 0 or index,#names,names[index] or "None"),colors.cyan)
  local visible=h-5
  offset=math.max(0,math.min(offset,math.max(0,#rows-visible)))
  for i=1,visible do local r=rows[i+offset];if r then UI.line(screen,i+3,r[1],r[2]) end end
  local labels={{"<DEV","devprev"},{"DEV>","devnext"},{"UP","up"},{"DOWN","down"}}
  for i,b in ipairs(labels) do local x=math.floor((i-1)*w/4)+1;UI.button(screen,hits,x,h-1,math.floor(i*w/4)+1-x,b[1],b[2]) end
  labels={{"REFRESH","refresh"},{interval.."s","rate"},{"EXIT","exit"}}
  for i,b in ipairs(labels) do local x=math.floor((i-1)*w/3)+1;UI.button(screen,hits,x,h,math.floor(i*w/3)+1-x,b[1],b[2]) end
end
local function changeTab(d) tab=(tab-1+d)%#tabs+1;index=1;offset=0;collect() end
local function changeDevice(d)
  if #names>0 then index=(index-1+d)%#names+1 end
  offset=0;collect()
end
local timer
local function run()
  collect();draw()
  timer=os.startTimer(interval)
  while true do
    local ev,a,b,c=os.pullEvent();local action
    if ev=="timer" and a==timer then collect();timer=os.startTimer(interval)
    elseif ev=="key" then
      local map={[keys.q]="exit",[keys.one]="tab1",[keys.two]="tab2",[keys.three]="tab3",[keys.four]="tab4",[keys.left]="devprev",[keys.right]="devnext",[keys.up]="up",[keys.down]="down",[keys.r]="refresh",[keys.tab]="rate"}
      action=map[a]
    elseif ev=="monitor_touch" and a==monitorName or ev=="mouse_click" and not monitorName then action=UI.hit(hits,b,c)
    elseif ev=="peripheral" or ev=="peripheral_detach" then
      if a==monitorName and ev=="peripheral_detach" then return end
      collect()
    end
    if action=="exit" then return
    elseif action and action:match("^tab%d$") then tab=tonumber(action:sub(4));index=1;offset=0;collect()
    elseif action=="devprev" then changeDevice(-1)
    elseif action=="devnext" then changeDevice(1)
    elseif action=="up" then offset=offset-1
    elseif action=="down" then offset=offset+1
    elseif action=="refresh" then collect()
    elseif action=="rate" then interval=interval==5 and 10 or interval==10 and 20 or 5;os.cancelTimer(timer);timer=os.startTimer(interval) end
    draw()
  end
end
local ok,err=pcall(run)
if timer then os.cancelTimer(timer) end
pcall(function() bg(colors.black);fg(colors.white);screen.clear();screen.setCursorPos(1,1) end)
if not ok then printError(err) end
