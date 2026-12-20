local root=fs.getDir(shell.getRunningProgram())
local function lib(k) return dofile(fs.combine(root,"lib/"..k..".lua")) end
local S,N,R=lib("state"),lib("network"),lib("registry")
local path="/igs-control-data/"
assert(IGS_SERVICE,"Enable Network in Services")
local cfg=assert(S.read(path.."network.json"))
assert(cfg.enabled==true and peripheral.hasType(cfg.modem,"modem"),"Enable network and check modem")
local keys=assert(S.read(path.."pairings.json"))
local sequence=path.."network-sequence.json"
local generation=math.max(os.epoch("utc"),(assert(S.read(sequence)).value or 0)+1)
S.write(sequence,{value=generation})
local net=N.create(os.getComputerID(),cfg,keys,lib("auth"),("%.0f"):format(generation))
-- After a hub restart let every previously issued grant expire before reassignment.
if net.id==net.hub then net.holdUntil=os.epoch("utc")+35000 end
if not rednet.isOpen(cfg.modem) then rednet.open(cfg.modem);os._igsOpenedModem=cfg.modem end
local function send(to,msg) rednet.send(to,msg,N.protocol) end
local function loop()
  os._igsNetwork=net
  local timer,summary,received,alarms=nil,{},0,{}
  while true do
    local now=os.epoch("utc")
    if not timer then
      assert(peripheral.hasType(cfg.modem,"modem") and rednet.isOpen(cfg.modem),"Modem lost")
      local a=assert(S.read(path.."alert-history.json"))
      local alarm,n,workers=nil,0,0
      for label,active in pairs(a.states or {}) do if active then n=n+1;alarm=tostring(label):sub(1,80) end end
      for _,worker in pairs(os._igsServices or {}) do if worker.phase=="running" then workers=workers+1 end end
      summary={line=("%d devices / %d workers / %d alerts"):format(#R.scan(),workers,n),alarm=alarm}
      rednet.broadcast("discover",N.protocol)
      net.poll(now,send)
      IGS_SERVICE_SAMPLE({{summary.line}},10)
      timer=os.startTimer(10)
      received=0
    end
    local ev,from,msg,protocol=os.pullEvent()
    if ev=="timer" and from==timer then timer=nil
    elseif ev=="rednet_message" and protocol==N.protocol and received<96 then
      received=received+1
      if net.receive(from,msg,os.epoch("utc"),summary,send) then
        local p=net.peers[from]
        if p and p.alarm~=alarms[from] then
          S.log("Peer "..from,p.alarm or "Alarm cleared")
          alarms[from]=p.alarm
        end
      end
    end
  end
end
local ok,why=pcall(loop)
os._igsNetwork=nil
if not ok then error(why,0) end
