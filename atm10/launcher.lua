-- IGS Control Suite | application hub
local args={...};local name=args[1];if name=="" then name=nil end
local root=fs.getDir(shell.getRunningProgram())
local P=dofile(fs.combine(root,"lib/panel.lua"))
local s=P.open(name)
local registry=dofile(fs.combine(root,"lib/registry.lua"))
local devices=registry.scan()
local apps=registry.apps
local status
local offset,selected=0,1
local hits={}
local function draw()
  P.clear(s)
  local w,h=s.getSize()
  P.band(s,1," IGS CONTROL SUITE / ATM10",colors.white,colors.blue)
  if h<5 or w<16 then P.line(s,2,"Use a larger display");hits={};return end
  P.band(s,2,status or (" "..registry.version.." | "..#devices.." connected"),colors.cyan,colors.gray)
  local visible=h-3
  offset=math.max(0,math.min(offset,math.max(0,#apps-visible)))
  hits={}
  for i=1,visible do
    local index=offset+i;local app=apps[index]
    if app then
      local unavailable=registry.unavailable(app,root,devices)
      local label=(unavailable and "- " or "+ ")..app.name
      if w>=44 then label=label.." / "..app.category end
      P.menuRow(s,hits,1,i+2,w,label,index,index==selected)
    end
  end
  local labels={{"<","prev"},{">","next"},{"OPEN","open"},{"EXIT","exit"}}
  for i,b in ipairs(labels) do
    local x=math.floor((i-1)*w/#labels)+1
    P.button(s,hits,x,h,math.floor(i*w/#labels)+1-x,b[1],b[2])
  end
end
local function ask(label)
  write(label);return read()
end
local function choose(label,candidates)
  table.sort(candidates)
  if #candidates==0 then printError("No compatible peripherals found");sleep(2);return nil end
  local idx,off=1,0
  while true do
    local w,h=s.getSize()
    if w<16 or h<5 then
      print(label)
      for i,n in ipairs(candidates) do print(i..": "..n) end
      local answer=ask("Number (blank cancels): ")
      return candidates[tonumber(answer) or 0]
    end
    P.clear(s);P.band(s,1,label,colors.white,colors.blue)
    local hits={};local visible=h-3
    off=math.max(0,math.min(off,math.max(0,#candidates-visible)))
    P.line(s,2,"Tap a device to select",colors.cyan)
    for i=1,visible do
      local n=off+i
      if candidates[n] then P.button(s,hits,1,i+2,w,candidates[n],n,n==idx) end
    end
    local labels={{"<","prev"},{">","next"},{"SELECT","select"},{"BACK","back"}}
    for i,b in ipairs(labels) do local x=math.floor((i-1)*w/4)+1
      P.button(s,hits,x,h,math.floor(i*w/4)+1-x,b[1],b[2]) end
    local ev,a,b,d=os.pullEvent();local action
    if ev=="monitor_touch" and a==name or ev=="mouse_click" and not name then action=P.hit(hits,b,d)
    elseif ev=="key" then
      if a==keys.q then action="back" elseif a==keys.enter then action="select"
      elseif a==keys.up or a==keys.down then idx=math.max(1,math.min(#candidates,idx+(a==keys.up and -1 or 1)))
        off=math.max(0,math.min(idx-1,math.max(off,idx-visible))) end
    elseif ev=="peripheral_detach" and a==name then return nil end
    if type(action)=="number" then return candidates[action]
    elseif action=="select" then return candidates[idx]
    elseif action=="back" then return nil
    elseif action=="prev" or action=="next" then off=math.max(0,math.min(math.max(0,#candidates-visible),off+(action=="prev" and -1 or 1)*visible));idx=off+1 end
  end
end
local function launch(index)
  devices=registry.scan()
  local app=apps[index]
  local reason=registry.unavailable(app,root,devices)
  if reason then status=reason;return end
  status=nil
  local av={}
  local previous=term.current()
  term.setBackgroundColor(colors.black);term.setTextColor(colors.white);term.clear();term.setCursorPos(1,1)
  print(app.name)
  local mon=name or ""
  if app.mode=="stock" or app.mode=="storage" then
    local bs=registry.candidates(devices,app.requirements[1].matches)
    local bridge=choose("Storage bridge:",bs);if not bridge then return end
    if app.mode=="stock" then
      if name then P.band(s,2,"Enter target path on computer",colors.white,colors.gray) end
      local target=ask("Target JSON path (blank = example): ")
      av={bridge,target~="" and target or fs.combine(root,"stockpile/targets.example.json"),mon}
    else
      if name then P.band(s,2,"Enter search on computer",colors.white,colors.gray) end
      av={bridge,mon,ask("Search (blank = all): ")}
    end
  elseif app.mode=="inventory" then
    local inv=choose("Select exposed inventory:",registry.candidates(devices,app.requirements[1].matches));if not inv then return end
    av={inv,mon}
  elseif app.mode=="power" then av={mon,app.profile}
  elseif app.mode=="ae2" or app.mode=="colony" then
    if name then av={name} end
    print("This module uses a dedicated monitor; colony is dry-run.")
  elseif name then av={name} end
  local ok,result=pcall(shell.run,fs.combine(root,app.path),table.unpack(av))
  term.redirect(previous)
  if not ok then printError(result) end
  if not ok or not result then status="Module error. See computer terminal." end
end
local function run()
draw()
while true do
  local ev,a,b,c=os.pullEvent();local action;local redraw=false
  if ev=="monitor_touch" and a==name or ev=="mouse_click" and not name then action=P.hit(hits,b,c)
  elseif ev=="key" then
    if a==keys.q then action="exit"
    elseif a==keys.enter then action="open"
    elseif a==keys.down or a==keys.up then
      status=nil;redraw=true
      selected=math.max(1,math.min(#apps,selected+(a==keys.up and -1 or 1)))
      local _,h=s.getSize();offset=math.max(0,math.min(selected-1,math.max(offset,selected-math.max(1,h-3))))
    end
  elseif ev=="mouse_scroll" and not name then action=a<0 and "prev" or "next"
  elseif ev=="peripheral_detach" and a==name then break
  elseif ev=="peripheral" or ev=="peripheral_detach" then devices=registry.scan();status=nil;redraw=true
  elseif ev=="monitor_resize" and a==name or ev=="term_resize" and not name then redraw=true end
  if action=="exit" then break
  elseif action=="prev" or action=="next" then
    local _,h=s.getSize();offset=math.max(0,math.min(math.max(0,#apps-math.max(1,h-3)),offset+(action=="prev" and -1 or 1)*math.max(1,h-3)));selected=offset+1
  elseif action=="open" or type(action)=="number" then
    selected=type(action)=="number" and action or selected
    launch(selected)
  end
  if action or redraw then draw() end
end
pcall(function() P.clear(s);s.setCursorPos(1,1) end)
end

local restore=P.applyPalette(s)
local ok,err=pcall(run)
restore()
if not ok then error(err,0) end
