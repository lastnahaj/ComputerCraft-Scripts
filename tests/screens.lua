-- Run from the repository root: lua tests/screens.lua [capture_directory]
local output=(...)
local colorNames={"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
local defaultPalette={0xF0F0F0,0xF2B233,0xE57FD8,0x99B2F2,0xDEDE6C,0x7FCC19,0xF2B2CC,0x4C4C4C,
  0x999999,0x4C99B2,0xB266E5,0x3366CC,0x7F664C,0x57A64E,0xCC4C4C,0x111111}
colors,keys={},{}
for i,name in ipairs(colorNames) do colors[name]=2^(i-1) end
for i,name in ipairs({"q","r","s","f","up","down","left","right","tab","enter","one","two","three","four"}) do
  keys[name]=i
end

local function monitor(width,height)
  local screen={cells={},palette={},width=width,height=height}
  local x,y,fg,bg=1,1,colors.white,colors.black
  for i,hex in ipairs(defaultPalette) do screen.palette[2^(i-1)]=hex end
  function screen.getSize() return screen.width,screen.height end
  function screen.isColor() return true end
  function screen.setTextColor(value) fg=value end
  function screen.setBackgroundColor(value) bg=value end
  function screen.setCursorPos(column,row) x,y=column,row end
  function screen.getCursorPos() return x,y end
  function screen.setTextScale() end
  function screen.getPaletteColor(color)
    local hex=screen.palette[color]
    return math.floor(hex/65536)/255,math.floor(hex/256)%256/255,hex%256/255
  end
  function screen.setPaletteColor(color,r,g,b)
    if g then r=math.floor(r*255+0.5)*65536+math.floor(g*255+0.5)*256+math.floor(b*255+0.5) end
    screen.palette[color]=r
  end
  function screen.clear()
    screen.cells={}
    for row=1,screen.height do
      screen.cells[row]={}
      for col=1,screen.width do screen.cells[row][col]={" ",fg,bg} end
    end
  end
  function screen.write(text)
    if screen.cells[y] then
      for i=1,#text do
        if x+i-1>=1 and x+i-1<=screen.width then screen.cells[y][x+i-1]={text:sub(i,i),fg,bg} end
      end
    end
    x=x+#text
  end
  function screen.blit(text,foreground,background)
    local lastFg,lastBg=fg,bg
    assert(#text==#foreground and #text==#background)
    for i=1,#text do
      fg=2^tonumber(foreground:sub(i,i),16)
      bg=2^tonumber(background:sub(i,i),16)
      screen.write(text:sub(i,i))
    end
    fg,bg=lastFg,lastBg
  end
  function screen.scroll(lines)
    for _=1,lines do
      table.remove(screen.cells,1)
      local row={}
      for col=1,screen.width do row[col]={" ",fg,bg} end
      screen.cells[#screen.cells+1]=row
    end
  end
  screen.clear()
  return screen
end

local function textOf(screen)
  local lines={}
  for y,row in ipairs(screen.cells) do
    local parts={}
    for x,cell in ipairs(row) do parts[x]=cell[1] end
    lines[y]=table.concat(parts)
  end
  return table.concat(lines,"\n")
end

local function capture(screen,id)
  if not output then return end
  local file=assert(io.open(output.."/"..id..".grid","w"))
  file:write(screen.width," ",screen.height,"\n")
  for _,row in ipairs(screen.cells) do
    for _,cell in ipairs(row) do
      file:write(("%d %06X %06X\n"):format(cell[1]:byte(),screen.palette[cell[2]],screen.palette[cell[3]]))
    end
  end
  file:close()
end

local function device(kind,values)
  local methods={}
  for key,value in pairs(values) do
    methods[key]=type(value)=="function" and value or function() return value end
  end
  return {kind=kind,methods=methods}
end

local items={
  {name="minecraft:cobblestone",displayName="Cobblestone",count=18432},
  {name="minecraft:iron_ingot",displayName="Iron Ingot",count=5120},
  {name="minecraft:redstone",displayName="Redstone Dust",count=96},
  {name="minecraft:oak_planks",displayName="Oak Planks",count=512},
  {name="minecraft:glass",displayName="Glass",count=288},
  {name="minecraft:gold_ingot",displayName="Gold Ingot",count=192},
  {name="minecraft:diamond",displayName="Diamond",count=48},
}
local function writesForbidden() error("Preview attempted a machine write") end
local catalog={
  fluid_tank_0=device("fluid_storage",{tanks={[1]={name="minecraft:water",amount=1200},[3]={name="minecraft:lava",amount=6400}}}),
  create_station_0=device("Create_TrainStation",{getStationName="Factory Junction",isTrainPresent=true,getTrainName="Foundry Express"}),
  speedometer_0=device("Create_Speedometer",{getSpeed=128}),
  stressometer_0=device("Create_Stressometer",{getStress=3200,getStressCapacity=8192}),
  energy_detector_0=device("energy_detector",{getTransferRate=2840,getTransferRateLimit=12000}),
  redstone_relay_0=device("redstone_relay",{
    getInput=function(side) return side=="front" end,
    getAnalogInput=function(side) assert(side=="left");return 10 end,
    setOutput=writesForbidden,setAnalogOutput=writesForbidden,
  }),
  battery_0=device("energy_storage",{getEnergy=28640000,getEnergyCapacity=40000000}),
  powah_reactor_0=device("uraninite_reactor",{getEnergy=485000,getMaxEnergy=1000000,isRunning=true,
    getFuel=73,getCarbon=45,getRedstone=88,getTemperature=138}),
  fission_reactor_0=device("fissionReactorLogicAdapter",{getDamagePercent=0,getActualBurnRate=1.5,getStatus=true,
    getTemperature=638,getFuel={amount=7392},getCoolant={amount=71320},getWaste={amount=128}}),
  me_bridge_0=device("me_bridge",{getItems=items,isOnline=true,isConnected=true,getStoredEnergy=86000,
    getEnergyCapacity=120000,getEnergyUsage=58.5,getAverageEnergyInput=72,
    getUsedItemStorage=39168,getTotalItemStorage=65536,getUsedFluidStorage=48000,getTotalFluidStorage=128000,
    getFluids={{name="minecraft:water",displayName="Water",amount=48000}},getChemicals={},getCells={},
    getCraftingTasks={{resource={displayName="Glass"},quantity=128,crafted=64,status="running"}},
    getCraftingCPUs={{isBusy=true},{isBusy=false}},exportItem=writesForbidden,craftItem=writesForbidden}),
  colony_integrator_0=device("colony_integrator",{isInColony=true,getRequests={
    {id="r1",name="Oak planks",target="Builder's Hut",count=64,items={{name="minecraft:oak_planks"}}},
    {id="r2",name="Stone bricks",target="Town Hall",count=96,items={{name="minecraft:stone_bricks"}}},
  }}),
  reactor_port_0=device("reactorPort",{getNumberOfControlRods=4,getFuelAmount=6280,getFuelAmountMax=8000,
    getActive=true,getWasteAmount=112,getFuelTemperature=649,getCasingTemperature=413,getEnergyStored=2400000,
    getEnergyCapacity=10000000,getEnergyProducedLastTick=6870,getHotFluidProducedLastTick=0,getCoolantAmount=0}),
  turbine_port_0=device("turbinePort",{getRotorSpeed=1750,getEnergyProducedLastTick=5600,
    getEnergyStored=3500000,getEnergyCapacity=5000000,getActive=true,getInductorEngaged=true,getFluidFlowRate=1300}),
  reactor_stabilizer_0=device("draconic_stabilizer",{getReactorInfo={
    status="running",temperature=6820,fieldStrength=2684000,maxFieldStrength=4500000,
    energySaturation=44000000,maxEnergySaturation=70000000,fuelConversion=253,maxFuelConversion=10368,
    generationRate=23800,fieldDrainRate=16200,fuelConversionRate=0.058,
  }}),
  factory_chest_0=device("inventory",{list={[1]=items[2],[4]=items[3],[10]=items[5]},size=27}),
  apiary_output_0=device("inventory",{size=27,list={
    {name="minecraft:honeycomb",count=44},{name="minecraft:honey_bottle",count=8},
    {name="productivebees:draconic_comb",count=12},
  }}),
  orb_output_0=device("inventory",{size=9,list={
    {name="powah:energized_steel",count=4},{name="powah:crystal_blazing",count=8},
  }}),
}
local cases={
  {"launcher","launcher.lua",nil,{"monitor_0"},"Control Suite"},
  {"control-center","control-center.lua",{"battery_0","me_bridge_0","fission_reactor_0"},{"monitor_0"},"Energy buffer"},
  {"energy","power-monitor.lua",{"energy_detector_0","battery_0","powah_reactor_0","fission_reactor_0"},{"monitor_0","all"},"Measured transfer"},
  {"powah","power-monitor.lua",{"powah_reactor_0"},{"monitor_0","powah"},"powah_reactor_0"},
  {"mekanism","power-monitor.lua",{"fission_reactor_0"},{"monitor_0","mekanism"},"Burn mB/t"},
  {"ae2","ae2-monitor/monitor.lua",{"me_bridge_0"},{"monitor_0"},"Grid online"},
  {"storage","storage-browser.lua",{"me_bridge_0"},{"me_bridge_0","monitor_0"},"Cobblestone"},
  {"stockpile","stockpile/preview.lua",{"me_bridge_0"},{"me_bridge_0","atm10/stockpile/targets.example.json","monitor_0"},"minecraft:redstone"},
  {"colony","colony-exporter/exporter.lua",{"me_bridge_0","colony_integrator_0"},{"monitor_0"},"Stone bricks"},
  {"reactor","extreme-reactors/monitor.lua",{"reactor_port_0","turbine_port_0"},{"monitor_0"},"REACTOR"},
  {"draconic","draconic-monitor/monitor.lua",{"reactor_stabilizer_0"},{"monitor_0"},"Field strength"},
  {"inventory","inventory-monitor.lua",{"factory_chest_0"},{"factory_chest_0","monitor_0"},"minecraft:iron_ingot"},
  {"apiary","inventory-monitor.lua",{"apiary_output_0"},{"apiary_output_0","monitor_0","apiary"},"Apiary Output"},
  {"orb","inventory-monitor.lua",{"orb_output_0"},{"orb_output_0","monitor_0","orb"},"Orb Inventory"},
  {"scada","scada/monitor.lua",{"redstone_relay_0"},{"monitor_0","atm10/scada/example.json"},"ASSERTED"},
  {"restock","stockpile/restock.lua",{"me_bridge_0"},{"me_bridge_0","monitor_0","atm10/stockpile/restock.example.json"},"Preview"},
  {"fluids","fluids.lua",{"fluid_tank_0"},{"monitor_0","atm10/fluids.example.json"},"LOW"},
  {"alerts","alerts.lua",{"me_bridge_0","redstone_relay_0"},{"monitor_0","atm10/alerts.example.json"},"SCADA facility alarm"},
  {"create","create-monitor.lua",{"create_station_0","speedometer_0","stressometer_0"},{"monitor_0"},"Foundry Express"},
  {"orb-queue","orb-automation.lua",{},{"monitor_0"},"Orb setup"},
  {"history","history.lua",{},{"monitor_0"},"History setup"},
  {"fleet","fleet/monitor.lua",{},{"monitor_0"},"Fleet setup"},
  {"diagnostics","diagnostics.lua",{"me_bridge_0","battery_0","factory_chest_0"},{"monitor_0"},"Connected devices"},
}
local originalPrint=print
local function run(case,geometry,actions)
  local id,script,selection,args,expected,delivery,serviceState=table.unpack(case,1,7)
  local screen=monitor(geometry[1],geometry[2])
  local computer=monitor(51,19)
  local path="atm10/"..script
  local realPrint=originalPrint
  local connected={monitor_0={kind="monitor",methods=screen}}
  if selection then
    for _,name in ipairs(selection) do connected[name]=catalog[name] end
  else
    for name,entry in pairs(catalog) do connected[name]=entry end
  end
  local errors,files,events={}, {}, 0
  local timer=0
  local renderThread
  local sent=0
  local saved={}
  if serviceState then
    files["/igs-control-data/services.json"]="service-readiness-test"
    files["/igs-control-data/alerts.json"]="readable"
    files["/igs-control-data/history.json"]="readable"
    files["/igs-control-data/restock.json"]="readable"
  end
  if delivery then
    files["/igs-control-data/colony.json"]="delivery-test"
    connected.delivery_chest=device("inventory",{size=27,list={}})
    local function export(target,filter)
      assert(target=="delivery_chest" and filter.name=="minecraft:oak_planks" and filter.count==16)
      sent=sent+1
      if delivery=="uncertain" then error("Transfer outcome unknown") end
      return delivery=="legacy" and 16 or {amount=16}
    end
    connected.me_bridge_0=device("me_bridge",{
      getItems=items,isOnline=true,isConnected=true,
      exportItem=delivery~="legacy" and export or writesForbidden,
      exportItemToPeripheral=function(filter,target) assert(delivery=="legacy");return export(target,filter) end,
      craftItem=writesForbidden,
    })
    connected.colony_integrator_0=device("colony_integrator",{getRequests={
      {id="delivery-request",name="Oak planks",target="Builder",count=16,items={{name="minecraft:oak_planks"}}},
    }})
  end

  shell={getRunningProgram=function() return path end}
  term={current=function() return computer end}
  fs={
    combine=function(a,b) return a.."/"..b end,
    getDir=function(file) return file:match("^(.*)/[^/]+$") end,
    isDir=function() return false end,
    exists=function(file)
      if files[file] then return true end
      local handle=io.open(file,"r")
      if not handle then return false end
      handle:close()
      return true
    end,
    open=function(file,mode)
      if mode=="r" then
        return {readAll=function()
          if files[file] then return files[file] end
          local handle=assert(io.open(file,"r"))
          local data=handle:read("*a")
          handle:close()
          return data
        end,close=function() end}
      end
      return {write=function(value) files[file]=value end, writeLine=function(value) files[file]=value end,
        close=function() end}
    end,
    makeDir=function() end,delete=function(file) files[file]=nil end,
    move=function(from,to) assert(files[from] and not files[to]);files[to],files[from]=files[from],nil end,
    getFreeSpace=function() return 1000000 end,
  }
  textutils={
    formatTime=function() return "12:00" end,serialize=function() return "{}" end,
    serializeJSON=function(value)
      saved[#saved+1]=value
      return tostring(#saved)
    end,
    unserializeJSON=function(data)
      if data=="service-readiness-test" then
        return {enabled=true,services={alerts={enabled=true},history={enabled=true},
          restock={enabled=true,bridge="me_bridge_0"}}}
      end
      if data=="delivery-test" then
        return {enabled=true,bridge="me_bridge_0",colony="colony_integrator_0",output="delivery_chest",
          api=delivery=="legacy" and "legacy" or "target-first",limit=16,allowed={["minecraft:oak_planks"]=true}}
      end
      if tonumber(data) then return saved[tonumber(data)] end
      if data:find('"targets"',1,true) then
        return {enabled=false,batch=64,targets={["minecraft:glass"]=512,["minecraft:iron_ingot"]=128}}
      end

      if data:find('"rules"',1,true) then
        return {rules={
          {label="Glass stock",kind="stock",peripheral="me_bridge_0",item="minecraft:glass",minimum=128},
          {label="SCADA facility alarm",kind="scada",peripheral="redstone_relay_0",side="front"},
          {label="Storage bridge",kind="disconnect",peripheral="offline_bridge"},
        }}
      end
      if data:find('"fluid_tank_0"',1,true) then return {fluid_tank_0={["1"]=4000}} end
      if data:find('"F_ALARM"',1,true) then
        return {
          F_ALARM={relay="redstone_relay_0",side="front"},
          F_MATRIX_CHG={relay="redstone_relay_0",side="left"},
          U_ALARM={relay="redstone_relay_0",side="right"},
        }
      end
      local result={}
      for name,amount in data:gmatch('"([^"]+)":(%d+)') do result[name]=tonumber(amount) end
      return result
    end,
  }
  peripheral={
    wrap=function(name) return connected[name] and connected[name].methods end,
    isPresent=function(name) return connected[name]~=nil end,
    getType=function(name) return connected[name] and connected[name].kind end,
    hasType=function(name,kind) return connected[name] and connected[name].kind==kind end,
    getNames=function()
      local names={}
      for name in pairs(connected) do names[#names+1]=name end
      table.sort(names)
      return names
    end,
    getName=function(object)
      for name,entry in pairs(connected) do if object==entry.methods then return name end end
    end,
    find=function(kind)
      local found={}
      for _,name in ipairs(peripheral.getNames()) do
        if peripheral.hasType(name,kind) then found[#found+1]=peripheral.wrap(name) end
      end
      return table.unpack(found)
    end,
    getMethods=function(name)
      local methods={}
      for method,value in pairs(peripheral.wrap(name) or {}) do
        if type(value)=="function" then methods[#methods+1]=method end
      end
      return methods
    end,
    call=function(name,method,...) return assert(peripheral.wrap(name)[method],"Missing method "..method)(...) end,
  }
  os.epoch=function() return 1800000000000 end
  os._igsServices=serviceState
  os.day=function() return 42 end
  os.startTimer=function() timer=timer+1;return timer end
  os.cancelTimer=function() end
  os.pullEvent=function()
    events=events+1
    if events==1 then
      local snapshot=textOf(screen)
      assert(snapshot:find(expected,1,true),id.." missing "..expected.."\n"..snapshot)
      if geometry.capture then capture(screen,id) end
    elseif renderThread then assert(coroutine.resume(renderThread)) end
    local step=actions and actions[events]
    if step then
      local snapshot=textOf(screen)
      if step.expect then
        for _,expectedText in ipairs(type(step.expect)=="table" and step.expect or {step.expect}) do
          assert(snapshot:find(expectedText,1,true),id.." missing "..expectedText.."\n"..snapshot)
        end
      end
      if step.absent then assert(not snapshot:find(step.absent,1,true),id.." repeated "..step.absent) end
      if step.capture then capture(screen,step.capture) end
      if step.resize then
        screen.width,screen.height=step.resize[1],step.resize[2]
        screen.clear()
        return "monitor_resize","monitor_0"
      end
      if step.x then return "monitor_touch","monitor_0",step.x,screen.height end
    end
    assert(events<=(actions and #actions+1 or 1),id.." did not handle touch EXIT")
    return "monitor_touch","monitor_0",screen.width,screen.height
  end
  sleep=function() coroutine.yield() end
  parallel={waitForAny=function(poll,render,aux,input)
    local worker=coroutine.create(poll)
    assert(coroutine.resume(worker))
    if delivery then assert(coroutine.resume(worker)) end
    if not input then render();return end
    renderThread=coroutine.create(render)
    assert(coroutine.resume(renderThread))
    input()
  end}
  print=function() end
  write=function() end
  read=function() return "iron" end
  printError=function(message) errors[#errors+1]=message end
  local ok,err=pcall(assert(loadfile(path)),table.unpack(args))
  print=realPrint
  os._igsServices=nil
  assert(ok,id..": "..tostring(err))
  assert(#errors==0,id..": "..table.concat(errors,"\n"))
  if delivery then assert(sent==1,id.." did not submit exactly once") end
end

for _,case in ipairs(cases) do
  run(case,{72,17,capture=true})
end
-- Eight cards per 72x17 page. Check every page, including a partial last row.
local total=#dofile("atm10/lib/registry.lua").apps
local pages={{x=26}}
for start=9,total,8 do
  local finish=math.min(total,start+7)
  pages[#pages+1]={
    expect=("%d-%d of %d"):format(start,finish,total),
    absent=start==9 and "Control Center" or "Requests and deliveries",
    capture=start==9 and "launcher-more" or finish==total and "launcher-last" or nil,
    x=finish<total and 26 or nil,
  }
end
run(cases[1],{72,17},pages)
run(cases[2],{32,9},{{resize={24,8}},{expect="Control Center"}})
run(cases[7],{72,17},{{x=47},{expect="A-Z",x=58},{expect='matching "iron"'}})
run(cases[8],{72,17},{{x=57},{expect="Low stock"}})
run(cases[6],{32,10},{{x=15,expect="71.7%"},{expect="Activity"}})
run(cases[9],{72,17},{{x=45},{expect="Town Hall"}})

catalog.miner_0=device("digitalMiner",{getState="FINISHED",isRunning=true,getToMine=126,
  getRadius=32,getMinY=-64,getMaxY=96,getSilkTouch=true,getAutoEject=true,getAutoPull=false})
catalog.fluid_detector_0=device("fluid_detector",{getTransferRate=1200,getMaxTransferRate=8000,
  getTransferRateLimit=2000,getLastTransferedId="minecraft:water",getReadyTransferId="minecraft:water"})
catalog.gas_detector_0=device("gas_detector",{getTransferRate=16,getMaxTransferRate=1024,
  getTransferRateLimit=256,getLastTransferedId="mekanism:oxygen",getReadyTransferId="mekanism:oxygen"})
catalog.reader_0=device("block_reader",{getBlockState={name="minecraft:redstone_lamp",state={lit=true}}})
catalog.weather_0=device("environment_detector",{getDimension="minecraft:overworld",getBiome="minecraft:plains",
  isRaining=false,isThunder=false,getSkyLightLevel=15,getBlockLightLevel=0,getDayLightLevel=12})
catalog.unknown_0=device("custom_machine",{getFoo=1})
run({"miner","worksite.lua",{"miner_0"},{"monitor_0","miner"},"Search complete"},{72,17,capture=true})
run({"flow","worksite.lua",{"fluid_detector_0","gas_detector_0"},{"monitor_0","flow"},"minecraft:water"},
  {72,17,capture=true},{{x=55},{expect="mekanism:oxygen",absent="minecraft:water",x=55},{expect="minecraft:water"}})
run({"sensors","worksite.lua",{"reader_0","weather_0"},{"monitor_0","sensors"},"redstone_lamp"},
  {72,17,capture=true},{{x=55},{expect="minecraft:plains",resize={32,10}},{expect="Dimension"}})
run({"coverage","coverage.lua",{"miner_0","factory_chest_0","unknown_0"},{"monitor_0"},"unknown_0"},
  {72,17,capture=true},{{x=55},{expect="custom_machine",absent="factory_chest_0",x=55},
    {expect="factory_chest_0",absent="unknown_0"}})
local readiness={
  history={updated=1799999810000,status="Running",phase="running",rows={{"Sample"}},
    interval=30,config="/igs-control-data/history.json"},
  restock={updated=1799999996000,status="Running",phase="running",binding="me_bridge_0",
    rows={{"Preview sample"}},interval=30,config="/igs-control-data/restock.json"},
}
run({"service-list","coverage.lua",{},{"monitor_0"},"Advertised APIs",nil,readiness},{72,22},{
  {x=55},{x=55},{x=55},
  {expect={"Service readiness","Stopped","Stale","Running","4s ago","190s ago","Preview"},
    capture="service-readiness",x=71},
})
run({"no-meter","worksite.lua",{"miner_0"},{"monitor_0","flow"},"No matching"},{24,8})
run({"ae2-wide","ae2-monitor/monitor.lua",{"me_bridge_0"},{"monitor_0"},"Network power"},{84,27,capture=true})

run({"meter-only","power-monitor.lua",{"energy_detector_0"},{"monitor_0","all"},"Measured transfer"},{32,10})
run({"scada-offline","scada/monitor.lua",{},{"monitor_0","atm10/scada/example.json"},"Relay unavailable"},{72,17})
run({"scada-unconfigured","scada/monitor.lua",{},{"monitor_0"},"Copy scada/example.json"},{72,17})
for _,mode in ipairs({"legacy","target-first","uncertain"}) do
  local expected=mode=="uncertain" and "manual reconciliation" or "Live deliveries"
  run({"colony-"..mode,"colony-exporter/exporter.lua",{},{"monitor_0"},expected,mode},{72,17})
end
if output then
  local screen=monitor(72,17)
  local mounted={}
  local line=1
  fs.exists=function(path) return mounted[path]~=nil end
  fs.isDir=function(path) return mounted[path]==true end
  fs.makeDir=function(path) mounted[path]=true end
  fs.open=function(path)
    return {write=function(data) mounted[path]=data end,close=function() end}
  end
  fs.move=function(from,to) mounted[to],mounted[from]=mounted[from],nil end
  http={get=function(url)
    local file=assert(io.open("atm10/"..assert(url:match("/atm10/(.+)$")),"rb"))
    local data=file:read("*a")
    file:close()
    return {getResponseCode=function() return 200 end,readAll=function() return data end,close=function() end}
  end}
  term={current=function() return screen end}
  local ui=dofile("atm10/lib/panel.lua")
  ui.applyPalette(screen)
  print=function(value)
    if line>screen.height then screen.scroll(1);line=screen.height end
    screen.setCursorPos(1,line)
    screen.write(tostring(value or ""))
    line=line+1
  end
  printError=function(message) error(message,0) end
  assert(loadfile("install.lua"))()
  assert(textOf(screen):find("igs-control/launcher.lua",1,true))
  capture(screen,"installer")
end
originalPrint("Rendered and touch-tested all launcher modules")
