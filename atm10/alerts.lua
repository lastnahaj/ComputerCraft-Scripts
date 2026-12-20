-- IGS Control Suite | configurable factory alert panel
local monitor,path=...
if monitor=="" then monitor=nil end
path=path or "/igs-control-data/alerts.json"
local root=fs.getDir(shell.getRunningProgram())
local UI=dofile(fs.combine(root,"lib/panel.lua"))
local config=dofile(fs.combine(root,"lib/config.lua"))
local storage=dofile(fs.combine(root,"lib/storage.lua"))
local store=dofile(fs.combine(root,"lib/state.lua"))
local journalPath=fs.combine(fs.getDir(path),"alert-history.json")
local service=not IGS_SERVICE and os._igsServices and os._igsServices.alerts
local journal, journalError
local states,events,pending,since={},{},{},{}
local nextMessage=0
local waiting,repeated,critical={},{},{}
local limit=store.limit and store.limit('eventLimit',128,512) or 128
local dirty,showHistory=false,false
local currentRows={}
local function loadJournal()
  local data,err=store.read(journalPath)
  if data and (data.states==nil or type(data.states)=="table") and (data.events==nil or type(data.events)=="table") then
    return data
  end
  return nil,err or "Invalid alert history"
end
if not service then
  journal,journalError=loadJournal()
  if journal then
    states,events=journal.states or {},journal.events or {}
    pending,since=journal.pending or {},journal.since or {}
    repeated,critical=journal.repeated or {},journal.critical or {}
    nextMessage=tonumber(journal.nextMessage) or 0
    if type(pending)~="table" or type(since)~="table" then error("Invalid alert queue") end
  end
end

local function record(label,active,now,detail,severity)
  if states[label]~=active and (active or states[label]==true) then
    events[#events+1]={label=label,active=active,time=now,detail=detail,severity=severity}
    since[label]=active and now or nil
    while #events>limit do table.remove(events,1) end
    dirty=true
  end
  if states[label]==nil then dirty=true end
  states[label]=active
end

local function historyRows()
  local data,err=loadJournal()
  if err then return {{err,colors.orange}} end
  local rows={UI.heading("Recent alert changes (UTC)")}
  local entries=data.events or {}
  for i=#entries,1,-1 do
    local event=entries[i]
    if type(event)=="table" and type(event.time)=="number" and type(event.label)=="string" then
      local time=os.date("!%m-%d %H:%M",event.time/1000)
      rows[#rows+1]=UI.row(time.." "..event.label,event.active and "TRIGGERED" or "CLEARED",
        event.active and colors.red or colors.lime)
    end
  end
  if #rows==1 then rows[2]={"No alert changes recorded",colors.lightGray} end
  return rows
end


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

  if rule.kind~="chemical" and rule.kind~="stock" and rule.kind~="power" and rule.kind~="fluid" then return nil,"Unknown rule type" end
  if not config.amount(rule.minimum) or rule.minimum<1 then return nil,"Set a positive minimum" end
  if rule.kind=="chemical" then
    local list=UI.call(name,"getChemicals",{})
    if not config.item(rule.item) or type(list)~="table" then return nil,"Chemical sample unavailable" end
    local total=0
    for _,v in pairs(list) do
      if type(v)~="table" or not config.amount(v.amount) then return nil,"Invalid amount" end
      if v.name==rule.item then total=total+v.amount end
    end
    return total<rule.minimum,UI.value(total).." / "..UI.value(rule.minimum)
  end
  if rule.kind=="fluid" then
    if not config.amount(rule.slot) or rule.slot<1 then return nil,"Set a tank slot" end
    local tanks=UI.call(name,"tanks")
    if type(tanks)~="table" then return nil,"Tank sample unavailable" end
    local tank=tanks[rule.slot]
    local amount=tank==nil and 0 or type(tank)=="table" and tank.amount
    if not config.amount(amount) then return nil,"Tank sample unavailable" end
    return amount<rule.minimum,UI.value(amount).." / "..UI.value(rule.minimum).." mB"
  end
  if rule.kind=="stock" then
    if not config.item(rule.item) then return nil,"Set an item ID" end
    if not cache[name] then cache[name]={storage.snapshot(UI,name,true)} end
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

local function notify(chat,messages,now,cleared)
  if type(chat)~="table" or chat.enabled~=true then return "Chat disabled" end
  if type(chat.peripheral)~="string" or type(chat.player)~="string" or not chat.player:match("^[%w_]+$") then
    return "Set Chat Box and recipient name"
  end
  if not peripheral.hasType(chat.peripheral,"chat_box") and not peripheral.hasType(chat.peripheral,"chatBox") then
    return "Chat Box unavailable"
  end
  if #messages==0 or now<nextMessage then return "Chat enabled" end
  nextMessage,dirty=now+30000,true
  local message, sent = cleared and "Cleared: " or "Active: ", {}
  for _,label in ipairs(messages) do
    local entry=(#sent>0 and ", " or "")..(critical[label] and "URGENT " or "")..label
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
  for _,label in ipairs(sent) do pending[label]=nil;repeated[label]=now end
  return "Chat sent"
end

local function collect()
  local settings,problem=config.read(path)
  if not settings then return {UI.heading("Alert setup"),{problem,colors.orange}},problem end
  if type(settings.rules)~="table" or #settings.rules==0 or #settings.rules>64 then
    return {{"Configure between 1 and 64 alert rules",colors.orange}},"Configure between 1 and 64 alert rules"
  end
  local labels={}
  for _,rule in ipairs(settings.rules) do
    if type(rule)~="table" or type(rule.label)~="string" or rule.label=="" or #rule.label>48 or labels[rule.label] then
      return {{"Rules need unique labels of 1 to 48 characters",colors.orange}},"Rules need unique labels of 1 to 48 characters"
    end
    labels[rule.label]=true
  end
  local cache,rows,messages={}, {UI.heading("Factory rules")}, {}
  local cleared={}
  local controls=store.read(fs.combine(fs.getDir(path),"notifications.json"))
  local activeCount,validCount=0,0
  local now=os.epoch("utc")
  local prefs=store.read("/igs-control-data/connected.json")
  if controls and prefs and prefs.mute and prefs.mute.enabled and dofile(fs.combine(root,"lib/plant.lua")).window(prefs.mute,now) then
    controls.muteUntil=now+1000
  end
  local results={}
  for _,rule in ipairs(settings.rules) do results[rule.label]={evaluate(rule,cache)} end
  for _,rule in ipairs(settings.rules) do
    local key=rule.label
    local active,detail=table.unpack(results[key],1,2)
    if active==nil and rule.warnUnknown then active=true;detail="Unreliable sensor / "..(detail or "Unknown") end
    if rule.dependsOn and rule.dependsOn~="" then
      local parent=results[rule.dependsOn]
      if not parent or parent[1]==nil then active=nil;detail="Check "..rule.dependsOn
      elseif parent[1]==false then active=false;detail="Dependency clear" end
    end
    if active and not states[key] and config.amount(rule.delay) and rule.delay>0 then
      waiting[key]=waiting[key] or now
      if now-waiting[key]<rule.delay*1000 then active=nil;detail="Pending delay" end
    else waiting[key]=nil end
    if active==true then
      if states[key] and since[key] then
        if config.amount(rule.escalate) and rule.escalate>0 and not critical[key]
            and now-since[key]>=rule.escalate*1000 then
          critical[key],pending[key],dirty=true,true,true
        end
        if config.amount(rule.repeatSeconds) and rule.repeatSeconds>=30 and not pending[key]
            and now-(repeated[key] or since[key])>=rule.repeatSeconds*1000
            and not (controls and controls.ack and controls.ack[key]==since[key]) then
          pending[key],dirty=true,true
        end
      end
      activeCount=activeCount+1
      if states[rule.label]~=true then pending[rule.label]=true end
    elseif active==false then
      critical[key],repeated[key]=nil,nil
      if states[rule.label] and type(settings.chat)=="table" and settings.chat.recovery==true then pending[rule.label]="clear"
      elseif pending[rule.label]~="clear" then pending[rule.label]=nil end
    end
    if active~=nil then
      validCount=validCount+1
      record(rule.label,active,now,detail,rule.severity or (rule.kind=="scada" and "critical" or "warning"))
      if pending[rule.label] and controls and now>=(tonumber(controls.muteUntil) or 0) then
        if active and controls.ack and controls.ack[rule.label]==(since[rule.label] or 0) then
          pending[rule.label],dirty=nil,true
        elseif active then messages[#messages+1]=rule.label
        elseif type(settings.chat)=="table" and settings.chat.recovery==true then cleared[#cleared+1]=rule.label
        else pending[rule.label],dirty=nil,true end
      end
    end
    local status=active==nil and "Unknown" or critical[key] and "URGENT" or active and "ALERT" or "Clear"
    local color=active==nil and colors.orange or active and colors.red or colors.lightGray
    rows[#rows+1]=UI.row(rule.label,status..(detail and " | "..detail or ""),color)
  end
  for label in pairs(states) do
    if not labels[label] then repeated[label],critical[label]=nil,nil;states[label],pending[label],since[label]=nil,nil,nil;dirty=true end
  end
  if type(settings.chat)~="table" or settings.chat.enabled~=true then
    if next(pending) then pending,dirty={},true end
  end
  os._igsAlarm=activeCount>0 or nil
  local status="Review saved notifications"
  if controls and not journalError then
    if now<(tonumber(controls.muteUntil) or 0) then status="Muted"
    else status=notify(settings.chat,#messages>0 and messages or cleared,now,#messages==0) end
  end
  rows[#rows+1]=UI.row("Notifications",status)
  if dirty and not journalError then
    local ok,err=pcall(store.write,journalPath,{states=states,events=events,pending=pending,
      since=since,nextMessage=nextMessage,repeated=repeated,critical=critical})
    if ok then dirty=false else rows[#rows+1]={tostring(err),colors.orange} end
  end
  if journalError then rows[#rows+1]={journalError,colors.orange} end
  rows[#rows+1]=UI.metric("Active alerts",activeCount,activeCount>0 and colors.red or colors.cyan)
  return rows,validCount==0 and "All alert rules unavailable" or nil
end

local function poll()
  local fault
  currentRows,fault=collect()
  return currentRows,fault
end
UI.loop("Factory Alerts",monitor,poll,15,{
  status="Alert panel", service="alerts", serviceConfig=path,
  serviceView=function(rows)
    if not showHistory then return rows end
    local history=historyRows()
    table.insert(history,1,rows[2])
    return history
  end,
  view=function() return showHistory and historyRows() or currentRows end,
  toggle=function() showHistory=not showHistory end,
  toggleLabel=function() return showHistory and "RULES" or "LOG" end,
})
