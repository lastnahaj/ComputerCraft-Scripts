-- Untrusted discovery hints, paired challenge/response telemetry, no command channel.
local M={protocol="igs.factory.v1",ttl=25000}
local function valid(s,n)
  return type(s)=="string" and #s>0 and #s<=n and not s:find("%c")
end
local function id(n)
  return type(n)=="number" and n>=0 and n<=2147483647 and n%1==0
end
function M.create(me,cfg,keys,mac,session)
  assert(id(me) and valid(cfg.name,32) and valid(cfg.group,32) and id(cfg.hub),"Check network identity")
  local state={id=me,peers={},seen={},pending={},hub=cfg.hub,owners={},bindings={},rejected=0}
  local count,seq=0,0
  local unique={}
  for n,p in pairs(keys) do
    assert(id(tonumber(n)) and tostring(tonumber(n))==n and type(p.key)=="string"
      and #p.key==64 and p.key:match("^%x+$"),"Invalid pairing")
    assert(not unique[p.key] and tonumber(n)~=me,"Choose a unique pairing key for each peer")
    unique[p.key]=true
    count=count+1
  end
  assert(count<=16,"16 peers maximum")
  for _,b in ipairs(cfg.bindings or {}) do
    assert(valid(b.name,48) and valid(b.resource,144) and not state.bindings[b.resource],"Invalid resource binding")
    state.bindings[b.resource]=b.name
  end
  for i,b in ipairs(cfg.owners or {}) do
    assert(i<=32 and id(b.computer) and valid(b.name,48) and not state.owners[b.name],"Invalid resource owner")
    state.owners[b.name]=b.computer
  end
  local function sign(from,to,body)
    local p=keys[tostring(from==me and to or from)]
    return mac(p.key,M.protocol.."|"..from.."|"..to.."|"..body)
  end
  local function packet(to,data)
    local body=textutils.serializeJSON(data)
    assert(#body<=4096,"Telemetry too large")
    return {body=body,tag=sign(me,to,body)}
  end
  function state.poll(now,send)
    state.tick=now
    for n,t in pairs(state.seen) do if t+60000<now then state.seen[n]=nil end end
    for n in pairs(keys) do
      local to=tonumber(n)
      seq=seq+1
      local token=session.."-"..seq
      state.pending[to]={token=token,time=now}
      send(to,packet(to,{ask=token}))
    end
  end
  function state.receive(from,msg,now,summary,send)
    if not id(from) or from==me then return false end
    if msg=="discover" then
      local size=0
      for _ in pairs(state.seen) do size=size+1 end
      if size<32 or state.seen[from] then state.seen[from]=now end
      return false
    end
    local p=keys[tostring(from)]
    if not p or type(msg)~="table" or not valid(msg.body,4096) or not valid(msg.tag,64) or #msg.tag~=64 then return false end
    local expected=sign(from,me,msg.body)
    local diff=0
    for i=1,64 do diff=bit32.bor(diff,bit32.bxor(expected:byte(i),msg.tag:byte(i))) end
    if diff~=0 then state.rejected=state.rejected+1;return false end
    local ok,data=pcall(textutils.unserializeJSON,msg.body)
    if not ok or type(data)~="table" then return false end
    if valid(data.ask,60) and data.ask:match("^%d+%-%d+$") then
      if p.last and now-p.last<2000 then return false end
      p.last=now
      local report={reply=data.ask,name=cfg.name,group=cfg.group,version="0.8.0"}
      if p.share==true then report.summary=summary end
      if me==cfg.hub and p.grant==true and now>=(state.holdUntil or 0) then
        report.grants={}
        for resource,owner in pairs(state.owners) do if owner==from then report.grants[resource]=true end end
      end
      send(from,packet(from,report))
      return true
    end
    local pending=state.pending[from]
    if not pending or data.reply~=pending.token or now<pending.time or now-pending.time>10000
      or not valid(data.name,32) or not valid(data.group,32) or not valid(data.version,16) then return false end
    state.pending[from]=nil
    local summary=type(data.summary)=="table" and data.summary or {}
    local peer={name=data.name,group=data.group,version=data.version,time=pending.time,
      summary=valid(summary.line,160) and summary.line or "Private",alarm=valid(summary.alarm,80) and summary.alarm or nil}
    if from==cfg.hub and data.version=="0.8.0" and type(data.grants)=="table" then peer.grants=data.grants end
    state.peers[from]=peer
    return true
  end
  return state
end
return M
