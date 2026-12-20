-- IGS same-computer automation ownership. Copyright © 2026 Infinite Gaming Servers.
-- This coordinates cooperating IGS Lua programs, not Minecraft permissions.
local M={}
local slot="_igsAutomationOwners"
local maximum=32

function M.new(label,group,id)
  local owner={label=label,group=group,id=id}
  if group then group.owners[owner]=true end
  return owner
end

function M.group()
  return {owners={}}
end

function M.equipment(kind,name)
  if type(name)=="string" and #name>0 and #name<=128 and not name:find("[%z\1-\31\127]") then
    return kind..":"..name
  end
end

local function registry()
  if not os[slot] then os[slot]={} end
  return os[slot]
end

-- Optional local allowlist. Each computer must carry its own assignment.
local function read(name)
  local path="/igs-control-data/"..name..".json"
  if not fs.exists(path) then path=path..".previous" end
  if not fs.exists(path) then return {} end
  local f=fs.open(path,"r")
  if not f then return end
  local ok,body=pcall(f.readAll)
  f.close()
  if not ok then return end
  local parsed,data=pcall(textutils.unserializeJSON,body)
  if parsed and type(data)=="table" then return data end
end
function M.allowed(keys)
  if not fs or not fs.exists then return true end
  if fs.exists("/igs-control-data/safe-mode") then return nil,"Factory Safe Mode" end
  local cfg=read("network")
  if not cfg or next(cfg) and type(cfg.coordinate)~="boolean" then return nil,"Invalid network policy" end
  if cfg.coordinate==true then
    local net=os._igsNetwork
    local now=os.epoch("utc")
    if not cfg.enabled or not net or not net.tick or now<net.tick or now-net.tick>25000
      or net.hub~=cfg.hub or now<(net.holdUntil or 0) then return nil,"Owner service unavailable" end
    local hub=net.peers[net.hub]
    for _,key in ipairs(keys) do
      if not key:match("^ledger:") then
        local resource=net.bindings[key]
        local localHub=net.id==net.hub
        local allowed=resource and ((localHub and net.owners[resource]==net.id) or
          (not localHub and hub and hub.grants and hub.grants[resource]==true and now>=hub.time and now-hub.time<=25000))
        if not allowed then return nil,"Unverified owner: "..key end
      end
    end
  end
  return true
end
function M.check(owner)
  assert(owner and owner.keys and owner.inFlight,"Missing write guard")
  assert(M.allowed(owner.keys))
end
function M.reconcile(key)
  local owner=(os[slot] or {})[key]
  assert(not os._igsServices and owner and owner.uncertain and owner.closed and
    fs.exists("/igs-control-data/safe-mode"),"Stop workers and enable Safe Mode")
  owner.uncertain,owner.inFlight=false,false
  M.release(owner)
end
local function authorized(keys)
  local allowed,why=M.allowed(keys)
  if not allowed then return nil,why end
  if fs and fs.exists then
    local manual=read("dispatch")
    if not manual then return nil,"Invalid dispatch ledger" end
    local function conflict(p)
      if not p then return end
      for _,k in ipairs(keys) do
        if k=="inventory:"..tostring(p.source) or k=="inventory:"..tostring(p.destination)
          or not p.destination and k=="craft:"..p.source then return true end
      end
    end
    if conflict(manual.pending) then return nil,"Review previous dispatch" end
    for _,p in ipairs(manual.holds or {}) do if conflict(p) then return nil,"Review previous dispatch" end end
  end
  local path="/igs-control-data/operations.json"
  if not fs or not fs.exists then return true end
  if not fs.exists(path) then path=path..".previous" end
  if not fs.exists(path) then return true end
  local file=fs.open(path,"r")
  if not file then return nil,"Cannot read device assignments" end
  local ok,data=pcall(file.readAll)
  file.close()
  local options=ok and textutils.unserializeJSON(data)
  if type(options)~="table" or type(options.devices)~="table" then return nil,"Invalid device assignments" end
  for _,key in ipairs(keys) do
    local name=key:match("^craft:(.+)") or key:match("^inventory:(.+)")
    local info=options.devices[name]
    if info and info.writer~=nil and info.writer~=os.getComputerID() then
      return nil,name.." assigned to computer "..tostring(info.writer)
    end
  end
  return true
end

function M.claim(owner,...)
  if owner.closed or owner.group and owner.group.closing then return nil,"Writer is stopping" end
  if owner.uncertain then return nil,"Write interrupted; reconcile before rebooting this computer" end
  if owner.blocked then return nil,owner.blocked end
  local keys,seen={},{}
  for i=1,select("#",...) do
    local key=select(i,...)
    if type(key)~="string" then return nil,"Use an exact peripheral name for live writes" end
    if not seen[key] then keys[#keys+1]=key;seen[key]=true end
  end
  if #keys==0 then return nil,"No write resources configured" end
  table.sort(keys)
  if owner.keys then
    local allowed,reason=authorized(keys)
    if not allowed then return nil,reason end
    if #keys~=#owner.keys then return nil,"Write targets changed; stop and restart this app" end
    for i,key in ipairs(keys) do
      if owner.keys[i]~=key then return nil,"Write targets changed; stop and restart this app" end
    end
    return true
  end
  local ok,why=authorized(keys)
  if not ok then return nil,why end
  local held=registry()
  local count=0
  for _ in pairs(held) do count=count+1 end
  if count+#keys>maximum then return nil,"Too many local write resources; stop an unused writer" end
  -- No calls that can yield between checking all resources and claiming them.
  for _,key in ipairs(keys) do
    local other=held[key]
    if other then
      local action=other.uncertain and "Reconcile before reboot; then restart" or "Stop it, then restart this app"
      owner.blocked=("Writer blocked: %s has %s. %s."):format(other.label,key:sub(1,46),action)
      return nil,owner.blocked
    end
  end
  owner.keys=keys
  for _,key in ipairs(keys) do held[key]=owner end
  return true
end

function M.release(owner)
  if owner.inFlight then owner.uncertain=true end
  if owner.uncertain or not owner.keys then return end
  local held=registry()
  for _,key in ipairs(owner.keys) do
    if held[key]==owner then held[key]=nil end
  end
  owner.keys=nil
  if not next(held) then os[slot]=nil end
end

function M.finish(owner)
  M.release(owner)
  owner.closed=true
  if owner.group then owner.group.owners[owner]=nil end
end

function M.finishGroup(group,id)
  for owner in pairs(group.owners) do
    if not id or owner.id==id then M.finish(owner) end
  end
end

function M.inFlight(group)
  for owner in pairs(group.owners) do
    if owner.inFlight then return true end
  end
  return false
end

function M.interrupted(owner,err)
  if type(err)=="string" and (err=="Terminated" or err:match(": Terminated$")) then owner.uncertain=true end
end

function M.run(owner,fn,...)
  if not owner.keys or owner.closed or owner.uncertain or owner.group and owner.group.closing then
    return false,"Writer is not available"
  end
  assert(not owner.inFlight,"Overlapping cycle in one writer")
  local allowed,why=authorized(owner.keys)
  if not allowed then return false,why end
  owner.inFlight=true
  local result=table.pack(pcall(fn,...))
  owner.inFlight=false
  if not result[1] then M.interrupted(owner,result[2]) end
  return table.unpack(result,1,result.n)
end

function M.status()
  local lines={}
  for key,owner in pairs(os[slot] or {}) do
    lines[#lines+1]=(owner.uncertain and "Review before reboot: " or "Local writer: ")..key.." | "..owner.label
  end
  table.sort(lines)
  return lines
end
return M
