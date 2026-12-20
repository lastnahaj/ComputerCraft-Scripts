-- Edit drafts in memory. Existing service settings change only on explicit save.
return function(ctx)
  local C,store=ctx.console,ctx.store
  local links={destination=true,modem=true,peripheral=true,bridge=true,relay=true,colony=true,source=true,output=true,orb=true,monitor=true}
  local limits={retain={2,720},batch={1,1024},minimum={1,1e9},slot={1,1e6},limit={1,1e6}}
  local choices={role={"supply","demand","stored"},side={"top","bottom","left","right","front","back"},severity={"info","warning","critical"}}
  local function same(a,b)
    if type(a)~="table" or type(b)~="table" then return a==b end
    for key,value in pairs(a) do if not same(value,b[key]) then return false end end
    for key in pairs(b) do if a[key]==nil then return false end end
    return true
  end
  local function editModule(entry)
    local id=entry[1]
    local path="/igs-control-data/"..entry[3]
    local existing=fs.exists(path) or fs.exists(path..".previous")
    local function load()
      if existing then return assert(store.read(path)) end
      return assert(ctx.config.read(fs.combine(ctx.root,entry[2])))
    end
    local original=load()
    local draft=load()
    if id=="restock" and not draft.targets and draft.enabled==nil then
      draft={enabled=false,batch=64,targets=draft}
    end
    if id=="restock" and draft.acceptOrders==nil then draft.acceptOrders=false end
    if id=="history" and draft.retain==nil then draft.retain=120 end
    if id=="scada" then
      for key,spec in pairs(draft) do spec.label=spec.label or key;spec.order=spec.order or 1;spec.group=spec.group or "" end
    end
    if id=="connected" or id=="services" or id=="network" then
      local defaults=assert(ctx.config.read(fs.combine(ctx.root,entry[2])))
      for key,value in pairs(defaults) do if draft[key]==nil then draft[key]=value end end
      if id=="services" then
        for key,value in pairs(defaults.services) do if not draft.services[key] then draft.services[key]=value end end
      end
    end
    if id=="colony" then draft.priorityTarget=draft.priorityTarget or "" end
    if id=="alerts" then
      for _,rule in ipairs(draft.rules or {}) do
        rule.delay=rule.delay or 0
        rule.repeatSeconds=rule.repeatSeconds or 0
        rule.escalate=rule.escalate or 0
        rule.dependsOn=rule.dependsOn or ""
        if rule.warnUnknown==nil then rule.warnUnknown=false end
      end
      if draft.chat and draft.chat.recovery==nil then draft.chat.recovery=false end
      for _,rule in ipairs(draft.rules or {}) do
        rule.severity=rule.severity or (rule.kind=="scada" and "critical" or "warning")
      end
    end
    local function save()
      assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop services and writers first")
      assert(existing==(fs.exists(path) or fs.exists(path..".previous"))
        and same(load(),original),"Settings changed. Reopen editor")
      if id=="alerts" then
        local labels={}
        for _,rule in ipairs(draft.rules) do
          assert(rule.label~="" and #rule.label<=48 and not labels[rule.label],"Use unique alert labels")
          labels[rule.label]=true
          if rule.item then assert(ctx.config.item(rule.item),"Invalid item ID") end
        end
        for _,rule in ipairs(draft.rules) do
          assert(rule.dependsOn=="" or labels[rule.dependsOn] and rule.dependsOn~=rule.label,"Invalid dependency")
        end
      end
      if id=="history" then
        local seen={}
        assert(#draft.channels<=12,"12 channels maximum")
        for _,channel in ipairs(draft.channels) do
          assert(channel.id:match("^[%w_-]+$") and not seen[channel.id],"Choose unique channel IDs")
          seen[channel.id]=true
        end
      end
      if id=="restock" then
        for item,v in pairs(draft.targets) do
          assert(ctx.config.item(item),"Invalid target")
          if type(v)=="table" then
            assert(v.minimum<=v.maximum and v.cooldown>=60,"Check thresholds and cooldown (60s minimum)")
          end
        end
      end
      if id=="network" or id=="connected" then
        assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop workers and writers")
      end
      if id=="factory" then
        local names={}
        for _,meter in ipairs(draft.grid or {}) do
          assert(not names[meter.peripheral] and meter.factor>0,"Check duplicate grid meters and factors")
          names[meter.peripheral]=true
        end
      end
      store.write(path,draft)
      C.back()
      C.message="Saved "..entry[3]
    end
    local function fields(title,object)
      C.push(title,function(row)
        if object==draft then
          row(existing and "Save changes" or "Create from template",function()
            C.confirm(draft.enabled and "Save ENABLED "..id or "Save "..id,save)
          end)
        end
        if id=="restock" and object==draft.targets then
          row("+ Item target",function()
            C.edit("Registry ID","",function(item)
              assert(ctx.config.item(item) and not object[item],"Use a new registry ID")
              assert(#ctx.sorted(object)<128,"Target limit reached")
              object[item]=0
            end)
          end)
        end
        if id=="scada" and object==draft then
          row("+ Bind signal",function()
            C.pick("Signal",{"F_ALARM","F_MATRIX_CHG","U_ALARM","R_PLC_FAULT","R_PLC_TIMEOUT","R_ACTIVE"},function(key)
              assert(not draft[key],"Already bound")
              draft[key]={label=key,order=1,relay="",side="front"}
            end)
          end)
        end
        if #object>0 and type(object[1])=="table" then
          row("+ Duplicate entry",function()
            assert(#object<128,"Entry limit")
            local copy=textutils.unserializeJSON(textutils.serializeJSON(object[#object]))
            if copy.enabled then copy.enabled=false end
            object[#object+1]=copy
          end)
        end
        if title=="turtles" or object==draft and id=="fluids" then
          row("+ Add device",function()
            C.edit("Device ID","",function(key)
              assert(key~="" and not object[key],"Invalid device")
              object[key]=title=="turtles" and "Turtle" or {["1"]=0}
            end)
          end)
        end
        for _,key in ipairs(ctx.sorted(object)) do
          local value=object[key]
          local kind=type(value)
          local label=tostring(key)
          if kind=="table" then
            row(label.."  /  "..(value.label or value.id or "Open"),function() fields(label,value) end)
          elseif kind=="boolean" then
            row(label.."  "..(value and "ON" or "OFF"),function()
              if (key=="enabled" or key=="acceptOrders" or key=="autoScan") and not value then
                C.confirm("Enable "..title,function() object[key]=true end)
              else object[key]=not value end
            end)
          else
            row(label.."  "..tostring(value),function()
              local function set(new) object[key]=new end
              if key=="kind" and id=="history" then
                C.pick(label,{"energy","transfer","item","fluid-stock","chemical-stock","chemical-flow","fluid-flow"},function(v)
                  set(v);if v=="item" or v=="chemical-stock" or v=="fluid-stock" then object.item=object.item or "" else object.item=nil end
                end)
              elseif key=="kind" and id=="alerts" then
                C.pick(label,{"stock","fluid","chemical","power","disconnect","scada"},function(v)
                  set(v);object.item=nil;object.slot=nil;object.side=nil
                  if v=="stock" or v=="chemical" then object.item="minecraft:glass" end
                  if v=="fluid" then object.slot=1 end
                  if v=="scada" then object.side="front" end
                  object.minimum=object.minimum or 1
                end)
              elseif choices[key] then C.pick(label,choices[key],set)
              elseif links[key] and kind=="string" then
                local options={"Type name"}
                if key=="monitor" then options[2]="Terminal" end
                for _,d in ipairs(ctx.scan()) do
                  if key~="monitor" or d.types.monitor then options[#options+1]=d.name end
                end
                C.search(label,options,function(option)
                  if option=="Type name" then C.edit(label,value,set)
                  else set(option=="Terminal" and "" or option) end
                end)
              else C.edit(label,value,set,table.unpack(limits[key] or {})) end
            end)
          end
        end
        if id=="restock" and object==draft.targets then
          row("+ Browse bridge",function()
            local devices={}
            for _,d in ipairs(ctx.scan()) do
              if d.methods.getItems or d.methods.listItems then devices[#devices+1]=d.name end
            end
            C.pick("Bridge",devices,function(n)
              local counts=assert(ctx.storage.snapshot(ctx.ui,n,true))
              C.search("Item",ctx.sorted(counts),function(item)
                assert(#ctx.sorted(object)<128 and not object[item],"Duplicate or limit")
                object[item]=0
              end)
            end)
          end)
          row("Configure thresholds",function()
            C.search("Target",ctx.sorted(object),function(item)
              local v=object[item]
              if type(v)=="number" then object[item]={minimum=v,maximum=v,priority=0,cooldown=60} end
              object[item].channel=object[item].channel or ""
              object[item].coverMinutes=object[item].coverMinutes or 10
              fields(item,object[item])
            end)
          end)
        end
        if title=="materials" or title=="ingredients" or title=="allowed" or title=="chemicalMinimum" then
          row("+ Registry ID",function()
            C.edit("New ID","",function(item)
              assert(ctx.config.item(item) and object[item]==nil,"Invalid or existing ID")
              if title=="allowed" then object[item]=false else object[item]=1 end
            end)
          end)
        end
        if #object>1 or title=="turtles" or title=="scada" or title=="targets" or title=="materials" or title=="allowed" or title=="chemicalMinimum" then
          row("Remove entry",function()
            local names,keys={},ctx.sorted(object)
            for _,k in ipairs(keys) do names[#names+1]=tostring(k) end
            C.pick("Remove",names,function(k)
              C.confirm("Remove "..k,function()
                if #object>0 then table.remove(object,tonumber(k)) else object[k]=nil end
              end)
            end)
          end)
        end
      end)
    end
    fields(id,draft)
  end
  return function()
    C.push("Module settings",function(row)
      for _,entry in ipairs(ctx.templates) do
        local saved=fs.exists("/igs-control-data/"..entry[3])
        row(entry[1]..(saved and "  /  Edit" or "  /  Set up"),function() editModule(entry) end)
      end
    end)
  end
end
