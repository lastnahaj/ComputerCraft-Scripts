-- IGS Control Suite | factory overview
-- Usage: control-center [monitor peripheral name]
-- Read-only, standalone CC:Tweaked application.
local args = {...}
local monitorName = args[1]; if monitorName=="" then monitorName=nil end
local UI=dofile(fs.combine(fs.getDir(shell.getRunningProgram()),"lib/panel.lua"))
local hits={};local interval=5
local screen=UI.open(monitorName)
local safe=UI.call
local tabs={"POWER","STORAGE","FISSION","DEVICES"}
local tab,index,offset=1,1,0
local names={}
local rows={}
local methods,counts={},{}
local function add(label,v,c)
  rows[#rows+1]=UI.row(label,v,c)
end
local function fill(label,v,cap)
  rows[#rows+1]=UI.gauge(label,v,cap)
end
local function discover()
  local found={}
  methods={}; counts={0,0,0,0}
  for _,n in ipairs(peripheral.getNames()) do
    local m=UI.methods(n)
    methods[n]=m
    local matches={
      m.getEnergy and (m.getEnergyCapacity or m.getMaxEnergy),
      m.getItems or m.listItems,
      m.getDamagePercent and m.getActualBurnRate,
      true,
    }
    for i=1,#tabs do if matches[i] then counts[i]=counts[i]+1 end end
    if matches[tab] then found[#found+1]=n end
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
    if methods[n].isRunning then add("Running",safe(n,"isRunning")) end
    if peripheral.hasType(n,"uraninite_reactor") then
      add("Fuel %",safe(n,"getFuel"))
      add("Carbon %",safe(n,"getCarbon"))
      add("Redstone %",safe(n,"getRedstone"))
      add("Temperature (native)",safe(n,"getTemperature"))
    end
    rows[#rows+1]=UI.heading("Connected infrastructure")
    add("Energy buffers",counts[1])
    add("Storage bridges",counts[2])
    add("Fission ports",counts[3])
    add("All peripherals",counts[4])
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
  UI.title(screen,"Control Center")
  hits={}
  if h<7 or w<16 then UI.line(screen,2,"Use a larger display",colors.orange);return end
  local buttons={}
  local short={"PWR","ME","FIS","DEV"}
  for i,label in ipairs(tabs) do buttons[i]={w>=28 and label or short[i],"tab"..i,i==tab} end
  UI.footer(screen,hits,buttons,2)
  UI.band(screen,3,(" Device %d/%d | %s"):format(names[index] and index or 0,#names,names[index] or "None"),colors.cyan,colors.blue)
  offset=UI.details(screen,rows,offset,4,h-5)
  UI.footer(screen,hits,{{"<DEV","devprev"},{"DEV>","devnext"},{"UP","up"},{"DOWN","down"}},h-1)
  UI.footer(screen,hits,{{"SCAN","refresh"},{interval.."s","rate"},{"EXIT","exit"}})
end
local function changeDevice(d)
  if #names>0 then index=(index-1+d)%#names+1 end
  offset=0;collect()
end
local timer
local function run()
  collect();draw()
  timer=os.startTimer(interval)
  while true do
    local ev,a,b,c=os.pullEvent();local action;local redraw=false
    if ev=="timer" and a==timer then collect();timer=os.startTimer(interval);redraw=true
    elseif ev=="key" then
      local map={[keys.q]="exit",[keys.one]="tab1",[keys.two]="tab2",[keys.three]="tab3",[keys.four]="tab4",[keys.left]="devprev",[keys.right]="devnext",[keys.up]="up",[keys.down]="down",[keys.r]="refresh",[keys.tab]="rate"}
      action=map[a]
    elseif ev=="monitor_touch" and a==monitorName or ev=="mouse_click" and not monitorName then action=UI.hit(hits,b,c)
    elseif ev=="peripheral" or ev=="peripheral_detach" then
      if a==monitorName and ev=="peripheral_detach" then return end
      collect();redraw=true
    elseif (ev=="monitor_resize" and a==monitorName) or (ev=="term_resize" and not monitorName) then redraw=true
    end
    if action=="exit" then return
    elseif action and action:match("^tab%d$") then tab=tonumber(action:sub(4));index=1;offset=0;collect()
    elseif action=="devprev" then changeDevice(-1)
    elseif action=="devnext" then changeDevice(1)
    elseif action=="up" then offset=offset-1
    elseif action=="down" then offset=offset+1
    elseif action=="refresh" then collect()
    elseif action=="rate" then interval=interval==5 and 10 or interval==10 and 20 or 5;os.cancelTimer(timer);timer=os.startTimer(interval) end
    if action or redraw then draw() end
  end
end
local restore=UI.applyPalette(screen)
local ok,err=pcall(run)
if timer then os.cancelTimer(timer) end
pcall(function() UI.clear(screen);screen.setCursorPos(1,1) end)
restore()
if not ok then printError(err) end
