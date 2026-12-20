-- IGS Factory Operations | Infinite Gaming Servers / LastNahaj
local monitor,mode=...
if monitor=="" then monitor=nil end
local root=fs.getDir(shell.getRunningProgram())
local function lib(name) return dofile(fs.combine(root,"lib/"..name..".lua")) end
local UI,registry,store,board=lib("panel"),lib("registry"),lib("state"),lib("dashboard")
registry.installed(root)
store.forecast=lib("plant").forecast
local screen=UI.open(monitor)
local C=lib("console")(UI,screen,monitor)
local data="/igs-control-data/"
local path=data.."operations.json"
local options=assert(store.read(path))
options.displays=options.displays or {}
options.devices=options.devices or {}
local primary=monitor or "Terminal"
local function sorted(map)
  local keys={}
  for key in pairs(map) do keys[#keys+1]=key end
  table.sort(keys)
  return keys
end
local ctx={ui=UI,console=C,registry=registry,root=root,store=store,config=lib("config"),storage=lib("storage"),
  scan=registry.scan,sorted=sorted,templates=lib("templates")}
local modules,maintenance=lib("settings")(ctx),lib("maintenance")(ctx)
local function save()
  store.write(path,options)
  C.message="Saved"
end

local active,outputs=false,{}
local devicesSeen,read
local function stop()
  for _,out in pairs(outputs) do
    pcall(UI.clear,out.screen)
    out.restore()
  end
  outputs={}
  devicesSeen,read=nil,nil
  active=false
end
local function render()
  if not read then
    devicesSeen=registry.scan()
    read=board.reader(UI,registry,store,ctx.storage,devicesSeen,options.devices)
  end
  local names={[primary]=true}
  for _,d in ipairs(devicesSeen) do
    if d.types.monitor and options.displays[d.name] and options.displays[d.name].enabled then names[d.name]=true end
  end
  for name,out in pairs(outputs) do
    if not names[name] then out.restore();outputs[name]=nil end
  end
  for name in pairs(names) do
    local function draw()
      if not outputs[name] then
        local s=name==primary and screen or UI.open(name)
        outputs[name]={screen=s,restore=UI.applyPalette(s,options.theme),page=1}
      end
      local profile=board.layout(options.displays,name)
      local out=outputs[name]
      out.hits,out.page=board.draw(UI,out.screen,profile,out.page,read,name,name==primary)
    end
    local ok,err=pcall(draw)
    if not ok then
      if outputs[name] then outputs[name].restore();outputs[name]=nil end
      if name==primary then error(err,0) end
    end
  end
end
local function start() active=true end

local function layout(name)
  local profile=board.layout(options.displays,name)
  local function commit()
    options.displays[name]=profile
    save()
  end
  profile.sizes=profile.sizes or {}
  local function widget(kind,index)
    local base=kind:match("^[^#]+")
    C.push(kind,function(row)
      if index>1 then
        row("Move up",function()
          table.remove(profile.widgets,index)
          table.insert(profile.widgets,index-1,kind)
          commit();C.back()
        end)
      end
      if index<#profile.widgets then
        row("Move down",function()
          table.remove(profile.widgets,index)
          table.insert(profile.widgets,index+1,kind)
          commit();C.back()
        end)
      end
      if #profile.widgets>1 then row("Hide",function() table.remove(profile.widgets,index);commit();C.back() end) end
      if board.matches[base] or base=="History" then
        row("Source  /  "..(profile.sources[kind] or "Auto"),function()
          local choices={"Auto"}
          if base=="History" then
            for _,id in ipairs(sorted(assert(store.read(data.."history-state.json")))) do choices[#choices+1]=id end
          else
            for _,d in ipairs(registry.scan()) do
              if board.matches[base](d,registry) then choices[#choices+1]=d.name end
            end
          end
          C.search("Select source",choices,function(choice)
            profile.sources[kind]=choice~="Auto" and choice or nil
            commit()
          end)
        end)
      end
      row("Width  "..(profile.sizes[kind] or 1),function()
        profile.sizes[kind]=(profile.sizes[kind] or 1)%3+1;commit()
      end)
      row("Duplicate",function()
        assert(#profile.widgets<32,"32 widgets maximum")
        local n=2
        while table.concat(profile.widgets,"|"):find(base.."#"..n,1,true) do n=n+1 end
        local key=base.."#"..n
        profile.sources[key]=profile.sources[kind]
        table.insert(profile.widgets,index+1,key);commit();C.back()
      end)
    end)
  end
  C.push(name,function(row)
    if name~="Terminal" then
      row("Wall output  "..(profile.enabled and "ON" or "OFF"),function() profile.enabled=not profile.enabled;commit() end)
    end
    row("Columns  "..(profile.columns==0 and "Auto" or profile.columns),function()
      profile.columns=(profile.columns+1)%4;commit()
    end)
    local visible={}
    for i,kind in ipairs(profile.widgets) do
      visible[kind]=true
      row(i.."  "..kind.."  "..(profile.sources[kind] or ""),function() widget(kind,i) end)
    end
    for _,kind in ipairs(board.kinds) do
      if not visible[kind] then row("+ "..kind,function() table.insert(profile.widgets,kind);commit() end) end
    end
    row("Open dashboards",start)
    row("Rotate pages  "..(profile.rotate and "ON" or "OFF"),function() profile.rotate=not profile.rotate;commit() end)
    row("Save layout as",function()
      C.edit("Profile name","",function(label)
        options.profiles=options.profiles or {}
        assert(label~="" and not options.profiles[label] and #sorted(options.profiles)<16,"Choose a new name (16 max)")
        options.profiles[label]=textutils.unserializeJSON(textutils.serializeJSON(profile));save()
      end)
    end)
    row("Load saved layout",function()
      C.pick("Profiles",sorted(options.profiles or {}),function(label)
        local saved=textutils.unserializeJSON(textutils.serializeJSON(options.profiles[label]))
        saved.enabled=profile.enabled
        profile=saved;commit()
      end)
    end)
    row("Apply preset",function()
      C.pick("Preset",sorted(board.presets),function(label)
        profile.widgets={table.unpack(board.presets[label])};commit()
      end)
    end)
    for _,key in ipairs({"accent","background"}) do
      row("Choose "..key,function()
        C.pick(key,key=="background" and {"gray","black","blue","brown"} or {"cyan","white","lime","yellow","orange"},function(color)
          profile[key]=colors[color];commit()
        end)
      end)
    end
    for _,kind in ipairs(board.additions) do
      if not visible[kind] then row("+ "..kind,function()
        assert(#profile.widgets<32,"32 widgets maximum")
        table.insert(profile.widgets,kind);commit()
      end) end
    end
  end)
end
local function displays()
  C.push("Displays",function(row)
    local names={Terminal="Console"}
    for name in pairs(options.displays) do names[name]="Offline" end
    for _,d in ipairs(registry.scan()) do if d.types.monitor then names[d.name]="Monitor" end end
    names.Terminal="Console"
    for _,name in ipairs(sorted(names)) do
      local profile=options.displays[name]
      row((profile and profile.enabled and "* " or "")..name.."  /  "..names[name],function() layout(name) end)
    end
  end)
end
local function devices()
  C.push("Devices",function(row)
    local names={}
    for name in pairs(options.devices) do names[name]="Offline" end
    for _,d in ipairs(registry.scan()) do names[d.name]=table.concat(sorted(d.types),", ") end
    local entries={}
    for name,kind in pairs(names) do
      local info=options.devices[name] or {}
      local label=(info.room or "Unassigned").." / "..(info.alias or name)
      entries[#entries+1]={name=name,info=info,label=label,kind=kind}
    end
    table.sort(entries,function(a,b) return a.label<b.label end)
    for _,entry in ipairs(entries) do
      local info,name=entry.info,entry.name
      row((entry.kind=="Offline" and "! " or "")..entry.label,function()
        C.push(name,function(line)
          line(entry.kind)
          for _,field in ipairs({"alias","room"}) do
            line(field.."  "..(info[field] or "Set"),function()
              C.edit(field,info[field] or "",function(value)
                info[field]=value~="" and value or nil
                options.devices[name]=info
                save()
              end)
            end)
          end
          line("Writer computer  "..(info.writer or "Unassigned"),function()
            C.edit("Computer ID or blank",info.writer or "",function(value)
              assert(not next(os._igsAutomationOwners or {}),"Stop writers first")
              assert(value=="" or value:match("^%d+$") and #value<=10,"Enter a computer ID")
              info.writer=tonumber(value)
              options.devices[name]=info
              save()
            end)
          end)
          line("Forget label",function()
            info.alias,info.room=nil,nil
            if not info.writer then options.devices[name]=nil end
            save();C.back()
          end)
        end)
      end)
    end
  end)
end

local function notifications()
  local file=data.."notifications.json"
  local controls=assert(store.read(file))
  controls.ack=controls.ack or {}
  C.push("Notifications",function(row)
    local journal=assert(store.read(data.."alert-history.json"))
    local now=os.epoch("utc")
    local muted=(controls.muteUntil or 0)>now
    row(muted and "Resume chat" or "Mute chat  /  15 min",function()
      controls.muteUntil=not muted and now+900000 or nil
      store.write(file,controls)
    end)
    local events=journal.events or {}
    local latest={}
    for _,e in ipairs(events) do latest[e.label]=e end
    local count=0
    for _,label in ipairs(sorted(journal.states or {})) do
      if journal.states[label] then
        count=count+1
        local time=(journal.since or {})[label] or 0
        local level=(journal.critical or {})[label] and "critical" or (latest[label] or {}).severity or "warning"
        local ack=controls.ack[label]==time
        row((ack and "ACK  " or "! ")..level.." / "..label,function()
          controls.ack[label]=not ack and time or nil
          for key in pairs(controls.ack) do if not journal.states[key] then controls.ack[key]=nil end end
          store.write(file,controls)
        end)
      end
    end
    row(count.." active in last saved journal")
    for i=#events,1,-1 do
      local e=events[i]
      row(os.date("!%m-%d %H:%M ",e.time/1000)..(e.active and "OPEN " or "CLEAR ")..e.label,
        function() C.message=e.detail or e.label end)
    end
  end)
end
local restore=UI.applyPalette(screen,options.theme)
local function settings()
  C.push("Settings",function(row)
    row("Theme  /  "..(options.theme or "IGS"),function()
      C.pick("Theme",{"IGS","Industrial","Contrast"},function(value)
        options.theme=value;save();restore();restore=UI.applyPalette(screen,value)
      end)
    end)
    row("Launcher  /  "..(options.display or "Terminal"),function()
      local choices={"Terminal"}
      for _,d in ipairs(registry.scan()) do if d.types.monitor then choices[#choices+1]=d.name end end
      C.search("Launcher",choices,function(value) options.display=value~="Terminal" and value or nil;save() end)
    end)
    for _,pair in ipairs({{"compact","Compact list"},{"remember","Remember filters"}}) do
      local key=pair[1]
      row(pair[2].."  "..(options[key] and "ON" or "OFF"),function()
        options[key]=not options[key]
        if key=="remember" then options.category,options.query,options.readyOnly=nil,nil,nil end
        save()
      end)
    end
    row("Module settings",modules)
    row("Home  /  "..(options.home or "Launcher"),function()
      C.pick("Home",{"Launcher","Dashboard","Operations"},function(home) options.home=home;save() end)
    end)
    row("App groups",function()
      options.groups=options.groups or {}
      C.push("Groups",function(line)
        line("New group",function()
          C.edit("Group name","",function(label)
            assert(label~="" and #label<=20 and not options.groups[label] and #sorted(options.groups)<8,"Choose a short new group")
            options.groups[label]={};save()
          end)
        end)
        for _,label in ipairs(sorted(options.groups)) do
          line(label,function()
            local group=options.groups[label]
            C.push(label,function(item)
              for _,app in ipairs(registry.apps) do
                item((group[app.id] and "* " or "  ")..app.name,function()
                  group[app.id]=not group[app.id];save()
                end)
              end
              item("Remove group",function() C.confirm("Delete group",function() options.groups[label]=nil;save();C.back() end) end)
            end)
          end)
        end
      end)
    end)
    row("Kiosk refresh  "..(options.interval or 10).."s",function()
      C.edit("Refresh seconds",options.interval or 10,function(n) options.interval=n;save() end,5,300)
    end)
  end)
end
local function wizard()
  local found=registry.scan()
  local ready=0
  for _,app in ipairs(registry.apps) do if not registry.unavailable(app,root,found) then ready=ready+1 end end
  C.push("Setup",function(row)
    row(#found.." devices  /  "..ready.." apps ready",function() C.back();wizard() end)
    row("1  Name devices and rooms",devices)
    row("2  Assign monitors and sources",displays)
    row("3  Configure modules",modules)
    row("4  Choose launcher and theme",settings)
    row("5  Preview dashboards",start)
  end)
end
C.push("Operations",function(row)
  row("Dashboard  /  Open wall",start)
  row("Displays and widgets",displays)
  row("Setup wizard",wizard)
  row("Devices and rooms",devices)
  row("Notifications",notifications)
  row("Settings",settings)
  row("Updates and recovery",maintenance)
  row("Find setting or device",function()
    local targets={["Displays"]=displays,["Themes and launcher"]=settings,["Notifications"]=notifications,
      ["Maintenance"]=maintenance,["Rooms"]=devices}
    for _,t in ipairs(ctx.templates) do targets["Module "..t[1]]=modules end
    for _,d in ipairs(registry.scan()) do targets["Device "..d.name]=devices end
    C.search("Search",sorted(targets),function(k) targets[k]() end)
  end)
end)
if mode=="wizard" then wizard() elseif mode=="kiosk" or mode=="wall" then start() end

local function run()
  local timer
  local redraw=true
  while not C.done do
    if redraw then
      if active then
        render()
        if not timer then timer=os.startTimer(options.interval or 10) end
      else C.draw() end
    end
    local event,a,x,y=os.pullEvent()
    redraw=false
    if event=="peripheral_detach" and a==monitor then break end
    if event=="timer" and a==timer then
      for name,out in pairs(outputs) do
        if board.layout(options.displays,name).rotate then out.page=out.page+1 end
      end
      timer,read=nil,nil
      redraw=active
    elseif event=="term_resize" or event=="monitor_resize" or event=="peripheral" or event=="peripheral_detach" then
      if event=="peripheral" or event=="peripheral_detach" then read=nil end
      redraw=true
    elseif active then
      local name=event=="monitor_touch" and a or primary
      local out=outputs[name]
      local action
      if event=="key" then
        if a==keys.q then break end
        if a==keys.escape or a==keys.backspace then action="back"
        elseif a==keys.left then action=-1 elseif a==keys.right then action=1 end
      elseif out and (event=="monitor_touch" or event=="mouse_click" and not monitor) then
        action=UI.hit(out.hits,x,y)
      end
      if action=="back" then stop();redraw=true
      elseif type(action)=="table" then
        local target=board.links[action.kind]
        local function open()
          if target=="alerts" or target=="history" then
            -- A tap must never start a service or send chat.
            target="command"
          end
          shell.execute(fs.combine(root,"launcher.lua"),name=="Terminal" and "" or name,target)
          read=nil
        end
        if action.open then open()
        else
          stop()
          C.push(action.kind,function(line)
            line(action.value);line(action.note)
            line("Open app",function() C.back();open();start() end)
            line("Return to wall",function() C.back();start() end)
          end)
        end
        redraw=true
      elseif action then out.page=out.page+action;redraw=true end
    else
      local ok,result=pcall(C.event,event,a,x,y)
      if not ok then C.message=tostring(result):gsub("^.-:%d+: ","") end
      redraw=not ok or result
    end
  end
end
if os._igsOperations then restore();error("Operations already open on this computer",0) end
os._igsOperations=true
local ok,err=pcall(run)
os._igsOperations=nil
stop()
restore()
pcall(UI.clear,screen)
if not ok then pcall(store.log,"Operations",err);error(err,0) end
if ctx.runInstaller then
  if os._igsServices or next(os._igsAutomationOwners or {}) then error("Stop services first") end
  assert(shell.run(table.unpack(ctx.runInstaller)),"Installer did not finish")
  print("Exit and reopen the launcher.")
  if mode=="launcher" or mode=="wall" then os._igsLauncherChanged=true end
end
