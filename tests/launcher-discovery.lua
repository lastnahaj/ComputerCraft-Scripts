-- Copyright © 2026 Infinite Gaming Servers. By LastNahaj.
-- Host Lua 5.2: lua tests/launcher-discovery.lua [capture_directory]
-- CraftOS-PC: mount this source read-only at /igs-src; run script on a fresh computer.
local function contains(text, part)
  assert(text:find(part,1,true),("Expected %q in terminal output:\n%s"):format(part,text))
end

if type(shell)=="table" and type(fs)=="table" and type(os.queueEvent)=="function" then
  local function smoke()
    assert(fs.exists("/igs-src/atm10/launcher.lua"),"Mount source as /igs-src")
    for _,path in ipairs({"/igs-control","/igs-control-data","/launcher-called"}) do
      assert(not fs.exists(path),"Use a fresh, disposable emulator: "..path)
    end
    fs.copy("/igs-src/atm10","/igs-control")
    -- This marker replaces Diagnostics only in the disposable emulator, to prove
    -- real shell dispatch without starting its recurring monitor task.
    local f=assert(fs.open("/igs-control/diagnostics.lua","w"))
    f.write('local out=assert(fs.open("/launcher-called","w"));out.write("Diagnostics");out.close()')
    f.close()
    local normal=term.current()
    for _,geometry in ipairs({{24,8},{72,17}}) do
      if fs.exists("/launcher-called") then fs.delete("/launcher-called") end
      local w,h=table.unpack(geometry)
      local buf=window.create(normal,1,1,w,h,false)
      local function lines()
        local rows={}
        for y=1,h do
          local text=buf.getLine(y)
          rows[#rows+1]=text
        end
        return table.concat(rows,"\n")
      end
      local function waitFor(text)
        for _=1,15 do
          if lines():find(text,1,true) then return end
          sleep(0)
        end
        contains(lines(),text)
      end
      term.redirect(buf)
      local ok,err=pcall(parallel.waitForAll,function()
        assert(shell.run("/igs-control/launcher.lua"),"Installed launcher shell entry failed")
      end,function()
        waitFor("All apps")
        os.queueEvent("key",keys.slash)
        os.queueEvent("char","/")
        waitFor("Type on")
        os.queueEvent("paste","PERIPHERAL tools")
        waitFor("Diagnostics")
        assert(not fs.exists("/launcher-called"),"Finding an app must not run it")
        os.queueEvent("key",keys.enter)
        waitFor("Diagnostics")
        os.queueEvent("key",keys.enter)
        for _=1,15 do
          if fs.exists("/launcher-called") then break end
          sleep(0)
        end
        assert(fs.exists("/launcher-called"),"Native shell did not dispatch selected Diagnostics")
        local proof=assert(fs.open("/launcher-called","r"))
        assert(proof.readAll()=="Diagnostics")
        proof.close()
        os.queueEvent("key",keys.f)
        for _=1,15 do
          if fs.exists("/igs-control-data/launcher.json") then break end
          sleep(0)
        end
        local pref=assert(fs.open("/igs-control-data/launcher.json","r"))
        local saved=textutils.unserializeJSON(pref.readAll())
        pref.close()
        assert(saved.version==1 and saved.favorites.diagnostics==true,"Favorites schema/identity changed")
        os.queueEvent("key",keys.q)
      end)
      term.redirect(normal)
      assert(ok,err)
      -- Both geometries must write a favorite; restore the empty test setup.
      fs.delete("/igs-control-data/launcher.json")
    end
  end
  local ok,err=pcall(smoke)
  if ok then print("IGS_LAUNCHER_DISCOVERY_CRAFTOS_PASS")
  else printError("IGS_LAUNCHER_DISCOVERY_CRAFTOS_FAIL "..tostring(err)) end
  os.shutdown()
  return
end

local output=(...)
local names={"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
local defaults={0xF0F0F0,0xF2B233,0xE57FD8,0x99B2F2,0xDEDE6C,0x7FCC19,0xF2B2CC,
  0x4C4C4C,0x999999,0x4C99B2,0xB266E5,0x3366CC,0x7F664C,0x57A64E,0xCC4C4C,0x111111}
colors,keys={},{}
for i,name in ipairs(names) do colors[name]=2^(i-1) end
for i,name in ipairs({"q","r","f","up","down","left","right","tab","enter","escape","backspace"}) do keys[name]=i end
local plainPrint=print
local function terminal(w,h)
  local s={w=w,h=h,cells={},palette={}}
  local x,y,fg,bg=1,1,colors.white,colors.black
  for i,v in ipairs(defaults) do s.palette[2^(i-1)]=v end
  function s.isColor() return true end
  function s.getSize() return s.w,s.h end
  function s.setCursorPos(a,b) assert(a>=1 and a<=s.w and b>=1 and b<=s.h,"Out-of-bounds cursor");x,y=a,b end
  function s.setTextColor(c) fg=c end
  function s.setBackgroundColor(c) bg=c end
  function s.getPaletteColor(c)
    local d=s.palette[c]
    return math.floor(d/65536)/255,math.floor(d/256)%256/255,d%256/255
  end
  function s.setPaletteColor(c,d,g,b)
    if g then d=math.floor(d*255+0.5)*65536+math.floor(g*255+0.5)*256+math.floor(b*255+0.5) end
    s.palette[c]=d
  end
  function s.clear()
    s.cells={}
    for row=1,s.h do
      s.cells[row]={}
      for col=1,s.w do s.cells[row][col]={" ",fg,bg} end
    end
  end
  function s.write(text)
    assert(x+#text-1<=s.w,"Text overflow")
    for i=1,#text do s.cells[y][x+i-1]={text:sub(i,i),fg,bg} end
    x=x+#text
  end
  function s.resize(width,height) s.w,s.h=width,height;s.clear() end
  function s.text()
    local all={}
    for _,row in ipairs(s.cells) do
      local line={}
      for i,cell in ipairs(row) do line[i]=cell[1] end
      all[#all+1]=table.concat(line)
    end
    return table.concat(all,"\n")
  end
  function s.capture(id)
    if not output then return end
    local file=assert(io.open(output.."/"..id..".grid","w"))
    file:write(s.w," ",s.h,"\n")
    for _,row in ipairs(s.cells) do
      for _,cell in ipairs(row) do
        file:write(("%d %06X %06X\n"):format(cell[1]:byte(),s.palette[cell[2]],s.palette[cell[3]]))
      end
    end
    file:close()
  end
  s.clear()
  return s
end

local function simulate(w,h,attached,steps)
  local s=terminal(w,h)
  local devices={display={kind="monitor",methods={}}}
  local called={}
  local previousPull=os.pullEvent
  local consumed=0
  local self="atm10/launcher.lua"
  term={current=function()return s end,redirect=function()end}
  shell={
    getRunningProgram=function()return self end,
    run=function(...)called[#called+1]={...};return true end,
  }
  fs={
    combine=function(a,b)return a.."/"..b end,
    getDir=function(path)return path:match("^(.*)/[^/]+$") end,
    exists=function(path)
      local f=io.open(path,"r")
      if not f then return false end
      f:close()
      return true
    end,
    isDir=function()return false end,
  }
  peripheral={
    hasType=function(n,k)return devices[n] and devices[n].kind==k end,
    getNames=function()
      local result={}
      for n in pairs(devices) do result[#result+1]=n end
      return result
    end,
    getType=function(n)return devices[n] and devices[n].kind end,
    getMethods=function(n)return devices[n] and devices[n].methods end,
    wrap=function(n)return n=="display" and s end,
    isPresent=function(n)return devices[n]~=nil end,
    call=function()error("Launcher attempts a peripheral call") end,
  }
  local function check(step)
    if step.expect then for _,piece in ipairs(step.expect) do contains(s.text(),piece) end end
    if step.absent then assert(not s.text():find(step.absent,1,true),step.absent.." should be absent") end
    if step.calls then assert(#called==step.calls,"Unexpected module dispatch") end
    if step.capture then s.capture(step.capture) end
    if step.change then step.change(devices,s) end
  end
  os.pullEvent=function()
    consumed=consumed+1
    local step=assert(steps[consumed],"Launcher failed to exit")
    check(step)
    return table.unpack(step)
  end
  local ok,err=pcall(assert(loadfile(self)),attached and "display" or nil)
  os.pullEvent=previousPull
  assert(ok,err)
  assert(consumed==#steps)
  for i,p in ipairs(defaults) do assert(s.palette[2^(i-1)]==p,"Launcher did not restore palette") end
  return called
end

local reader={kind="block_reader",methods={"getBlockState"}}
-- Touch opens search on a small monitor. Live multiword matching is global,
-- a resize retains the draft, and selecting a result does not auto-dispatch it.
local fired=simulate(24,8,true,{
  {"monitor_touch","other",23,2,expect={"All apps","FIND"},calls=0},
  {"monitor_touch","display",23,2,absent="Find apps",calls=0},
  {"paste","SITE weather",expect={"Find apps","Type on computer"}},
  {"monitor_resize","display",expect={"SITE weather","Site Sensors"},capture="launcher-search-narrow",
    change=function(_,s)s.resize(72,17)end},
  {"monitor_touch","display",2,4,expect={"Type on the computer","Site Sensors"},calls=0},
  {"key",keys.enter,expect={"Find: SITE weather","Connect a Block Reader"},calls=0},
  {"peripheral","reader_0",expect={"Connect a Block Reader"},calls=0,
    change=function(d)d.reader_0=reader end},
  {"key",keys.enter,expect={"Site Sensors"},calls=0},
  {"key",keys.q,calls=1},
})
assert(fired[1][1]=="atm10/worksite.lua" and fired[1][2]=="display" and fired[1][3]=="sensors")

-- Slash, Escape and literal punctuation are keyboard entry actions; Q isn't
-- treated as a shortcut while a query is focused. Escape restores selection.
fired=simulate(72,17,false,{
  {"key",keys.right},
  {"char","/"},
  {"key",keys.q,expect={"Find apps"},calls=0},
  {"char","q",expect={"Find apps"},calls=0},
  {"paste","%.[",calls=0},
  {"key",keys.escape,expect={"No matching apps","q%.["},calls=0},
  {"key",keys.enter,expect={"Control Suite"},calls=0},
  {"key",keys.q,calls=1},
})
assert(fired[1][1]=="atm10/diagnostics.lua")

-- Ready filtering is passive. A previously eligible device disappearing
-- without a queued topology event still cannot be launched from stale results.
fired=simulate(72,17,true,{
  {"peripheral","reader_0",change=function(d)d.reader_0=reader end},
  {"monitor_touch","display",59,3,expect={"READY"}},
  {"char","/",expect={"READY ON"},capture="launcher-ready-wide"},
  {"paste","sensors",expect={"Find apps"}},
  {"key",keys.enter,expect={"Site Sensors"}},
  {"key",keys.enter,expect={"Find: sensors","Site Sensors"},calls=0,change=function(d)d.reader_0=nil end},
  {"key",keys.escape,expect={"No matching apps","Connect a Block Reader"},calls=0},
  {"peripheral","reader_0",calls=0,change=function(d)d.reader_0=reader end},
  {"key",keys.r,expect={"READY ON"},calls=0},
  {"key",keys.q,expect={"READY"},calls=0},
})
assert(#fired==0)

-- Paste input is clipped to 64 printable characters, and editing remains
-- non-blocking while a monitor detaches (even at the minimum supported size).
simulate(16,5,true,{
  {"monitor_touch","display",15,2,expect={"FIND"}},
  {"paste",string.rep("a",62).."bZUNBOUNDED\n",expect={"Find apps"}},
  {"key",keys.backspace,expect={"aaaaaaaabZ_","No matching"},absent="UNBOUNDED"},
  {"peripheral_detach","display",expect={"aaaaaaaaab_"},absent="bZ",
    change=function(d)d.display=nil end},
})

plainPrint("Launcher discovery: narrow/wide search, touch, keyboard, readiness, hot-plug, stale launch, input bounds and palette checks passed")
