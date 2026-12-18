-- Copyright © 2026 Infinite Gaming Servers
-- Start on a fresh disposable CraftOS-PC computer with exact source at /igs-src.
local function readFile(path, binary)
  local f=assert(fs.open(path,binary and "rb" or "r"))
  local s=f.readAll();f.close();return s
end
local function put(path,data,binary)
  local f=assert(fs.open(path,binary and "wb" or "w"))
  f.write(data);f.close()
end
local root,media="/igs-control","/igs-control-data/media/"
local cfg="/igs-control-data/media.json"
local sample="IGS Playback Test"
local remote="https://media.example.org/remote.dfpwm"

local function K(code) return {"key",keys[code]} end
local function T(x,y) return {"monitor_touch","top",x,y} end
local function P(text) return {"paste",text} end
local function clock(e,t) e.time=t;return e end
local function contains(log,text) return log:find(text,1,true)~=nil end

local function installed()
  assert(not fs.exists(root) and not fs.exists("/igs-control-data"),"Fresh disposable CraftOS computer required")
  http.get=function(url)
    local file=assert(url:match("/atm10/(.+)$"))
    return {readAll=function() return readFile("/igs-src/atm10/"..file) end,close=function()end,
      getResponseCode=function()return 200 end}
  end
  assert(shell.run("/igs-src/install.lua"))
  assert(readFile(root.."/media.lua")==readFile("/igs-src/atm10/media.lua"))
  fs.makeDir(media)
  put(media.."film.igsv",readFile("/igs-src/samples/"..sample..".igsv",true),true)
  put(media.."film.dfpwm",readFile("/igs-src/samples/"..sample..".dfpwm",true),true)
  put(media.."tone.dfpwm",string.rep(string.char(0x5a),180),true)
end

local function run(events, opts)
  local log,played,requested,stopped,closed,cancelled={},{},{},{},{},{}
  local monitor=opts.monitor and "top" or nil
  local lines={}
  local x,y,at,n,timer,samples,draws,w,h,launches=1,1,0,0,0,0,0,opts.width or 40,15,0
  local palette={}
  local screen={
    isColor=function()return true end,getSize=function()return w,h end,
    clear=function()lines={} end,setTextColor=function()end,setBackgroundColor=function()end,
    getPaletteColor=function(k)return table.unpack(palette[k] or {0.08,0.16,0.24}) end,
    setPaletteColor=function(k,r,g,b)palette[k]={r,g,b} end,
    setCursorPos=function(nx,ny)
      assert(nx>=1 and nx<=w and ny>=1 and ny<=h,"Screen wrote outside fixture")
      x,y=nx,ny
    end,
    write=function(v)
      assert(x+#v-1<=w,"Screen clipped outside fixture")
      lines[y]=(lines[y] or (" "):rep(w)):sub(1,x-1)..v..(lines[y] or (" "):rep(w)):sub(x+#v)
      log[#log+1]=v
    end,
    blit=function(v,fg,bg)
      assert(#v==#fg and #v==#bg)
      for i=1,#v do assert(v:byte(i)>=128 and v:byte(i)<=159) end
      draws=draws+1
    end,
  }
  local function event()
    n=n+1
    local e=assert(events[n],"Scenario did not return after all events")
    if e.before then e.before(e,lines,requested,played) end
    if e.time then at=e.time end
    return table.unpack(e,1,4)
  end
  local appEnv, exactFs
  exactFs=setmetatable({open=function(path,mode)
    local handle,err=fs.open(path,mode)
    if handle and mode=="rb" then
      local finish=handle.close
      local key="/"..path:gsub("^/+","")
      handle.close=function()closed[key]=(closed[key] or 0)+1;finish()end
    end
    return handle,err
  end},{__index=fs})
  local per={
    getNames=function()return {"top","speaker_0","speaker_1"} end,
    isPresent=function(name)return name=="top" end,
    getMethods=function(name)
      if name=="top" then return {"blit","getSize"} end
      return {"playAudio","stop"}
    end,
    hasType=function(name,kind)return kind=="monitor" and name=="top"
      or kind=="speaker" and (name=="speaker_0" or name=="speaker_1") end,
    getType=function(name)return name=="top" and "monitor" or "speaker" end,
    wrap=function(name)assert(name=="top");return screen end,
    call=function(name,method,data,volume)
      assert(name=="speaker_0" or name=="speaker_1")
      if method=="stop" then stopped[#stopped+1]=name;return end
      assert(method=="playAudio" and volume==0.5,"Unexpected speaker method or broadened volume")
      assert(#data>0 and #data<=96000,"Decoder exceeded playback batch size")
      for i=1,math.min(500,#data) do if data[i]~=0 then samples=samples+1 end end
      played[#played+1]={name=name,size=#data}
      return true
    end,
  }
  local scripts={}
  local function execute(file,...)
    local previous=scripts[1]
    scripts[1]=file
    local ok,err=pcall(assert(loadfile(file,"t",appEnv)),...)
    scripts[1]=previous
    assert(ok,err)
    return true
  end
  appEnv=setmetatable({
    fs=exactFs,peripheral=per,
    os=setmetatable({pullEventRaw=event,pullEvent=event,epoch=function()return at end,
      startTimer=function()timer=timer+1;return timer end,
      cancelTimer=function(id)cancelled[id]=true end},{__index=os}),
    term={current=function()return screen end,redirect=function()end},
    shell={getRunningProgram=function()return scripts[1] end,dir=function()return "/" end,
      run=function(file,...)
        assert(("/"..file:gsub("^/+",""))==root.."/media.lua","Launcher opened another module: "..tostring(file))
        launches=launches+1
        return execute(file,...)
      end},
    http={request=function(req)
      assert((req.url==remote or opts.allowUrls and opts.allowUrls[req.url]) and req.timeout==8
        and req.redirect==false and req.binary)
      requested[#requested+1]=req.url
      return true
    end},
    print=function()end,
    printError=function(err)error(err,0)end,
  },{__index=_ENV})
  appEnv.dofile=function(path)return assert(loadfile(path,"t",appEnv))()end
  execute(opts.launcher and root.."/launcher.lua" or root.."/media.lua",monitor)
  assert(n==#events,"Fixture exited early")
  return {log=table.concat(log,"\n"),played=played,requested=requested,stopped=stopped,closed=closed,
    cancelled=cancelled,samples=samples,draws=draws,palette=palette,launches=launches}
end

local function settings(tracks,speakers)
  put(cfg,textutils.serializeJSON({volume=0.5,tracks=tracks,speakers=speakers or {"speaker_1"}}))
end

local function main()
  installed()
  settings({{title="Forest Playback",video="film.igsv",audio="film.dfpwm"},{title="Encore",audio="tone.dfpwm"}})

  -- Terminal launcher enters the actual installed Media Room and returns to the hub.
  local boot={}
  local registry=dofile(root.."/lib/registry.lua")
  for _,app in ipairs(registry.apps) do
    if app.id=="media" then break end
    boot[#boot+1]=K("down")
  end
  for _,e in ipairs({K("enter"),K("tab"),P("  eNCoRe  "),K("enter"),K("enter"),K("q"),K("q")}) do boot[#boot+1]=e end
  local a=run(boot,{launcher=true})
  assert(a.launches==1 and contains(a.log,"1/2 | Find: eNCoRe") and contains(a.log,"AUDIO | Encore"))
  assert(#a.played==1 and a.played[1].name=="speaker_1" and a.samples>0 and a.closed[media.."tone.dfpwm"]==1
    and #a.requested==0 and #a.stopped==1)

  -- Touch-only input at the minimum supported width, filter and add without playback.
  -- FIND x18; 'p'=24,3, 'l'=24,4, 'a'=1,4, 'y'=14,3; OK x19.
  a=run({T(18,15),T(24,3),T(24,4),T(1,4),T(14,3),T(19,15),
      T(25,3),T(12,14),T(24,15),T(24,15)}, {monitor=true,width=25})
  assert(contains(a.log,"1/2 | Find: play") and contains(a.log,"Queued: Forest Playback"))
  assert(contains(a.log,"1/16 queued") and #a.played==0 and #a.requested==0 and not next(a.closed))

  -- Start/Stop are also usable solely from the small monitor (no terminal keys).
  a=run({T(25,4),T(12,14),T(16,15),T(18,15),T(24,15),T(24,15)}, {monitor=true,width=25})
  assert(contains(a.log,"AUDIO Q1/1 | Encore") and contains(a.log,"Playback stopped") and #a.played==1)

  -- Search terms are literal, blank clears, and zero results cannot play.
  a=run({K("tab"),P("%["),K("enter"),K("enter"),K("tab"),K("backspace"),K("backspace"),
      K("enter"),K("q")},{})
  assert(contains(a.log,"No titles match") and contains(a.log,"2 media") and #a.played==0)

  -- Explicit start advances only after the real movie finishes; no autoplay before Start.
  a=run({K("a"),K("down"),K("a"),K("e"),
      {"key",keys.enter,before=function(_,_,req,plays)assert(#req==0 and #plays==0)end},
      clock({"timer",1},5100),K("space"),K("q"),K("q")},{})
  assert(contains(a.log,"MOVIE Q1/2") and contains(a.log,"AUDIO Q2/2")
    and a.draws>0 and a.samples>0 and #a.requested==0)
  assert(a.closed[media.."film.igsv"]==1 and a.closed[media.."film.dfpwm"]==1
    and a.closed[media.."tone.dfpwm"]==1 and a.palette[colors.red][1]==0.08)
  for _,name in ipairs(a.stopped) do assert(name=="speaker_1","Stopped a speaker this run did not own") end

  -- Previous and next move inside the accepted queue only; stop cancels current buffers.
  a=run({K("a"),K("down"),K("a"),K("e"),K("enter"),K("right"),K("left"),K("right"),K("right"),K("q"),K("q")},{})
  assert(contains(a.log,"Queue finished") and a.closed[media.."film.igsv"]==2 and a.closed[media.."tone.dfpwm"]==2)
  assert(a.cancelled[1] and a.cancelled[2] and a.cancelled[3] and a.cancelled[4])

  -- Pending HTTP response after Next must be closed rather than played or attached to the new item.
  settings({{title="Remote",audioUrl=remote},{title="Local",audio="tone.dfpwm"}})
  local lateClose=0
  a=run({K("a"),K("down"),K("a"),K("e"),K("enter"),K("right"),
      {"http_success",remote,{close=function()lateClose=lateClose+1 end}},
      K("space"),K("q"),K("q")},{})
  assert(#a.requested==1 and lateClose==1 and #a.played==1 and contains(a.log,"AUDIO Q2/2"))

  -- Fast manual skips never queue unbounded concurrent network requests.
  local network,urls={},{}
  local e={K("a")}
  for i=1,5 do
    local url=("https://media.example.org/track-%d.dfpwm"):format(i)
    network[i]={title="Network "..i,audioUrl=url}
    urls[url]=true
    if i>1 then e[#e+1]=K("down");e[#e+1]=K("a") end
  end
  settings(network)
  for _,event in ipairs({K("e"),K("enter"),K("right"),K("right"),K("right"),K("right")}) do e[#e+1]=event end
  lateClose=0
  for i=1,4 do e[#e+1]={"http_success",network[i].audioUrl,{close=function()lateClose=lateClose+1 end}} end
  e[#e+1]=K("q");e[#e+1]=K("q")
  a=run(e,{allowUrls=urls})
  assert(#a.requested==4 and lateClose==4 and #a.played==0 and contains(a.log,"Wait for pending media requests"))

  -- Stop on a failed queued source. Do not broaden sound routing, fall through or try the next item.
  settings({{title="Silent Film",video="film.igsv",audioUrl=remote},{title="Muted Remote",audioUrl=remote}}, "invalid")
  a=run({K("a"),K("down"),K("a"),K("e"),K("enter"),clock({"timer",1},5100),K("q"),K("q")},{})
  assert(#a.played==0 and #a.requested==0 and #a.stopped==0 and a.draws>0
    and contains(a.log,"SILENT MOVIE") and contains(a.log,"speaker"))

  -- Queue repeats and over-cap attempts do not add or start sources.
  local many={}
  for i=1,17 do many[#many+1]={title=("Track %02d"):format(i),audio="tone.dfpwm"} end
  settings(many)
  e={K("a"),K("a")}
  for _=2,17 do e[#e+1]=K("down");e[#e+1]=K("a") end
  e[#e+1]=K("e");e[#e+1]=K("delete");e[#e+1]=K("q");e[#e+1]=K("q")
  a=run(e,{})
  assert(contains(a.log,"Already queued") and contains(a.log,"Queue is full (16)")
    and contains(a.log,"16/16 queued") and contains(a.log,"Removed selected title")
    and #a.played==0 and #a.requested==0 and not next(a.closed))

  -- Save, relaunch and load a playlist without starting audio.
  a=run({K("a"),K("e"),K("l"),K("down"),K("down"),K("enter"),K("down"),K("enter"),K("q"),K("q")},{})
  assert(#a.played==0 and fs.exists("/igs-control-data/playlists.json"))
  a=run({K("e"),K("l"),K("enter"),K("down"),K("down"),K("down"),K("enter"),K("q"),K("q")},{})
  assert(contains(a.log,"Repeat  ON") and contains(a.log,"1/16 queued") and #a.played==0)

  -- Scan must remove the exact missing queue ID and preserve the configuration.
  put(media.."z.remove.dfpwm","fixture",true)
  settings({{title="Temporary",audio="z.remove.dfpwm"}})
  local configExact=readFile(cfg)
  a=run({K("a"),{"key",keys.r,before=function()fs.delete(media.."z.remove.dfpwm")end},K("e"),K("enter"),K("q"),K("q")},{})
  assert(contains(a.log,"Removed missing queue items") and contains(a.log,"Queue is empty")
    and #a.played==0 and #a.requested==0 and readFile(cfg)==configExact)
  print("IGS_MEDIA_QUEUE_PASS")
end

local ok,err=pcall(main)
if not ok then printError("IGS_MEDIA_QUEUE_FAIL "..tostring(err)) end
os.shutdown()
