-- IGS Control Suite | common terminal / touchscreen UI
local M={}
M.theme={bg=colors.black,header=colors.blue,panel=colors.gray,muted=colors.lightGray,accent=colors.cyan,ok=colors.lime,warn=colors.orange,bad=colors.red}
local palette = {
  [colors.black]=0x0B1120, [colors.blue]=0x111C2E, [colors.gray]=0x1E293B,
  [colors.lightGray]=0x94A3B8, [colors.white]=0xF1F5F9, [colors.cyan]=0x38BDF8,
  [colors.green]=0x2DD4BF, [colors.lime]=0x22C55E, [colors.orange]=0xFBBF24,
  [colors.red]=0xEF4444, [colors.brown]=0x243B57,
}

local palettes={
  Industrial={[colors.cyan]=0xFFBF45,[colors.blue]=0x302719,[colors.gray]=0x343436,[colors.brown]=0x504329},
  Contrast={[colors.black]=0,[colors.gray]=0x111111,[colors.blue]=0x000040,[colors.lightGray]=0xEEEEEE,
    [colors.white]=0xFFFFFF,[colors.cyan]=0x00FFFF,[colors.orange]=0xFFFF00},
}
function M.applyPalette(screen,theme)
  local overrides=palettes[theme or os._igsTheme] or {}
  local previous = {}
  local function restore()
    for color, rgb in pairs(previous) do
      pcall(screen.setPaletteColor, color, table.unpack(rgb))
    end
  end
  if screen.isColor() and screen.getPaletteColor and screen.setPaletteColor then
    local ok, err = pcall(function()
      for color, hex in pairs(palette) do
        previous[color] = {screen.getPaletteColor(color)}
        screen.setPaletteColor(color, overrides[color] or hex)
      end
    end)
    if not ok then restore();error(err,0) end
  end
  return restore
end

function M.open(name)
  if not name or name=="" then return term.current() end
  assert(peripheral.hasType(name,"monitor"),"Not a monitor: "..name)
  return assert(peripheral.wrap(name))
end
function M.call(n,m,...)
  local ok,v,e=pcall(peripheral.call,n,m,...)
  if ok then return v,e end
  return nil,tostring(v)
end
function M.methods(n)
  local t={}
  for _,m in ipairs(peripheral.getMethods(n) or {}) do t[m]=true end
  return t
end
function M.find(required)
  local list={}
  for _,n in ipairs(peripheral.getNames()) do
    local ms=M.methods(n);local ok=true
    for _,m in ipairs(required) do if not ms[m] then ok=false;break end end
    if ok then list[#list+1]=n end
  end
  table.sort(list);return list
end
function M.first(n,methods,...)
  for _,m in ipairs(methods) do
    local v=M.call(n,m,...)
    if v~=nil then return v end
  end
end
function M.value(v)
  if v==nil then return "N/A" end
  if type(v)=="number" then
    if v~=v then return "N/A" end
    if v==math.huge or v==-math.huge then return "INF" end
    for _,p in ipairs({{1e15,"P"},{1e12,"T"},{1e9,"G"},{1e6,"M"},{1e3,"k"}}) do
      if math.abs(v)>=p[1] then return ("%.2f%s"):format(v/p[1],p[2]) end
    end
    if v%1==0 then return tostring(math.floor(v)) end
    return ("%.2f"):format(v)
  end
  if type(v)=="boolean" then return v and "YES" or "NO" end
  return tostring(v)
end
function M.put(s,x,y,str,fg,bg)
  local w,h=s.getSize()
  if y<1 or y>h or x>w then return end
  str=tostring(str)
  if x<1 then str=str:sub(2-x);x=1 end
  if #str==0 then return end
  s.setCursorPos(x,y)
  s.setTextColor(s.isColor() and (fg or colors.white) or colors.white)
  s.setBackgroundColor(s.isColor() and (bg or colors.black) or colors.black)
  s.write(str:sub(1,w-x+1))
end
function M.line(s,y,str,c) M.put(s,1,y,str,c) end
function M.clear(s)
  s.setBackgroundColor(colors.black);s.setTextColor(colors.white);s.clear()
end
function M.band(s,y,text,fg,bg)
  local w=s.getSize()
  text=tostring(text):sub(1,w)
  M.put(s,1,y,text..string.rep(" ",w-#text),fg,bg)
end
function M.strip(s,x,y,w,text,fg,bg)
  text=tostring(text):sub(1,w)
  M.put(s,x,y,text..string.rep(" ",w-#text),fg,bg)
end

function M.card(s,x,y,w,label,value,note,accent,background)
  background=background or colors.gray
  M.strip(s,x,y,w," "..label,colors.lightGray,background)
  M.strip(s,x,y+1,w," "..value,accent or colors.white,background)
  M.strip(s,x,y+2,w," "..note,colors.lightGray,background)
end
function M.button(s,hits,x,y,w,label,action,selected)
  if w<1 then return end
  local sw,sh=s.getSize()
  w=math.min(w,sw-x+1)
  if x<1 or y<1 or y>sh or w<1 then return end
  label=tostring(label)
  if selected and not s.isColor() and w>=3 then label=">"..label end
  label=label:sub(1,w)
  local pad=math.floor((w-#label)/2)
  M.put(s,x,y,string.rep(" ",pad)..label..string.rep(" ",w-pad-#label),selected and colors.black or colors.white,selected and colors.cyan or colors.gray)
  hits[#hits+1]={x=x,y=y,w=w,action=action}
end
function M.menuRow(s,hits,x,y,w,label,action,selected,tone)
  local fg=selected and colors.black or tone or colors.white
  local bg=selected and colors.cyan or colors.gray
  local plain=not s.isColor()
  local prefix=selected and "> " or "  "
  local row=(prefix..label):sub(1,w)
  M.put(s,x,y,row..string.rep(" ",w-#row),plain and colors.white or fg,bg)
  hits[#hits+1]={x=x,y=y,w=w,action=action}
end
function M.footer(s,hits,buttons,y)
  local w,h=s.getSize()
  for i,button in ipairs(buttons) do
    local start=math.floor((i-1)*w/#buttons)+1
    local gap=(w>=40 and i<#buttons) and 1 or 0
    local finish=math.floor(i*w/#buttons)-gap
    M.button(s,hits,start,y or h,finish-start+1,button[1],button[2],button[3])
  end
end

function M.keyboard(s,hits,y,shift)
  local w=s.getSize()
  local rows=shift and {"!@#$%^&*()","QWERTYUIOP","ASDFGHJKL'","ZXCVBNM<>?","{}[]+="}
    or {"1234567890","qwertyuiop","asdfghjkl:","zxcvbnm,./","_- ;\\`"}
  for i,line in ipairs(rows) do
    if i==5 and shift then line=line .. '|"~' end
    for j=1, #line do
      local x=math.floor(w*(j-1)/10)+1
      local ch=line:sub(j,j)
      M.button(s,hits,x,y+i-1,math.floor(w*j/10)-x+1,ch==" " and "_" or ch,{char=ch})
    end
  end
  local start=math.floor(w*(shift and 0.9 or 0.6))+1
  M.button(s,hits,start,y+4,math.floor(w/5),shift and "a" or "Aa","shift")
  M.button(s,hits,start+math.floor(w/5),y+4,w,"DEL","del")
end
function M.hit(hits,x,y)
  for _,b in ipairs(hits) do if y==b.y and x>=b.x and x<b.x+b.w then return b.action end end
end
function M.heading(label)
  return {label,colors.cyan,heading=true}
end

function M.row(label,value,c)
  local display=M.value(value)
  return {label..": "..display,c,label=label,display=display}
end

function M.gauge(label,value,capacity)
  if type(value)~="number" or type(capacity)~="number" or capacity<=0 or value~=value or capacity~=capacity
      or math.abs(value)==math.huge or capacity==math.huge then
    return M.row(label,nil,colors.orange)
  end
  local fraction=math.max(0,math.min(1,value/capacity))
  local tenths=math.floor(fraction*1000+0.5)
  local display=("%d.%d%%"):format(math.floor(tenths/10),tenths%10)
  local amounts=M.value(value).."/"..M.value(capacity)
  return {label.." "..display.." | "..amounts,colors.white,fraction,label=label,display=display,amounts=amounts}
end

function M.title(s,title)
  M.band(s,1," IGS  "..title,colors.white,colors.blue)
  M.put(s,2,1,"IGS",colors.cyan,colors.blue)
  if os._igsAlarm and s.getSize()>=26 then M.put(s,s.getSize()-5,1,"ALARM",colors.white,colors.red) end
end

local function progress(s,x,y,width,fraction,accent)
  local filled=math.floor(width*fraction+0.5)
  M.put(s,x,y,string.rep(" ",filled),colors.white,accent)
  M.put(s,x+filled,y,string.rep(" ",width-filled),colors.white,colors.brown)
end
function M.rows(s,rows,offset,first,visible,left,width)
  local screenWidth=s.getSize()
  local x,w=left or 1,width or screenWidth
  offset=math.max(0,math.min(offset or 0,math.max(0,#rows-visible)))
  for i=1,visible do
    local row=rows[offset+i]
    if row then
      local y=first+i-1
      if row.heading then
        M.strip(s,x,y,w," "..row[1],colors.cyan,colors.brown)
      elseif row.label then
        local value=row.display
        local bg=i%2==0 and colors.blue or colors.black
        if row.amounts and w>=33 then value=value.."  "..row.amounts end
        local candidate=math.floor(w/5)
        local barWidth=(row.amounts and w>=45 and #row.label+#value+candidate+3<=w) and candidate or 0
        value=value:sub(1,math.max(1,w-barWidth-5))
        local valueStart=x+w-barWidth-#value-1
        M.strip(s,x,y,w," "..row.label:sub(1,math.max(0,valueStart-x-2)),colors.lightGray,bg)
        M.put(s,valueStart,y,value,row[2] or colors.white,bg)
        if barWidth>0 then
          progress(s,x+w-barWidth,y,barWidth-1,row[3],row[2]==colors.orange and colors.orange or colors.cyan)
        end
      elseif row[1]~="" then
        M.strip(s,x,y,w," "..tostring(row[1]),row[2],colors.black)
      end
    end
  end
  return offset
end

function M.metric(label,value,c)
  local row=M.row(label,value,c)
  row.featured=true
  return row
end

function M.details(s,rows,offset,first,visible)
  local w=s.getSize()
  if w<64 or visible<9 then return M.rows(s,rows,offset,first,visible),#rows end
  local featured, remaining = {}, {}
  for _,row in ipairs(rows) do
    if row.featured~=false and (row.featured or row.amounts) and #featured<math.min(3,math.floor((visible+1)/4)) then
      featured[#featured+1]=row
    else
      remaining[#remaining+1]=row
    end
  end
  if #featured==0 then return M.rows(s,rows,offset,first,visible),#rows end
  local side=math.max(22,math.floor(w/3))
  local leftWidth=w-side-2
  local x,y=w-side+1,first
  for _,row in ipairs(featured) do
    if row.amounts then
      M.card(s,x,y,side,row.cardLabel or row.label,row.display.."  "..row.amounts,"",row[2])
      progress(s,x+2,y+2,side-4,row[3],row[2]==colors.orange and colors.orange or colors.cyan)
      y=y+4
    else
      M.strip(s,x,y,side," "..row.label,colors.lightGray,colors.gray)
      M.strip(s,x,y+1,side," "..row.display,row[2] or colors.cyan,colors.gray)
      y=y+3
    end
  end
  return M.rows(s,remaining,offset,first,visible,2,leftWidth),#remaining
end

function M.page(s,title,rows,offset,status,buttons)
  local w,h=s.getSize()
  M.clear(s)
  M.title(s,title)
  if h<5 or w<16 then M.line(s,2,"Display too small",colors.orange);return 0,{} end
  local visible=h-3
  local count
  local rail=w>=90 and h>=14 and buttons and #buttons<=visible
  local body=s
  if rail then
    body=setmetatable({getSize=function() return w-15,h end},{__index=s})
  end
  offset,count=M.details(body,rows,offset,3,visible)
  local page=(" %d-%d/%d "):format(count>0 and offset+1 or 0,math.min(count,offset+visible),count)
  local detail=" "..(status or "Read only")
  M.band(s,2,detail,colors.cyan,colors.blue)
  if #detail+#page<=w then M.put(s,w-#page+1,2,page,colors.lightGray,colors.blue) end
  local hits={}
  if rail then
    for i,b in ipairs(buttons) do M.button(s,hits,w-13,i+2,14,b[1],b[2],b[3]) end
  end
  M.footer(s,hits,buttons or {{"<","prev"},{">","next"},{"SCAN","refresh"},{"RATE","rate"},{"EXIT","exit"}})
  return offset,hits
end
-- Copyright © 2026 Infinite Gaming Servers
-- Worker readiness reports metadata only; the viewer never polls a machine for it.
local function finite(n)
  return type(n)=="number" and n==n and n>=0 and n<math.huge
end

local function safeText(value)
  if type(value)=="string" then return (value:gsub("%c"," "):sub(1,120)) end
end

local function configPath(path)
  if type(path)~="string" or path=="" then return nil end
  if path:sub(1,1)~="/" then
    local dir=shell and shell.dir and shell.dir() or ""
    path="/"..fs.combine(dir,path)
  end
  return "/"..fs.combine("",path):gsub("^/+","")
end

function M.serviceHealth(id, binding, config, now)
  local e=type(os._igsServices)=="table" and os._igsServices[id]
  if type(e)~="table" then return {label="Stopped", color=colors.orange} end
  local result={present=true, binding=safeText(e.binding), config=safeText(e.config), detail=safeText(e.status)}
  if (binding and e.binding~=binding) or (config and configPath(e.config)~=configPath(config)) then
    result.label,result.color="Binding mismatch",colors.orange
    result.requested=binding and safeText(binding)
    result.requestedConfig=config and safeText(config)
    return result
  end
  now=now or os.epoch("utc")
  result.updated=finite(e.updated) and e.updated<=now and e.updated or nil
  result.age=result.updated and math.floor((now-result.updated)/1000) or nil
  if result.age and type(e.rows)=="table" then result.rows=e.rows end
  local interval=finite(e.interval) and math.max(1,e.interval) or 30
  if e.phase=="fault" or (not e.phase and e.status and e.status~="Running" and result.age) then
    result.label,result.color="Fault",colors.red
  elseif not result.age then
    result.label,result.color="No sample",colors.orange
  elseif result.age>interval*2+5 then
    result.label,result.color="Stale",colors.orange
  else
    result.label,result.color="Running",colors.lime
  end
  return result
end

function M.serviceRows(report)
  local rows={M.heading("Background service"),M.row("Worker",report.label,report.color)}
  if report.detail and report.detail~="Running" then rows[#rows+1]=M.row("Reported",report.detail,report.color) end
  if report.binding then rows[#rows+1]=M.row("Worker device",report.binding) end
  if report.config then rows[#rows+1]=M.row("Worker config",report.config) end
  if report.requested then rows[#rows+1]=M.row("Requested device",report.requested) end
  if report.requestedConfig then rows[#rows+1]=M.row("Requested config",report.requestedConfig) end
  for _,row in ipairs(report.rows or {}) do rows[#rows+1]=row end
  return rows
end

function M.loop(title,monitor,collect,interval,opts)
  opts=opts or {}
  -- Once a screen observes a worker, don't silently fall back to live collection
  -- (which can include automation) when that worker disappears.
  local observing=opts.observe==true
  local s=M.open(monitor)
  local restore=M.applyPalette(s)
  local rows,offset,hits={},0,{}
  local rate=interval or 5
  local rates=opts.rates or {rate,math.max(rate*2,10),math.max(rate*4,30)}
  local ri=1;local state="Starting";local last=0;local timer
  local function update(builder)
    local ok,result=pcall(builder)
    if ok and type(result)=="table" then
      rows=result
      state=opts.status or "Read only"
      return true
    end
    rows={{"Telemetry error: "..tostring(result),colors.red}}
    state="Error"
  end
  local function checkObserver()
    if not opts.service then return end
    local health=M.serviceHealth(opts.service,opts.binding,opts.serviceConfig)
    if not (observing or health.present) then return end
    observing=true
    return health
  end
  local function poll()
    if checkObserver() then return end
    if update(function()
      local collected=collect()
      if opts.view then return opts.view() end
      return collected
    end) then last=os.epoch("utc") end
  end
  local help=false
  local function render()
    if observing then
      local health=checkObserver()
      rows=M.serviceRows(health)
      if opts.serviceView and health.label~="Binding mismatch" then
        local ok,view=pcall(opts.serviceView,rows,health)
        if ok and type(view)=="table" then rows=view
        elseif not ok then rows[#rows+1]={"View error: "..tostring(view),colors.red} end
      end
      state="Service: "..health.label
      last=health.updated or 0
    end
    local age=last>0 and math.max(0,math.floor((os.epoch("utc")-last)/1000))
    local stamp=age and (age.."s ago") or "No sample"
    local buttons={{"<","prev"},{">","next"},{observing and "SYNC" or "SCAN","refresh"},{"RATE","rate"}}
    if opts.toggle then buttons[#buttons+1]={opts.toggleLabel(),"toggle",opts.toggleActive and opts.toggleActive()} end
    if opts.search and not observing then buttons[#buttons+1]={opts.searchLabel or "FIND","search"} end
    buttons[#buttons+1]={"EXIT","exit"}
    if help then
      local info={M.heading(title),{"Arrows: page   R: refresh"},{"Tab: rate   Q: exit"},{"Orange: check device or setup"}}
      if opts.toggle then info[#info+1]={"S: "..opts.toggleLabel()} end
      if opts.search then info[#info+1]={"F: "..(opts.searchLabel or "Find")} end
      local _,targets=M.page(s,"Help",info,0,"Tap BACK or press H",{{"BACK","help"}})
      hits=targets
      return
    end
    offset,hits=M.page(s,title,rows,offset,state.." | "..rate.."s / "..stamp,buttons)
    local width=s.getSize()
    if width>=32 then M.button(s,hits,width-2,1,3,"?","help") end
  end
  local function schedule()
    if timer then os.cancelTimer(timer) end
    timer=os.startTimer(rate)
  end
  local ok,err=pcall(function()
    poll();render();schedule()
    while true do
      local ev,a,b,c=os.pullEvent()
      local action,redraw=nil,false
      if ev=="timer" and a==timer then timer=nil;poll();schedule();redraw=true
      elseif ev=="key" then
        local map={[keys.q]="exit",[keys.up]="prev",[keys.down]="next",[keys.r]="refresh",[keys.tab]="rate",[keys.s]="toggle",[keys.f]="search"}
        action=a==keys.h and "help" or map[a]
      elseif ev=="mouse_scroll" and not monitor then action=a<0 and "prev" or "next"
      elseif (ev=="monitor_touch" and a==monitor) or (ev=="mouse_click" and not monitor) then action=M.hit(hits,b,c)
      elseif ev=="peripheral_detach" and a==monitor then break
      elseif ev=="monitor_resize" and a==monitor or ev=="term_resize" and not monitor then redraw=true
      elseif ev=="peripheral" or ev=="peripheral_detach" then poll();schedule();redraw=true end
      if action=="exit" then break
      elseif action=="help" then help=not help;redraw=true
      elseif action=="prev" or action=="next" then
        local _,h=s.getSize();offset=offset+(action=="prev" and -1 or 1)*math.max(1,h-3);redraw=true
      elseif action=="refresh" then poll();schedule();redraw=true
      elseif action=="toggle" and opts.toggle then
        opts.toggle();if not checkObserver() then update(opts.view) end;offset=0;redraw=true
      elseif action=="search" and opts.search and not checkObserver() then
        if monitor then M.band(s,2," Type search on computer",colors.white,colors.blue) end
        opts.search();update(opts.view);offset=0;redraw=true
      elseif action=="rate" then ri=ri%#rates+1;rate=rates[ri];schedule();redraw=true end
      if redraw then render() end
    end
  end)
  if timer then os.cancelTimer(timer) end
  pcall(function() M.clear(s);s.setCursorPos(1,1) end)
  restore()
  if not ok then printError(err) end
end
return M
