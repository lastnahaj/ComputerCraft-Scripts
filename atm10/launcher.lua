-- IGS Control Suite | application hub
local name = (...)
if name == "" then name = nil end

local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root, "lib/panel.lua"))
local registry = dofile(fs.combine(root, "lib/registry.lua"))
local preferences = dofile(fs.combine(root, "lib/preferences.lua"))
local screen = UI.open(name)
local devices = registry.scan()
local favorites, status = preferences.load()

local categories = {"All apps", "Favorites"}
local seen = {}
for _, app in ipairs(registry.apps) do
  if not seen[app.category] then
    categories[#categories+1] = app.category
    seen[app.category] = true
  end
end

local category, offset, selected = 1, 0, 1
local apps, hits = registry.apps, {}
local footer = {{"<","prev"},{">","next"},{"OPEN","open"},{"EXIT","exit"}}

local function clamp(value, lower, upper)
  return math.max(lower, math.min(upper, value))
end

local function pageOffset(current, index, count, visible)
  local first = math.max(0, index-visible)
  local last = math.min(index-1, math.max(0, count-visible))
  return clamp(current, first, math.max(first,last))
end

local function filterApps()
  local filter = categories[category]
  if category == 1 then
    apps = registry.apps
  else
    apps = {}
    for _, app in ipairs(registry.apps) do
      if (category == 2 and favorites[app.id] == true) or app.category == filter then
        apps[#apps+1] = app
      end
    end
  end
  selected = clamp(selected, 1, #apps)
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

  local title = width >= 36 and " IGS CONTROL SUITE" or " IGS"
  local headingWidth = #title+1
  UI.put(screen,1,1,title.." ",colors.white,colors.blue)
  UI.button(screen,hits,headingWidth+1,1,width-headingWidth,categories[category].." >", "category")
  UI.band(screen,2,status or (" "..registry.version.." | "..#devices.." connected"),colors.cyan,colors.gray)

  local visible = height-3
  offset = pageOffset(offset, selected, #apps, visible)
  for row = 1, visible do
    local index = offset+row
    local app = apps[index]
    if app then
      local unavailable = registry.unavailable(app,root,devices)
      local label = (unavailable and "- " or "+ ")..app.name
      if width >= 48 and category <= 2 then label = label.." / "..app.category end
      UI.menuRow(screen,hits,1,row+2,width-3,label,index,index==selected)
      local favorite = favorites[app.id] == true
      UI.button(screen,hits,width-2,row+2,3,favorite and "*" or "+",{favorite=index},favorite)
    end
  end
  if #apps == 0 then UI.line(screen,3,"No favorites",colors.lightGray) end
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
        UI.menuRow(screen,targets,1,row+2,width,candidates[item],item,item==index)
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
  if app.mode=="stock" or app.mode=="storage" then
    local bridge = choose("Storage bridge",registry.candidates(devices,app.requirements[1].matches))
    if not bridge then return end
    if app.mode=="stock" then
      if name then UI.band(screen,2,"Enter target path on computer",colors.white,colors.gray) end
      write("Target JSON path (blank = example): ")
      local path=read()
      return {bridge,path~="" and path or fs.combine(root,"stockpile/targets.example.json"),monitor}
    end
    if name then UI.band(screen,2,"Enter search on computer",colors.white,colors.gray) end
    write("Search (blank = all): ")
    return {bridge,monitor,read()}
  elseif app.mode=="inventory" then
    local inventory = choose("Inventory",registry.candidates(devices,app.requirements[1].matches))
    if inventory then return {inventory,monitor} end
  elseif app.mode=="power" then
    return {monitor,app.profile}
  else
    return {name}
  end
end

local function launch(app)
  if not app then return end
  devices = registry.scan()
  status = registry.unavailable(app,root,devices)
  if status then return end

  local previous = term.current()
  UI.clear(previous)
  previous.setCursorPos(1,1)
  print(app.name)
  local args = arguments(app)
  if not args then return end
  local ok, result = pcall(shell.run,fs.combine(root,app.path),table.unpack(args))
  term.redirect(previous)
  if not ok then printError(result) end
  if not ok or not result then status = "Module error. See computer terminal." end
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

local function run()
  local shortcuts = {
    [keys.q]="exit", [keys.enter]="open", [keys.up]="up", [keys.down]="down",
    [keys.tab]="category", [keys.f]="favorite",
  }
  draw()
  while true do
    local event,a,x,y = os.pullEvent()
    local action
    if (event=="monitor_touch" and a==name) or (event=="mouse_click" and not name) then
      action = UI.hit(hits,x,y)
    elseif event=="key" then
      action = shortcuts[a]
    elseif event=="mouse_scroll" and not name then
      action = a<0 and "prev" or "next"
    elseif event=="peripheral_detach" and a==name then
      break
    elseif event=="peripheral" or event=="peripheral_detach" then
      devices = registry.scan()
      status = nil
      draw()
    elseif (event=="monitor_resize" and a==name) or (event=="term_resize" and not name) then
      draw()
    end

    if action then
      status = nil
      if action=="exit" then break
      elseif action=="category" then
        category = category % #categories+1
        offset, selected = 0, 1
        filterApps()
      elseif action=="favorite" or type(action)=="table" then
        selected = type(action)=="table" and action.favorite or selected
        toggleFavorite(selected)
      elseif action=="up" or action=="down" then
        selected = clamp(selected+(action=="up" and -1 or 1),1,#apps)
      elseif action=="prev" or action=="next" then
        local _, height = screen.getSize()
        local visible = math.max(1,height-3)
        offset = clamp(offset+(action=="prev" and -visible or visible),0,math.max(0,#apps-visible))
        selected = offset+1
      elseif action=="open" or type(action)=="number" then
        if type(action)=="number" then selected = action end
        launch(apps[selected])
      end
      if name and not peripheral.isPresent(name) then break end
      draw()
    end
  end
end

local restore = UI.applyPalette(screen)
local ok, err = pcall(run)
pcall(function() UI.clear(screen);screen.setCursorPos(1,1) end)
restore()
if not ok then error(err,0) end
