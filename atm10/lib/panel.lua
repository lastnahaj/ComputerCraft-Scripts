-- IGS Control Suite shared, read-only terminal panel
local M={}
function M.open(name)
  local s=term.current()
  if name then
    assert(peripheral.hasType(name,"monitor"),"Not a monitor: "..name)
    s=assert(peripheral.wrap(name))
  end
  return s
end
function M.call(n,m,...)
  local ok,v=pcall(peripheral.call,n,m,...)
  if ok then return v end
end
function M.find(required)
  local list={}
  for _,n in ipairs(peripheral.getNames()) do
    local methods={}
    for _,m in ipairs(peripheral.getMethods(n) or {}) do methods[m]=true end
    local ok=true
    for _,m in ipairs(required) do if not methods[m] then ok=false end end
    if ok then list[#list+1]=n end
  end
  table.sort(list)
  return list
end
function M.value(v)
  if v==nil then return "N/A" end
  if type(v)=="number" then
    for _,p in ipairs({{1e12,"T"},{1e9,"G"},{1e6,"M"},{1e3,"k"}}) do
      if math.abs(v)>=p[1] then return ("%.2f%s"):format(v/p[1],p[2]) end
    end
    return ("%.2f"):format(v)
  end
  return tostring(v)
end
function M.line(s,y,str,c)
  local w,h=s.getSize()
  if y<1 or y>h then return end
  s.setCursorPos(1,y)
  s.setTextColor(s.isColor() and (c or colors.white) or colors.white)
  s.write(tostring(str):sub(1,w))
end
function M.page(s,title,rows,offset)
  local w,h=s.getSize()
  s.setBackgroundColor(colors.black);s.clear()
  s.setBackgroundColor(s.isColor() and colors.blue or colors.black)
  M.line(s,1,title..string.rep(" ",w),colors.white)
  s.setBackgroundColor(colors.black)
  local visible=math.max(0,h-2)
  offset=math.max(0,math.min(offset or 0,math.max(0,#rows-visible)))
  for i=1,visible do
    local r=rows[i+offset]
    if r then M.line(s,i+1,r[1],r[2]) end
  end
  M.line(s,h,"UP/DOWN or touch | Q exit",colors.cyan)
  return offset
end
function M.loop(title,monitor,collect,interval)
  local s=M.open(monitor)
  local rows,offset={},0
  local function poll()
    local ok,r=pcall(collect)
    rows=ok and r or {{"Telemetry error: "..tostring(r),colors.red}}
  end
  local ok,err=pcall(function()
    poll();offset=M.page(s,title,rows,offset)
    local timer=os.startTimer(interval or 5)
    while true do
      local ev,a,b,c=os.pullEvent()
      if ev=="timer" and a==timer then poll();timer=os.startTimer(interval or 5)
      elseif ev=="key" then
        if a==keys.q then break
        elseif a==keys.down then offset=offset+1
        elseif a==keys.up then offset=offset-1 end
      elseif ev=="monitor_touch" and a==monitor then
        local w,h=s.getSize()
        if c==h then if b<=w/2 then offset=offset-1 else offset=offset+1 end end
      elseif ev=="peripheral_detach" and a==monitor then break
      elseif ev=="peripheral" or ev=="peripheral_detach" then poll() end
      offset=M.page(s,title,rows,offset)
    end
  end)
  pcall(function() s.setBackgroundColor(colors.black);s.setTextColor(colors.white);s.clear();s.setCursorPos(1,1) end)
  if not ok then printError(err) end
end
return M
