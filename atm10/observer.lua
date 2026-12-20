-- Headless machine and inspection observer. Tasks require individual opt-in.
assert(IGS_SERVICE,"Enable operations in Services")
local root=fs.getDir(shell.getRunningProgram())
local function lib(n) return dofile(fs.combine(root,"lib/"..n..".lua")) end
local S,U,P=lib("state"),lib("panel"),lib("plant")
local ctx={ui=U,store=S,storage=lib("storage"),guard=lib("write-guard"),config=lib("config"),group=IGS_AUTOMATION_GROUP}
U.loop("Operations",nil,function()
  local cfg=assert(ctx.config.read("/igs-control-data/connected.json"))
  local now=os.epoch("utc")
  P.observe(S,U,cfg,assert(S.read("/igs-control-data/factory.json")),now)
  P.schedule(ctx,cfg,now)
  if cfg.oritech then P.observatory(S,U,cfg.oritech,now) end
  return {{"Monitoring "..#(cfg.machines or {}).." machines"}}
end,15)
