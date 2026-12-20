-- Copyright © 2026 Infinite Gaming Servers
-- IGS Media Room | local or curator-configured HTTPS media
local name = (...)
if name == "" then name = nil end
local root = fs.getDir(shell.getRunningProgram())
local UI = dofile(fs.combine(root,"lib/panel.lua"))
local screen = UI.open(name)
local cfgPath, mediaPath = "/igs-control-data/media.json", "/igs-control-data/media"
local volume, selection = 0.75, 1
local tracks, visible, byId, speakers, pending, hit = {}, {}, {}, {}, {}, {}
local queue, queueSelection, runIndex = {}, 1, nil
local view, query, draft, symbols = "catalog", "", nil, false
local queueLimit, searchLimit, requestLimit = 16, 64, 4
local report, active, running = "", nil, true
local repeatQueue=false
local speakerProblem
local sampleChunk, byteLimit = 12000, 16*1024*1024 -- 96,000 samples / 2s
local function close(f) if f then pcall(f.close) end end
local function now() return os.epoch("utc")/1000 end
local function ends(s, ext) return s:sub(-#ext) == ext end
local function filename(s, ext)
  if type(s)=="string" and #s<=120 and s:match("^[%w][%w_. %-]*$") and ends(s,ext) then return s end
end
local function url(s, ext)
  if type(s)=="string" and #s<=512 and not s:find("[%c%s]") and ends(s,ext)
      and s:match("^https://[%w%-]+[.%w%-]*/[^?#]+$") then return s end
end

local function limitSelection(index, total)
  return math.max(1,math.min(index,total))
end
local function filter()
  local needle=query:lower()
  visible={}
  for _, t in ipairs(tracks) do
    if needle=="" or t.title:lower():find(needle,1,true) then visible[#visible+1]=t end
  end
  selection=limitSelection(selection,#visible)
end

local function catalog()
  local dirs = {mediaPath}
  for _, path in ipairs(fs.list("/")) do
    if path:match("^disk%d*$") and fs.isDir("/"..path.."/media") then
      dirs[#dirs+1] = "/"..path.."/media"
    end
  end
  local function localPath(file)
    for _, dir in ipairs(dirs) do
      local path = fs.combine(dir,file)
      if fs.exists(path) and not fs.isDir(path) then return path end
    end
  end
  local settings,invalidConfig = {},false
  report,speakerProblem = "",nil
  if fs.exists(cfgPath) then
    local config = fs.open(cfgPath,"r")
    if config then
      local ok, data
      if fs.getSize(cfgPath)<=32768 then
        local readOk, payload=pcall(config.readAll)
        if readOk and type(payload)=="string" and payload:match("^%s*{") then
          -- Preserve explicit JSON nulls: invalid routes must not become automatic discovery.
          ok,data=pcall(textutils.unserializeJSON,payload,{parse_null=true,parse_empty_array=false})
        end
      end
      close(config)
      if ok and type(data)=="table" then settings=data else invalidConfig=true end
    else
      invalidConfig=true
    end
  end
  if type(settings.volume)=="number" then volume=math.max(0,math.min(1,settings.volume)) end
  local selected,explicit = {},settings.speakers~=nil
  if invalidConfig then
    speakerProblem="media.json unreadable; speaker output off"
  elseif explicit then
    local list=settings.speakers
    if type(list)~="table" or #list<1 or #list>32 then
      speakerProblem="Invalid/empty speaker list; audio off"
    else
      for i,n in pairs(list) do
        if type(i)~="number" or i%1~=0 or i<1 or i>#list or type(n)~="string"
            or n=="" or #n>128 or n:find("[%c%s]") or selected[n] then
          speakerProblem="Invalid speaker list; audio off"
          break
        end
        selected[n]=true
      end
    end
  end
  speakers={}
  if not speakerProblem then
    for _, n in ipairs(peripheral.getNames()) do
      if (not explicit or selected[n]) and peripheral.hasType(n,"speaker") then speakers[#speakers+1]=n end
    end
    if explicit and #speakers==0 then speakerProblem="No configured speakers reachable" end
    table.sort(speakers)
  end
  if speakerProblem then report=speakerProblem end
  tracks,byId = {},{}
  local known = {}
  local function add(t)
    if #tracks>=200 then return end
    if not t.audioPath and not t.videoPath and not t.audioUrl and not t.videoUrl then return end
    if t.audioPath then known[t.audioPath]=true end
    if t.videoPath then known[t.videoPath]=true end
    t.id=table.concat({t.title,t.audioPath or "",t.videoPath or "",t.audioUrl or "",t.videoUrl or ""},"\0")
    byId[t.id]=byId[t.id] or t
    tracks[#tracks+1]=t
  end
  if type(settings.tracks)=="table" then
    for _, t in ipairs(settings.tracks) do
      if type(t)=="table" and type(t.title)=="string" and #t.title>0 then
        local a,v=filename(t.audio,".dfpwm"),filename(t.video,".igsv")
        add{title=t.title:gsub("%c"," "):sub(1,80),audioPath=a and localPath(a),videoPath=v and localPath(v),
          audioUrl=url(t.audioUrl,".dfpwm"),videoUrl=url(t.videoUrl,".igsv")}
      end
    end
  end
  for _, dir in ipairs(dirs) do
    if fs.isDir(dir) then
      local files = fs.list(dir)
      table.sort(files)
      -- Pair each movie with its soundtrack before adding standalone audio.
      for _, f in ipairs(files) do
        local p = fs.combine(dir,f)
        if filename(f,".igsv") and not known[p] and not fs.isDir(p) then
          local a=fs.combine(dir,f:sub(1,-6)..".dfpwm")
          add{title=f:sub(1,-6),videoPath=p,audioPath=fs.exists(a) and not fs.isDir(a) and a or nil}
        end
      end
      for _, f in ipairs(files) do
        local p=fs.combine(dir,f)
        if filename(f,".dfpwm") and not known[p] and not fs.isDir(p) then add{title=f:sub(1,-7),audioPath=p} end
      end
    end
  end
  filter()
  -- Do not let a removed/replaced catalog slot silently become another queued title.
  local kept={}
  for _, id in ipairs(queue) do if byId[id] then kept[#kept+1]=id end end
  if #kept~=#queue then
    queue=kept
    local note="Removed missing queue items"
    report=report~="" and (report.." | "..note) or note
  end
  queueSelection=limitSelection(queueSelection,#queue)
end

local function stop(message)
  local s=active
  active=nil
  if s then
    close(s.audio);close(s.video)
    if s.request and pending[s.request] then pending[s.request].s=nil end
    if s.timer then os.cancelTimer(s.timer) end
    for n in pairs(s.owned) do pcall(peripheral.call,n,"stop") end
  end
  report=message or ""
end

local codes = "0123456789abcdef"
local palette = {0xf0f0f0,0xf2b233,0xe57fd8,0x99b2f2,0xdede6c,0x7fcc19,0xf2b2cc,0x4c4c4c,
  0x999999,0x4c99b2,0xb266e5,0x3366cc,0x7f664c,0x57a64e,0xcc4c4c,0x111111}
local function frame(data,s)
  local dw,dh=screen.getSize()
  if s.w>dw or s.h>dh-3 then error("Movie is too big for this monitor",0) end
  local x=math.floor((dw-s.w)/2)+1
  for y=1,s.h do
    local glyph, fg, bg = {}, {}, {}
    for x1=1,s.w do
      local i=((y-1)*s.w+x1-1)*2+1
      local mask, pair=data:byte(i,i+1)
      if mask>31 then error("Invalid movie pixels",0) end
      glyph[x1]=string.char(128+mask)
      local a,b=math.floor(pair/16)+1,pair%16+1
      fg[x1]=codes:sub(a,a);bg[x1]=codes:sub(b,b)
    end
    screen.setCursorPos(x,y+2)
    screen.blit(table.concat(glyph),table.concat(fg),table.concat(bg))
  end
end
local function applyMoviePalette(s)
  if s.restore or not screen.setPaletteColor or not screen.getPaletteColor then return end
  s.restore={}
  for i, rgb in ipairs(palette) do
    local color=2^(i-1)
    s.restore[color]={screen.getPaletteColor(color)}
    screen.setPaletteColor(color,rgb)
  end
end
local function restoreMoviePalette(s)
  if s and s.restore then
    for color,rgb in pairs(s.restore) do pcall(screen.setPaletteColor,color,table.unpack(rgb)) end
    s.restore=nil
  end
end
local function endPlayback(message)
  restoreMoviePalette(active)
  stop(message)
end
local function label(t)
  local class=(t.videoPath or t.videoUrl) and "Film" or "Music"
  local source=(t.videoPath or t.audioPath) and "" or " [net]"
  return class.." | "..t.title..source
end

local function drawSearch(w,h)
  UI.band(screen,2,"Title: "..draft:sub(-math.max(1,w-7)).."_",colors.white,colors.blue)
  local rows=symbols and {"1234567890","-_.&'+!,","()[]?/"} or {"qwertyuiop","asdfghjkl","zxcvbnm"}
  for row, chars in ipairs(rows) do
    for col=1,#chars do
      local l=math.floor((col-1)*w/#chars)+1
      local r=math.floor(col*w/#chars)
      local ch=chars:sub(col,col)
      UI.button(screen,hit,l,row+2,r-l+1,ch,{text=ch})
    end
  end
  UI.footer(screen,hit,{{"ALT","symbols"},{"SPC","space"},{"DEL","erase"},{"CLR","clear_query"},{"OK","apply"},{"BACK","cancel"}})
end

local function draw(full)
  hit={}
  local w,h=screen.getSize()
  if not active or full then UI.clear(screen) end
  UI.title(screen,view=="queue" and "Media Room | Queue" or "Media Room")
  if w<25 or h<6 then UI.band(screen,2,"Use a larger display",colors.orange);return end
  if draft~=nil then drawSearch(w,h);return end
  if active then
    local s=active
    local mode=s.ready and (s.video and (s.audioOff and "SILENT MOVIE" or "MOVIE") or "AUDIO") or "OPENING"
    local queueTag=runIndex and (" Q%d/%d"):format(runIndex,#queue) or ""
    UI.band(screen,2,mode..queueTag.." | "..s.track.title..(s.started and ("  %ds"):format(math.max(0,now()-s.started)) or ""),colors.cyan,colors.gray)
    if s.videoData then frame(s.videoData,s)
    elseif h>5 then
      UI.band(screen,3,("Volume %d%% | %d speaker(s)"):format(math.floor(volume*100),#speakers),colors.lightGray)
      UI.band(screen,4,"Local files are preferred",colors.lightGray)
    end
    if runIndex then
      UI.footer(screen,hit,{{"<Q","queue_prev"},{">Q","queue_next"},{"-V","lower"},{"+V","raise"},{"STOP","stop"},{"BACK","back"}})
    else
      UI.footer(screen,hit,{{"- VOL","lower"},{"+ VOL","raise"},{"STOP","stop"},{"BACK","back"}})
    end
  else
    local inQueue=view=="queue"
    local selected=inQueue and queueSelection or selection
    local summary
    if inQueue then summary=("%d/%d queued | Start here"):format(#queue,queueLimit)
    elseif query~="" then summary=("%d/%d | Find: %s"):format(#visible,#tracks,query)
    else summary=("%d media | %d speakers"):format(#tracks,#speakers) end
    UI.band(screen,2,report~="" and report or summary,colors.cyan,colors.gray)
    local count=h-4
    local offset=math.floor((selected-1)/count)*count
    for row=1,count do
      local i=offset+row
      local t=inQueue and byId[queue[i]] or (not inQueue and visible[i])
      if t then
        if inQueue then
          UI.menuRow(screen,hit,1,row+2,w,i..". "..label(t),{pickQueue=i},i==selected)
        else
          UI.menuRow(screen,hit,1,row+2,w-3,label(t),{play=i},i==selected)
          UI.button(screen,hit,w-2,row+2,3,"+",{add=i})
        end
      elseif row==1 then
        local hint=inQueue and "Queue is empty" or (query~="" and "No titles match" or "Add files to media folder")
        UI.line(screen,3,hint,colors.lightGray)
      end
    end
    if inQueue then
      UI.button(screen,hit,w-8,1,9,"LISTS","lists",true)
      UI.footer(screen,hit,{{"REMOVE","queue_remove"},{"CLEAR","queue_clear"}},h-1)
      UI.footer(screen,hit,{{"<","prev"},{">","next"},{"START","start_queue"},{"BACK","back"}})
    else
      UI.footer(screen,hit,{{"+ QUEUE","add"},{"QUEUE "..#queue,"queue"},{"SCAN","scan"}},h-1)
      UI.footer(screen,hit,{{"<","prev"},{">","next"},{"PLAY","play"},{"FIND","find"},{"BACK","back"}})
    end
  end
end

local function readVideoHeader(s)
  local header=s.video.read(64)
  if not header then error("Movie is empty",0) end
  local prefix = header:match("^([^\n]+)\n")
  local w,h,fps,count
  if prefix then w,h,fps,count=prefix:match("^IGSV1 (%d+) (%d+) (%d+) (%d+)$") end
  w,h,fps,count=tonumber(w),tonumber(h),tonumber(fps),tonumber(count)
  if not count or w<1 or w>80 or h<1 or h>36 or fps<1 or fps>8 or count<1 or (w*h*count*2)>byteLimit then
    error("Invalid or too large IGSV1 movie",0)
  end
  local dw,dh=screen.getSize()
  if not screen.isColor() or not screen.blit then error("Movie needs an advanced monitor or computer",0) end
  if w>dw or h>dh-3 then error(("Movie needs %dx%d characters or lower text scale"):format(w,h+3),0) end
  s.w,s.h,s.fps,s.count,s.index,s.prefix=w,h,fps,count,0,header:sub(#prefix+2)
end

local function mediaRead(s,size)
  local bits,n={},0
  if s.prefix and #s.prefix>0 then
    bits[1]=s.prefix:sub(1,size)
    s.prefix=s.prefix:sub(#bits[1]+1)
    n=#bits[1]
  end
  while n<size do
    local chunk=s.video.read(size-n)
    if not chunk or #chunk==0 then break end
    bits[#bits+1]=chunk;n=n+#chunk
  end
  if n~=size then error("Movie ended before its declared frame count",0) end
  return table.concat(bits)
end

local function fillAudio(s, signal)
  if not s.audio then return end
  if not s.chunk then
    local data=s.audio.read(sampleChunk)
    if not data or #data==0 then close(s.audio);s.audio=nil;return end
    s.bytes=s.bytes+#data
    if s.bytes>byteLimit then error("Audio exceeds the 16 MiB playback limit",0) end
    s.chunk=s.decoder(data);s.wait={}
    for _, n in ipairs(s.speakers) do s.wait[n]=true end
  end
  for n in pairs(s.wait) do
    if not s.blocked[n] or signal==n then
      local ok, sent=pcall(peripheral.call,n,"playAudio",s.chunk,volume)
      if not ok then error("Speaker disconnected: "..n,0) end
      s.blocked[n]=not sent
      if sent then
        s.wait[n]=nil
        s.owned[n]=true
        local at=now()
        s.started=s.started or at
        s.untilAt[n]=math.max(s.untilAt[n] or at,at)+#s.chunk/48000
      end
    end
  end
  if next(s.wait)==nil then s.chunk=nil end
end

local finishCurrent
local function advance()
  local s=active
  if not s.ready then return end
  if not s.started and now()-s.requested>=8 then error("Speaker not ready; stop the other player",0) end
  if s.video and s.started then
    local elapsed=math.max(0,now()-s.started)
    local i=math.min(s.count,math.floor(elapsed*s.fps)+1)
    -- If the server hitches, skip stale frames on seekable files; cap streamed work per event.
    if i>s.index+1 and s.video.seek then
      local skip=(i-s.index-1)*s.w*s.h*2
      if #s.prefix>=skip then s.prefix=s.prefix:sub(skip+1)
      else
        assert(s.video.seek("cur",skip-#s.prefix),"Movie seek failed")
        s.prefix=""
      end
      s.index=i-1
    elseif i>s.index+6 then i=s.index+6 end
    while s.index<i do s.videoData=mediaRead(s,s.w*s.h*2);s.index=s.index+1 end
    if elapsed>=s.count/s.fps then finishCurrent("Movie finished");return end
  elseif not s.video and not s.audio then
    local last=0
    for _, finish in pairs(s.untilAt) do last=math.max(last,finish) end
    if now()>=last then finishCurrent("Audio finished");return end
  end
  if active==s then
    s.timer=os.startTimer(s.video and (1/s.fps) or 0.25)
  end
end

local function start(s)
  if not s.video and not s.audio then error("Nothing to play",0) end
  if s.video then readVideoHeader(s);applyMoviePalette(s) end
  if not s.audio then
    s.audioOff=s.video~=nil
    s.started=now()
  else
    s.decoder=require("cc.audio.dfpwm").make_decoder()
    fillAudio(s)
    if not s.audio and not s.started then
      if not s.video then error("Audio file is empty",0) end
      s.audioOff=true
      s.started=now()
    end
  end
  s.requested=now()
  s.ready=true
  advance()
end

local function openNext(s)
  while #s.sources>0 do
    local source=table.remove(s.sources,1)
    if source.path then
      local h,err=fs.open(source.path,"rb")
      if h then
        s[source.kind]=h
      elseif not source.url then
        error("Media unavailable: "..tostring(err or source.path),0)
      end
    end
    if not s[source.kind] and source.url then
      if not http or not http.request then error("HTTP disabled; use a local copy",0) end
      if pending[source.url] then error("Wait for the previous request to finish",0) end
      local count=0
      for _ in pairs(pending) do count=count+1 end
      if count>=requestLimit then error("Wait for pending media requests",0) end
      local ok,err=http.request{url=source.url,binary=true,redirect=false,timeout=8}
      if not ok then
        if source.kind=="video" or not s.video then error("Media request failed; use a local copy: "..tostring(err),0) end
      else
        s.request=source.url
        pending[source.url]={s=s,kind=source.kind};return
      end
    end
  end
  start(s)
end

local function playTrack(t)
  endPlayback()
  local s={track=t,sources={},owned={},blocked={},untilAt={},speakers=speakers,bytes=0}
  active=s
  if t.videoPath or t.videoUrl then s.sources[#s.sources+1]={kind="video",path=t.videoPath,url=t.videoUrl} end
  if t.audioPath or t.audioUrl then
    if #s.speakers>0 then
      s.sources[#s.sources+1]={kind="audio",path=t.audioPath,url=t.audioUrl}
    elseif #s.sources==0 then
      error(speakerProblem or "Connect a speaker or check media.json",0)
    else
      s.audioOff=true
    end
  end
  openNext(s)
end

local function abort(message)
  runIndex=nil
  endPlayback(message)
end

local function playCatalog(i)
  local t=visible[i]
  if not t then return end
  selection=i
  runIndex=nil
  playTrack(t)
end

local function playQueued(i)
  local t=byId[queue[i]]
  if not t then abort("Queue item is unavailable");return end
  runIndex,queueSelection=i,i
  playTrack(t)
end

finishCurrent=function(message)
  if runIndex and queue[runIndex+1] then playQueued(runIndex+1)
  elseif runIndex and repeatQueue and #queue>0 then playQueued(1)
  else abort(runIndex and "Queue finished" or message) end
  draw(true)
end

local function addToQueue(i)
  local t=visible[i]
  if not t then report="No title selected";return end
  selection=i
  for _, id in ipairs(queue) do
    if id==t.id then report="Already queued: "..t.title;return end
  end
  if #queue>=queueLimit then report=("Queue is full (%d)"):format(queueLimit);return end
  queue[#queue+1]=t.id
  report="Queued: "..t.title
end

local function searchAction(action)
  if type(action)=="table" then
    draft=(draft..action.text:gsub("%c","")):sub(1,searchLimit)
  elseif action=="symbols" then symbols=not symbols
  elseif action=="space" then draft=(draft.." "):sub(1,searchLimit)
  elseif action=="erase" then draft=draft:sub(1,-2)
  elseif action=="clear_query" then draft=""
  elseif action=="cancel" then draft=nil
  elseif action=="apply" then
    query=draft:match("^%s*(.-)%s*$")
    draft=nil
    selection=1
    report=""
    filter()
  end
end

local function playlists()
  local store=dofile(fs.combine(root,"lib/state.lua"))
  local path="/igs-control-data/playlists.json"
  local lists=assert(store.read(path))
  local menu=dofile(fs.combine(root,"lib/console.lua"))(UI,screen,name)
  menu.push("Playlists",function(row)
    row("Repeat  "..(repeatQueue and "ON" or "OFF"),function() repeatQueue=not repeatQueue end)
    row("Shuffle",function()
      for i=#queue,2,-1 do local j=math.random(i);queue[i],queue[j]=queue[j],queue[i] end
      queueSelection=1;menu.done=true
    end)
    for i=1,5 do
      local key="List "..i
      row("Save  /  "..key,function()
        menu.confirm("Save "..key,function() lists[key]=queue;store.write(path,lists);menu.done=true end)
      end)
      if lists[key] then
        row("Load  /  "..key,function()
          local saved=lists[key]
          assert(#saved<=queueLimit,"List too long")
          for _,id in ipairs(saved) do assert(byId[id],"Missing media. Rescan first") end
          queue,queueSelection=saved,1
          menu.done=true
        end)
      end
    end
    row("Import titles",function()
      local requested=assert(store.read("/igs-control-data/playlist-import.json"))
      assert(#requested>0 and #requested<=queueLimit,"Import 1 to 16 titles")
      local imported,used={},{}
      for _,title in ipairs(requested) do
        local id
        for _,t in ipairs(tracks) do if t.title==title then assert(not id,"Ambiguous title");id=t.id end end
        assert(id and not used[id],"Missing or repeated title")
        used[id]=true;imported[#imported+1]=id
      end
      menu.confirm("Replace queue",function() queue,queueSelection=imported,1;menu.done=true end)
    end)
    for _,speaker in ipairs({table.unpack(speakers)}) do
      row("Mute "..speaker.." this session",function()
        for i,n in ipairs(speakers) do if n==speaker then table.remove(speakers,i);break end end
      end)
    end
  end)
  while not menu.done do
    menu.draw()
    local ev,a,b,c=os.pullEvent()
    if ev=="peripheral_detach" and a==name then running=false;return end
    local ok,err=pcall(menu.event,ev,a,b,c)
    if not ok then menu.message=tostring(err) end
  end
end
local function event(e,a,b,c)
  if e=="terminate" or e=="peripheral_detach" and name and a==name then running=false;return end
  if e=="http_success" or e=="http_failure" then
    local req=pending[a]
    if req then
      pending[a]=nil
      local response=e=="http_success" and b or c
      if not req.s or active~=req.s then close(response);return end
      active.request=nil
      if e=="http_success" and response.getResponseCode()==200 then
        active[req.kind]=response
      else
        close(response)
        if req.kind=="video" or not active.video then error("Media server unavailable; use a local copy",0) end
      end
      openNext(active)
      draw(true)
    end
    return
  end
  if active then
    if e=="speaker_audio_empty" and active.ready and active.audio then fillAudio(active,a) end
    if e=="peripheral_detach" and (active.audio or active.owned[a]) then
      for _, n in ipairs(active.speakers) do
        if n==a then error("Speaker disconnected; reconnect and scan",0) end
      end
    end
    if e=="timer" and a==active.timer then
      local current=active
      active.timer=nil
      advance()
      if active==current and (current.video or now()-(current.lastDraw or 0)>=1) then
        current.lastDraw=now();draw(false)
      end
      return
    end
  end
  if e=="disk" or e=="disk_eject" or e=="peripheral" or e=="peripheral_detach" then
    if not active then catalog();draw(true) end
    return
  end
  if e=="term_resize" or (e=="monitor_resize" and a==name) then draw(true);return end
  local action
  if (name and e=="monitor_touch" and a==name) or (not name and e=="mouse_click") then
    action=UI.hit(hit,b,c)
  elseif draft~=nil then
    if (e=="char" or e=="paste") and type(a)=="string" then action={text=a:sub(1,searchLimit)}
    elseif e=="key" then
      if a==keys.enter then action="apply"
      elseif a==keys.escape then action="cancel"
      elseif a==keys.backspace then action="erase" end
    end
  elseif e=="key" then
    if a==keys.q then action="back"
    elseif a==keys.up then action="prev"
    elseif a==keys.down then action="next"
    elseif a==keys.enter then action=view=="queue" and "start_queue" or "play"
    elseif a==keys.space then action="stop"
    elseif a==keys.r then action="scan"
    elseif a==keys.tab then action="find"
    elseif a==keys.a then action="add"
    elseif a==keys.l and view=="queue" then action="lists"
    elseif a==keys.e then action="queue"
    elseif a==keys.delete then action="queue_remove"
    elseif a==keys.left then action="queue_prev"
    elseif a==keys.right then action="queue_next" end
  end
  if draft~=nil then
    if action then searchAction(action);draw(true) end
    return
  end
  if action=="back" then
    if view=="queue" and not active then view="catalog";report="" else running=false end
  elseif action=="stop" and active then abort("Playback stopped")
  elseif action=="lower" then volume=math.max(0,volume-0.1)
  elseif action=="raise" then volume=math.min(1,volume+0.1)
  elseif active and runIndex and action=="queue_prev" then
    if runIndex>1 then playQueued(runIndex-1) end
  elseif active and runIndex and action=="queue_next" then
    if queue[runIndex+1] then playQueued(runIndex+1) else abort("Queue finished") end
  elseif not active then
    local delta=action=="prev" and -1 or (action=="next" and 1 or 0)
    if action=="scan" then catalog()
    elseif action=="queue" then view="queue";report=""
    elseif view=="queue" then
      if action=="lists" then playlists()
      elseif delta~=0 then queueSelection=limitSelection(queueSelection+delta,#queue);report=""
      elseif action=="start_queue" then
        if #queue>0 then playQueued(queueSelection) else report="Queue is empty" end
      elseif action=="queue_remove" and queue[queueSelection] then
        table.remove(queue,queueSelection)
        queueSelection=limitSelection(queueSelection,#queue)
        report="Removed selected title"
      elseif action=="queue_clear" then queue={};queueSelection=1;report="Queue cleared"
      elseif type(action)=="table" and action.pickQueue then queueSelection=action.pickQueue;report="" end
    elseif delta~=0 then selection=limitSelection(selection+delta,#visible);report=""
    elseif action=="find" then draft=query;symbols=false
    elseif action=="play" then playCatalog(selection)
    elseif action=="add" then addToQueue(selection)
    elseif type(action)=="table" then
      if action.add then addToQueue(action.add)
      elseif action.play then playCatalog(action.play) end
    end
  end
  if action then draw(true) end
end

local ok,err=pcall(function()
  catalog();draw(true)
  while running do
    local evt={os.pullEventRaw()}
    local success,problem=pcall(event,table.unpack(evt,1,4))
    if not success then abort(tostring(problem));draw(true) end
  end
end)
endPlayback()
pcall(UI.clear,screen)
if not ok then error(err,0) end
