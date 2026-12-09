-- IGS Control Suite | alert rules and Chat Box configuration
local root=fs.getDir(shell.getRunningProgram())
local config=dofile(fs.combine(root,"lib/config.lua"))
local store=dofile(fs.combine(root,"lib/state.lua"))
local path="/igs-control-data/alerts.json"
local settings,err=config.read(path)
assert(settings,err)
assert(type(settings.rules)=="table","Set rules in "..path)
if type(settings.chat)~="table" then settings.chat={enabled=false} end

local kinds={"stock","power","fluid","disconnect","scada"}
local function prompt(label,value)
  write(label..(value~=nil and " ["..tostring(value).."]" or "")..": ")
  local result=read()
  if result=="" then return value end
  return result
end

local function choose(options)
  for i,value in ipairs(options) do print(i..". "..value) end
  write("Number (Enter cancels): ")
  return options[tonumber(read()) or 0]
end

local function device(current,methodList)
  local candidates={}
  for _,name in ipairs(peripheral.getNames()) do
    local methods=peripheral.getMethods(name) or {}
    local wanted=not methodList
    for _,method in ipairs(methods) do
      if methodList and methodList[method] then wanted=true end
    end
    if wanted then candidates[#candidates+1]=name end
  end
  table.sort(candidates)
  if #candidates>0 then
    print("Connected peripherals")
    local selected=choose(candidates)
    if selected then return selected end
  end
  return prompt("Peripheral name",current)
end

local function editRule(index,kind)
  local old=settings.rules[index] or {}
  local rule={kind=kind,label=prompt("Label",old.label)}
  if type(rule.label)~="string" or rule.label=="" or #rule.label>48 then return "Use a label of 1 to 48 characters" end
  for i,existing in ipairs(settings.rules) do
    if i~=index and existing.label==rule.label then return "Use a unique label" end
  end
  local methods={
    stock={getItems=true,listItems=true},power={getEnergy=true,getTransferRate=true},
    fluid={tanks=true},scada={getInput=true},
  }
  rule.peripheral=device(old.peripheral,methods[kind])
  if not rule.peripheral or rule.peripheral=="" then return "Set a peripheral name" end
  if kind=="scada" then
    rule.side=prompt("Relay face",old.side)
    if not config.side(rule.side) then return "Invalid relay face" end
  elseif kind~="disconnect" then
    rule.minimum=tonumber(prompt("Minimum",old.minimum))
    if not config.amount(rule.minimum) or rule.minimum<1 then return "Set a positive whole minimum" end
    if kind=="stock" then
      rule.item=prompt("Item ID",old.item)
      if not config.item(rule.item) then return "Invalid item ID" end
    elseif kind=="fluid" then
      rule.slot=tonumber(prompt("Tank slot",old.slot or 1))
      if not config.amount(rule.slot) or rule.slot<1 then return "Invalid tank slot" end
    end
  end
  settings.rules[index]=rule
end

local function editChat()
  local old=settings.chat
  local enabled=prompt("Enable private chat (yes/no)",old.enabled and "yes" or "no")
  if enabled=="no" then old.enabled=false;return end
  if enabled~="yes" then return "Use yes or no" end
  local name=device(old.peripheral,{sendMessageToPlayer=true,sendMessage=true})
  local player=prompt("Recipient",old.player)
  local api=prompt("API (options/legacy)",old.api or "options")
  if not name or not player or not player:match("^[%w_]+$") or (api~="options" and api~="legacy") then
    return "Set a Chat Box, player name, and supported API"
  end
  settings.chat={enabled=true,peripheral=name,player=player,api=api}
end

while true do
  print("IGS Factory Alert Settings")
  for i,rule in ipairs(settings.rules) do print(i..". "..tostring(rule.label).." ("..tostring(rule.kind)..")") end
  print("Number: edit | A: add | D: remove | C: chat | S: save | Q: discard")
  write("> ")
  local action=read():lower()
  local index=tonumber(action)
  local problem
  if action=="q" then return
  elseif action=="s" then
    store.write(path,settings)
    print("Saved "..path)
    return
  elseif action=="c" then problem=editChat()
  elseif action=="d" and #settings.rules>1 then
    local labels={}
    for i,rule in ipairs(settings.rules) do labels[i]=rule.label end
    local selected=choose(labels)
    if selected then
      for i,label in ipairs(labels) do
        if label==selected then table.remove(settings.rules,i);break end
      end
    end
  elseif action=="a" and #settings.rules<64 then
    local kind=choose(kinds)
    if kind then problem=editRule(#settings.rules+1,kind) end
  elseif index and settings.rules[index] then
    problem=editRule(index,settings.rules[index].kind)
  end
  if problem then printError(problem) end
end
