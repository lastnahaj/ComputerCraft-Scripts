-- Run alongside a turtle job in a separate tab or parallel task.
local receiver,modem,path=...
assert(turtle,"Run the telemetry agent on a turtle")
local root=fs.getDir(fs.getDir(shell.getRunningProgram()))
local fleet=dofile(fs.combine(root,"fleet/protocol.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
receiver=tonumber(receiver)
assert(fleet.whole(receiver,2147483647),"Usage: agent <monitor computer ID> <modem> [job file]")
path=path or "/igs-control-data/turtle-job.json"
local close=fleet.open(modem)

local function transmit()
  local slots,items=0,0
  for i=1,16 do
    local n=turtle.getItemCount(i)
    if n>0 then slots=slots+1;items=items+n end
  end
  local job=config.read(path)
  local location=job and job.location
  if job and job.gps and gps then
    local x,y,z=gps.locate(2)
    location=x and ("GPS %.1f %.1f %.1f"):format(x,y,z) or "GPS unavailable"
  end
  local message=fleet.decode({
    items=items,
    version=1,
    slots=slots,
    fuel=turtle.getFuelLevel(),
    job=job and job.label,
    location=location,
    progress=job and job.progress,
  })
  if message then
    message.version=1
    if not rednet.send(receiver,message,fleet.protocol) then printError("Telemetry not sent") end
  end
end

local ok,err=pcall(function()
  while true do
    transmit()
    sleep(fleet.interval)
  end
end)
pcall(close)
if not ok then error(err,0) end
