-- IGS Control Suite | application hub
-- Copyright © 2026 Infinite Gaming Servers
local name,direct = ...
if name == "" then name = nil end

local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root, "lib/panel.lua"))
local registry = dofile(fs.combine(root, "lib/registry.lua"))
registry.installed(root)
local preferences = dofile(fs.combine(root, "lib/preferences.lua"))
local state = dofile(fs.combine(root,"lib/state.lua"))
local settingsPath="/igs-control-data/operations.json"
local options=state.read(settingsPath) or {}
local explicit=name
if not direct and not name and type(options.display)=="string" and peripheral.hasType(options.display,"monitor") then name=options.display end
local screen = UI.open(name)
local devices, missing, ready = {}, {}, 0
local favorites, status = preferences.load()

local categories = {"All apps", "Favorites"}
local seen = {}
for _, app in ipairs(registry.apps) do
  if not seen[app.category] then
    categories[#categories+1] = app.category
    seen[app.category] = true
  end
end

categories[#categories+1]="Recent"
local groupLabels={}
for label in pairs(options.groups or {}) do groupLabels[#groupLabels+1]="Group "..label end
table.sort(groupLabels)
for _,label in ipairs(groupLabels) do categories[#categories+1]=label end
local recent=state.read("/igs-control-data/recent.json") or {}
local keyboard,shift=false,false
local category, offset, selected = 1, 0, 1
local apps, hits = registry.apps, {}
local query, draft, previousSelection
local readyOnly = false
local maxQuery = 64
local previousTheme=os._igsTheme
os._igsTheme=options.theme
if options.remember then
  if type(options.query)=="string" then query=options.query:sub(1,maxQuery) end
  readyOnly=options.readyOnly==true
  for i,label in ipairs(categories) do if options.category==label then category=i end end
end
local function remember()
  local current=state.read(settingsPath)
  if current and current.remember then
    current.category,current.query,current.readyOnly=categories[category],query,readyOnly
    state.write(settingsPath,current)
  end
end
local function opsLabel()
  local data=state.read("/igs-control-data/alert-history.json") or {}
  local prefs=state.read("/igs-control-data/notifications.json") or {}
  if type(data.states)~="table" then return "OPS" end
  for label,active in pairs(data.states) do
    if active and (prefs.ack or {})[label]~=((data.since or {})[label] or 0) then return "OPS!" end
  end
  return "OPS"
end
local badge=opsLabel()
local footer = {{"<","prev"},{">","next"},{"OPEN","open"},{"EXIT","exit"}}

local function clamp(value, lower, upper)
  return math.max(lower, math.min(upper, value))
end

local function pageOffset(current, index, count, visible)
  local first = math.max(0, index-visible)
  local last = math.min(index-1, math.max(0, count-visible))
  return clamp(current, first, math.max(first,last))
end

local descriptions={
  coverage="Unmapped devices", miner="Search and ore counts", flow="Line throughput", sensors="Block and weather",
  center="Factory overview", diagnostics="Peripheral tools", energy="Power network",
  powah="Generation telemetry", mekanism="Machine telemetry", storage="Resource browser",
  ae2="Network dashboard", stockpile="Target levels", colony="Requests and deliveries",
  scada="Facility alarms", reactor="Reactor and turbine", draconic="Reactor telemetry", orb="Exposed inventory",
  apiary="Production inventory", inventory="Stock and changes",
  restock="Craft to stock targets", fluids="Tanks and coolant",
  alerts="Factory conditions", create="Trains and kinetics",
  orbAutomation="Recipe queue", history="Saved power and output", fleet="Turtle job status",
  town="Citizens and work orders",craft="Recipes and jobs",chemicals="Reserve levels",grid="Supply and demand",
  analytics="Trends and CSV",maintenance="Faults and downtime",logistics="Capped transfers",
  geo="Chunk ore survey",environment="Climate and daylight",planner="Targets and materials",
  media="Music and monitor movies",network="Computers and modems",command="Live incidents",
  scheduler="UTC tasks",production="Materials and orders",forecast="Depletion estimates",
  redstone="Switches and relays",security="Safe mode and pairing",backup="Save and recover",
  machines="Uptime and stalls",pocket="Portable status",warehouse="Locate supplies",room="Reactor readings",
  oritech="Black hole and tachyon power",
}
local function layout()
  local w,h=screen.getSize()
  local wide=not options.compact and w>=62 and h>=15
  return wide,wide and 2*math.floor((h-4)/3) or math.max(1,h-3)
end

local function appTitle(app)
  return (app.name:gsub("^IGS ",""))
end

local deviceTerms=""
local attached={}
local function scan()
  devices, missing, ready = registry.scan(), {}, 0
  local terms={}
  local current={}
  for _,d in ipairs(devices) do
    local info=(options.devices or {})[d.name] or {}
    terms[#terms+1]=table.concat({d.name,info.alias or "",info.room or ""}," ")
    current[d.name]=true
    if not attached[d.name] then
      os._igsRecentDevices=os._igsRecentDevices or {}
      local list=os._igsRecentDevices
      for i=#list,1,-1 do if list[i]==d.name then table.remove(list,i) end end
      table.insert(list,1,d.name);list[13]=nil
    end
  end
  attached=current
  deviceTerms=table.concat(terms," ")
  for _,app in ipairs(registry.apps) do
    local reason = registry.unavailable(app,root,devices)
    missing[app.id] = reason
    if not reason then ready = ready+1 end
  end
end

local function selectedId()
  return apps[selected] and apps[selected].id
end

-- A result is a catalog/connection check, not a live device health report.
-- Only the existing registry decides whether an app can actually be opened.
local function filterApps(preferred)
  local active = draft or query
  local filter = categories[category]
  local words = {}
  if active then
    for word in active:lower():gmatch("%S+") do words[#words+1] = word end
  end
  apps = {}
  for _, app in ipairs(registry.apps) do
    local included = not readyOnly or not missing[app.id]
    if included then
      if active then
        local text = table.concat({app.name,app.id,app.category,descriptions[app.id] or "",app.id=="diagnostics" and deviceTerms or ""}," "):lower()
        for _,word in ipairs(words) do
          if not text:find(word,1,true) then included = false; break end
        end
      elseif filter=="Recent" then
        included=false
        for _,id in ipairs(recent) do if id==app.id then included=true end end
      elseif filter:sub(1,6)=="Group " then
        included=options.groups[filter:sub(7)][app.id]==true
      elseif category==2 then
        included = favorites[app.id]==true
      elseif category~=1 then
        included = app.category==filter
      end
    end
    if included then
      apps[#apps+1] = app
      if app.id==preferred then selected = #apps end
    end
  end
  if filter=="Recent" and not active then
    local rank={}
    for i,id in ipairs(recent) do rank[id]=i end
    table.sort(apps,function(a,b) return rank[a.id]<rank[b.id] end)
  end
  selected = clamp(selected,1,#apps)
end

local function noResults()
  if draft or query then return "No matching apps" end
  if category==2 and not readyOnly then return "No favorites yet" end
  if readyOnly then return "No ready apps here" end
  return "No apps here"
end

local function appStatus(compact)
  local app = apps[selected]
  local reason = app and missing[app.id]
  if status or reason then return " "..(status or reason),colors.orange end
  local setup=app and ({oritech="connected",network="network",machines="connected",production="connected",
    scheduler="connected",redstone="connected",alerts="alerts",fleet="fleet",scada="scada",history="history",
    grid="factory",planner="factory",logistics="factory",maintenance="factory"})[app.id]
  if setup and not fs.exists("/igs-control-data/"..setup..".json") then
    return " Installed | Setup > "..setup,colors.orange
  end
  if compact then return (" %s | %d connected"):format(registry.version,#devices),colors.cyan end
  return (" %d/%d apps ready | %d peripherals connected"):format(ready,#registry.apps,#devices),colors.cyan
end

local function drawFindEditor(width,height)
  local targets = hits
  UI.title(screen,"Find apps")
  local hint = width>=34 and " Type on the computer | "..#apps.." matches" or " Type on computer"
  UI.band(screen,2,hint,colors.lightGray,colors.blue)
  local visible = draft:sub(-math.max(1,width-5))
  UI.band(screen,3," > "..visible.."_",colors.white,colors.gray)
  if height>=10 then UI.button(screen,hits,width-4,1,5,"ABC","keyboard",keyboard) end
  local pad=keyboard and height>=10
  if pad then UI.keyboard(screen,hits,height-5,shift) end
  local count = height-4-(pad and 5 or 0)
  local first = pageOffset(0,selected,#apps,count)
  if #apps==0 then UI.line(screen,4,noResults(),colors.orange) end
  for row=1,count do
    local index = first+row
    local app = apps[index]
    if app then
      local mark = missing[app.id] and "- " or "  "
      UI.menuRow(screen,targets,1,row+3,width,mark..appTitle(app),{result=index},index==selected)
    end
  end
  UI.footer(screen,targets,{{"DEL","delete"},{"BACK","cancel"},{"APPLY","apply"}})
end

local function fit(text,width)
  if #text<=width or width<3 then return text:sub(1,width) end
  return text:sub(1,width-2)..".."
end

local function drawWide(width,height,visible)
  local rail=21
  local left=rail+3
  local cardWidth=math.floor((width-left-1)/2)
  UI.title(screen,"Control Suite")
  local version=registry.version
  UI.put(screen,width-#version,1,version,colors.lightGray,colors.blue)
  UI.button(screen,hits,width-#version-9,1,7,badge,"ops",true)
  local summary, tone = appStatus(false)
  UI.band(screen,2,summary,tone,colors.blue)
  UI.strip(screen,2,4,rail-1," Browse",colors.cyan,colors.brown)
  local first=math.max(0,category-(height-5))
  for i=first+1,math.min(#categories,first+height-5) do
    local label=categories[i]
    UI.menuRow(screen,hits,2,4+i-first,rail-1,label=="Resource Production" and "Production" or label,{category=i},category==i)
  end
  local context = query and "Find: "..query or categories[category]
  UI.strip(screen,left,3,width-left-14,context,colors.white,colors.black)
  UI.button(screen,hits,width-14,3,8,readyOnly and "READY ON" or "READY","ready",readyOnly)
  UI.button(screen,hits,width-6,3,7,"FIND","find",query~=nil)
  if #apps==0 then UI.put(screen,left,5,noResults(),colors.lightGray) end
  offset=math.floor((selected-1)/visible)*visible
  for slot=1,visible do
    local index=offset+slot
    local app=apps[index]
    if app then
      local x=left+((slot-1)%2)*(cardWidth+1)
      local y=4+math.floor((slot-1)/2)*3
      local unavailable=missing[app.id]
      local selectedCard=index==selected
      local bg=selectedCard and colors.brown or colors.gray
      local title = app.id=="orbAutomation" and "Orb Automation" or appTitle(app)
      local subtitle = unavailable and "Unavailable" or descriptions[app.id] or app.category
      UI.strip(screen,x,y,cardWidth-3,(selectedCard and " > " or "   ")..fit(title,cardWidth-6),colors.white,bg)
      UI.strip(screen,x,y+1,cardWidth,"   "..fit(subtitle,cardWidth-3),
        unavailable and colors.orange or colors.lightGray,bg)
      for row=y,y+1 do hits[#hits+1]={x=x,y=row,w=cardWidth-3,action=index} end
      local favorite=favorites[app.id]==true
      UI.button(screen,hits,x+cardWidth-3,y,3,favorite and "*" or "+",{favorite=index},favorite)
      hits[#hits+1]={x=x+cardWidth-3,y=y+1,w=3,action=index}
    end
  end
  local shown=math.min(#apps,offset+visible)
  if height>=16 then
    local position=("%d-%d of %d"):format(shown>0 and offset+1 or 0,shown,#apps)
    UI.put(screen,width-#position,height-1,position,colors.lightGray)
  end
  UI.footer(screen,hits,{{"PREVIOUS","prev"},{"NEXT","next"},{"OPEN","open"},{"EXIT","exit"}})
end
local function draw()
  UI.clear(screen)
  local width, height = screen.getSize()
  hits = {}
  if height < 5 or width < 16 then
    UI.band(screen,1," IGS",colors.white,colors.blue)
    UI.line(screen,2,"Use a larger display")
    return
  end

  if draft then drawFindEditor(width,height);return end
  local wide,visible=layout()
  if wide then drawWide(width,height,visible);return end

  local title = width >= 36 and " IGS CONTROL SUITE" or " IGS"
  local headingWidth = #title+1
  UI.put(screen,1,1,title.." ",colors.white,colors.blue)
  UI.put(screen,2,1,"IGS",colors.cyan,colors.blue)
  local opsX=width>=36 and headingWidth+1 or 1
  UI.button(screen,hits,opsX,1,5,badge,"ops",true)
  if width>=36 then headingWidth=headingWidth+5 end
  UI.button(screen,hits,headingWidth+1,1,width-headingWidth,query and "CLEAR >" or categories[category].." >",
    query and "clear" or "category")
  local summary, tone = appStatus(true)
  if query and not status and not (apps[selected] and missing[apps[selected].id]) then
    summary, tone = (" %d found: %s"):format(#apps,query),colors.cyan
  end
  UI.strip(screen,1,2,width-12,summary,tone,colors.gray)
  UI.button(screen,hits,width-11,2,6,readyOnly and "RDY ON" or "READY","ready",readyOnly)
  UI.button(screen,hits,width-5,2,6,"FIND","find",query~=nil)

  offset = math.floor((selected-1)/visible)*visible
  for row = 1, visible do
    local index = offset+row
    local app = apps[index]
    if app then
      local unavailable = missing[app.id]
      local label = (unavailable and "- " or "  ")..appTitle(app)
      UI.menuRow(screen,hits,1,row+2,width-3,label,index,index==selected)
      local favorite = favorites[app.id] == true
      UI.button(screen,hits,width-2,row+2,3,favorite and "*" or "+",{favorite=index},favorite)
    end
  end
  if #apps == 0 then UI.line(screen,3,noResults(),colors.lightGray) end
  UI.footer(screen,hits,footer)
end

local function choose(label, candidates)
  if #candidates == 0 then status = "No compatible peripherals found"; return end
  local index, off = 1, 0
  while true do
    local width, height = screen.getSize()
    if width < 16 or height < 5 then
      print(label)
      for i, candidate in ipairs(candidates) do print(i..". "..candidate) end
      write("Number (blank cancels): ")
      return candidates[tonumber(read()) or 0]
    end
    UI.clear(screen)
    UI.band(screen,1,label,colors.white,colors.blue)
    UI.line(screen,2,"Tap a device to select",colors.cyan)
    local targets, visible = {}, height-3
    off = pageOffset(off,index,#candidates,visible)
    for row = 1, visible do
      local item = off+row
      if candidates[item] then
        local address=candidates[item]
        local info=(options.devices or {})[address] or {}
        local title=info.alias and info.alias.." / "..address or address
        if info.room then title=title.."  ["..info.room.."]" end
        UI.menuRow(screen,targets,1,row+2,width,title,item,item==index)
      end
    end
    UI.footer(screen,targets,{{"<","prev"},{">","next"},{"SELECT","select"},{"BACK","back"}})

    local event, a, x, y = os.pullEvent()
    local action
    if (event=="monitor_touch" and a==name) or (event=="mouse_click" and not name) then
      action = UI.hit(targets,x,y)
    elseif event=="key" then
      if a==keys.q then action="back"
      elseif a==keys.enter then action="select"
      elseif a==keys.up or a==keys.down then
        index = clamp(index+(a==keys.up and -1 or 1),1,#candidates)
      end
    elseif event=="peripheral_detach" and a==name then
      return
    end

    if type(action)=="number" then return candidates[action]
    elseif action=="select" then return candidates[index]
    elseif action=="back" then return
    elseif action=="prev" or action=="next" then
      off = clamp(off+(action=="prev" and -visible or visible),0,math.max(0,#candidates-visible))
      index = off+1
    end
  end
end

local function arguments(app)
  local monitor = name or ""
  if app.mode=="worksite" or app.mode=="intelligence" or app.mode=="connected" then return {monitor,app.id} end
  if app.mode=="stock" or app.mode=="storage" or app.mode=="restock" then
    local bridge = choose("Storage bridge",registry.candidates(devices,app.requirements[1].matches))
    if not bridge then return end
    if app.mode=="restock" then return {bridge,monitor} end
    if app.mode=="stock" then
      if name then UI.band(screen,2,"Enter target path on computer",colors.white,colors.gray) end
      local default="/igs-control-data/restock.json"
      if not fs.exists(default) then default=fs.combine(root,"stockpile/targets.example.json") end
      write("Target JSON path (blank = "..default.."): ")
      local path=read()
      return {bridge,path~="" and path or default,monitor}
    end
    if name then UI.band(screen,2,"Enter search on computer",colors.white,colors.gray) end
    write("Search (blank = all): ")
    return {bridge,monitor,read()}
  elseif app.mode=="inventory" then
    local inventory = choose("Inventory",registry.candidates(devices,app.requirements[1].matches))
    if inventory then return {inventory,monitor,app.id} end
  elseif app.mode=="power" then
    return {monitor,app.profile}
  else
    return {name}
  end
end

local function launch(app)
  if not app then return end
  scan()
  status = missing[app.id]
  if status then return end

  local previous = term.current()
  UI.clear(previous)
  previous.setCursorPos(1,1)
  print(app.name)
  local args = arguments(app)
  if not args then return end
  if os.epoch then
    pcall(function()
      local path="/igs-control-data/recent.json"
      recent=assert(state.read(path))
      for i=#recent,1,-1 do if recent[i]==app.id then table.remove(recent,i) end end
      table.insert(recent,1,app.id)
      recent[11]=nil
      state.write(path,recent)
    end)
  end
  local ok, result = pcall(shell.execute or shell.run,fs.combine(root,app.path),table.unpack(args))
  term.redirect(previous)
  -- A module may consume connection events while it owns the display.
  scan()
  if not ok then printError(result) end
  if not ok or not result then
    status = "Module error. See computer terminal."
    pcall(state.log,app.name,result or "App returned an error")
  end
end

local function toggleFavorite(index)
  local app = apps[index]
  if not app then return end
  local enabled = favorites[app.id] ~= true
  local ok, result = pcall(preferences.setFavorite, app.id, enabled)
  if ok then
    favorites = result
  else
    favorites[app.id] = enabled or nil
    printError(result)
    status = "Favorite saved for this session only"
  end
  filterApps()
end

local function findAction(action)
  if action=="keyboard" then keyboard=not keyboard
  elseif action=="shift" then shift=not shift
  elseif action=="del" then draft=draft:sub(1,-2);selected=1;filterApps()
  elseif type(action)=="table" and action.char then draft=(draft..action.char):sub(1,maxQuery);selected=1;filterApps()
  elseif action=="apply" or type(action)=="table" and action.result then
    local id = type(action)=="table" and apps[action.result].id or selectedId()
    query = draft:match("^%s*(.-)%s*$")
    if query=="" then query=nil end
    draft,previousSelection = nil,nil
    filterApps(id)
  elseif action=="cancel" then
    local id=previousSelection
    draft,previousSelection=nil,nil
    filterApps(id)
  elseif action=="delete" then
    draft=draft:sub(1,-2)
    selected=1
    filterApps()
  elseif action=="up" or action=="down" then
    selected=clamp(selected+(action=="up" and -1 or 1),1,#apps)
  end
end

local restore = UI.applyPalette(screen)
local function run()
  local shortcuts = {
    [keys.q]="exit", [keys.enter]="open", [keys.up]="up", [keys.down]="down",
    [keys.tab]="category", [keys.f]="favorite", [keys.left]="left", [keys.right]="right",
  }
  if keys.o then shortcuts[keys.o]="ops" end
  if keys.r then shortcuts[keys.r]="ready" end
  if keys.escape then shortcuts[keys.escape]="clear" end
  scan()
  if direct then
    for _,a in ipairs(registry.apps) do
      if a.id==direct then
        if missing[a.id] then print(missing[a.id]);sleep(1) else launch(a) end
        return
      end
    end
    print("App missing from profile");sleep(1);return
  end
  filterApps()
  draw()
  if options.home=="Dashboard" or options.home=="Operations" then
    shell.execute(fs.combine(root,"operations.lua"),name or "",options.home=="Dashboard" and "wall" or "launcher")
    if os._igsLauncherChanged then os._igsLauncherChanged=nil;return end
    options=state.read(settingsPath) or {}
    restore()
    os._igsTheme=options.theme
    restore=UI.applyPalette(screen)
    scan();filterApps();draw()
  end
  local timer=os.startTimer and os.startTimer(15)
  while true do
    local event,a,x,y = os.pullEvent()
    local action, redraw
    if (event=="monitor_touch" and a==name) or (event=="mouse_click" and not name) then
      action = UI.hit(hits,x,y)
    elseif timer and event=="timer" and a==timer then
      timer=os.startTimer(15)
      local current=opsLabel()
      redraw=current~=badge
      badge=current
    elseif event=="key" then
      if draft then
        if a==keys.enter then action="apply"
        elseif a==keys.escape then action="cancel"
        elseif a==keys.backspace then action="delete"
        elseif a==keys.up then action="up"
        elseif a==keys.down then action="down" end
      else
        action = shortcuts[a]
      end
    elseif (event=="char" or event=="paste") and draft and type(a)=="string" then
      local inserted=a:sub(1,maxQuery):gsub("[^ -~]"," ")
      local nextQuery=(draft..inserted):sub(1,maxQuery)
      if nextQuery~=draft then
        draft,selected=nextQuery,1
        filterApps()
        redraw=true
      end
    elseif event=="char" and a=="/" and not draft then
      action="find"
    elseif event=="mouse_scroll" and not name then
      action = draft and (a<0 and "down" or "up") or (a<0 and "prev" or "next")
    elseif event=="peripheral_detach" and a==name then
      break
    elseif event=="peripheral" or event=="peripheral_detach" then
      local id = selectedId()
      scan()
      filterApps(id)
      status = nil
      redraw=true
    elseif (event=="monitor_resize" and a==name) or (event=="term_resize" and not name) then
      redraw=true
    end

    if action then
      status = nil
      if draft then
        findAction(action)
      elseif action=="exit" then break
      elseif action=="ops" then
        pcall(remember)
        local success=shell.execute(fs.combine(root,"operations.lua"),name or "","launcher")
        if os._igsLauncherChanged then os._igsLauncherChanged=nil;break end
        if not success then status="Operations closed with an error" end
        options=state.read(settingsPath) or {}
        restore()
        name=explicit or (options.display and peripheral.hasType(options.display,"monitor") and options.display or nil)
        if name and not peripheral.isPresent(name) then break end
        screen=UI.open(name)
        os._igsTheme=options.theme
        restore=UI.applyPalette(screen)
        badge=opsLabel()
        scan()
        filterApps(selectedId())
      elseif action=="find" then
        local width,height=screen.getSize()
        if width>=16 and height>=5 then
          previousSelection=selectedId()
          draft=query or ""
          filterApps(previousSelection)
        end
      elseif action=="clear" then
        if query then
          local id=selectedId()
          query=nil
          filterApps(id)
        end
      elseif action=="ready" then
        local id=selectedId()
        readyOnly=not readyOnly
        scan()
        filterApps(id)
      elseif action=="category" or (type(action)=="table" and action.category) then
        category = type(action)=="table" and action.category or category % #categories+1
        query,offset,selected=nil,0,1
        filterApps()
      elseif action=="favorite" or type(action)=="table" then
        selected = type(action)=="table" and action.favorite or selected
        toggleFavorite(selected)
      elseif action=="up" or action=="down" or action=="left" or action=="right" then
        local wide=layout()
        local vertical=action=="up" or action=="down"
        local step=wide and vertical and 2 or 1
        local direction=(action=="up" or action=="left") and -1 or 1
        selected = clamp(selected+step*direction,1,#apps)
      elseif action=="prev" or action=="next" then
        local _,visible=layout()
        local first=offset+(action=="prev" and -visible or visible)+1
        if first>=1 and first<=#apps then selected=first end
      elseif action=="open" or type(action)=="number" then
        if type(action)=="number" then selected = action end
        local app=apps[selected]
        launch(app)
        badge=opsLabel()
        filterApps(app and app.id)
      end
      if name and not peripheral.isPresent(name) then break end
      redraw=true
    end
    if redraw then draw() end
  end
end

local ok, err = pcall(run)
os._igsTheme=previousTheme
if ok and not direct and options.remember and not pcall(remember) then printError("Cannot save launcher filters") end
pcall(function() UI.clear(screen);screen.setCursorPos(1,1) end)
restore()
if not ok then error(err,0) end
