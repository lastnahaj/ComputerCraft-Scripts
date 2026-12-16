-- Copyright © 2026 Infinite Gaming Servers
-- Stock Lua harness: run the actual media app, not a parser reimplementation.
local realRequire=require
local colorNames={"white","orange","magenta","lightBlue","yellow","lime","pink","gray",
  "lightGray","cyan","purple","blue","brown","green","red","black"}
colors={}
for i,n in ipairs(colorNames) do colors[n]=2^(i-1) end
keys={q=1,enter=2,up=3,down=4,space=5,r=6}
local files,dirs,settings,events,screenText,reads,counts,stopCount,cs,closed,requested,palette,draws
local clock,timer,nextEvent,width,height,isColor,failedSpeaker,paletteWrites
local function parent(p) return p:match("^(.*)/[^/]+$") end
local function reader(data)
  local i=1
  return {
    read=function(n)
      assert(n and n>0 and n<=12000)
      if i>#data then return nil end
      local value=data:sub(i,i+n-1);i=i+#value;return value
    end,
    readAll=function() return data end,
    seek=function(whence,n) assert(whence=="cur");i=i+n;return i-1 end,
    getResponseCode=function() return 200 end,
    close=function() closed=closed+1 end,
  }
end
fs={
  getDir=parent,
  combine=function(a,b) return (a=="/" and "" or a).."/"..b end,
  exists=function(p) return files[p]~=nil or dirs[p]==true end,
  isDir=function(p) return dirs[p]==true end,
  getSize=function(p) return #files[p] end,
  list=function(p)
    assert(type(p)=="string")
    if p=="/" then return {"disk","igs-control-data"} end
    local entries={}
    for name in pairs(files) do if parent(name)==p then entries[#entries+1]=name:match("[^/]+$") end end
    return entries
  end,
  open=function(p)
    if files[p] then reads[p]=(reads[p] or 0)+1;return reader(files[p]) end
    return nil,"no file"
  end,
}
local monitor={
  getSize=function() return width,height end,
  isColor=function() return isColor end,
  setCursorPos=function(x,y) assert(x>=1 and x<=width and y>=1 and y<=height) end,
  setTextColor=function() end,
  setBackgroundColor=function() end,
  write=function(t) screenText[#screenText+1]=t end,
  clear=function() end,
  setPaletteColor=function(c,r,g,b) paletteWrites=paletteWrites+1;palette[c]={r,g,b} end,
  getPaletteColor=function(c) return table.unpack(palette[c] or {0.1,0.2,0.3}) end,
  blit=function(text,fg,bg)
    assert(#text==#fg and #fg==#bg)
    assert(fg:match("^[0-9a-f]+$") and bg:match("^[0-9a-f]+$"))
    for i=1,#text do assert(text:byte(i)>=128 and text:byte(i)<=159) end
    draws=draws+1
  end,
}
term={current=function() return monitor end}
peripheral={
  getNames=function() return {"top","speaker_2","speaker_1"} end,
  hasType=function(n,t) return n=="top" and t=="monitor" or n:sub(1,7)=="speaker" and t=="speaker" end,
  wrap=function(n) assert(n=="top");return monitor end,
  call=function(n,method,data,vol)
    assert(n=="speaker_1" or n=="speaker_2")
    if method=="stop" then stopCount[n]=(stopCount[n] or 0)+1;return end
    assert(method=="playAudio" and type(data)=="table" and #data<=131072)
    assert(vol>=0 and vol<=1)
    counts[n]=(counts[n] or 0)+1
    if failedSpeaker==n and counts[n]==1 then return false end
    cs[#cs+1]={volume=vol,peripheral=n,count=#data}
    return true
  end,
}
textutils={unserializeJSON=function(payload,opts)
  if payload=='{"speakers":null}' then return opts and opts.parse_null and {speakers={}} or {} end
  if payload=='[]' then return {} end
  if payload=='{"speakers":["speaker_1",null]}' then
    return {speakers=opts and opts.parse_null and {"speaker_1",{}} or {"speaker_1"}}
  end
  return settings
end}
shell={getRunningProgram=function() return "atm10/media.lua" end}
require=function(p)
  if p=="cc.expect" and os.getenv("IGS_REAL_EXPECT") then
    return assert(loadfile(os.getenv("IGS_REAL_EXPECT")))()
  end
  if p~="cc.audio.dfpwm" then return realRequire(p) end
  if os.getenv("IGS_REAL_DFPWM") then return assert(loadfile(os.getenv("IGS_REAL_DFPWM")))() end
  return {make_decoder=function()
    return function(s)
      local data={}
      for i=1,#s*8 do data[i]=0 end
      return data
    end
  end}
end
os.epoch=function(zone) assert(zone=="utc");return clock end
os.startTimer=function(delay) assert(delay>0);timer=timer+1;return timer end
os.cancelTimer=function() end
os.pullEventRaw=function()
  nextEvent=nextEvent+1
  local e=assert(events[nextEvent],"Test event list exhausted")
  if e.time then clock=e.time end
  if type(e.before)=="function" then e.before(e) end
  return table.unpack(e)
end
local cfg, disk, localMedia="/igs-control-data/media.json","/disk/media/","/igs-control-data/media/"
local function run(opts)
  files=opts.files or {}
  dirs={["/disk/media"]=true,["/igs-control-data/media"]=true}
  settings,events=opts.settings,opts.events
  if settings or opts.configText then files[cfg]=opts.configText or "{}" end
  screenText,reads,counts,stopCount,cs,closed,requested,palette,draws={},{},{},{},{},0,{}, {},0
  clock,timer,nextEvent,width,height,isColor,failedSpeaker,paletteWrites=0,0,0,40,15,opts.color~=false,opts.failedSpeaker,0
  http=opts.http and {request=function(req)
    assert(req.timeout==8 and req.redirect==false and req.binary)
    requested[#requested+1]=req.url
    return true
  end} or nil
  assert(loadfile("atm10/media.lua"))("top")
  assert(nextEvent==#events)
  return table.concat(screenText,"\n")
end
local function play() return {"monitor_touch","top",1,3} end
local function quit() return {"key",keys.q} end
local function testAllowlist()
  for _,bad in ipairs({{}, {"speaker_1",false}, {false}, "speaker_1"}) do
    local log=run{files={[localMedia.."test.dfpwm"]="tone"},settings={speakers=bad},events={play(),quit()}}
    assert(#cs==0 and next(stopCount)==nil, "Invalid/empty explicit list enabled an unconfigured speaker")
    assert(log:find("speaker",1,true), "Show why audio is unavailable")
  end
  local log=run{files={[localMedia.."test.dfpwm"]="tone"},settings={speakers={"missing"}},events={play(),quit()}}
  assert(#cs==0 and next(stopCount)==nil and log:find("speaker",1,true))
  log=run{files={[localMedia.."test.dfpwm"]="tone"},settings={},events={play(),quit()}}
  assert(#cs==2 and stopCount.speaker_1==1 and stopCount.speaker_2==1, "Omitted list keeps intentional auto-discovery")
  log=run{files={[localMedia.."test.dfpwm"]="tone"},settings={speakers={"speaker_2"}},events={play(),quit()}}
  assert(#cs==1 and cs[1].peripheral=="speaker_2" and stopCount.speaker_1==nil)
end
local function testInvalidJSONShapes()
  for _,payload in ipairs({'{"speakers":null}','[]','{"speakers":["speaker_1",null]}'}) do
    local log=run{files={[localMedia.."test.dfpwm"]="tone"},configText=payload,events={play(),quit()}}
    assert(#cs==0 and next(stopCount)==nil, "Invalid JSON settings routed audio: "..payload)
    assert(log:find("speaker",1,true), "Missing alarm for invalid JSON settings: "..payload)
  end
end
if arg[1]=="--allowlist" then testAllowlist();return end
if arg[1]=="--invalid-shapes" then testInvalidJSONShapes();return end
testAllowlist()
testInvalidJSONShapes()


-- A touch from a different monitor must not play. The wired pair gets audio.
local log=run{failedSpeaker="speaker_2",files={[localMedia.."test.dfpwm"]=string.rep("\0",12010)},events={
  {"monitor_touch","other",1,3},play(),
  {"speaker_audio_empty","not_used",time=100},{"speaker_audio_empty","speaker_2",time=100},
  {"speaker_audio_empty","speaker_1",time=1200},
  {"speaker_audio_empty","speaker_2",time=1200},quit(),
}}
assert(log:find("AUDIO | test",1,true))
assert(counts.speaker_1==2 and counts.speaker_2==3 and #cs==4 and closed==1)
assert(stopCount.speaker_1==1 and stopCount.speaker_2==1)

-- A local fallback of the same title works with HTTP disabled, from a disk.
local source="https://media.example.org/standalone.dfpwm"
log=run{files={[disk.."standalone.dfpwm"]="one"},settings={volume=0.5,speakers={"speaker_1"},
  tracks={{title="Offline song",audio="standalone.dfpwm",audioUrl=source}}},
  events={play(),{"speaker_audio_empty","speaker_1",time=1000},{"timer",1,time=1250},quit()}}
assert(log:find("Audio finished",1,true) and #requested==0 and #cs==1 and cs[1].volume==0.5)
assert(reads[disk.."standalone.dfpwm"]==1)

-- Network success uses a binary handle; a later failure is actionable.
log=run{http=true,settings={tracks={{title="Remote song",audioUrl=source}}},events={
  play(),{"http_success",source,before=function(e) e[3]=reader("123456") end},quit(),
}}
assert(#requested==1 and #cs==2 and closed==2)
log=run{http=true,settings={tracks={{title="Remote song",audioUrl=source}}},events={
  play(),{"http_failure",source,"down"},quit(),
}}
assert(#requested==1 and log:find("Media server unavailable",1,true))
log=run{http=true,settings={tracks={{title="Remote song",audioUrl=source}}},events={
  play(),{"key",keys.space},{"http_success",source,before=function(e) e[3]=reader("stale") end},quit(),
}}
assert(#cs==0 and closed==2)
log=run{settings={tracks={{title="Remote song",audioUrl=source}}},events={play(),quit()}}
assert(log:find("HTTP disabled",1,true))

-- Two movie frames and accompanying local audio reach the monitor and speakers.
local movie="IGSV1 2 2 2 2\n"..string.rep(string.char(1,0xf2),8)
log=run{files={[localMedia.."Example.igsv"]=movie,[localMedia.."Example.dfpwm"]="demo"},events={
  play(),{"timer",1,time=500},{"timer",2,time=1000},quit(),
}}
assert(draws==4 and #cs==2 and log:find("Movie finished",1,true))
assert(paletteWrites==32 and closed==2 and palette[colors.red][1]==0.1)
log=run{files={[localMedia.."broken.igsv"]="IGSV1 2 2 2 1\nshort"},events={play(),quit()}}
assert(log:find("Movie ended before",1,true) and paletteWrites==32 and closed==1)
log=run{files={[localMedia.."Example.igsv"]=movie},color=false,events={play(),quit()}}
assert(log:find("Movie needs an advanced",1,true) and draws==0 and closed==1)
log=run{files={[localMedia.."Example.igsv"]=movie},events={play(),{"peripheral_detach","top"}}}
assert(closed==1 and paletteWrites==32)

-- Load a remote video before attempting its optional audio, then play silent on audio failure.
local remoteMovie="https://media.example.org/example.igsv"
log=run{http=true,settings={tracks={{title="Network movie",videoUrl=remoteMovie,audioUrl=source}}},events={
  play(),{"http_success",remoteMovie,before=function(e)
    e[3]=reader(movie);e[3].seek=nil
  end},{"http_failure",source,"missing"},{"timer",1,time=500},{"timer",2,time=1000},quit(),
}}
assert(#requested==2 and requested[1]==remoteMovie and requested[2]==source)
assert(draws==4 and #cs==0 and closed==2 and log:find("Movie finished",1,true))
-- An explicit empty allowlist must not even open or request the unused soundtrack.
log=run{http=true,files={[localMedia.."example.igsv"]=movie},settings={speakers={},
  tracks={{title="Silent local movie",video="example.igsv",audioUrl=source}}},events={
  play(),{"timer",1,time=500},{"timer",2,time=1000},quit(),
}}
assert(#requested==0 and draws==4 and #cs==0 and closed==2 and next(stopCount)==nil)
assert(log:find("SILENT MOVIE",1,true) and log:find("Movie finished",1,true))
log=run{http=true,settings={speakers={},tracks={{title="Blocked remote music",audioUrl=source}}},
  events={play(),quit()}}
assert(#requested==0 and #cs==0 and log:find("speaker",1,true))


-- An optional converter fixture is decoded through the same app if provided.
local function fileData(path)
  local f=assert(io.open(path,"rb"));local data=f:read("*a");f:close();return data
end
if arg[1] and arg[2] then
  log=run{files={[localMedia.."fixture.igsv"]=fileData(arg[1]),[localMedia.."fixture.dfpwm"]=fileData(arg[2])},
    events={play(),{"timer",1,time=500},quit()}}
  assert(draws>0 and #cs==2 and closed==2)
end
print("Media Room entrypoint: touch, speaker backpressure, local fallback, HTTP, movie frame and cleanup checks passed")
