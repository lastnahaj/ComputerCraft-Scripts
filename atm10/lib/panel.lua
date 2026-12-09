-- IGS Control Suite 0.2 | common terminal / touchscreen UI
local M={}
M.theme={bg=colors.black,header=colors.blue,panel=colors.gray,muted=colors.lightGray,accent=colors.cyan,ok=colors.lime,warn=colors.orange,bad=colors.red}
local palette = {
  [colors.black]=0x0B1120, [colors.blue]=0x111C2E, [colors.gray]=0x1E293B,
  [colors.lightGray]=0x94A3B8, [colors.white]=0xF1F5F9, [colors.cyan]=0x38BDF8,
  [colors.green]=0x2DD4BF, [colors.lime]=0x22C55E, [colors.orange]=0xFBBF24,
  [colors.red]=0xEF4444,
}

function M.applyPalette(screen)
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
        screen.setPaletteColor(color, hex)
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
function M.button(s,hits,x,y,w,label,action,selected)
  if w<1 then return end
  local sw,sh=s.getSize()
  w=math.min(w,sw-x+1)
  if x<1 or y<1 or y>sh or w<1 then return end
  label=tostring(label):sub(1,w)
  local pad=math.floor((w-#label)/2)
  M.put(s,x,y,string.rep(" ",pad)..label..string.rep(" ",w-pad-#label),selected and colors.black or colors.white,selected and colors.cyan or colors.gray)
  hits[#hits+1]={x=x,y=y,w=w,action=action}
end
function M.menuRow(s,hits,x,y,w,label,action,selected)
  local fg=selected and colors.black or colors.white
  local bg=selected and colors.cyan or colors.gray
  local plain=not s.isColor()
  local prefix=selected and "> " or "  "
  local row=(prefix..label):sub(1,w)
  M.put(s,x,y,row..string.rep(" ",w-#row),plain and colors.white or fg,bg)
  hits[#hits+1]={x=x,y=y,w=w,action=action}
end
function M.footer(s,hits,buttons)
  local w,h=s.getSize()
  for i,button in ipairs(buttons) do
    local start=math.floor((i-1)*w/#buttons)+1
    local finish=math.floor(i*w/#buttons)
    M.button(s,hits,start,h,finish-start+1,button[1],button[2])
  end
end

function M.hit(hits,x,y)
  for _,b in ipairs(hits) do if y==b.y and x>=b.x and x<b.x+b.w then return b.action end end
end
function M.row(label,value,c)
  return {label..": "..M.value(value),c}
end
function M.gauge(label,value,capacity)
  if type(value)~="number" or type(capacity)~="number" or capacity<=0 or value~=value or capacity~=capacity
      or math.abs(value)==math.huge or capacity==math.huge then
    return M.row(label,nil,colors.orange)
  end
  local fraction=math.max(0,math.min(1,value/capacity))
  if fraction~=fraction then return M.row(label,nil,colors.orange) end
  return {label.." "..("%.1f%%"):format(fraction*100).." | "..M.value(value).."/"..M.value(capacity),colors.white,fraction}
end
function M.page(s,title,rows,offset,status)
  local w,h=s.getSize()
  M.clear(s)
  M.band(s,1," IGS / "..title,colors.white,colors.blue)
  if h<5 or w<16 then M.line(s,2,"Display too small",colors.orange);return 0,{} end
  local visible=h-3
  offset=math.max(0,math.min(offset or 0,math.max(0,#rows-visible)))
  M.band(s,2,(status or "READ ONLY").." | "..(offset+1).."-"..math.min(#rows,offset+visible).."/"..#rows,colors.cyan,colors.gray)
  for i=1,visible do
    local r=rows[i+offset]
    if r then
      local y=i+2;local text=tostring(r[1])
      if type(r[3])=="number" and w>=28 then
        local bw=math.max(5,math.floor(w/4));local start=w-bw+1
        M.put(s,1,y,text:sub(1,start-2),r[2])
        local filled=math.floor(bw*math.max(0,math.min(1,r[3]))+0.5)
        if filled>0 then M.put(s,start,y,string.rep(" ",filled),colors.white,colors.cyan) end
        if filled<bw then M.put(s,start+filled,y,string.rep(" ",bw-filled),colors.white,colors.gray) end
      else M.put(s,1,y,text,r[2]) end
    end
  end
  local hits={}
  M.footer(s,hits,{{"<","prev"},{">","next"},{"REF","refresh"},{"RATE","rate"},{"EXIT","exit"}})
  return offset,hits
end
function M.loop(title,monitor,collect,interval,opts)
  opts=opts or {}
  local s=M.open(monitor)
  local restore=M.applyPalette(s)
  local rows,offset,hits={},0,{}
  local rate=interval or 5
  local rates=opts.rates or {rate,math.max(rate*2,10),math.max(rate*4,30)}
  local ri=1;local state="STARTING";local last=0;local timer
  local function poll()
    local ok,r=pcall(collect)
    if ok and type(r)=="table" then rows=r;state="READ ONLY";last=os.epoch("utc")
    else rows={{"Telemetry error: "..tostring(r),colors.red}};state="ERROR" end
  end
  local function render()
    local age=last>0 and math.max(0,math.floor((os.epoch("utc")-last)/1000)) or 0
    offset,hits=M.page(s,title,rows,offset,state.." "..rate.."s / "..age.."s ago")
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
        local map={[keys.q]="exit",[keys.up]="prev",[keys.down]="next",[keys.r]="refresh",[keys.tab]="rate"}
        action=map[a]
      elseif ev=="mouse_scroll" and not monitor then action=a<0 and "prev" or "next"
      elseif (ev=="monitor_touch" and a==monitor) or (ev=="mouse_click" and not monitor) then action=M.hit(hits,b,c)
      elseif ev=="peripheral_detach" and a==monitor then break
      elseif ev=="monitor_resize" and a==monitor or ev=="term_resize" and not monitor then redraw=true
      elseif ev=="peripheral" or ev=="peripheral_detach" then poll();schedule();redraw=true end
      if action=="exit" then break
      elseif action=="prev" or action=="next" then
        local _,h=s.getSize();offset=offset+(action=="prev" and -1 or 1)*math.max(1,h-3);redraw=true
      elseif action=="refresh" then poll();schedule();redraw=true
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
