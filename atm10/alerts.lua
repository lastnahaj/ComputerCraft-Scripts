-- IGS Control Suite | configurable factory alert panel
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/alerts.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local storage=dofile(fs.combine(root,"lib/storage.lua"))
local states={}
local pending={}
local nextMessage=0

local function evaluate(rule,cache)
  local name=rule.peripheral
  if type(name)~="string" or name=="" then return nil,"Set peripheral name" end
  if rule.kind=="disconnect" then return not peripheral.isPresent(name) end
  if not peripheral.isPresent(name) then return nil,"Peripheral disconnected" end

  if rule.kind=="scada" then
    if not config.side(rule.side) or not peripheral.hasType(name,"redstone_relay") then
      return nil,"Set a relay face"
    end
    local value=UI.call(name,"getInput",rule.side)
    if type(value)=="boolean" then return value end
    return nil,"Signal unavailable"
  end

  if rule.kind~="stock" and rule.kind~="power" then return nil,"Unknown rule type" end
  if not config.amount(rule.minimum) or rule.minimum<1 then return nil,"Set a positive minimum" end
  if rule.kind=="stock" then
    if not config.item(rule.item) then return nil,"Set an item ID" end
    if not cache[name] then cache[name]={storage.snapshot(UI,name)} end
    local snapshot=cache[name][1]
    if not snapshot then return nil,cache[name][2] end
    local count=snapshot[rule.item] or 0
    return count<rule.minimum,UI.value(count).." / "..UI.value(rule.minimum)
  end

  local method=peripheral.hasType(name,"energy_detector") and "getTransferRate" or "getEnergy"
  local energy=UI.call(name,method)
  if type(energy)~="number" or energy~=energy or energy<0 or energy>=math.huge then
    return nil,"Power sample unavailable"
  end
  local unit=method=="getTransferRate" and " FE/t" or " native"
  return energy<rule.minimum,UI.value(energy).." / "..UI.value(rule.minimum)..unit
end

local function notify(chat,messages,now)
  if type(chat)~="table" or chat.enabled~=true then return "Chat disabled" end
  if type(chat.peripheral)~="string" or type(chat.player)~="string" or not chat.player:match("^[%w_]+$") then
    return "Set Chat Box and recipient name"
  end
  if not peripheral.hasType(chat.peripheral,"chat_box") and not peripheral.hasType(chat.peripheral,"chatBox") then
    return "Chat Box unavailable"
  end
  if #messages==0 or now<nextMessage then return "Chat enabled" end
  nextMessage=now+30000
  local message, sent = "Active: ", {}
  for _,label in ipairs(messages) do
    local entry=(#sent>0 and ", " or "")..label
    if #message+#entry>200 then break end
    message=message..entry
    sent[#sent+1]=label
  end
  local methods=UI.methods(chat.peripheral)
  local ok
  if methods.sendMessageToPlayer then
    ok=UI.call(chat.peripheral,"sendMessageToPlayer",message,chat.player,"IGS")
  elseif methods.sendMessage and chat.api=="options" then
    ok=UI.call(chat.peripheral,"sendMessage",message,{player=chat.player,prefix="IGS"})
  end
  if ok~=true then return "Chat send unavailable or rejected" end
  for _,label in ipairs(sent) do pending[label]=nil end
  return "Chat sent"
end

local function collect()
  local settings,problem=config.read(path)
  if not settings then return {UI.heading("Alert setup"),{problem,colors.orange}} end
  if type(settings.rules)~="table" or #settings.rules==0 or #settings.rules>64 then
    return {{"Configure between 1 and 64 alert rules",colors.orange}}
  end
  local labels={}
  for _,rule in ipairs(settings.rules) do
    if type(rule)~="table" or type(rule.label)~="string" or rule.label=="" or #rule.label>48 or labels[rule.label] then
      return {{"Rules need unique labels of 1 to 48 characters",colors.orange}}
    end
    labels[rule.label]=true
  end
  local cache,rows,messages={}, {UI.heading("Factory rules")}, {}
  local activeCount=0
  for _,rule in ipairs(settings.rules) do
    local active,detail=evaluate(rule,cache)
    if active==true then
      activeCount=activeCount+1
      if states[rule.label]~=true then pending[rule.label]=true end
      if pending[rule.label] then messages[#messages+1]=rule.label end
    elseif active==false then pending[rule.label]=nil end
    if active~=nil then states[rule.label]=active end
    local status=active==nil and "Unknown" or active and "ALERT" or "Clear"
    local color=active==nil and colors.orange or active and colors.red or colors.lightGray
    rows[#rows+1]=UI.row(rule.label,status..(detail and " | "..detail or ""),color)
  end
  for label in pairs(states) do
    if not labels[label] then states[label],pending[label]=nil,nil end
  end
  if type(settings.chat)~="table" or settings.chat.enabled~=true then pending={} end
  rows[#rows+1]=UI.row("Notifications",notify(settings.chat,messages,os.epoch("utc")))
  rows[#rows+1]=UI.metric("Active alerts",activeCount,activeCount>0 and colors.red or colors.cyan)
  return rows
end

UI.loop("Factory Alerts",monitor,collect,15,{status="Alert panel"})
